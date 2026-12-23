import { withTransaction } from '../config/db.js';
import { env } from '../config/env.js';
import { ConflictError, ForbiddenError, ValidationError } from '../errors/AppError.js';
import { toCents } from '../utils/money.js';
import * as SaleModel from '../models/sale.model.js';
import * as SaleDetailModel from '../models/saleDetail.model.js';
import * as CustomerModel from '../models/customer.model.js';
import * as coreService from '../clients/coreService.client.js';
import { settleSaleInTransaction } from './payment.service.js';

/**
 * Tạo phiếu bán — docs/srs.md §6.1 bảng Sales/SaleItems, §2.3 "Lập phiếu bán,
 * lựa chọn thuốc, số lượng, đơn vị bán và lô thuốc" (simple-srs).
 *
 * Trách nhiệm:
 *  - Quy đổi đơn vị bán → đơn vị cơ sở (quantityBase) — srs §6.3.
 *  - Kiểm tra lô còn hạn và đủ tồn TRƯỚC khi ghi nhận bán (simple-srs §2.3).
 *  - Tính Subtotal / DiscountAmount / TotalAmount và snapshot đơn giá.
 *
 * KHÔNG trừ tồn ở bước này; tồn chỉ bị trừ khi chốt thanh toán (srs §6.3:
 * "Khi hoàn tất bán, phải kiểm tra tồn và giảm tồn theo lô").
 */

function groupRequiredQuantity(items) {
  const required = new Map();

  for (const item of items) {
    const current = required.get(item.batchId) ?? {
      batchId: item.batchId,
      medicineId: item.medicineId,
      quantityBase: 0,
    };
    current.quantityBase += item.quantityBase;
    required.set(item.batchId, current);
  }

  return required;
}

/**
 * Kiểm tra từng lô được chọn có tồn tại, còn hạn và đủ số lượng hay không.
 * Gọi Core Service: GET /api/inventory/medicines/{id}/batches?onlyInStock=true
 * @param {Array<object>} items
 */
async function assertStockAvailable(items) {
  const batchesByMedicine = new Map();
  const batchById = new Map();

  for (const medicineId of new Set(items.map((item) => item.medicineId))) {
    const batches = await coreService.getBatchesByMedicine(medicineId);
    batchesByMedicine.set(medicineId, batches);
    for (const batch of batches) {
      batchById.set(Number(batch.batchId), batch);
    }
  }

  for (const need of groupRequiredQuantity(items).values()) {
    const batch = batchById.get(need.batchId);

    if (!batch) {
      throw new ConflictError(
        `Lô ${need.batchId} không tồn tại hoặc đã hết hàng tại thuốc ${need.medicineId}.`,
        { code: 'STOCK_REJECTED', details: { batchId: need.batchId } },
      );
    }

    if (batch.isExpired) {
      throw new ConflictError(
        `Lô ${batch.batchNumber} đã hết hạn sử dụng (${batch.expiryDate}), không thể bán.`,
        { code: 'STOCK_REJECTED', details: { batchId: need.batchId } },
      );
    }

    if (Number(batch.quantity) < need.quantityBase) {
      throw new ConflictError(
        `Lô ${batch.batchNumber} không đủ tồn kho (còn ${batch.quantity}, cần ${need.quantityBase} theo đơn vị cơ sở).`,
        { code: 'STOCK_REJECTED', details: { batchId: need.batchId } },
      );
    }
  }

  return { batchesByMedicine, batchById };
}

/**
 * Bổ sung tên thuốc cho dòng bán (dùng khi in hóa đơn).
 * Tài liệu không yêu cầu trường này; nếu Core không phản hồi thì bỏ qua
 * để không chặn nghiệp vụ bán.
 * @param {Array<object>} items
 */
async function resolveMedicineNames(items) {
  if (items.every((item) => item.medicineName)) return items;

  try {
    const stocks = await coreService.listStocks();
    const nameById = new Map(stocks.map((stock) => [Number(stock.medicineId), stock.medicineName]));
    return items.map((item) => ({
      ...item,
      medicineName: item.medicineName ?? nameById.get(item.medicineId) ?? null,
    }));
  } catch {
    return items;
  }
}

/**
 * Bảo đảm nhân viên (STAFF) không tự sửa đơn giá bán khác giá niêm yết.
 * @param {Array<object>} items
 * @param {Array<object>} medicines danh sách thuốc từ Core Service
 */
export function assertStaffUnitPrices(items, medicines) {
  const salePriceById = new Map(
    medicines.map((m) => [Number(m.id ?? m.medicineId), Number(m.salePrice ?? 0)]),
  );

  for (const item of items) {
    const basePrice = salePriceById.get(item.medicineId);
    if (!Number.isFinite(basePrice) || basePrice <= 0) continue;

    const expectedUnitPriceCents = toCents(basePrice, 'salePrice') * item.conversionFactor;
    if (item.unitPriceCents !== expectedUnitPriceCents) {
      throw new ForbiddenError('Chỉ Quản lý (MANAGER) mới được sửa đơn giá bán.', {
        medicineId: item.medicineId,
      });
    }
  }
}

/**
 * @param {{ items: Array<object>, discountCents: number, creatorUserId: number, creatorUsername?: string|null, creatorRole?: string|null, customerPhone?: string|null, customerName?: string|null }} payload
 * @returns {Promise<{ sale: object, details: object[], invoice: object|null, loyalty?: object|null }>} tiền tính bằng cent
 */
export async function createSale({
  items,
  discountCents,
  creatorUserId,
  creatorUsername = null,
  creatorRole = null,
  customerPhone = null,
  customerName = null,
}) {
  let pricedItems = await resolveMedicineNames(items);

  if (env.stockPrecheck) {
    const { batchById } = await assertStockAvailable(pricedItems);

    if (creatorRole && creatorRole !== 'MANAGER') {
      const medicines = await coreService.listMedicines();
      assertStaffUnitPrices(pricedItems, medicines);
    }

    pricedItems = pricedItems.map((item) => {
      const batch = batchById.get(item.batchId);
      const rawCost = Number(batch?.unitCost ?? 0);
      const unitCostCents =
        Number.isFinite(rawCost) && rawCost > 0 ? toCents(rawCost, 'unitCost') : 0;
      return { ...item, unitCostCents };
    });
  } else {
    pricedItems = pricedItems.map((item) => ({
      ...item,
      unitCostCents: item.unitCostCents ?? 0,
    }));
  }

  const subtotalCents = pricedItems.reduce(
    (total, item) => total + item.unitPriceCents * item.quantity,
    0,
  );

  if (discountCents > subtotalCents) {
    throw new ValidationError('"discountAmount" không được lớn hơn tiền hàng.', {
      field: 'discountAmount',
    });
  }

  const totalCents = subtotalCents - discountCents;

  return withTransaction(async (client) => {
    let customer = null;
    if (customerPhone) {
      customer = await CustomerModel.findOrCreateByPhone(
        { phone: customerPhone, fullName: customerName },
        client,
      );
    }

    const sale = await SaleModel.create(
      {
        subtotalCents,
        discountCents,
        totalCents,
        creatorUserId,
        creatorUsername,
        customerId: customer?.id ?? null,
        customerPhone: customer?.phone ?? null,
      },
      client,
    );

    const details = await SaleDetailModel.createMany(sale.id, pricedItems, client);

    // Phiếu bán có tổng tiền 0 (giảm giá 100%) không thể "thanh toán" thêm,
    // nên chốt ngay: trừ tồn + phát hành hóa đơn, giữ bất biến Σ payments = total.
    if (totalCents === 0) {
      const settled = await settleSaleInTransaction(sale, creatorUserId, client);
      return {
        sale: settled.sale,
        details,
        invoice: settled.invoice,
        loyalty: settled.loyalty ?? null,
      };
    }

    return { sale, details, invoice: null, loyalty: null };
  });
}

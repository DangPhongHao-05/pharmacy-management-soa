import { withTransaction } from '../config/db.js';
import { env } from '../config/env.js';
import { ConflictError, ForbiddenError, ValidationError } from '../errors/AppError.js';
import { POINT_TRANSACTION_TYPE } from '../constants/pointTransactionType.js';
import { toCents } from '../utils/money.js';
import * as SaleModel from '../models/sale.model.js';
import * as SaleDetailModel from '../models/saleDetail.model.js';
import * as CustomerModel from '../models/customer.model.js';
import * as PointTransactionModel from '../models/pointTransaction.model.js';
import * as coreService from '../clients/coreService.client.js';
import { settleSaleInTransaction, compensateStockDeduction } from './payment.service.js';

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
 * Bảo đảm nhân viên (STAFF) không tự sửa đơn giá bán khác giá niêm yết,
 * không dùng hệ số quy đổi sai lệch, và không bán thuốc không tồn tại / ngừng kinh doanh.
 * @param {Array<object>} items
 * @param {Array<object>} medicines danh sách thuốc từ Core Service
 * @param {Map<number, Array<object>>} [conversionsByMedicine]
 */
export function assertStaffUnitPrices(items, medicines, conversionsByMedicine = new Map()) {
  const medicineById = new Map(
    medicines.map((m) => [Number(m.id ?? m.medicineId), m]),
  );

  for (const item of items) {
    const med = medicineById.get(item.medicineId);
    if (!med) {
      throw new ConflictError(`Không tìm thấy thuốc ID = ${item.medicineId} trong danh mục.`, {
        code: 'MEDICINE_UNAVAILABLE',
        details: { medicineId: item.medicineId },
      });
    }

    const status = String(med.status ?? '').trim().toUpperCase();
    if (status && status !== 'ACTIVE') {
      throw new ConflictError(
        `Thuốc '${med.name ?? item.medicineId}' đang ngừng kinh doanh (INACTIVE), không thể bán.`,
        { code: 'MEDICINE_UNAVAILABLE', details: { medicineId: item.medicineId } },
      );
    }

    const basePrice = Number(med.salePrice ?? 0);
    if (!Number.isFinite(basePrice) || basePrice <= 0) {
      throw new ConflictError(
        `Thuốc '${med.name ?? item.medicineId}' chưa có giá bán niêm yết hợp lệ.`,
        { code: 'INVALID_MEDICINE_PRICE', details: { medicineId: item.medicineId } },
      );
    }

    if (item.conversionFactor > 1) {
      const conversions = conversionsByMedicine.get(item.medicineId) ?? [];
      const validFactor = conversions.some(
        (c) => Number(c.factor) === item.conversionFactor,
      );
      if (!validFactor) {
        throw new ValidationError(
          `Hệ số quy đổi đơn vị (${item.conversionFactor}) không hợp lệ với danh mục thuốc ID = ${item.medicineId}.`,
          { field: 'conversionFactor', medicineId: item.medicineId },
        );
      }
    }

    const expectedUnitPriceCents = toCents(basePrice, 'salePrice') * item.conversionFactor;
    if (item.unitPriceCents !== expectedUnitPriceCents) {
      throw new ForbiddenError('Chỉ Quản lý (MANAGER) mới được sửa đơn giá bán.', {
        medicineId: item.medicineId,
      });
    }
  }
}

/**
 * @param {{ items: Array<object>, discountCents: number, redeemPoints?: number, creatorUserId: number, creatorUsername?: string|null, creatorRole?: string|null, customerPhone?: string|null, customerName?: string|null }} payload
 * @returns {Promise<{ sale: object, details: object[], invoice: object|null, loyalty?: object|null }>} tiền tính bằng cent
 */
export async function createSale({
  items,
  discountCents,
  redeemPoints = 0,
  creatorUserId,
  creatorUsername = null,
  creatorRole = null,
  customerPhone = null,
  customerName = null,
}) {
  let pricedItems = await resolveMedicineNames(items);

  if (env.stockPrecheck) {
    const { batchById } = await assertStockAvailable(pricedItems);

    const medicines = await coreService.listMedicines();
    const multiUnitMedicineIds = new Set(
      pricedItems.filter((item) => item.conversionFactor > 1).map((item) => item.medicineId),
    );
    const conversionsByMedicine = new Map();
    for (const medicineId of multiUnitMedicineIds) {
      const conversions = await coreService.getUnitConversionsByMedicine(medicineId);
      conversionsByMedicine.set(medicineId, conversions);
    }

    if (creatorRole !== 'MANAGER') {
      assertStaffUnitPrices(pricedItems, medicines, conversionsByMedicine);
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

  if (creatorRole !== 'MANAGER' && discountCents > 0) {
    const maxManualDiscountCents = Math.floor(
      (subtotalCents * env.staffMaxDiscountPercent) / 100,
    );
    if (discountCents > maxManualDiscountCents) {
      throw new ForbiddenError('Nhân viên không được phép giảm giá vượt mức quy định.', {
        maxDiscountPercent: env.staffMaxDiscountPercent,
      });
    }
  }

  const pointsToRedeem = Number(redeemPoints) || 0;
  const pointDiscountCents = pointsToRedeem * env.loyaltyRedeemVndPerPoint * 100;
  const totalDiscountCents = discountCents + pointDiscountCents;

  if (totalDiscountCents > subtotalCents) {
    throw new ValidationError('"discountAmount" (kèm điểm đổi) không được lớn hơn tiền hàng.', {
      field: 'discountAmount',
    });
  }

  const totalCents = subtotalCents - totalDiscountCents;
  const compensationState = { stockDeducted: false };

  try {
    return await withTransaction(async (client) => {
      let customer = null;
      if (customerPhone) {
        customer = await CustomerModel.findOrCreateByPhone(
          { phone: customerPhone, fullName: customerName },
          client,
        );
      }

      if (pointsToRedeem > 0) {
        if (!customer) {
          throw new ValidationError('Cần cung cấp "customerPhone" để đổi điểm tích lũy.', {
            field: 'customerPhone',
          });
        }
        const lockedCustomer = await CustomerModel.findByIdForUpdate(customer.id, client);
        if (!lockedCustomer || lockedCustomer.totalPoints < pointsToRedeem) {
          throw new ConflictError(
            `Số điểm không đủ để đổi (hiện có ${lockedCustomer?.totalPoints ?? 0}, cần ${pointsToRedeem}).`,
            {
              code: 'INSUFFICIENT_POINTS',
              details: {
                totalPoints: lockedCustomer?.totalPoints ?? 0,
                requestedPoints: pointsToRedeem,
              },
            },
          );
        }
        customer = lockedCustomer;
      }

      const sale = await SaleModel.create(
        {
          subtotalCents,
          discountCents: totalDiscountCents,
          totalCents,
          creatorUserId,
          creatorUsername,
          customerId: customer?.id ?? null,
          customerPhone: customer?.phone ?? null,
        },
        client,
      );

      if (pointsToRedeem > 0 && customer) {
        await PointTransactionModel.create(
          {
            customerId: customer.id,
            saleId: sale.id,
            pointsChange: -pointsToRedeem,
            type: POINT_TRANSACTION_TYPE.REDEEM,
            orderAmountCents: 0,
            note: `Đổi ${pointsToRedeem} điểm cho hoá đơn #${sale.id}`,
          },
          client,
        );
        await CustomerModel.adjustPoints(customer.id, -pointsToRedeem, client);
      }

      const details = await SaleDetailModel.createMany(sale.id, pricedItems, client);

      // Phiếu bán có tổng tiền 0 (giảm giá 100%) không thể "thanh toán" thêm,
      // nên chốt ngay: trừ tồn + phát hành hóa đơn, giữ bất biến Σ payments = total.
      if (totalCents === 0) {
        const settled = await settleSaleInTransaction(
          sale,
          creatorUserId,
          client,
          compensationState,
        );
        return {
          sale: settled.sale,
          details,
          invoice: settled.invoice,
          loyalty: settled.loyalty ?? null,
        };
      }

      return { sale, details, invoice: null, loyalty: null };
    });
  } catch (error) {
    // Lưu ý: với totalCents === 0, compensationState.stockDeducted có thể đã true
    // nếu settleSaleInTransaction trừ kho thành công nhưng COMMIT lỗi.
    // Trong trường hợp chưa có sale.id bên ngoài closure, compensate được xử lý tốt nhất nếu lưu sale.id.
    if (compensationState.stockDeducted && compensationState.saleId) {
      await compensateStockDeduction(compensationState.saleId, creatorUserId, compensationState);
    }
    throw error;
  }
}

import { withTransaction } from '../config/db.js';
import { ConflictError, NotFoundError } from '../errors/AppError.js';
import { SALE_STATUS } from '../constants/saleStatus.js';
import { SALE_PAYMENT_STATUS, PAYMENT_STATUS } from '../constants/paymentStatus.js';
import { fromCents } from '../utils/money.js';
import * as SaleModel from '../models/sale.model.js';
import * as SaleDetailModel from '../models/saleDetail.model.js';
import * as PaymentModel from '../models/payment.model.js';
import * as InvoiceModel from '../models/invoice.model.js';
import * as coreService from '../clients/coreService.client.js';
import { issueInvoice } from './invoice.service.js';

/**
 * Chốt phiếu bán: trừ tồn kho theo lô (Core Service) rồi cập nhật COMPLETED + phát hành hóa đơn.
 * Phải được gọi BÊN TRONG transaction để nếu Core từ chối (hết tồn / lô hết hạn) thì
 * toàn bộ thay đổi bị rollback (srs §6.3: kiểm tra tồn và giảm tồn trong một giao dịch nhất quán).
 *
 * @param {object} sale phiếu bán đã khoá (findByIdForUpdate)
 * @param {number} userId người thực hiện (ghi vào stock_movements qua Core)
 * @param {import('pg').PoolClient} client
 * @returns {Promise<{ sale: object, invoice: object }>}
 */
export async function settleSaleInTransaction(sale, userId, client) {
  const details = await SaleDetailModel.findBySaleId(sale.id, client);

  if (details.length === 0) {
    throw new ConflictError('Phiếu bán không có dòng hàng nên không thể chốt.', {
      code: 'INVALID_STATE',
    });
  }

  await coreService.deductStockForSale({
    saleId: sale.id,
    userId,
    // Core trừ tồn theo ĐƠN VỊ CƠ SỞ (QuantityBase — srs §6.3).
    items: details.map((detail) => ({
      medicineId: detail.medicineId,
      batchId: detail.batchId,
      quantity: detail.quantityBase,
    })),
  });

  const settledAt = new Date();

  const settledSale = await SaleModel.updateAfterPayment(
    sale.id,
    {
      status: SALE_STATUS.COMPLETED,
      paymentStatus: SALE_PAYMENT_STATUS.PAID,
      paidAt: settledAt,
      stockDeductedAt: settledAt,
    },
    client,
  );

  const invoice = await issueInvoice(
    { saleId: sale.id, totalCents: sale.totalCents, issuedAt: settledAt },
    client,
  );

  return { sale: settledSale, invoice };
}

/**
 * Ghi nhận một lần thanh toán — docs/srs.md §6.1 bảng Payments.
 *
 * Quy tắc:
 *  - Chỉ thanh toán phiếu đang PENDING (không CANCELLED/COMPLETED).
 *  - Không thanh toán vượt số còn phải trả.
 *  - Trả thiếu → sales.payment_status = PARTIAL (cho phép nhiều lần — srs §6.2).
 *  - Lần thanh toán cuối → trừ tồn qua Core + COMPLETED + phát hành hóa đơn.
 *
 * @param {{ saleId: number, userId: number, payload: object, idempotencyKey: string|null }} params
 */
export async function addPayment({ saleId, userId, payload, idempotencyKey }) {
  // 1. Idempotency: client retry cùng key thì trả lại kết quả cũ, không thu tiền lần hai.
  if (idempotencyKey) {
    const existing = await PaymentModel.findByIdempotencyKey(idempotencyKey);
    if (existing) {
      return buildResult(existing, true);
    }
  }

  try {
    return await withTransaction(async (client) => {
      const sale = await SaleModel.findByIdForUpdate(saleId, client);

      if (!sale) {
        throw new NotFoundError(`Không tìm thấy phiếu bán id = ${saleId}.`);
      }

      if (sale.status === SALE_STATUS.CANCELLED) {
        throw new ConflictError('Phiếu bán đã bị hủy, không thể thanh toán.', {
          code: 'INVALID_STATE',
        });
      }

      if (sale.status === SALE_STATUS.COMPLETED) {
        throw new ConflictError('Phiếu bán đã hoàn tất thanh toán.', { code: 'INVALID_STATE' });
      }

      const paidCents = await PaymentModel.sumPaidCents(saleId, client);
      const dueCents = sale.totalCents - paidCents;

      if (dueCents <= 0) {
        throw new ConflictError('Phiếu bán đã được thanh toán đủ.', { code: 'INVALID_STATE' });
      }

      if (payload.amountCents > dueCents) {
        throw new ConflictError(
          `Số tiền thanh toán vượt quá số còn phải trả (còn ${fromCents(dueCents)}).`,
          { code: 'PAYMENT_EXCEEDS_DUE', details: { dueAmount: fromCents(dueCents) } },
        );
      }

      const settlesSale = payload.amountCents === dueCents;

      const payment = await PaymentModel.create(
        {
          saleId,
          method: payload.method,
          amountCents: payload.amountCents,
          paymentStatus: PAYMENT_STATUS.PAID,
          transactionReference: payload.transactionReference,
          cashReceivedCents: payload.cashReceivedCents,
          changeCents: payload.changeCents,
          idempotencyKey,
          createdBy: userId,
        },
        client,
      );

      if (settlesSale) {
        const settled = await settleSaleInTransaction(sale, userId, client);
        return { payment, sale: settled.sale, invoice: settled.invoice, idempotent: false };
      }

      const updatedSale = await SaleModel.updateAfterPayment(
        saleId,
        {
          status: SALE_STATUS.PENDING,
          paymentStatus: SALE_PAYMENT_STATUS.PARTIAL,
        },
        client,
      );

      return { payment, sale: updatedSale, invoice: null, idempotent: false };
    });
  } catch (error) {
    // Hai request song song cùng Idempotency-Key: request sau thua ở UNIQUE → trả bản ghi thắng.
    if (error?.code === '23505' && idempotencyKey) {
      const existing = await PaymentModel.findByIdempotencyKey(idempotencyKey);
      if (existing) return buildResult(existing, true);
    }
    throw error;
  }
}

async function buildResult(payment, idempotent) {
  const sale = await SaleModel.findById(payment.saleId);
  const invoice = await InvoiceModel.findBySaleId(payment.saleId);
  return { payment, sale, invoice, idempotent };
}

/**
 * Danh sách lần thanh toán của một phiếu bán.
 * @param {number} saleId
 * @returns {Promise<object[]>}
 */
export async function listPayments(saleId) {
  return PaymentModel.findBySaleId(saleId);
}

/**
 * Hủy phiếu bán — chỉ khi chưa thu được đồng nào (chưa có payment PAID).
 * @param {{ saleId: number }} params
 * @returns {Promise<object>}
 */
export async function cancelSale({ saleId }) {
  return withTransaction(async (client) => {
    const sale = await SaleModel.findByIdForUpdate(saleId, client);

    if (!sale) {
      throw new NotFoundError(`Không tìm thấy phiếu bán id = ${saleId}.`);
    }

    if (sale.status === SALE_STATUS.COMPLETED) {
      throw new ConflictError('Phiếu bán đã hoàn tất, không thể hủy.', { code: 'INVALID_STATE' });
    }

    if (sale.status === SALE_STATUS.CANCELLED) {
      throw new ConflictError('Phiếu bán đã bị hủy trước đó.', { code: 'INVALID_STATE' });
    }

    const paidCents = await PaymentModel.sumPaidCents(saleId, client);
    if (paidCents > 0) {
      throw new ConflictError(
        'Phiếu bán đã thu tiền nên không thể hủy; cần xử lý hoàn tiền riêng.',
        { code: 'INVALID_STATE', details: { paidAmount: fromCents(paidCents) } },
      );
    }

    return SaleModel.updateStatus(saleId, SALE_STATUS.CANCELLED, client);
  });
}

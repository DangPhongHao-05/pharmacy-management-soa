import { withTransaction } from '../config/db.js';
import { ConflictError, NotFoundError } from '../errors/AppError.js';
import { SALE_STATUS } from '../constants/saleStatus.js';
import { SALE_PAYMENT_STATUS, PAYMENT_STATUS } from '../constants/paymentStatus.js';
import { PAYMENT_INTENT_STATUS } from '../constants/paymentIntentStatus.js';
import { fromCents } from '../utils/money.js';
import * as SaleModel from '../models/sale.model.js';
import * as SaleDetailModel from '../models/saleDetail.model.js';
import * as PaymentModel from '../models/payment.model.js';
import * as InvoiceModel from '../models/invoice.model.js';
import * as PaymentIntentModel from '../models/paymentIntent.model.js';
import * as CustomerModel from '../models/customer.model.js';
import * as PointTransactionModel from '../models/pointTransaction.model.js';
import * as coreService from '../clients/coreService.client.js';
import { POINT_TRANSACTION_TYPE } from '../constants/pointTransactionType.js';
import { issueInvoice } from './invoice.service.js';
import { cancelActivePayosIntentForSale } from './payos.service.js';
import {
  awardPointsForSaleInTransaction,
  notifyPointsEarned,
} from './loyalty.service.js';

/**
 * Hoàn kho bù trừ (Saga compensation) nếu giao dịch DB rollback sau khi Core đã trừ kho.
 * @param {number} saleId
 * @param {number} userId
 * @param {{ stockDeducted: boolean }} state
 */
export async function compensateStockDeduction(saleId, userId, state) {
  if (!state?.stockDeducted) return;
  try {
    await coreService.restoreStockForSale({
      saleId,
      userId,
      reason: 'Compensation: DB transaction rollback',
    });
  } catch (restoreError) {
    console.error(
      `[sales-service] LỖI NGHIÊM TRỌNG: Không thể hoàn kho bù trừ cho sale ${saleId} sau rollback:`,
      restoreError,
    );
  }
}

/**
 * Chốt phiếu bán: trừ tồn kho theo lô (Core Service) rồi cập nhật COMPLETED + phát hành hóa đơn.
 * Phải được gọi BÊN TRONG transaction để nếu Core từ chối (hết tồn / lô hết hạn) thì
 * toàn bộ thay đổi bị rollback (srs §6.3: kiểm tra tồn và giảm tồn trong một giao dịch nhất quán).
 *
 * @param {object} sale phiếu bán đã khoá (findByIdForUpdate)
 * @param {number} userId người thực hiện (ghi vào stock_movements qua Core)
 * @param {import('pg').PoolClient} client
 * @param {{ stockDeducted: boolean }} [compensationState]
 * @returns {Promise<{ sale: object, invoice: object, loyalty?: object|null }>}
 */
export async function settleSaleInTransaction(sale, userId, client, compensationState = null) {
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

  if (compensationState) {
    compensationState.stockDeducted = true;
    compensationState.saleId = sale.id;
  }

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

  // Cộng điểm tích luỹ idempotent theo sale_id trong cùng transaction chốt đơn.
  const loyalty = await awardPointsForSaleInTransaction(settledSale, client);

  return { sale: settledSale, invoice, loyalty };
}

/**
 * Bảo đảm Idempotency-Key đã có không thuộc về phiếu bán khác.
 * UNIQUE chỉ đặt trên `idempotency_key`, nên nếu không kiểm tra `sale_id` thì
 * client dùng lại key cho phiếu khác sẽ nhận dữ liệu của phiếu kia (rò rỉ dữ liệu).
 * @param {object} payment bản ghi payments tìm theo key
 * @param {number} saleId phiếu bán đang xử lý
 */
export function assertIdempotencyKeyOwnership(payment, saleId) {
  if (payment.saleId !== saleId) {
    throw new ConflictError('Idempotency-Key đã được dùng cho một phiếu bán khác.', {
      code: 'IDEMPOTENCY_KEY_CONFLICT',
      details: { saleId: payment.saleId },
    });
  }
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
      assertIdempotencyKeyOwnership(existing, saleId);
      return buildResult(existing, true);
    }
  }

  const compensationState = { stockDeducted: false, saleId };

  try {
    const result = await withTransaction(async (client) => {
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

      const hasUnsettledOnlinePayment = await PaymentIntentModel.existsByStatus(
        saleId,
        [PAYMENT_INTENT_STATUS.PAID_UNSETTLED],
        client,
      );
      if (hasUnsettledOnlinePayment) {
        throw new ConflictError(
          'PayOS đã thu tiền nhưng đơn chưa chốt được; cần xử lý hoàn tiền trước khi thu thêm.',
          { code: 'INVALID_STATE' },
        );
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
        const settled = await settleSaleInTransaction(sale, userId, client, compensationState);
        return {
          payment,
          sale: settled.sale,
          invoice: settled.invoice,
          loyalty: settled.loyalty,
          idempotent: false,
        };
      }

      const updatedSale = await SaleModel.updateAfterPayment(
        saleId,
        {
          status: SALE_STATUS.PENDING,
          paymentStatus: SALE_PAYMENT_STATUS.PARTIAL,
        },
        client,
      );

      return { payment, sale: updatedSale, invoice: null, loyalty: null, idempotent: false };
    });

    // D4: khách thu bằng phương thức khác ⇒ tự huỷ link PayOS đang chờ (best-effort,
    // không chặn response vì PayOS có thể chậm; helper đã tự bắt lỗi).
    void cancelActivePayosIntentForSale(
      saleId,
      'Khách chọn phương thức thanh toán khác',
    );

    if (result.loyalty?.pointsEarned > 0) {
      void notifyPointsEarned({
        customer: result.loyalty.customer,
        sale: result.sale,
        invoice: result.invoice,
        pointsEarned: result.loyalty.pointsEarned,
      });
    }

    return result;
  } catch (error) {
    await compensateStockDeduction(saleId, userId, compensationState);

    // Hai request song song cùng Idempotency-Key: request sau thua ở UNIQUE → trả bản ghi thắng.
    if (error?.code === '23505' && idempotencyKey) {
      const existing = await PaymentModel.findByIdempotencyKey(idempotencyKey);
      if (existing) {
        assertIdempotencyKeyOwnership(existing, saleId);
        return buildResult(existing, true);
      }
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
  const cancelledSale = await withTransaction(async (client) => {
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

    const hasUnsettledOnlinePayment = await PaymentIntentModel.existsByStatus(
      saleId,
      [PAYMENT_INTENT_STATUS.PAID_UNSETTLED],
      client,
    );
    if (hasUnsettledOnlinePayment) {
      throw new ConflictError(
        'PayOS đã thu tiền nhưng đơn chưa chốt được; cần xử lý hoàn tiền trước khi hủy phiếu.',
        { code: 'INVALID_STATE' },
      );
    }

    return SaleModel.updateStatus(saleId, SALE_STATUS.CANCELLED, client);
  });

  // Huỷ link PayOS đang chờ sau khi phiếu đã CANCELLED (best-effort).
  void cancelActivePayosIntentForSale(saleId, 'Hủy phiếu bán');

  return cancelledSale;
}

/**
 * Hoàn tiền / trả hàng cho phiếu bán đã COMPLETED & PAID (chỉ MANAGER).
 * - Hoàn kho theo đúng các lô đã xuất qua Core gRPC RestoreStockForSale.
 * - Đánh dấu sales = CANCELLED / REFUNDED, payments PAID = REFUNDED.
 * - Thu hồi điểm tích luỹ đã cộng cho đơn này (nếu có, không để điểm âm).
 *
 * @param {{ saleId: number, userId: number, reason?: string|null }} params
 */
export async function refundSale({ saleId, userId, reason = null }) {
  const refundNote = reason || 'Hoàn tiền / trả hàng';

  return withTransaction(async (client) => {
    const sale = await SaleModel.findByIdForUpdate(saleId, client);

    if (!sale) {
      throw new NotFoundError(`Không tìm thấy phiếu bán id = ${saleId}.`);
    }

    if (
      sale.status !== SALE_STATUS.COMPLETED ||
      sale.paymentStatus !== SALE_PAYMENT_STATUS.PAID
    ) {
      throw new ConflictError(
        'Chỉ có thể hoàn tiền phiếu bán đã hoàn tất và đã thanh toán đủ (COMPLETED / PAID).',
        { code: 'INVALID_STATE' },
      );
    }

    await coreService.restoreStockForSale({
      saleId,
      userId,
      reason: refundNote,
    });

    const updatedSale = await SaleModel.updateAfterPayment(
      saleId,
      {
        status: SALE_STATUS.CANCELLED,
        paymentStatus: SALE_PAYMENT_STATUS.REFUNDED,
      },
      client,
    );

    const refundedPayments = await PaymentModel.markRefundedBySaleId(saleId, client);

    const earnedTx = await PointTransactionModel.findEarnBySaleId(saleId, client);
    if (earnedTx && earnedTx.pointsChange > 0 && sale.customerId) {
      const customer = await CustomerModel.findByIdForUpdate(sale.customerId, client);
      if (customer && customer.totalPoints > 0) {
        const deductPoints = Math.min(earnedTx.pointsChange, customer.totalPoints);
        await PointTransactionModel.create(
          {
            customerId: customer.id,
            saleId,
            pointsChange: -deductPoints,
            type: POINT_TRANSACTION_TYPE.ADJUST,
            orderAmountCents: 0,
            note: `Thu hồi điểm do hoàn tiền hoá đơn #${saleId}`,
          },
          client,
        );
        await CustomerModel.adjustPoints(customer.id, -deductPoints, client);
      }
    }

    return { sale: updatedSale, payments: refundedPayments };
  });
}

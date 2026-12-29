import { withTransaction } from '../config/db.js';
import { AppError, ConflictError, NotFoundError, UpstreamError } from '../errors/AppError.js';
import { SALE_STATUS } from '../constants/saleStatus.js';
import { PAYMENT_STATUS } from '../constants/paymentStatus.js';
import { PAYMENT_METHOD } from '../constants/paymentMethod.js';
import { PAYMENT_INTENT_STATUS } from '../constants/paymentIntentStatus.js';
import { fromCents } from '../utils/money.js';
import * as SaleModel from '../models/sale.model.js';
import * as PaymentModel from '../models/payment.model.js';
import * as PaymentIntentModel from '../models/paymentIntent.model.js';
import { verifyPayload } from '../clients/payos.client.js';
import { settleSaleInTransaction, compensateStockDeduction } from './payment.service.js';
import { notifyPointsEarned } from './loyalty.service.js';

/**
 * Xử lý webhook PayOS.
 *
 * Nguyên tắc:
 *  - Chỉ tin `data` đã được verify chữ ký; không tin returnUrl hay body thô.
 *  - Idempotent theo intent_id (= orderCode): webhook lặp trả 200, không chốt lại.
 *  - Tiền đã vào nhưng không chốt được đơn (hết tồn, phiếu đã hủy, số tiền lệch)
 *    ⇒ PAID_UNSETTLED + trả 200 để PayOS không retry vô hạn; xử lý hoàn tiền thủ công.
 *  - Lỗi hạ tầng (Core/PayOS/DB tạm thời) ⇒ ném lỗi để PayOS retry.
 *
 * @param {object} body body JSON PayOS gửi
 * @returns {Promise<{ status: string, intentId?: number, reason?: string }>}
 */
export async function handlePayosWebhook(body) {
  const data = await verifyPayload(body);

  const intent = await PaymentIntentModel.findById(data.orderCode);

  if (!intent) {
    console.warn(`[sales-service] Webhook PayOS cho orderCode không tồn tại: ${data.orderCode}`);
    return { status: 'ignored', reason: 'unknown_order' };
  }

  if (intent.status === PAYMENT_INTENT_STATUS.PAID) {
    return { status: 'already_paid', intentId: intent.id };
  }

  const expectedVnd = fromCents(intent.amountCents);
  const amountMatches = data.amount === expectedVnd;
  const linkMatches = !intent.paymentLinkId || data.paymentLinkId === intent.paymentLinkId;
  const success = data.code === '00' && data.currency === 'VND';

  if (!success || !amountMatches || !linkMatches) {
    const status = data.amount < expectedVnd
      ? PAYMENT_INTENT_STATUS.UNDERPAID
      : PAYMENT_INTENT_STATUS.FAILED;
    const lastError = [
      `code=${data.code}`,
      `currency=${data.currency}`,
      `amount=${data.amount}/${expectedVnd}`,
      linkMatches ? null : `paymentLinkId=${data.paymentLinkId}`,
    ].filter(Boolean).join(' ');

    await PaymentIntentModel.markStatusIfNotPaid(intent.id, status, { lastError }).catch((error) => {
      console.error('[sales-service] Không cập nhật được trạng thái payment_intent:', error);
    });

    console.warn(`[sales-service] Webhook PayOS không hợp lệ cho intent ${intent.id}: ${lastError}`);
    return { status: 'mismatch', intentId: intent.id, reason: lastError };
  }

  return settlePaidIntent(intent, {
    reference: data.reference || data.paymentLinkId,
  });
}

/**
 * Chốt đơn trong transaction khi PayOS đã xác nhận thanh toán thành công cho một intent.
 * Dùng chung cho webhook và fallback sync khi poll trạng thái (GET).
 *
 * @param {object} intent
 * @param {{ reference?: string|null }} [options]
 * @returns {Promise<{ status: string, intentId: number, sale?: object, invoice?: object, payment?: object, reason?: string }>}
 */
export async function settlePaidIntent(intent, { reference = null } = {}) {
  const compensationState = { stockDeducted: false };
  try {
    const result = await withTransaction(async (client) => {
      // Khoá sale trước intent để cùng thứ tự khoá với createPayosPayment/cancelSale,
      // tránh deadlock khi tạo link và webhook/sync chạy đồng thời.
      const sale = await SaleModel.findByIdForUpdate(intent.saleId, client);

      if (!sale) {
        throw new NotFoundError(`Không tìm thấy phiếu bán id = ${intent.saleId}.`);
      }

      const lockedIntent = await PaymentIntentModel.findByIdForUpdate(intent.id, client);

      if (!lockedIntent) {
        throw new NotFoundError(`Không tìm thấy link PayOS id = ${intent.id}.`);
      }

      if (lockedIntent.status === PAYMENT_INTENT_STATUS.PAID) {
        return { status: 'already_paid', intentId: lockedIntent.id };
      }

      if (sale.status === SALE_STATUS.CANCELLED) {
        throw new ConflictError('Phiếu bán đã bị hủy trước khi PayOS xác nhận thanh toán.', {
          code: 'PAYMENT_SETTLE_BLOCKED',
        });
      }

      if (sale.status === SALE_STATUS.COMPLETED) {
        throw new ConflictError('Phiếu bán đã hoàn tất trước khi PayOS xác nhận thanh toán.', {
          code: 'PAYMENT_SETTLE_BLOCKED',
        });
      }

      const paidCents = await PaymentModel.sumPaidCents(sale.id, client);
      const dueCents = sale.totalCents - paidCents;

      if (dueCents !== lockedIntent.amountCents) {
        throw new ConflictError(
          'Số tiền còn phải trả đã thay đổi kể từ khi tạo link PayOS (đã thu bằng phương thức khác?).',
          { code: 'PAYMENT_SETTLE_BLOCKED', details: { dueAmount: fromCents(dueCents) } },
        );
      }

      const payment = await PaymentModel.create(
        {
          saleId: sale.id,
          method: PAYMENT_METHOD.PAYOS,
          amountCents: lockedIntent.amountCents,
          paymentStatus: PAYMENT_STATUS.PAID,
          transactionReference: reference || lockedIntent.paymentLinkId,
          idempotencyKey: `payos:${lockedIntent.id}`,
          payosIntentId: lockedIntent.id,
          createdBy: lockedIntent.createdBy,
        },
        client,
      );

      // Chốt đơn đúng luồng cũ: trừ kho gRPC + hóa đơn trong cùng transaction.
      const settled = await settleSaleInTransaction(
        sale,
        lockedIntent.createdBy,
        client,
        compensationState,
      );

      await PaymentIntentModel.markStatus(
        lockedIntent.id,
        PAYMENT_INTENT_STATUS.PAID,
        {},
        client,
      );

      return {
        status: 'settled',
        intentId: lockedIntent.id,
        sale: settled.sale,
        invoice: settled.invoice,
        payment,
        loyalty: settled.loyalty,
      };
    });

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
    await compensateStockDeduction(intent.saleId, intent.createdBy, compensationState);

    // Lỗi hạ tầng → để PayOS retry (không đánh dấu mất tiền).
    if (error instanceof UpstreamError) throw error;

    // Lỗi nghiệp vụ: tiền đã vào, không chốt được đơn → ghi nhận để hoàn tiền thủ công.
    if (error instanceof AppError) {
      await PaymentIntentModel.markStatusIfNotPaid(intent.id, PAYMENT_INTENT_STATUS.PAID_UNSETTLED, {
        lastError: error.message,
      }).catch((markError) => {
        console.error('[sales-service] Không đánh dấu PAID_UNSETTLED:', markError);
      });

      console.error(
        `[sales-service] PayOS đã thu tiền nhưng chưa chốt được đơn (intent ${intent.id}):`,
        error.message,
      );

      return { status: 'unsettled', intentId: intent.id, reason: error.message };
    }

    throw error;
  }
}
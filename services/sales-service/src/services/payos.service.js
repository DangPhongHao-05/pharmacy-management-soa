import { withTransaction } from '../config/db.js';
import { env } from '../config/env.js';
import { AppError, ConflictError, NotFoundError } from '../errors/AppError.js';
import { SALE_STATUS } from '../constants/saleStatus.js';
import { PAYMENT_INTENT_STATUS } from '../constants/paymentIntentStatus.js';
import { fromCents } from '../utils/money.js';
import { assertPayosAmount, buildPayosDescription } from '../utils/payos.js';
import * as SaleModel from '../models/sale.model.js';
import * as PaymentModel from '../models/payment.model.js';
import * as PaymentIntentModel from '../models/paymentIntent.model.js';
import {
  cancelPaymentLink,
  createPaymentLink,
  getPaymentLink,
  isPayosConfigured,
} from '../clients/payos.client.js';
import { settlePaidIntent } from './payosWebhook.service.js';

/**
 * Nghiệp vụ tạo/huỷ/tra cứu link thanh toán PayOS.
 * Việc chốt đơn khi tiền về dùng chung settlePaidIntent trong payosWebhook.service.js.
 */

/** Link chưa kịp lưu URL sau ngần này ms thì coi là treo và cho tạo link mới. */
const LINK_SETUP_TIMEOUT_MS = 2 * 60 * 1000;

const PAYOS_TERMINAL_STATUS_MAP = {
  CANCELLED: PAYMENT_INTENT_STATUS.CANCELLED,
  EXPIRED: PAYMENT_INTENT_STATUS.EXPIRED,
  FAILED: PAYMENT_INTENT_STATUS.FAILED,
};

function assertConfigured() {
  if (!isPayosConfigured()) {
    throw new AppError(
      'PayOS chưa được cấu hình (PAYOS_CLIENT_ID/PAYOS_API_KEY/PAYOS_CHECKSUM_KEY).',
      { statusCode: 503, code: 'PAYOS_NOT_CONFIGURED' },
    );
  }
}

function buildPayosMetadata(intent, link = null) {
  return {
    orderCode: intent.id,
    amount: fromCents(intent.amountCents),
    description: link?.description ?? buildPayosDescription(intent.saleId),
    paymentLinkId: link?.paymentLinkId ?? intent.paymentLinkId,
    checkoutUrl: link?.checkoutUrl ?? intent.checkoutUrl,
    qrCode: link?.qrCode ?? intent.qrCode,
    ...(link?.accountName ? { accountName: link.accountName } : {}),
    ...(link?.accountNumber ? { accountNumber: link.accountNumber } : {}),
  };
}

/**
 * Tạo (hoặc trả lại) link thanh toán PayOS cho toàn bộ số còn phải trả.
 *
 * Link được tạo sau khi đã commit intent: nếu bước gọi PayOS thất bại thì webhook
 * vẫn tìm được intent theo orderCode (intent_id), tránh mất tiền oan.
 *
 * @param {{ saleId: number, userId: number }} params
 * @returns {Promise<{ intent: object, existing: boolean, payos: object }>}
 */
export async function createPayosPayment({ saleId, userId }) {
  assertConfigured();

  const now = new Date();

  const { intent, existing } = await withTransaction(async (client) => {
    const sale = await SaleModel.findByIdForUpdate(saleId, client);

    if (!sale) {
      throw new NotFoundError(`Không tìm thấy phiếu bán id = ${saleId}.`);
    }

    if (sale.status !== SALE_STATUS.PENDING) {
      throw new ConflictError('Chỉ phiếu đang PENDING mới tạo được link PayOS.', {
        code: 'INVALID_STATE',
        details: { status: sale.status },
      });
    }

    const hasUnsettled = await PaymentIntentModel.existsByStatus(
      saleId,
      [PAYMENT_INTENT_STATUS.PAID_UNSETTLED],
      client,
    );
    if (hasUnsettled) {
      throw new ConflictError(
        'PayOS đã thu tiền nhưng đơn chưa chốt được; cần xử lý hoàn tiền trước khi tạo link mới.',
        { code: 'INVALID_STATE' },
      );
    }

    const active = await PaymentIntentModel.findActiveBySaleId(saleId, client);

    if (active) {
      const expired = active.expiresAt && new Date(active.expiresAt).getTime() <= now.getTime();
      const ageMs = now.getTime() - new Date(active.createdAt).getTime();

      if (expired) {
        await PaymentIntentModel.markStatusIfPending(
          active.id,
          PAYMENT_INTENT_STATUS.EXPIRED,
          {},
          client,
        );
      } else if (!active.checkoutUrl && ageMs > LINK_SETUP_TIMEOUT_MS) {
        await PaymentIntentModel.markStatusIfPending(active.id, PAYMENT_INTENT_STATUS.FAILED, {
          lastError: 'Không lưu được checkoutUrl sau 2 phút.',
        }, client);
      } else {
        return { intent: active, existing: true };
      }
    }

    const paidCents = await PaymentModel.sumPaidCents(saleId, client);
    const dueCents = sale.totalCents - paidCents;

    if (dueCents <= 0) {
      throw new ConflictError('Phiếu bán đã được thanh toán đủ.', { code: 'INVALID_STATE' });
    }

    assertPayosAmount(dueCents, env.payosMinAmount);
    const expiresAt = new Date(now.getTime() + env.payosLinkTtlSeconds * 1000);

    const created = await PaymentIntentModel.create(
      { saleId, amountCents: dueCents, createdBy: userId, expiresAt },
      client,
    );

    return { intent: created, existing: false };
  });

  if (existing) {
    if (!intent.checkoutUrl) {
      throw new ConflictError('Link PayOS đang được khởi tạo, vui lòng thử lại sau vài giây.', {
        code: 'PAYMENT_INTENT_PENDING',
        details: { intentId: intent.id },
      });
    }
    return { intent, existing: true, payos: buildPayosMetadata(intent) };
  }

  const amountVnd = fromCents(intent.amountCents);

  try {
    const link = await createPaymentLink({
      orderCode: intent.id,
      amountVnd,
      description: buildPayosDescription(saleId),
      expiresAt: intent.expiresAt ? new Date(intent.expiresAt) : undefined,
    });

    const updated = await PaymentIntentModel.updatePayosLink(intent.id, {
      paymentLinkId: link.paymentLinkId,
      checkoutUrl: link.checkoutUrl,
      qrCode: link.qrCode,
      expiresAt: link.expiredAt ? new Date(link.expiredAt * 1000) : intent.expiresAt,
    });

    return { intent: updated, existing: false, payos: buildPayosMetadata(updated, link) };
  } catch (error) {
    await PaymentIntentModel.markStatus(intent.id, PAYMENT_INTENT_STATUS.FAILED, {
      lastError: error.message,
    }).catch((markError) => {
      console.error('[sales-service] Không đánh dấu FAILED cho payment_intent:', markError);
    });
    throw error;
  }
}

/**
 * Trạng thái một link PayOS của phiếu bán.
 * Nếu intent còn PENDING, đồng bộ trạng thái từ PayOS API (hữu ích khi dev local không nhận được webhook).
 *
 * @param {{ saleId: number, intentId: number }} params
 * @returns {Promise<{ intent: object, sale: object }>}
 */
export async function getPayosPayment({ saleId, intentId }) {
  const intent = await PaymentIntentModel.findById(intentId);

  if (!intent || intent.saleId !== saleId) {
    throw new NotFoundError(`Không tìm thấy link PayOS id = ${intentId} của phiếu bán ${saleId}.`);
  }

  const sale = await SaleModel.findById(saleId);
  if (!sale) {
    throw new NotFoundError(`Không tìm thấy phiếu bán id = ${saleId}.`);
  }

  if (intent.status === PAYMENT_INTENT_STATUS.PENDING && isPayosConfigured() && intent.checkoutUrl) {
    const linkInfo = await getPaymentLink(intent.id).catch(() => null);

    if (linkInfo?.status === 'PAID') {
      const expectedVnd = fromCents(intent.amountCents);
      const paidVnd = linkInfo.amountPaid || linkInfo.amount;

      if (paidVnd === expectedVnd) {
        await settlePaidIntent(intent, {
          reference: linkInfo.id || intent.paymentLinkId,
        });
      } else if (paidVnd < expectedVnd) {
        await PaymentIntentModel.markStatusIfPending(intent.id, PAYMENT_INTENT_STATUS.UNDERPAID, {
          lastError: `sync amount=${paidVnd}/${expectedVnd}`,
        });
      }

      const [updatedIntent, updatedSale] = await Promise.all([
        PaymentIntentModel.findById(intent.id),
        SaleModel.findById(saleId),
      ]);
      return { intent: updatedIntent ?? intent, sale: updatedSale ?? sale };
    }

    const mappedTerminal = PAYOS_TERMINAL_STATUS_MAP[linkInfo?.status];
    if (mappedTerminal) {
      const updated = await PaymentIntentModel.markStatusIfPending(intent.id, mappedTerminal);
      return { intent: updated ?? intent, sale };
    }
  }

  if (
    intent.status === PAYMENT_INTENT_STATUS.PENDING
    && intent.expiresAt
    && new Date(intent.expiresAt).getTime() <= Date.now()
  ) {
    const expired = await PaymentIntentModel.markStatusIfPending(
      intent.id,
      PAYMENT_INTENT_STATUS.EXPIRED,
    );
    return { intent: expired ?? intent, sale };
  }

  return { intent, sale };
}

/**
 * Huỷ chủ động một link PayOS.
 * @param {{ saleId: number, intentId: number, reason?: string }} params
 * @returns {Promise<object>} intent sau khi huỷ
 */
export async function cancelPayosPayment({ saleId, intentId, reason }) {
  const intent = await PaymentIntentModel.findById(intentId);

  if (!intent || intent.saleId !== saleId) {
    throw new NotFoundError(`Không tìm thấy link PayOS id = ${intentId} của phiếu bán ${saleId}.`);
  }

  if (intent.status === PAYMENT_INTENT_STATUS.PAID
    || intent.status === PAYMENT_INTENT_STATUS.PAID_UNSETTLED) {
    throw new ConflictError('Link PayOS đã/đang được thanh toán, không thể huỷ.', {
      code: 'INVALID_STATE',
      details: { status: intent.status },
    });
  }

  if (intent.status !== PAYMENT_INTENT_STATUS.PENDING) {
    return intent;
  }

  try {
    await cancelPaymentLink(intent.id, reason || 'Huy link thanh toan');
  } catch (error) {
    // PayOS từ chối vì link đã được trả tiền → để webhook/sync xử lý, không nuốt lỗi.
    const info = await getPaymentLink(intent.id).catch(() => null);
    if (info?.status === 'PAID') {
      throw new ConflictError('Link PayOS vừa được thanh toán, không thể huỷ.', {
        code: 'INVALID_STATE',
      });
    }
    throw error;
  }

  return (await PaymentIntentModel.markStatusIfPending(
    intent.id,
    PAYMENT_INTENT_STATUS.CANCELLED,
  )) ?? intent;
}

/**
 * Huỷ link đang chờ của một phiếu bán (best-effort, không bao giờ ném lỗi).
 * Dùng khi thu tiền bằng phương thức khác hoặc huỷ phiếu.
 * @param {number} saleId
 * @param {string} reason
 * @returns {Promise<object|null>}
 */
export async function cancelActivePayosIntentForSale(saleId, reason) {
  if (!isPayosConfigured()) return null;

  try {
    const active = await PaymentIntentModel.findActiveBySaleId(saleId);
    if (!active) return null;

    await cancelPaymentLink(active.id, reason);

    if (active.checkoutUrl) {
      console.info(`[sales-service] Đã huỷ link PayOS ${active.id} của phiếu ${saleId} (${reason}).`);
    }

    return await PaymentIntentModel.markStatusIfPending(
      active.id,
      PAYMENT_INTENT_STATUS.CANCELLED,
    );
  } catch (error) {
    console.warn(
      `[sales-service] Không huỷ được link PayOS đang chờ của phiếu ${saleId}:`,
      error.message,
    );
    return null;
  }
}

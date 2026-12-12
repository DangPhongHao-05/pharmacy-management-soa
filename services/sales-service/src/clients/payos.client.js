import { PayOS } from '@payos/node';
import { env } from '../config/env.js';
import { AppError, UpstreamError } from '../errors/AppError.js';

/**
 * Client PayOS (SDK @payos/node v2).
 *
 * Client được tạo lazy: nếu chưa cấu hình đủ 3 khoá thì các API thanh toán online
 * trả 503 PAYOS_NOT_CONFIGURED, không làm hỏng luồng bán tại quầy.
 */

let payosClient = null;

/**
 * @returns {boolean} true khi đã có đủ CLIENT_ID/API_KEY/CHECKSUM_KEY.
 */
export function isPayosConfigured() {
  return Boolean(env.payosClientId && env.payosApiKey && env.payosChecksumKey);
}

function getClient() {
  if (!isPayosConfigured()) {
    throw new AppError(
      'PayOS chưa được cấu hình (PAYOS_CLIENT_ID/PAYOS_API_KEY/PAYOS_CHECKSUM_KEY).',
      { statusCode: 503, code: 'PAYOS_NOT_CONFIGURED' },
    );
  }

  if (!payosClient) {
    payosClient = new PayOS({
      clientId: env.payosClientId,
      apiKey: env.payosApiKey,
      checksumKey: env.payosChecksumKey,
      timeout: env.payosTimeoutMs,
      maxRetries: 1,
    });
  }

  return payosClient;
}

function mapPayosError(error) {
  if (error instanceof AppError) return error;

  return new UpstreamError(`PayOS lỗi: ${error?.message ?? 'không xác định'}`, {
    code: 'PAYOS_UNAVAILABLE',
  });
}

/**
 * Tạo link thanh toán PayOS.
 * @param {{ orderCode: number, amountVnd: number, description: string, expiresAt?: Date }} input
 * @returns {Promise<object>} CreatePaymentLinkResponse của PayOS
 */
export async function createPaymentLink({ orderCode, amountVnd, description, expiresAt }) {
  try {
    return await getClient().paymentRequests.create({
      orderCode,
      amount: amountVnd,
      description,
      returnUrl: env.payosReturnUrl,
      cancelUrl: env.payosCancelUrl,
      ...(expiresAt ? { expiredAt: Math.floor(expiresAt.getTime() / 1000) } : {}),
    });
  } catch (error) {
    throw mapPayosError(error);
  }
}

/**
 * Lấy thông tin link theo orderCode.
 * @param {number} orderCode
 * @returns {Promise<object>}
 */
export async function getPaymentLink(orderCode) {
  try {
    return await getClient().paymentRequests.get(orderCode);
  } catch (error) {
    throw mapPayosError(error);
  }
}

/**
 * Huỷ link thanh toán.
 * @param {number} orderCode
 * @param {string} [reason]
 * @returns {Promise<object>}
 */
export async function cancelPaymentLink(orderCode, reason) {
  try {
    return await getClient().paymentRequests.cancel(orderCode, reason);
  } catch (error) {
    throw mapPayosError(error);
  }
}

/**
 * Xác thực webhook PayOS. Chỉ dùng object trả về, không tin body gốc.
 * @param {object} body body JSON đã parse từ request
 * @returns {Promise<object>} data đã được xác thực chữ ký
 */
export async function verifyPayload(body) {
  try {
    return await getClient().webhooks.verify(body);
  } catch (error) {
    // verify() chỉ dùng crypto cục bộ: mọi lỗi ở đây là payload/chữ ký sai.
    if (error instanceof AppError) throw error;
    throw new AppError('Webhook PayOS không hợp lệ hoặc sai chữ ký.', {
      statusCode: 400,
      code: 'INVALID_WEBHOOK_SIGNATURE',
      cause: error,
    });
  }
}
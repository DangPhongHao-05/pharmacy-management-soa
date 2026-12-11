import { PayOS, APIError, WebhookError } from '@payos/node';
import { env } from '../config/env.js';
import { AppError, UpstreamError, ValidationError } from '../errors/AppError.js';

let cachedClient = null;
let cachedKeyFingerprint = null;

/**
 * Khởi tạo (lazy) PayOS SDK client từ biến môi trường.
 * Ném 503 nếu chưa cấu hình đủ PAYOS_CLIENT_ID / PAYOS_API_KEY / PAYOS_CHECKSUM_KEY.
 * @returns {PayOS}
 */
export function getPayosClient() {
  const { clientId, apiKey, checksumKey } = env.payos;
  if (!clientId || !apiKey || !checksumKey) {
    throw new AppError(
      'Chưa cấu hình đầy đủ thông tin kết nối payOS (PAYOS_CLIENT_ID, PAYOS_API_KEY, PAYOS_CHECKSUM_KEY).',
      { statusCode: 503, code: 'PAYOS_NOT_CONFIGURED' },
    );
  }

  const fingerprint = `${clientId}:${apiKey}:${checksumKey}`;
  if (!cachedClient || cachedKeyFingerprint !== fingerprint) {
    cachedClient = new PayOS({ clientId, apiKey, checksumKey });
    cachedKeyFingerprint = fingerprint;
  }

  return cachedClient;
}

function mapPayosError(error, action) {
  if (error instanceof AppError) return error;

  if (error instanceof WebhookError) {
    return new ValidationError(`Dữ liệu webhook payOS không hợp lệ: ${error.message}`, {
      code: 'INVALID_PAYOS_WEBHOOK',
    });
  }

  if (error instanceof APIError) {
    const status = error.status ?? 502;
    if (status >= 400 && status < 500) {
      return new ValidationError(`payOS từ chối yêu cầu (${action}): ${error.message}`, {
        payosCode: error.code,
        payosDesc: error.desc,
      });
    }
    return new UpstreamError(`payOS lỗi khi ${action}: ${error.message}`, {
      code: 'PAYOS_UPSTREAM_ERROR',
      details: { status, payosCode: error.code, payosDesc: error.desc },
    });
  }

  return new UpstreamError(`Không thể kết nối payOS khi ${action}: ${error?.message ?? 'Unknown error'}`, {
    code: 'PAYOS_UNAVAILABLE',
  });
}

/**
 * Tạo link thanh toán VietQR / payOS.
 * @param {import('@payos/node').CreatePaymentLinkRequest} payload
 * @param {PayOS} [client]
 */
export async function createPaymentLink(payload, client = getPayosClient()) {
  try {
    return await client.paymentRequests.create(payload);
  } catch (error) {
    throw mapPayosError(error, 'tạo link thanh toán');
  }
}

/**
 * Lấy trạng thái link thanh toán theo orderCode hoặc paymentLinkId.
 * @param {number|string} orderCodeOrId
 * @param {PayOS} [client]
 */
export async function getPaymentLink(orderCodeOrId, client = getPayosClient()) {
  try {
    return await client.paymentRequests.get(orderCodeOrId);
  } catch (error) {
    throw mapPayosError(error, 'tra cứu link thanh toán');
  }
}

/**
 * Hủy link thanh toán trên payOS.
 * @param {number|string} orderCodeOrId
 * @param {string} [cancellationReason]
 * @param {PayOS} [client]
 */
export async function cancelPaymentLink(orderCodeOrId, cancellationReason, client = getPayosClient()) {
  try {
    return await client.paymentRequests.cancel(orderCodeOrId, cancellationReason);
  } catch (error) {
    throw mapPayosError(error, 'hủy link thanh toán');
  }
}

/**
 * Xác thực chữ ký webhook từ payOS và trả về dữ liệu đã xác thực.
 * @param {import('@payos/node').Webhook} webhookBody
 * @param {PayOS} [client]
 */
export async function verifyWebhook(webhookBody, client = getPayosClient()) {
  try {
    return await client.webhooks.verify(webhookBody);
  } catch (error) {
    throw mapPayosError(error, 'xác thực webhook');
  }
}

/**
 * Đăng ký / xác nhận webhook URL với payOS.
 * @param {string} webhookUrl
 * @param {PayOS} [client]
 */
export async function confirmWebhook(webhookUrl, client = getPayosClient()) {
  try {
    return await client.webhooks.confirm(webhookUrl);
  } catch (error) {
    throw mapPayosError(error, 'xác nhận webhook URL');
  }
}

import { env } from '../config/env.js';
import { AppError, UpstreamError, ValidationError } from '../errors/AppError.js';

/**
 * Kiểm tra Zalo Bot đã được cấu hình token hay chưa.
 * @returns {boolean}
 */
export function isZaloBotConfigured() {
  return Boolean(env.zaloBotToken);
}

function assertConfigured() {
  if (!isZaloBotConfigured()) {
    throw new AppError(
      'Chưa cấu hình ZALO_BOT_TOKEN trong biến môi trường.',
      { statusCode: 503, code: 'ZALO_BOT_NOT_CONFIGURED' },
    );
  }
}

/**
 * Gọi phương thức Zalo Bot API qua HTTP POST.
 * Tuyệt đối không log token hoặc URL đầy đủ (vì URL chứa token).
 *
 * @param {string} method tên endpoint (ví dụ: sendMessage, getUpdates)
 * @param {object} [payload]
 * @param {{ timeoutMs?: number, signal?: AbortSignal }} [options]
 */
async function callZaloApi(method, payload = {}, { timeoutMs = env.zaloBotTimeoutMs, signal } = {}) {
  assertConfigured();

  const url = `${env.zaloBotApiBaseUrl}/bot${env.zaloBotToken}/${method}`;
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  timer.unref?.();

  let abortCleanup = null;
  if (signal) {
    if (signal.aborted) {
      clearTimeout(timer);
      controller.abort(signal.reason);
    } else {
      const onAbort = () => controller.abort(signal.reason);
      signal.addEventListener('abort', onAbort, { once: true });
      abortCleanup = () => signal.removeEventListener('abort', onAbort);
    }
  }

  try {
    const response = await fetch(url, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(payload),
      signal: controller.signal,
    });

    const data = await response.json().catch(() => null);

    if (!response.ok || (data && data.ok === false)) {
      const description = data?.description || data?.message || `HTTP ${response.status}`;
      throw new UpstreamError(`Zalo Bot API lỗi (${method}): ${description}`, {
        code: 'ZALO_BOT_UNAVAILABLE',
      });
    }

    return data;
  } catch (error) {
    if (error instanceof UpstreamError || error instanceof AppError) {
      throw error;
    }
    if (error?.name === 'AbortError') {
      throw new UpstreamError(`Zalo Bot API quá thời gian chờ (${method}).`, {
        code: 'ZALO_BOT_UNAVAILABLE',
      });
    }
    throw new UpstreamError(`Không kết nối được Zalo Bot API (${method}).`, {
      code: 'ZALO_BOT_UNAVAILABLE',
    });
  } finally {
    clearTimeout(timer);
    abortCleanup?.();
  }
}

/**
 * Gửi tin nhắn văn bản tới một `chat_id` qua Zalo Bot.
 * @param {string} chatId
 * @param {string} text
 */
export async function sendMessage(chatId, text) {
  return callZaloApi('sendMessage', {
    chat_id: String(chatId),
    text: String(text),
  });
}

/**
 * Kéo các sự kiện mới từ Zalo Bot (Long Polling).
 * Không dùng song song với webhook.
 *
 * @param {{ timeout?: number, signal?: AbortSignal }} [options]
 */
export async function getUpdates({ timeout = 25, signal } = {}) {
  return callZaloApi(
    'getUpdates',
    { timeout },
    { timeoutMs: (timeout + 10) * 1000, signal },
  );
}

/**
 * Đăng ký URL webhook với Zalo Bot.
 * @param {{ url: string, secretToken?: string }} params
 */
export async function setWebhook({ url, secretToken }) {
  let parsed;
  try {
    parsed = new URL(String(url ?? '').trim());
  } catch {
    throw new ValidationError('URL webhook Zalo không hợp lệ.', { field: 'url' });
  }
  if (parsed.protocol !== 'https:') {
    throw new ValidationError('URL webhook Zalo bắt buộc dùng giao thức https://.', {
      field: 'url',
    });
  }

  const payload = { url: parsed.toString() };
  if (secretToken !== undefined && secretToken !== null && String(secretToken) !== '') {
    const token = String(secretToken);
    if (token.length < 8 || token.length > 256) {
      throw new ValidationError('ZALO_WEBHOOK_SECRET phải dài từ 8 đến 256 ký tự.', {
        field: 'secretToken',
      });
    }
    payload.secret_token = token;
  }
  return callZaloApi('setWebhook', payload);
}

/**
 * Lấy thông tin cấu hình webhook hiện tại trên Zalo Bot Platform.
 */
export async function getWebhookInfo() {
  return callZaloApi('getWebhookInfo', {});
}

/**
 * Hủy đăng ký webhook hiện tại của Zalo Bot.
 */
export async function deleteWebhook() {
  return callZaloApi('deleteWebhook', {});
}

/**
 * Lấy thông tin cơ bản của bot.
 */
export async function getMe() {
  return callZaloApi('getMe', {});
}

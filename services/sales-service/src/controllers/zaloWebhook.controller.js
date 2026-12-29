import { env } from '../config/env.js';
import {
  verifyZaloWebhookSecret,
  extractEventDedupeKey,
  isDuplicateWebhookEvent,
  handleZaloUpdate,
} from '../services/zaloBot.service.js';
import {
  registerZaloWebhook,
  getZaloWebhookStatus,
  unregisterZaloWebhook,
} from '../services/zaloWebhook.service.js';

/**
 * POST /api/sale/webhooks/zalo — Webhook công khai nhận tin nhắn từ Zalo Bot Platform.
 * - Xác thực X-Bot-Api-Secret-Token (bắt buộc ở production).
 * - Chống xử lý trùng bằng message_id / update_id trong TTL.
 * - Fast ACK (trả 200 ngay) rồi xử lý tin nhắn bất đồng bộ để tránh Zalo timeout/retry.
 */
export async function zaloWebhook(req, res) {
  verifyZaloWebhookSecret(req.get('x-bot-api-secret-token'), env.zaloWebhookSecret, {
    requireSecret: env.nodeEnv === 'production',
  });

  const dedupeKey = extractEventDedupeKey(req.body);
  if (dedupeKey && isDuplicateWebhookEvent(dedupeKey)) {
    return res.status(200).json({ ok: true, duplicate: true });
  }

  res.status(200).json({ ok: true, accepted: true });

  const payload = req.body;
  setImmediate(() => {
    void handleZaloUpdate(payload).catch((error) => {
      console.error('[sales-service] Lỗi xử lý webhook Zalo bất đồng bộ:', error.message);
    });
  });
}

/**
 * GET /api/sale/zalo/webhook — Xem trạng thái bot & webhook (MANAGER).
 */
export async function getWebhookStatus(_req, res) {
  const status = await getZaloWebhookStatus();
  res.json(status);
}

/**
 * POST /api/sale/zalo/webhook/register — Đăng ký / cập nhật webhook (MANAGER).
 */
export async function registerWebhook(req, res) {
  const url = typeof req.body?.url === 'string' ? req.body.url.trim() : undefined;
  const secretToken =
    typeof req.body?.secretToken === 'string' ? req.body.secretToken : undefined;
  const result = await registerZaloWebhook({ url, secretToken });
  res.json(result);
}

/**
 * DELETE /api/sale/zalo/webhook — Hủy đăng ký webhook (MANAGER).
 */
export async function deleteWebhook(_req, res) {
  const result = await unregisterZaloWebhook();
  res.json(result);
}

import { verifyZaloWebhookSecret, handleZaloUpdate } from '../services/zaloBot.service.js';

/**
 * POST /api/webhooks/zalo — Webhook công khai nhận tin nhắn từ Zalo Bot Platform.
 * Xác thực qua header X-Bot-Api-Secret-Token nếu có cấu hình ZALO_WEBHOOK_SECRET.
 */
export async function zaloWebhook(req, res) {
  verifyZaloWebhookSecret(req.get('x-bot-api-secret-token'));
  const result = await handleZaloUpdate(req.body);
  res.status(200).json({ ok: true, ...result });
}

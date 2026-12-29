import { env } from '../config/env.js';
import { ValidationError } from '../errors/AppError.js';
import * as zaloBotClient from '../clients/zaloBot.client.js';

/**
 * Đăng ký URL webhook lên Zalo Bot Platform.
 * @param {{ url?: string|null, secretToken?: string|null }} [options]
 */
export async function registerZaloWebhook({ url, secretToken } = {}) {
  const targetUrl = String(url ?? env.zaloWebhookUrl ?? '').trim();
  if (!targetUrl) {
    throw new ValidationError(
      'Chưa có URL HTTPS cho Zalo webhook. Truyền "url" hoặc cấu hình ZALO_WEBHOOK_URL (hoặc SOA_PHARMACY_MANAGEMENT_SALES_PUBLIC_URL dạng https://).',
      { field: 'url' },
    );
  }

  const secret = secretToken !== undefined ? secretToken : env.zaloWebhookSecret;
  const result = await zaloBotClient.setWebhook({
    url: targetUrl,
    secretToken: secret || undefined,
  });

  return {
    ok: true,
    url: targetUrl,
    hasSecret: Boolean(secret),
    result,
  };
}

/**
 * Kiểm tra trạng thái bot và webhook hiện tại trên Zalo Bot Platform.
 */
export async function getZaloWebhookStatus() {
  const [webhookInfo, botInfo] = await Promise.all([
    zaloBotClient.getWebhookInfo(),
    zaloBotClient.getMe(),
  ]);

  return {
    mode: env.zaloBotMode,
    configuredUrl: env.zaloWebhookUrl,
    hasSecret: Boolean(env.zaloWebhookSecret),
    autoRegister: env.zaloWebhookAutoRegister,
    bot: botInfo?.result ?? botInfo,
    webhook: webhookInfo?.result ?? webhookInfo,
  };
}

/**
 * Hủy đăng ký webhook hiện tại trên Zalo Bot Platform.
 */
export async function unregisterZaloWebhook() {
  const result = await zaloBotClient.deleteWebhook();
  return { ok: true, result };
}

/**
 * Tự động kiểm tra và đăng ký webhook khi sales-service khởi động ở chế độ webhook.
 * Không làm sập server nếu Zalo Bot API tạm thời không phản hồi.
 */
export async function initZaloWebhookOnStartup() {
  if (env.zaloBotMode !== 'webhook' || !zaloBotClient.isZaloBotConfigured()) {
    return;
  }

  if (!env.zaloWebhookSecret) {
    console.warn(
      '[sales-service] Cảnh báo: Chưa cấu hình ZALO_WEBHOOK_SECRET (8-256 ký tự) cho webhook Zalo Bot.',
    );
  }

  if (!env.zaloWebhookUrl) {
    console.warn(
      '[sales-service] Chưa có URL HTTPS cho Zalo webhook (ZALO_WEBHOOK_URL). ' +
        'Hãy đặt ZALO_WEBHOOK_URL=https://<domain>/api/sale/webhooks/zalo và chạy "npm run zalo:webhook".',
    );
    return;
  }

  if (!env.zaloWebhookAutoRegister) {
    console.log('[sales-service] Zalo Bot webhook auto-register is disabled (ZALO_WEBHOOK_AUTO_REGISTER=false).');
    return;
  }

  try {
    const res = await registerZaloWebhook({
      url: env.zaloWebhookUrl,
      secretToken: env.zaloWebhookSecret,
    });
    console.log(
      `[sales-service] Zalo Bot webhook registered: ${res.url} (secret=${res.hasSecret ? 'on' : 'off'})`,
    );
  } catch (error) {
    console.error('[sales-service] Không thể tự động đăng ký Zalo Bot webhook:', error.message);
  }
}

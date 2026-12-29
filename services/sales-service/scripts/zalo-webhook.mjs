import { env } from '../src/config/env.js';
import { isZaloBotConfigured } from '../src/clients/zaloBot.client.js';
import {
  registerZaloWebhook,
  getZaloWebhookStatus,
  unregisterZaloWebhook,
} from '../src/services/zaloWebhook.service.js';

const [, , rawCommand = 'info', argUrl] = process.argv;
const command = rawCommand.trim().toLowerCase();

if (!isZaloBotConfigured()) {
  console.error('[zalo-webhook] Thiếu ZALO_BOT_TOKEN trong biến môi trường (.env).');
  process.exit(1);
}

try {
  if (command === 'set' || command === 'register') {
    const targetUrl = argUrl?.trim() || env.zaloWebhookUrl;
    if (!targetUrl) {
      console.error(
        '[zalo-webhook] Thiếu URL HTTPS. Cách dùng: npm run zalo:webhook -- https://<domain>/api/sale/webhooks/zalo',
      );
      process.exit(1);
    }
    const result = await registerZaloWebhook({ url: targetUrl });
    console.log(
      JSON.stringify(
        {
          ok: result.ok,
          url: result.url,
          hasSecret: result.hasSecret,
          zaloResponse: result.result?.ok ?? true,
        },
        null,
        2,
      ),
    );
  } else if (command === 'info' || command === 'status') {
    const status = await getZaloWebhookStatus();
    console.log(JSON.stringify(status, null, 2));
  } else if (command === 'delete' || command === 'remove') {
    const result = await unregisterZaloWebhook();
    console.log(JSON.stringify({ ok: result.ok, zaloResponse: result.result?.ok ?? true }, null, 2));
  } else {
    console.error(`[zalo-webhook] Lệnh không hợp lệ: "${command}". Dùng: set [url] | info | delete`);
    process.exit(1);
  }
} catch (error) {
  console.error('[zalo-webhook] Thất bại:', error.message);
  process.exit(1);
}

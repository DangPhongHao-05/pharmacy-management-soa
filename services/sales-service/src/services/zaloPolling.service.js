import * as zaloBotClient from '../clients/zaloBot.client.js';
import { handleZaloUpdate } from './zaloBot.service.js';

let running = false;
let abortController = null;
let loopPromise = null;

function normalizeUpdates(response) {
  if (!response) return [];
  const result = response.result ?? response;
  if (Array.isArray(result)) return result;
  if (result && typeof result === 'object') return [result];
  return [];
}

async function pollLoop() {
  while (running) {
    try {
      const response = await zaloBotClient.getUpdates({
        timeout: 25,
        signal: abortController.signal,
      });

      const updates = normalizeUpdates(response);
      for (const update of updates) {
        if (!running) break;
        try {
          await handleZaloUpdate(update);
        } catch (error) {
          console.error('[sales-service] Lỗi xử lý tin nhắn Zalo (polling):', error.message);
        }
      }
    } catch (error) {
      if (!running || abortController?.signal.aborted) break;
      console.warn('[sales-service] Lỗi polling Zalo Bot, sẽ thử lại sau 3s:', error.message);
      await new Promise((resolve) => {
        const timer = setTimeout(resolve, 3000);
        timer.unref?.();
      });
    }
  }
}

/**
 * Bắt đầu vòng lặp Long Polling Zalo Bot (dành cho môi trường local/dev khi chưa có HTTPS webhook).
 */
export function startZaloPolling() {
  if (running || !zaloBotClient.isZaloBotConfigured()) return;

  running = true;
  abortController = new AbortController();
  console.log('[sales-service] Zalo Bot long polling started.');
  loopPromise = pollLoop();
}

/**
 * Dừng vòng lặp Long Polling Zalo Bot khi shutdown server.
 */
export async function stopZaloPolling() {
  if (!running) return;
  running = false;
  abortController?.abort();
  await loopPromise?.catch(() => {});
  loopPromise = null;
  abortController = null;
}

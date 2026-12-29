import { pool } from '../config/db.js';
import { env } from '../config/env.js';
import { PAYMENT_INTENT_STATUS } from '../constants/paymentIntentStatus.js';
import { SALE_STATUS } from '../constants/saleStatus.js';
import { SALE_PAYMENT_STATUS } from '../constants/paymentStatus.js';
import * as payosClient from '../clients/payos.client.js';

let timer = null;
let running = false;

/**
 * Quét một lượt các link PayOS quá hạn và phiếu bán PENDING bỏ dở.
 */
export async function runSweepOnce() {
  if (running) return { expiredIntents: 0, cancelledSales: 0 };
  running = true;

  let expiredIntents = 0;
  let cancelledSales = 0;

  try {
    // 1. Đánh dấu EXPIRED cho các payment_intents PENDING đã quá hạn.
    const { rows: overdueIntents } = await pool.query(
      `UPDATE payment_intents
          SET status = $1,
              last_error = COALESCE(last_error, 'Hết hạn thanh toán (sweeper)'),
              updated_at = now()
        WHERE status = $2
          AND expires_at IS NOT NULL
          AND expires_at <= now()
        RETURNING intent_id, payos_payment_link_id`,
      [PAYMENT_INTENT_STATUS.EXPIRED, PAYMENT_INTENT_STATUS.PENDING],
    );
    expiredIntents = overdueIntents.length;

    if (overdueIntents.length > 0 && payosClient.isPayosConfigured?.()) {
      for (const row of overdueIntents) {
        try {
          await payosClient.cancelPaymentLink(Number(row.intent_id), 'Hết hạn thanh toán');
        } catch {
          // Best-effort: PayOS có thể đã tự hết hạn link.
        }
      }
    }

    // 2. Tự huỷ các phiếu bán PENDING chưa thu đồng nào quá TTL và không có PAID_UNSETTLED / PENDING PayOS intent.
    const ttlMinutes = env.pendingSaleTtlMinutes;
    const { rowCount } = await pool.query(
      `UPDATE sales s
          SET status = $1,
              updated_at = now()
        WHERE s.status = $2
          AND s.payment_status = $3
          AND s.created_at <= now() - ($4::int * INTERVAL '1 minute')
          AND NOT EXISTS (
            SELECT 1 FROM payments p
             WHERE p.sale_id = s.id AND p.payment_status = 'PAID'
          )
          AND NOT EXISTS (
            SELECT 1 FROM payment_intents pi
             WHERE pi.sale_id = s.id AND pi.status IN ('PENDING', 'PAID_UNSETTLED')
          )`,
      [
        SALE_STATUS.CANCELLED,
        SALE_STATUS.PENDING,
        SALE_PAYMENT_STATUS.PENDING,
        ttlMinutes,
      ],
    );
    cancelledSales = rowCount ?? 0;

    if (expiredIntents > 0 || cancelledSales > 0) {
      console.log(
        `[sales-service] Sweeper: expiredIntents=${expiredIntents}, cancelledSales=${cancelledSales}`,
      );
    }
  } catch (error) {
    console.error('[sales-service] Sweeper error:', error.message);
  } finally {
    running = false;
  }

  return { expiredIntents, cancelledSales };
}

export function startSweeper() {
  if (timer) return;
  const intervalMs = env.sweeperIntervalMs;
  timer = setInterval(() => {
    void runSweepOnce();
  }, intervalMs);
  timer.unref();
  console.log(`[sales-service] Sweeper started (interval=${intervalMs}ms, pendingTtl=${env.pendingSaleTtlMinutes}m)`);
}

export function stopSweeper() {
  if (!timer) return;
  clearInterval(timer);
  timer = null;
}

import { pool } from '../config/db.js';
import { PAYMENT_STATUS } from '../constants/paymentStatus.js';
import { parseDbAmount, toDbAmount } from '../utils/money.js';

const COLUMNS =
  'payment_id, sale_id, payment_method, amount, paid_at, payment_status, transaction_reference, ' +
  'cash_received, change_amount, idempotency_key, created_by, payos_intent_id';

function mapPayment(row) {
  if (!row) return null;
  return {
    id: Number(row.payment_id),
    saleId: Number(row.sale_id),
    method: row.payment_method,
    amountCents: parseDbAmount(row.amount),
    paidAt: row.paid_at,
    paymentStatus: row.payment_status,
    transactionReference: row.transaction_reference,
    cashReceivedCents: row.cash_received === null ? null : parseDbAmount(row.cash_received),
    changeCents: row.change_amount === null ? null : parseDbAmount(row.change_amount),
    idempotencyKey: row.idempotency_key,
    createdBy: Number(row.created_by),
    payosIntentId: row.payos_intent_id === null || row.payos_intent_id === undefined
      ? null
      : Number(row.payos_intent_id),
  };
}

/**
 * Ghi nhận một lần thanh toán — bảng payments (docs/srs.md §6.1).
 * @param {{
 *   saleId: number, method: string, amountCents: number,
 *   paymentStatus?: string, transactionReference?: string|null,
 *   cashReceivedCents?: number|null, changeCents?: number|null,
 *   idempotencyKey?: string|null, payosIntentId?: number|null, createdBy: number
 * }} data
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 * @returns {Promise<object>}
 */
export async function create(
  {
    saleId,
    method,
    amountCents,
    paymentStatus = PAYMENT_STATUS.PAID,
    transactionReference = null,
    cashReceivedCents = null,
    changeCents = null,
    idempotencyKey = null,
    payosIntentId = null,
    createdBy,
  },
  client = pool,
) {
  const { rows } = await client.query(
    `INSERT INTO payments (
       sale_id, payment_method, amount, payment_status, transaction_reference,
       cash_received, change_amount, idempotency_key, created_by, payos_intent_id
     )
     VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
     RETURNING ${COLUMNS}`,
    [
      saleId,
      method,
      toDbAmount(amountCents),
      paymentStatus,
      transactionReference,
      cashReceivedCents === null ? null : toDbAmount(cashReceivedCents),
      changeCents === null ? null : toDbAmount(changeCents),
      idempotencyKey,
      createdBy,
      payosIntentId,
    ],
  );

  return mapPayment(rows[0]);
}

/**
 * @returns {Promise<object[]>}
 */
export async function findBySaleId(saleId, client = pool) {
  const { rows } = await client.query(
    `SELECT ${COLUMNS} FROM payments WHERE sale_id = $1 ORDER BY paid_at ASC, payment_id ASC`,
    [saleId],
  );

  return rows.map(mapPayment);
}

/**
 * @returns {Promise<object | null>}
 */
export async function findById(id, client = pool) {
  const { rows } = await client.query(`SELECT ${COLUMNS} FROM payments WHERE payment_id = $1`, [id]);
  return mapPayment(rows[0]);
}

/**
 * Tra cứu theo Idempotency-Key để tránh ghi nhận trùng khi client retry.
 * @returns {Promise<object | null>}
 */
export async function findByIdempotencyKey(idempotencyKey, client = pool) {
  if (!idempotencyKey) return null;
  const { rows } = await client.query(
    `SELECT ${COLUMNS} FROM payments WHERE idempotency_key = $1`,
    [idempotencyKey],
  );
  return mapPayment(rows[0]);
}

/**
 * Tổng số tiền đã thu (payment_status = PAID) của một phiếu bán.
 * @returns {Promise<number>} cent
 */
export async function sumPaidCents(saleId, client = pool) {
  const { rows } = await client.query(
    `SELECT COALESCE(SUM(amount), 0) AS total
       FROM payments
      WHERE sale_id = $1 AND payment_status = $2`,
    [saleId, PAYMENT_STATUS.PAID],
  );
  return parseDbAmount(rows[0].total);
}

/**
 * Tra cứu theo transaction_reference (ví dụ orderCode của payOS).
 * @returns {Promise<object | null>}
 */
export async function findByTransactionReference(transactionReference, client = pool) {
  if (!transactionReference) return null;
  const { rows } = await client.query(
    `SELECT ${COLUMNS} FROM payments WHERE transaction_reference = $1 ORDER BY payment_id DESC LIMIT 1`,
    [String(transactionReference)],
  );
  return mapPayment(rows[0]);
}

/**
 * @returns {Promise<object | null>}
 */
export async function markStatus(id, paymentStatus, client = pool) {
  const { rows } = await client.query(
    `UPDATE payments SET payment_status = $2 WHERE payment_id = $1 RETURNING ${COLUMNS}`,
    [id, paymentStatus],
  );
  return mapPayment(rows[0]);
}

/**
 * Đánh dấu thanh toán online đã hoàn tất và cập nhật thời điểm thanh toán thực tế.
 * @returns {Promise<object | null>}
 */
export async function markPaid(id, paidAt = new Date(), client = pool) {
  const { rows } = await client.query(
    `UPDATE payments
        SET payment_status = $2,
            paid_at = $3
      WHERE payment_id = $1
      RETURNING ${COLUMNS}`,
    [id, PAYMENT_STATUS.PAID, paidAt],
  );
  return mapPayment(rows[0]);
}

/**
 * Đánh dấu tất cả payment PAID của một phiếu bán sang REFUNDED.
 * @returns {Promise<object[]>}
 */
export async function markRefundedBySaleId(saleId, client = pool) {
  const { rows } = await client.query(
    `UPDATE payments
        SET payment_status = $2
      WHERE sale_id = $1 AND payment_status = $3
      RETURNING ${COLUMNS}`,
    [saleId, PAYMENT_STATUS.REFUNDED, PAYMENT_STATUS.PAID],
  );
  return rows.map(mapPayment);
}

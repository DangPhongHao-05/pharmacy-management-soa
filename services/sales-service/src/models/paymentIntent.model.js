import { pool } from '../config/db.js';
import { PAYMENT_INTENT_STATUS } from '../constants/paymentIntentStatus.js';
import { parseDbAmount, toDbAmount } from '../utils/money.js';

const COLUMNS =
  'intent_id, sale_id, amount, status, payos_payment_link_id, checkout_url, qr_code, ' +
  'expires_at, last_error, created_by, created_at, updated_at';

function mapIntent(row) {
  if (!row) return null;
  return {
    id: Number(row.intent_id),
    saleId: Number(row.sale_id),
    amountCents: parseDbAmount(row.amount),
    status: row.status,
    paymentLinkId: row.payos_payment_link_id,
    checkoutUrl: row.checkout_url,
    qrCode: row.qr_code,
    expiresAt: row.expires_at,
    lastError: row.last_error,
    createdBy: Number(row.created_by),
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

/**
 * Tạo ý định thanh toán PayOS (chưa có link).
 * orderCode của PayOS chính là intent_id (BIGSERIAL), nên duy nhất vĩnh viễn.
 * @param {{ saleId: number, amountCents: number, createdBy: number, expiresAt: Date }} data
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 * @returns {Promise<object>}
 */
export async function create({ saleId, amountCents, createdBy, expiresAt }, client = pool) {
  const { rows } = await client.query(
    `INSERT INTO payment_intents (sale_id, amount, status, expires_at, created_by)
     VALUES ($1, $2, $3, $4, $5)
     RETURNING ${COLUMNS}`,
    [saleId, toDbAmount(amountCents), PAYMENT_INTENT_STATUS.PENDING, expiresAt, createdBy],
  );
  return mapIntent(rows[0]);
}

/**
 * @returns {Promise<object | null>}
 */
export async function findById(id, client = pool) {
  const { rows } = await client.query(
    `SELECT ${COLUMNS} FROM payment_intents WHERE intent_id = $1`,
    [id],
  );
  return mapIntent(rows[0]);
}

/**
 * Khoá dòng intent trong transaction (webhook/idempotency).
 * @returns {Promise<object | null>}
 */
export async function findByIdForUpdate(id, client) {
  const { rows } = await client.query(
    `SELECT ${COLUMNS} FROM payment_intents WHERE intent_id = $1 FOR UPDATE`,
    [id],
  );
  return mapIntent(rows[0]);
}

/**
 * Link đang chờ thanh toán của một phiếu bán (tối đa 1 nhờ partial unique index).
 * @returns {Promise<object | null>}
 */
export async function findActiveBySaleId(saleId, client = pool) {
  const { rows } = await client.query(
    `SELECT ${COLUMNS} FROM payment_intents
      WHERE sale_id = $1 AND status = $2
      ORDER BY intent_id DESC
      LIMIT 1`,
    [saleId, PAYMENT_INTENT_STATUS.PENDING],
  );
  return mapIntent(rows[0]);
}

/**
 * Có intent nào thuộc phiếu bán ở một trong các trạng thái này không.
 * @param {number} saleId
 * @param {string[]} statuses
 * @returns {Promise<boolean>}
 */
export async function existsByStatus(saleId, statuses, client = pool) {
  const { rows } = await client.query(
    `SELECT 1 FROM payment_intents
      WHERE sale_id = $1 AND status = ANY($2::text[])
      LIMIT 1`,
    [saleId, statuses],
  );
  return rows.length > 0;
}

/**
 * @param {number} id
 * @param {{ paymentLinkId: string, checkoutUrl: string, qrCode: string, expiresAt?: Date }} data
 * @returns {Promise<object | null>}
 */
export async function updatePayosLink(id, { paymentLinkId, checkoutUrl, qrCode, expiresAt }, client = pool) {
  const { rows } = await client.query(
    `UPDATE payment_intents
        SET payos_payment_link_id = $2,
            checkout_url = $3,
            qr_code = $4,
            expires_at = COALESCE($5, expires_at),
            updated_at = now()
      WHERE intent_id = $1
      RETURNING ${COLUMNS}`,
    [id, paymentLinkId, checkoutUrl, qrCode, expiresAt ?? null],
  );
  return mapIntent(rows[0]);
}

/**
 * Đổi trạng thái chỉ khi intent còn PENDING.
 * Dùng cho các chuyển trạng thái "mất hiệu lực" (EXPIRED/CANCELLED/FAILED/UNDERPAID)
 * để không ghi đè PAID khi webhook vừa chốt xong.
 * @returns {Promise<object | null>} null nếu intent không còn PENDING
 */
export async function markStatusIfPending(id, status, { lastError = null } = {}, client = pool) {
  const { rows } = await client.query(
    `UPDATE payment_intents
        SET status = $2,
            last_error = COALESCE($3, last_error),
            updated_at = now()
      WHERE intent_id = $1 AND status = $4
      RETURNING ${COLUMNS}`,
    [id, status, lastError, PAYMENT_INTENT_STATUS.PENDING],
  );
  return mapIntent(rows[0]);
}

/**
 * Đổi trạng thái nhưng không bao giờ ghi đè PAID (dùng ở nhánh lỗi webhook).
 * @returns {Promise<object | null>}
 */
export async function markStatusIfNotPaid(id, status, { lastError = null } = {}, client = pool) {
  const { rows } = await client.query(
    `UPDATE payment_intents
        SET status = $2,
            last_error = COALESCE($3, last_error),
            updated_at = now()
      WHERE intent_id = $1 AND status <> $4
      RETURNING ${COLUMNS}`,
    [id, status, lastError, PAYMENT_INTENT_STATUS.PAID],
  );
  return mapIntent(rows[0]);
}

/**
 * Đổi trạng thái intent.
 * @param {number} id
 * @param {string} status
 * @param {{ lastError?: string|null }} [options]
 * @returns {Promise<object | null>}
 */
export async function markStatus(id, status, { lastError = null } = {}, client = pool) {
  const { rows } = await client.query(
    `UPDATE payment_intents
        SET status = $2,
            last_error = COALESCE($3, last_error),
            updated_at = now()
      WHERE intent_id = $1
      RETURNING ${COLUMNS}`,
    [id, status, lastError],
  );
  return mapIntent(rows[0]);
}
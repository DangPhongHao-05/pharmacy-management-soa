import { pool } from '../config/db.js';
import { POINT_TRANSACTION_TYPE } from '../constants/pointTransactionType.js';
import { parseDbAmount, toDbAmount } from '../utils/money.js';

const COLUMNS = 'id, customer_id, sale_id, points_change, type, order_amount, note, created_at';

function mapTransaction(row) {
  if (!row) return null;
  return {
    id: row.id,
    customerId: row.customer_id,
    saleId: row.sale_id,
    pointsChange: Number(row.points_change),
    type: row.type,
    orderAmountCents: parseDbAmount(row.order_amount ?? '0'),
    note: row.note,
    createdAt: row.created_at,
  };
}

function normalizePagination({ limit = 20, offset = 0 } = {}) {
  const safeLimit = Math.min(Math.max(Number.parseInt(limit, 10) || 20, 1), 100);
  const safeOffset = Math.max(Number.parseInt(offset, 10) || 0, 0);
  return { limit: safeLimit, offset: safeOffset };
}

/**
 * Ghi giao dịch EARN idempotent theo `sale_id`.
 * Dựa vào partial unique index `idx_point_tx_unique_earn_sale`:
 * nếu hoá đơn đã được cộng điểm rồi thì trả về `null` (không cộng trùng).
 *
 * @param {{ customerId: string, saleId: string|number, pointsChange: number, orderAmountCents?: number, note?: string|null }} data
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function createEarnIfAbsent(
  { customerId, saleId, pointsChange, orderAmountCents = 0, note = null },
  client = pool,
) {
  const { rows } = await client.query(
    `INSERT INTO point_transactions (customer_id, sale_id, points_change, type, order_amount, note)
     VALUES ($1, $2, $3, $4, $5, $6)
     ON CONFLICT (sale_id) WHERE type = 'EARN' AND sale_id IS NOT NULL DO NOTHING
     RETURNING ${COLUMNS}`,
    [
      customerId,
      String(saleId),
      pointsChange,
      POINT_TRANSACTION_TYPE.EARN,
      toDbAmount(orderAmountCents),
      note,
    ],
  );
  return mapTransaction(rows[0]);
}

/**
 * Ghi giao dịch điểm (REDEEM / ADJUST / EARN).
 *
 * @param {{ customerId: string, saleId?: string|number|null, pointsChange: number, type: string, orderAmountCents?: number, note?: string|null }} data
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function create(
  { customerId, saleId = null, pointsChange, type, orderAmountCents = 0, note = null },
  client = pool,
) {
  const { rows } = await client.query(
    `INSERT INTO point_transactions (customer_id, sale_id, points_change, type, order_amount, note)
     VALUES ($1, $2, $3, $4, $5, $6)
     RETURNING ${COLUMNS}`,
    [
      customerId,
      saleId === null || saleId === undefined ? null : String(saleId),
      pointsChange,
      type,
      toDbAmount(orderAmountCents),
      note,
    ],
  );
  return mapTransaction(rows[0]);
}

/**
 * Lịch sử điểm của một khách hàng (mới nhất trước).
 *
 * @param {string} customerId
 * @param {{ limit?: number, offset?: number }} [pagination]
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function findByCustomerId(customerId, pagination = {}, client = pool) {
  const { limit, offset } = normalizePagination(pagination);
  const { rows } = await client.query(
    `SELECT ${COLUMNS}
       FROM point_transactions
      WHERE customer_id = $1
      ORDER BY created_at DESC
      LIMIT $2 OFFSET $3`,
    [customerId, limit, offset],
  );
  return rows.map(mapTransaction);
}

/**
 * Lịch sử điểm gộp của nhiều khách hàng (mới nhất trước).
 *
 * @param {string[]} customerIds
 * @param {{ limit?: number, offset?: number }} [pagination]
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function findByCustomerIds(customerIds, pagination = {}, client = pool) {
  if (!Array.isArray(customerIds) || customerIds.length === 0) {
    return [];
  }
  const { limit, offset } = normalizePagination(pagination);
  const { rows } = await client.query(
    `SELECT ${COLUMNS}
       FROM point_transactions
      WHERE customer_id = ANY($1::uuid[])
      ORDER BY created_at DESC
      LIMIT $2 OFFSET $3`,
    [customerIds, limit, offset],
  );
  return rows.map(mapTransaction);
}

/**
 * @param {string} customerId
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 * @returns {Promise<number>}
 */
export async function countByCustomerId(customerId, client = pool) {
  const { rows } = await client.query(
    'SELECT COUNT(*)::bigint AS count FROM point_transactions WHERE customer_id = $1',
    [customerId],
  );
  return Number(rows[0].count);
}

/**
 * Tìm giao dịch EARN của một hoá đơn (nếu đã cộng điểm).
 *
 * @param {string|number} saleId
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function findEarnBySaleId(saleId, client = pool) {
  const { rows } = await client.query(
    `SELECT ${COLUMNS}
       FROM point_transactions
      WHERE sale_id = $1 AND type = $2
      LIMIT 1`,
    [String(saleId), POINT_TRANSACTION_TYPE.EARN],
  );
  return mapTransaction(rows[0]);
}

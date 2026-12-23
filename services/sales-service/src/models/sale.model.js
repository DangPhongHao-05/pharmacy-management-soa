import { pool } from '../config/db.js';
import { SALE_STATUS } from '../constants/saleStatus.js';
import { SALE_PAYMENT_STATUS } from '../constants/paymentStatus.js';
import { parseDbAmount, toDbAmount } from '../utils/money.js';
import * as SaleDetailModel from './saleDetail.model.js';

/**
 * Tầng model dùng đơn vị tiền là "cent" (số nguyên) để tránh sai số dấu phẩy động.
 * Cột NUMERIC(12,2) được ghi dạng chuỗi "123.45" và đọc lại bằng parseDbAmount().
 */
const COLUMNS =
  'id, subtotal, discount_amount, total_price, creator_user_id, creator_username, customer_id, customer_phone, status, payment_status, paid_at, stock_deducted_at, created_at, updated_at';

function mapSale(row) {
  if (!row) return null;
  return {
    id: Number(row.id),
    subtotalCents: parseDbAmount(row.subtotal),
    discountCents: parseDbAmount(row.discount_amount),
    totalCents: parseDbAmount(row.total_price),
    creatorUserId: Number(row.creator_user_id),
    creatorUsername: row.creator_username ?? null,
    customerId: row.customer_id ?? null,
    customerPhone: row.customer_phone ?? null,
    status: row.status,
    paymentStatus: row.payment_status,
    paidAt: row.paid_at,
    stockDeductedAt: row.stock_deducted_at,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

function normalizePagination({ limit = 20, offset = 0 } = {}) {
  const safeLimit = Math.min(Math.max(Number.parseInt(limit, 10) || 20, 1), 100);
  const safeOffset = Math.max(Number.parseInt(offset, 10) || 0, 0);
  return { limit: safeLimit, offset: safeOffset };
}

function buildFilters({ status, paymentStatus, creatorUserId, fromDate, toDate } = {}) {
  const params = [];
  const conditions = [];

  if (status) {
    params.push(status);
    conditions.push(`status = $${params.length}`);
  }

  if (paymentStatus) {
    params.push(paymentStatus);
    conditions.push(`payment_status = $${params.length}`);
  }

  if (creatorUserId !== undefined && creatorUserId !== null) {
    params.push(creatorUserId);
    conditions.push(`creator_user_id = $${params.length}`);
  }

  if (fromDate) {
    params.push(fromDate);
    conditions.push(`created_at >= $${params.length}`);
  }

  if (toDate) {
    params.push(toDate);
    conditions.push(`created_at <= $${params.length}`);
  }

  return { params, where: conditions.length ? `WHERE ${conditions.join(' AND ')}` : '' };
}

/**
 * @param {{ limit?: number, offset?: number, status?: string, paymentStatus?: string, creatorUserId?: number, fromDate?: Date, toDate?: Date }} [filters]
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function findAll(filters = {}, client = pool) {
  const { params, where } = buildFilters(filters);
  const { limit, offset } = normalizePagination(filters);

  const limitIndex = params.push(limit);
  const offsetIndex = params.push(offset);

  const { rows } = await client.query(
    `SELECT ${COLUMNS} FROM sales ${where} ORDER BY created_at DESC, id DESC LIMIT $${limitIndex} OFFSET $${offsetIndex}`,
    params,
  );

  return rows.map(mapSale);
}

/**
 * @returns {Promise<number>}
 */
export async function count(filters = {}, client = pool) {
  const { params, where } = buildFilters(filters);
  const { rows } = await client.query(
    `SELECT COUNT(*)::bigint AS count FROM sales ${where}`,
    params,
  );
  return Number(rows[0].count);
}

/**
 * @returns {Promise<object | null>}
 */
export async function findById(id, client = pool) {
  const { rows } = await client.query(`SELECT ${COLUMNS} FROM sales WHERE id = $1`, [id]);
  return mapSale(rows[0]);
}

/**
 * Khoá dòng phiếu bán trong transaction để tránh ghi nhận thanh toán song song.
 * Dùng bên trong withTransaction(): SELECT ... FOR UPDATE.
 * @returns {Promise<object | null>}
 */
export async function findByIdForUpdate(id, client) {
  const { rows } = await client.query(`SELECT ${COLUMNS} FROM sales WHERE id = $1 FOR UPDATE`, [id]);
  return mapSale(rows[0]);
}

/**
 * @returns {Promise<(object & { details: object[] }) | null>}
 */
export async function findByIdWithDetails(id, client = pool) {
  const sale = await findById(id, client);
  if (!sale) return null;

  const details = await SaleDetailModel.findBySaleId(id, client);
  return { ...sale, details };
}

/**
 * Tạo phiếu bán ở trạng thái PENDING (chưa thu tiền).
 * @param {{ subtotalCents?: number, discountCents?: number, totalCents?: number, creatorUserId: number, creatorUsername?: string|null, customerId?: string|null, customerPhone?: string|null, status?: string, paymentStatus?: string }} data
 * @returns {Promise<object>}
 */
export async function create(
  {
    subtotalCents = 0,
    discountCents = 0,
    totalCents = 0,
    creatorUserId,
    creatorUsername = null,
    customerId = null,
    customerPhone = null,
    status = SALE_STATUS.PENDING,
    paymentStatus = SALE_PAYMENT_STATUS.PENDING,
  },
  client = pool,
) {
  const { rows } = await client.query(
    `INSERT INTO sales (subtotal, discount_amount, total_price, creator_user_id, creator_username, customer_id, customer_phone, status, payment_status)
     VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
     RETURNING ${COLUMNS}`,
    [
      toDbAmount(subtotalCents),
      toDbAmount(discountCents),
      toDbAmount(totalCents),
      creatorUserId,
      creatorUsername,
      customerId,
      customerPhone,
      status,
      paymentStatus,
    ],
  );

  return mapSale(rows[0]);
}

/**
 * Cập nhật phiếu bán sau khi ghi nhận thanh toán.
 * @param {number} id
 * @param {{ status: string, paymentStatus: string, paidAt?: string|Date|null, stockDeductedAt?: string|Date|null }} data
 * @returns {Promise<object | null>}
 */
export async function updateAfterPayment(
  id,
  { status, paymentStatus, paidAt = null, stockDeductedAt = null },
  client = pool,
) {
  const { rows } = await client.query(
    `UPDATE sales
        SET status = $2,
            payment_status = $3,
            paid_at = COALESCE($4, paid_at),
            stock_deducted_at = COALESCE($5, stock_deducted_at),
            updated_at = now()
      WHERE id = $1
      RETURNING ${COLUMNS}`,
    [id, status, paymentStatus, paidAt, stockDeductedAt],
  );

  return mapSale(rows[0]);
}

/**
 * @returns {Promise<object | null>}
 */
export async function updateStatus(id, status, client = pool) {
  const { rows } = await client.query(
    `UPDATE sales SET status = $2, updated_at = now() WHERE id = $1 RETURNING ${COLUMNS}`,
    [id, status],
  );

  return mapSale(rows[0]);
}

/**
 * @returns {Promise<boolean>} true khi có dòng bị xoá.
 */
export async function remove(id, client = pool) {
  const { rowCount } = await client.query('DELETE FROM sales WHERE id = $1', [id]);
  return rowCount > 0;
}

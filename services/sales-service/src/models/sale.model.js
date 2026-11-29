import { pool } from '../config/db.js';
import { SALE_STATUS } from '../constants/saleStatus.js';
import * as SaleDetailModel from './saleDetail.model.js';

const COLUMNS = 'id, total_price, creator_user_id, created_at, status';

/**
 * Map a database row (snake_case) to a JS object (camelCase).
 * PostgreSQL returns int8 columns as strings, so ids/prices are converted to Number.
 */
function mapSale(row) {
  if (!row) return null;
  return {
    id: Number(row.id),
    totalPrice: Number(row.total_price),
    creatorUserId: Number(row.creator_user_id),
    createdAt: row.created_at,
    status: row.status,
  };
}

function normalizePagination({ limit = 20, offset = 0 } = {}) {
  const safeLimit = Math.min(Math.max(Number.parseInt(limit, 10) || 20, 1), 100);
  const safeOffset = Math.max(Number.parseInt(offset, 10) || 0, 0);
  return { limit: safeLimit, offset: safeOffset };
}

function buildFilters({ status, creatorUserId } = {}) {
  const params = [];
  const conditions = [];

  if (status) {
    params.push(status);
    conditions.push(`status = $${params.length}`);
  }

  if (creatorUserId !== undefined && creatorUserId !== null) {
    params.push(creatorUserId);
    conditions.push(`creator_user_id = $${params.length}`);
  }

  return { params, where: conditions.length ? `WHERE ${conditions.join(' AND ')}` : '' };
}

/**
 * List sales with optional filters and pagination.
 * @param {{ limit?: number, offset?: number, status?: string, creatorUserId?: number }} [filters]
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
 * Count sales matching optional filters.
 * @returns {Promise<number>}
 */
export async function count(filters = {}, client = pool) {
  const { params, where } = buildFilters(filters);
  const { rows } = await client.query(`SELECT COUNT(*)::bigint AS count FROM sales ${where}`, params);
  return Number(rows[0].count);
}

/**
 * Find a sale by id.
 * @returns {Promise<object | null>}
 */
export async function findById(id, client = pool) {
  const { rows } = await client.query(`SELECT ${COLUMNS} FROM sales WHERE id = $1`, [id]);
  return mapSale(rows[0]);
}

/**
 * Find a sale together with its details.
 * @returns {Promise<(object & { details: object[] }) | null>}
 */
export async function findByIdWithDetails(id, client = pool) {
  const sale = await findById(id, client);
  if (!sale) return null;

  const details = await SaleDetailModel.findBySaleId(id, client);
  return { ...sale, details };
}

/**
 * Insert a new sale.
 * @param {{ totalPrice?: number, creatorUserId: number, status?: string }} data
 * @returns {Promise<object>}
 */
export async function create({ totalPrice = 0, creatorUserId, status = SALE_STATUS.PENDING }, client = pool) {
  const { rows } = await client.query(
    `INSERT INTO sales (total_price, creator_user_id, status)
     VALUES ($1, $2, $3)
     RETURNING ${COLUMNS}`,
    [totalPrice, creatorUserId, status],
  );

  return mapSale(rows[0]);
}

/**
 * Update a sale status.
 * @returns {Promise<object | null>}
 */
export async function updateStatus(id, status, client = pool) {
  const { rows } = await client.query(
    `UPDATE sales SET status = $2 WHERE id = $1 RETURNING ${COLUMNS}`,
    [id, status],
  );

  return mapSale(rows[0]);
}

/**
 * Delete a sale by id.
 * @returns {Promise<boolean>} true when a row was deleted.
 */
export async function remove(id, client = pool) {
  const { rowCount } = await client.query('DELETE FROM sales WHERE id = $1', [id]);
  return rowCount > 0;
}

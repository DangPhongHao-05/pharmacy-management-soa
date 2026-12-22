import { pool } from '../config/db.js';

const COLUMNS = 'id, phone, full_name, zalo_chat_id, total_points, created_at, updated_at';

function mapCustomer(row) {
  if (!row) return null;
  return {
    id: row.id,
    phone: row.phone,
    fullName: row.full_name,
    zaloChatId: row.zalo_chat_id,
    totalPoints: Number(row.total_points),
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

function normalizePagination({ limit = 20, offset = 0 } = {}) {
  const safeLimit = Math.min(Math.max(Number.parseInt(limit, 10) || 20, 1), 100);
  const safeOffset = Math.max(Number.parseInt(offset, 10) || 0, 0);
  return { limit: safeLimit, offset: safeOffset };
}

function buildFilters({ phone, search } = {}) {
  const params = [];
  const conditions = [];

  if (phone) {
    params.push(phone);
    conditions.push(`phone = $${params.length}`);
  }

  if (search) {
    params.push(`%${search}%`);
    conditions.push(`(phone ILIKE $${params.length} OR full_name ILIKE $${params.length})`);
  }

  return { params, where: conditions.length ? `WHERE ${conditions.join(' AND ')}` : '' };
}

/**
 * @param {string} id UUID khách hàng
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function findById(id, client = pool) {
  const { rows } = await client.query(`SELECT ${COLUMNS} FROM customers WHERE id = $1`, [id]);
  return mapCustomer(rows[0]);
}

/**
 * Khoá dòng khách hàng trong transaction trước khi cộng/trừ điểm.
 * @param {string} id UUID khách hàng
 * @param {import('pg').PoolClient} client
 */
export async function findByIdForUpdate(id, client) {
  const { rows } = await client.query(
    `SELECT ${COLUMNS} FROM customers WHERE id = $1 FOR UPDATE`,
    [id],
  );
  return mapCustomer(rows[0]);
}

/**
 * @param {string} phone số điện thoại đã chuẩn hoá
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function findByPhone(phone, client = pool) {
  const { rows } = await client.query(`SELECT ${COLUMNS} FROM customers WHERE phone = $1`, [phone]);
  return mapCustomer(rows[0]);
}

/**
 * @param {string} phone số điện thoại đã chuẩn hoá
 * @param {import('pg').PoolClient} client
 */
export async function findByPhoneForUpdate(phone, client) {
  const { rows } = await client.query(
    `SELECT ${COLUMNS} FROM customers WHERE phone = $1 FOR UPDATE`,
    [phone],
  );
  return mapCustomer(rows[0]);
}

/**
 * @param {string} zaloChatId
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function findByZaloChatId(zaloChatId, client = pool) {
  const { rows } = await client.query(
    `SELECT ${COLUMNS} FROM customers WHERE zalo_chat_id = $1`,
    [zaloChatId],
  );
  return mapCustomer(rows[0]);
}

/**
 * Lấy danh sách khách hàng (SĐT) đã liên kết với một Zalo chat_id.
 * @param {string} zaloChatId
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function findAllByZaloChatId(zaloChatId, client = pool) {
  const { rows } = await client.query(
    `SELECT ${COLUMNS} FROM customers WHERE zalo_chat_id = $1 ORDER BY created_at ASC`,
    [zaloChatId],
  );
  return rows.map(mapCustomer);
}

/**
 * @param {{ limit?: number, offset?: number, phone?: string|null, search?: string|null }} [filters]
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function findAll(filters = {}, client = pool) {
  const { params, where } = buildFilters(filters);
  const { limit, offset } = normalizePagination(filters);

  const limitIndex = params.push(limit);
  const offsetIndex = params.push(offset);

  const { rows } = await client.query(
    `SELECT ${COLUMNS} FROM customers ${where} ORDER BY created_at DESC LIMIT $${limitIndex} OFFSET $${offsetIndex}`,
    params,
  );
  return rows.map(mapCustomer);
}

/**
 * @param {{ phone?: string|null, search?: string|null }} [filters]
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 * @returns {Promise<number>}
 */
export async function count(filters = {}, client = pool) {
  const { params, where } = buildFilters(filters);
  const { rows } = await client.query(
    `SELECT COUNT(*)::bigint AS count FROM customers ${where}`,
    params,
  );
  return Number(rows[0].count);
}

/**
 * Tìm hoặc tạo khách hàng theo SĐT (atomic upsert để tránh race condition).
 * Nếu khách hàng đã tồn tại nhưng chưa có full_name thì bổ sung fullName mới.
 *
 * @param {{ phone: string, fullName?: string|null }} data
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function findOrCreateByPhone({ phone, fullName = null }, client = pool) {
  const { rows } = await client.query(
    `INSERT INTO customers (phone, full_name)
     VALUES ($1, $2)
     ON CONFLICT (phone) DO UPDATE
       SET full_name = COALESCE(customers.full_name, EXCLUDED.full_name)
     RETURNING ${COLUMNS}`,
    [phone, fullName],
  );
  return mapCustomer(rows[0]);
}

/**
 * Liên kết Zalo chat_id với khách hàng.
 * @param {string} id UUID khách hàng
 * @param {{ zaloChatId: string, fullName?: string|null }} data
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function linkZaloChatId(id, { zaloChatId, fullName = null }, client = pool) {
  const { rows } = await client.query(
    `UPDATE customers
        SET zalo_chat_id = $2,
            full_name = COALESCE(full_name, $3)
      WHERE id = $1
      RETURNING ${COLUMNS}`,
    [id, zaloChatId, fullName],
  );
  return mapCustomer(rows[0]);
}

/**
 * Huỷ liên kết toàn bộ SĐT đang gắn với một Zalo chat_id.
 * @param {string} zaloChatId
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 * @returns {Promise<object[]>}
 */
export async function unlinkZaloChatId(zaloChatId, client = pool) {
  const { rows } = await client.query(
    `UPDATE customers
        SET zalo_chat_id = NULL
      WHERE zalo_chat_id = $1
      RETURNING ${COLUMNS}`,
    [zaloChatId],
  );
  return rows.map(mapCustomer);
}

/**
 * Huỷ liên kết một SĐT cụ thể khỏi Zalo chat_id.
 * @param {string} zaloChatId
 * @param {string} phone
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function unlinkPhoneForZaloChatId(zaloChatId, phone, client = pool) {
  const { rows } = await client.query(
    `UPDATE customers
        SET zalo_chat_id = NULL
      WHERE zalo_chat_id = $1
        AND phone = $2
      RETURNING ${COLUMNS}`,
    [zaloChatId, phone],
  );
  return mapCustomer(rows[0]);
}

/**
 * Cộng/trừ điểm cho khách hàng (số âm khi đổi điểm/điều chỉnh giảm).
 * Ràng buộc CHECK (total_points >= 0) trên DB bảo vệ chống âm điểm.
 *
 * @param {string} id UUID khách hàng
 * @param {number} pointsDelta số nguyên khác 0
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function adjustPoints(id, pointsDelta, client = pool) {
  const { rows } = await client.query(
    `UPDATE customers
        SET total_points = total_points + $2
      WHERE id = $1
      RETURNING ${COLUMNS}`,
    [id, pointsDelta],
  );
  return mapCustomer(rows[0]);
}

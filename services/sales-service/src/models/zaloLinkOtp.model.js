import { pool } from '../config/db.js';

const COLUMNS =
  'id, customer_id, phone, zalo_chat_id, full_name, otp_code, attempts, max_attempts, expires_at, used_at, created_by, created_at';

function mapOtp(row) {
  if (!row) return null;
  return {
    id: row.id,
    customerId: row.customer_id,
    phone: row.phone,
    zaloChatId: row.zalo_chat_id,
    fullName: row.full_name,
    otpCode: row.otp_code,
    attempts: Number(row.attempts),
    maxAttempts: Number(row.max_attempts),
    expiresAt: row.expires_at,
    usedAt: row.used_at,
    createdBy: row.created_by === null || row.created_by === undefined ? null : Number(row.created_by),
    createdAt: row.created_at,
  };
}

/**
 * Tìm OTP đang hiệu lực (chưa dùng và chưa hết hạn) của một khách hàng.
 * @param {string} customerId
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function findActiveByCustomerId(customerId, client = pool) {
  const { rows } = await client.query(
    `SELECT ${COLUMNS}
       FROM zalo_link_otps
      WHERE customer_id = $1
        AND used_at IS NULL
        AND expires_at > NOW()
      ORDER BY created_at DESC
      LIMIT 1`,
    [customerId],
  );
  return mapOtp(rows[0]);
}

/**
 * Tìm OTP chưa sử dụng gần nhất của một Zalo chat_id (kể cả vừa hết hạn để báo lỗi rõ).
 * @param {string} zaloChatId
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function findActiveByChatId(zaloChatId, client = pool) {
  const { rows } = await client.query(
    `SELECT ${COLUMNS}
       FROM zalo_link_otps
      WHERE zalo_chat_id = $1
        AND used_at IS NULL
      ORDER BY created_at DESC
      LIMIT 1`,
    [zaloChatId],
  );
  return mapOtp(rows[0]);
}

/**
 * Tìm OTP chưa sử dụng gần nhất theo SĐT (kể cả vừa hết hạn để báo lỗi rõ).
 * @param {string} phone
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function findActiveByPhone(phone, client = pool) {
  const { rows } = await client.query(
    `SELECT ${COLUMNS}
       FROM zalo_link_otps
      WHERE phone = $1
        AND used_at IS NULL
      ORDER BY created_at DESC
      LIMIT 1`,
    [phone],
  );
  return mapOtp(rows[0]);
}

/**
 * Vô hiệu hoá toàn bộ OTP chưa dùng của một khách hàng.
 * @param {string} customerId
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function invalidateActiveForCustomer(customerId, client = pool) {
  await client.query(
    `UPDATE zalo_link_otps
        SET used_at = NOW()
      WHERE customer_id = $1
        AND used_at IS NULL`,
    [customerId],
  );
}

/**
 * Vô hiệu hoá toàn bộ OTP chưa dùng đang gắn với một Zalo chat_id.
 * @param {string} zaloChatId
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function invalidateActiveForChat(zaloChatId, client = pool) {
  await client.query(
    `UPDATE zalo_link_otps
        SET used_at = NOW()
      WHERE zalo_chat_id = $1
        AND used_at IS NULL`,
    [zaloChatId],
  );
}

/**
 * Gắn Zalo chat_id (và tên nếu có) vào OTP đã được nhân viên tạo trước đó.
 * @param {string} id
 * @param {{ zaloChatId: string, fullName?: string|null }} data
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function attachChatId(id, { zaloChatId, fullName = null }, client = pool) {
  const { rows } = await client.query(
    `UPDATE zalo_link_otps
        SET zalo_chat_id = $2,
            full_name = COALESCE(full_name, $3)
      WHERE id = $1
      RETURNING ${COLUMNS}`,
    [id, zaloChatId, fullName],
  );
  return mapOtp(rows[0]);
}

/**
 * Tạo bản ghi OTP 6 số mới.
 * @param {{ customerId: string, phone: string, zaloChatId?: string|null, fullName?: string|null, otpCode: string, maxAttempts: number, expiresAt: Date, createdBy?: number|null }} data
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function create(
  {
    customerId,
    phone,
    zaloChatId = null,
    fullName = null,
    otpCode,
    maxAttempts,
    expiresAt,
    createdBy = null,
  },
  client = pool,
) {
  const { rows } = await client.query(
    `INSERT INTO zalo_link_otps (customer_id, phone, zalo_chat_id, full_name, otp_code, max_attempts, expires_at, created_by)
     VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
     RETURNING ${COLUMNS}`,
    [customerId, phone, zaloChatId, fullName, otpCode, maxAttempts, expiresAt, createdBy],
  );
  return mapOtp(rows[0]);
}

/**
 * Tăng số lần nhập sai OTP.
 * @param {string} id
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function incrementAttempts(id, client = pool) {
  const { rows } = await client.query(
    `UPDATE zalo_link_otps
        SET attempts = attempts + 1
      WHERE id = $1
      RETURNING ${COLUMNS}`,
    [id],
  );
  return mapOtp(rows[0]);
}

/**
 * Đánh dấu OTP đã sử dụng / đã hết hiệu lực.
 * @param {string} id
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function markUsed(id, client = pool) {
  const { rows } = await client.query(
    `UPDATE zalo_link_otps
        SET used_at = NOW()
      WHERE id = $1
      RETURNING ${COLUMNS}`,
    [id],
  );
  return mapOtp(rows[0]);
}

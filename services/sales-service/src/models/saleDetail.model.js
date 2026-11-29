import { pool } from '../config/db.js';

const COLUMNS = 'id, sale_id, medicine_id, batch_id, quantity, unit_price';

function mapDetail(row) {
  if (!row) return null;
  return {
    id: Number(row.id),
    saleId: Number(row.sale_id),
    medicineId: Number(row.medicine_id),
    batchId: Number(row.batch_id),
    quantity: row.quantity,
    unitPrice: Number(row.unit_price),
  };
}

/**
 * List every detail row of a sale.
 * @param {number} saleId
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 */
export async function findBySaleId(saleId, client = pool) {
  const { rows } = await client.query(
    `SELECT ${COLUMNS} FROM sale_details WHERE sale_id = $1 ORDER BY id ASC`,
    [saleId],
  );

  return rows.map(mapDetail);
}

/**
 * Find a single detail row by id.
 * @returns {Promise<object | null>}
 */
export async function findById(id, client = pool) {
  const { rows } = await client.query(`SELECT ${COLUMNS} FROM sale_details WHERE id = $1`, [id]);
  return mapDetail(rows[0]);
}

/**
 * Bulk-insert details for a sale using a single UNNEST query.
 * @param {number} saleId
 * @param {Array<{ medicineId: number, batchId: number, quantity: number, unitPrice: number }>} items
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 * @returns {Promise<object[]>}
 */
export async function createMany(saleId, items, client = pool) {
  if (!Array.isArray(items) || items.length === 0) return [];

  const medicineIds = items.map((item) => item.medicineId);
  const batchIds = items.map((item) => item.batchId);
  const quantities = items.map((item) => item.quantity);
  const unitPrices = items.map((item) => item.unitPrice);

  const { rows } = await client.query(
    `INSERT INTO sale_details (sale_id, medicine_id, batch_id, quantity, unit_price)
     SELECT $1, medicine_id, batch_id, quantity, unit_price
     FROM UNNEST($2::bigint[], $3::bigint[], $4::integer[], $5::bigint[])
       AS t(medicine_id, batch_id, quantity, unit_price)
     RETURNING ${COLUMNS}`,
    [saleId, medicineIds, batchIds, quantities, unitPrices],
  );

  return rows.map(mapDetail);
}

/**
 * Delete every detail row of a sale.
 * @returns {Promise<number>} number of deleted rows.
 */
export async function deleteBySaleId(saleId, client = pool) {
  const { rowCount } = await client.query('DELETE FROM sale_details WHERE sale_id = $1', [saleId]);
  return rowCount;
}

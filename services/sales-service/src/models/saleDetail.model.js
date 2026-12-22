import { pool } from '../config/db.js';
import { parseDbAmount, toDbAmount } from '../utils/money.js';

const COLUMNS =
  'id, sale_id, medicine_id, batch_id, medicine_name, medicine_unit_id, unit_name, ' +
  'conversion_factor, quantity, quantity_base, unit_price, line_total, unit_cost, total_cost';

function mapDetail(row) {
  if (!row) return null;
  return {
    id: Number(row.id),
    saleId: Number(row.sale_id),
    medicineId: Number(row.medicine_id),
    batchId: Number(row.batch_id),
    medicineName: row.medicine_name,
    medicineUnitId: row.medicine_unit_id === null ? null : Number(row.medicine_unit_id),
    unitName: row.unit_name,
    conversionFactor: Number(row.conversion_factor),
    quantity: Number(row.quantity),
    quantityBase: Number(row.quantity_base),
    unitPriceCents: parseDbAmount(row.unit_price),
    lineTotalCents: parseDbAmount(row.line_total),
    unitCostCents: parseDbAmount(row.unit_cost ?? 0),
    totalCostCents: parseDbAmount(row.total_cost ?? 0),
  };
}

/**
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
 * @returns {Promise<object | null>}
 */
export async function findById(id, client = pool) {
  const { rows } = await client.query(`SELECT ${COLUMNS} FROM sale_details WHERE id = $1`, [id]);
  return mapDetail(rows[0]);
}

/**
 * Ghi nhiều dòng bán trong một câu lệnh (UNNEST), giữ nguyên snapshot giá/đơn vị.
 * @param {number} saleId
 * @param {Array<{
 *   medicineId: number, batchId: number, medicineName: string|null, medicineUnitId: number|null,
 *   unitName: string|null, conversionFactor: number, quantity: number, quantityBase: number,
 *   unitPriceCents: number
 * }>} items
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 * @returns {Promise<object[]>}
 */
export async function createMany(saleId, items, client = pool) {
  if (!Array.isArray(items) || items.length === 0) return [];

  const medicineIds = items.map((item) => item.medicineId);
  const batchIds = items.map((item) => item.batchId);
  const medicineNames = items.map((item) => item.medicineName ?? null);
  const medicineUnitIds = items.map((item) => item.medicineUnitId ?? null);
  const unitNames = items.map((item) => item.unitName ?? null);
  const conversionFactors = items.map((item) => item.conversionFactor);
  const quantities = items.map((item) => item.quantity);
  const quantityBases = items.map((item) => item.quantityBase);
  const unitPrices = items.map((item) => toDbAmount(item.unitPriceCents));
  // LineTotal = Quantity × UnitPrice (srs §6.1)
  const lineTotals = items.map((item) => toDbAmount(item.unitPriceCents * item.quantity));
  const unitCosts = items.map((item) => toDbAmount(item.unitCostCents ?? 0));
  const totalCosts = items.map((item) => toDbAmount((item.unitCostCents ?? 0) * item.quantityBase));

  const { rows } = await client.query(
    `INSERT INTO sale_details (
       sale_id, medicine_id, batch_id, medicine_name, medicine_unit_id, unit_name,
       conversion_factor, quantity, quantity_base, unit_price, line_total, unit_cost, total_cost
     )
     SELECT $1, medicine_id, batch_id, medicine_name, medicine_unit_id, unit_name,
            conversion_factor, quantity, quantity_base, unit_price, line_total, unit_cost, total_cost
       FROM UNNEST(
         $2::bigint[], $3::bigint[], $4::text[], $5::bigint[], $6::text[], $7::integer[],
         $8::integer[], $9::integer[], $10::numeric[], $11::numeric[], $12::numeric[], $13::numeric[]
       ) AS t(
         medicine_id, batch_id, medicine_name, medicine_unit_id, unit_name,
         conversion_factor, quantity, quantity_base, unit_price, line_total, unit_cost, total_cost
       )
     RETURNING ${COLUMNS}`,
    [
      saleId,
      medicineIds,
      batchIds,
      medicineNames,
      medicineUnitIds,
      unitNames,
      conversionFactors,
      quantities,
      quantityBases,
      unitPrices,
      lineTotals,
      unitCosts,
      totalCosts,
    ],
  );

  return rows.map(mapDetail);
}

/**
 * @returns {Promise<number>} số dòng bị xoá.
 */
export async function deleteBySaleId(saleId, client = pool) {
  const { rowCount } = await client.query('DELETE FROM sale_details WHERE sale_id = $1', [saleId]);
  return rowCount;
}

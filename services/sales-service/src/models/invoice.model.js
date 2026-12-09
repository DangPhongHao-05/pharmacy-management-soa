import { pool } from '../config/db.js';
import { parseDbAmount, toDbAmount } from '../utils/money.js';

const COLUMNS = 'invoice_id, sale_id, invoice_number, issued_at, total_amount';

function mapInvoice(row) {
  if (!row) return null;
  return {
    id: Number(row.invoice_id),
    saleId: Number(row.sale_id),
    invoiceNumber: row.invoice_number,
    issuedAt: row.issued_at,
    totalCents: parseDbAmount(row.total_amount),
  };
}

/**
 * Phát hành hóa đơn cho phiếu bán — bảng invoices (docs/srs.md §6.1).
 * `sale_id` là UNIQUE nên mỗi phiếu chỉ có tối đa một hóa đơn (srs §6.2).
 * @param {{ saleId: number, invoiceNumber: string, totalCents: number }} data
 * @param {import('pg').PoolClient | import('pg').Pool} [client]
 * @returns {Promise<object>}
 */
export async function create({ saleId, invoiceNumber, totalCents }, client = pool) {
  const { rows } = await client.query(
    `INSERT INTO invoices (sale_id, invoice_number, total_amount)
     VALUES ($1, $2, $3)
     RETURNING ${COLUMNS}`,
    [saleId, invoiceNumber, toDbAmount(totalCents)],
  );

  return mapInvoice(rows[0]);
}

/**
 * @returns {Promise<object | null>}
 */
export async function findBySaleId(saleId, client = pool) {
  const { rows } = await client.query(`SELECT ${COLUMNS} FROM invoices WHERE sale_id = $1`, [saleId]);
  return mapInvoice(rows[0]);
}

/**
 * @returns {Promise<object | null>}
 */
export async function findById(invoiceId, client = pool) {
  const { rows } = await client.query(`SELECT ${COLUMNS} FROM invoices WHERE invoice_id = $1`, [
    invoiceId,
  ]);
  return mapInvoice(rows[0]);
}

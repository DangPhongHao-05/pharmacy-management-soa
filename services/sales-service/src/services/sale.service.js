import { NotFoundError } from '../errors/AppError.js';
import * as SaleModel from '../models/sale.model.js';
import * as SaleDetailModel from '../models/saleDetail.model.js';
import * as PaymentModel from '../models/payment.model.js';
import * as InvoiceModel from '../models/invoice.model.js';

/**
 * Đọc dữ liệu phiếu bán cho các API tra cứu.
 */

/**
 * @param {object} filters kết quả của validateListQuery()
 * @returns {Promise<{ items: object[], total: number }>}
 */
export async function listSales(filters) {
  const [items, total] = await Promise.all([
    SaleModel.findAll(filters),
    SaleModel.count(filters),
  ]);

  return { items, total };
}

/**
 * Phiếu bán kèm dòng hàng, các lần thanh toán và hóa đơn (nếu có).
 * @param {number} saleId
 * @returns {Promise<{ sale: object, details: object[], payments: object[], invoice: object|null }>}
 */
export async function getSaleWithRelations(saleId) {
  const sale = await SaleModel.findById(saleId);

  if (!sale) {
    throw new NotFoundError(`Không tìm thấy phiếu bán id = ${saleId}.`);
  }

  const [details, payments, invoice] = await Promise.all([
    SaleDetailModel.findBySaleId(saleId),
    PaymentModel.findBySaleId(saleId),
    InvoiceModel.findBySaleId(saleId),
  ]);

  return { sale, details, payments, invoice };
}

import { ConflictError, NotFoundError } from '../errors/AppError.js';
import { buildInvoiceNumber } from '../utils/invoiceNumber.js';
import * as InvoiceModel from '../models/invoice.model.js';
import * as SaleModel from '../models/sale.model.js';
import * as SaleDetailModel from '../models/saleDetail.model.js';
import * as PaymentModel from '../models/payment.model.js';

/**
 * Hóa đơn — docs/srs.md §6.1 bảng Invoices
 * (InvoiceID, SaleID FK UNIQUE, InvoiceNumber, IssuedAt, TotalAmount).
 */

/**
 * Phát hành hóa đơn trong cùng transaction với việc chốt thanh toán.
 * @param {{ saleId: number, totalCents: number, issuedAt?: Date }} data
 * @param {import('pg').PoolClient} client
 * @returns {Promise<object>}
 */
export async function issueInvoice({ saleId, totalCents, issuedAt = new Date() }, client) {
  return InvoiceModel.create(
    {
      saleId,
      invoiceNumber: buildInvoiceNumber(saleId, issuedAt),
      totalCents,
    },
    client,
  );
}

/**
 * @returns {Promise<object | null>}
 */
export async function findInvoiceBySaleId(saleId, client) {
  return InvoiceModel.findBySaleId(saleId, client);
}

/**
 * Dữ liệu in hóa đơn: hóa đơn + dòng hàng (snapshot giá tại thời điểm bán) + thanh toán.
 * @param {number} saleId
 */
export async function getInvoiceView(saleId) {
  const sale = await SaleModel.findById(saleId);

  if (!sale) {
    throw new NotFoundError(`Không tìm thấy phiếu bán id = ${saleId}.`);
  }

  const invoice = await InvoiceModel.findBySaleId(saleId);
  if (!invoice) {
    throw new ConflictError(
      'Phiếu bán chưa được thanh toán đủ nên chưa phát hành hóa đơn.',
      { code: 'INVOICE_NOT_ISSUED' },
    );
  }

  const [details, payments] = await Promise.all([
    SaleDetailModel.findBySaleId(saleId),
    PaymentModel.findBySaleId(saleId),
  ]);

  return { sale, invoice, details, payments };
}

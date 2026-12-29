import { validateCreateSalePayload, validateId, validateListQuery } from '../utils/validators.js';
import { saleToApi, saleDetailToApi, paymentToApi, invoiceToApi } from '../utils/serializers.js';
import { fromCents } from '../utils/money.js';
import * as checkoutService from '../services/checkout.service.js';
import * as saleService from '../services/sale.service.js';
import * as invoiceService from '../services/invoice.service.js';
import * as paymentService from '../services/payment.service.js';

/**
 * POST /api/sales — lập phiếu bán (docs/simple-srs.md §2.3).
 */
export async function createSale(req, res) {
  const payload = validateCreateSalePayload(req.body);

  const { sale, details, invoice } = await checkoutService.createSale({
    items: payload.items,
    discountCents: payload.discountCents,
    redeemPoints: payload.redeemPoints,
    creatorUserId: req.user.id,
    creatorUsername: req.user.username ?? null,
    creatorRole: req.user.role,
    customerPhone: payload.customerPhone,
    customerName: payload.customerName,
  });

  res.status(201).json({
    ...saleToApi(sale),
    details: details.map(saleDetailToApi),
    payments: [],
    invoice: invoiceToApi(invoice),
  });
}

/**
 * GET /api/sales — danh sách phiếu bán có lọc.
 */
export async function listSales(req, res) {
  const filters = validateListQuery(req.query);
  const { items, total } = await saleService.listSales(filters);

  res.json({
    items: items.map(saleToApi),
    total,
    limit: filters.limit,
    offset: filters.offset,
  });
}

/**
 * GET /api/sales/:saleId — chi tiết phiếu bán.
 */
export async function getSale(req, res) {
  const saleId = validateId(req.params.saleId, 'saleId');
  const { sale, details, payments, invoice } = await saleService.getSaleWithRelations(saleId);

  res.json({
    ...saleToApi(sale),
    details: details.map(saleDetailToApi),
    payments: payments.map(paymentToApi),
    invoice: invoiceToApi(invoice),
  });
}

/**
 * POST /api/sales/:saleId/cancel — hủy phiếu chưa thu tiền.
 */
export async function cancelSale(req, res) {
  const saleId = validateId(req.params.saleId, 'saleId');
  const sale = await paymentService.cancelSale({ saleId });

  res.json(saleToApi(sale));
}

/**
 * POST /api/sales/:saleId/refund — hoàn tiền / trả hàng (MANAGER).
 */
export async function refundSale(req, res) {
  const saleId = validateId(req.params.saleId, 'saleId');
  const reason =
    typeof req.body?.reason === 'string' && req.body.reason.trim() !== ''
      ? req.body.reason.trim().slice(0, 500)
      : null;

  const { sale, payments } = await paymentService.refundSale({
    saleId,
    userId: req.user.id,
    reason,
  });

  res.json({
    ...saleToApi(sale),
    payments: payments.map(paymentToApi),
  });
}

/**
 * GET /api/sales/:saleId/invoice — dữ liệu in hóa đơn.
 */
export async function getInvoice(req, res) {
  const saleId = validateId(req.params.saleId, 'saleId');
  const { sale, invoice, details, payments } = await invoiceService.getInvoiceView(saleId);

  const changeCents = payments.reduce(
    (total, payment) => total + (payment.changeCents ?? 0),
    0,
  );

  res.json({
    invoice: invoiceToApi(invoice),
    invoiceNumber: invoice.invoiceNumber,
    issuedAt: invoice.issuedAt,
    saleId: sale.id,
    cashier: {
      userId: sale.creatorUserId,
      username: sale.creatorUsername ?? null,
    },
    lines: details.map((detail) => ({
      ...saleDetailToApi(detail),
      batchNumber: null,
    })),
    subtotal: fromCents(sale.subtotalCents),
    discountAmount: fromCents(sale.discountCents),
    totalAmount: fromCents(sale.totalCents),
    payments: payments.map(paymentToApi),
    changeAmount: fromCents(changeCents),
  });
}

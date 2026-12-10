import { NotFoundError } from '../errors/AppError.js';
import {
  validateId,
  validatePaymentPayload,
  validateIdempotencyKey,
} from '../utils/validators.js';
import { saleToApi, paymentToApi, invoiceToApi } from '../utils/serializers.js';
import * as paymentService from '../services/payment.service.js';
import * as SaleModel from '../models/sale.model.js';

/**
 * POST /api/sales/:saleId/payments — ghi nhận thanh toán
 * (docs/srs.md §2.3 "Thực hiện thanh toán và tạo/in hóa đơn").
 */
export async function createPayment(req, res) {
  const saleId = validateId(req.params.saleId, 'saleId');
  const payload = validatePaymentPayload(req.body);
  const idempotencyKey = validateIdempotencyKey(
    req.get('idempotency-key'),
    req.body?.idempotencyKey,
  );

  const result = await paymentService.addPayment({
    saleId,
    userId: req.user.id,
    payload,
    idempotencyKey,
  });

  res.status(result.idempotent ? 200 : 201).json({
    payment: paymentToApi(result.payment),
    sale: saleToApi(result.sale),
    invoice: invoiceToApi(result.invoice),
  });
}

/**
 * GET /api/sales/:saleId/payments — lịch sử thu tiền của phiếu bán.
 */
export async function listPayments(req, res) {
  const saleId = validateId(req.params.saleId, 'saleId');

  const sale = await SaleModel.findById(saleId);
  if (!sale) {
    throw new NotFoundError(`Không tìm thấy phiếu bán id = ${saleId}.`);
  }

  const payments = await paymentService.listPayments(saleId);

  res.json({
    saleId,
    total: payments.length,
    items: payments.map(paymentToApi),
  });
}

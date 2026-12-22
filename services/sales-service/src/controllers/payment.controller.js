import { NotFoundError } from '../errors/AppError.js';
import {
  validateId,
  validatePaymentPayload,
  validateIdempotencyKey,
  optionalText,
} from '../utils/validators.js';
import {
  saleToApi,
  paymentToApi,
  invoiceToApi,
  paymentIntentToApi,
} from '../utils/serializers.js';
import * as paymentService from '../services/payment.service.js';
import * as payosService from '../services/payos.service.js';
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
    loyalty: result.loyalty
      ? {
          customerId: result.loyalty.customer.id,
          pointsEarned: result.loyalty.pointsEarned,
          totalPoints: result.loyalty.customer.totalPoints,
        }
      : null,
  });
}

import { PAYMENT_INTENT_STATUS } from '../constants/paymentIntentStatus.js';

function toFrontendPaymentStatus(intentStatus) {
  if (intentStatus === PAYMENT_INTENT_STATUS.PAID) return 'PAID';
  if (intentStatus === PAYMENT_INTENT_STATUS.PENDING) return 'PENDING';
  return 'FAILED';
}

/**
 * POST /api/sales/:saleId/payments/payos — tạo link/QR thanh toán PayOS
 * cho toàn bộ số còn phải trả. Gọi lặp khi link còn hạn sẽ trả lại link cũ.
 */
export async function createPayosPayment(req, res) {
  const saleId = validateId(req.params.saleId, 'saleId');

  const { intent, existing, payos } = await payosService.createPayosPayment({
    saleId,
    userId: req.user.id,
  });

  res.status(existing ? 200 : 201).json({
    ...paymentIntentToApi(intent),
    payos,
  });
}

/**
 * GET /api/sales/:saleId/payments/payos/:intentId — trạng thái link PayOS.
 */
export async function getPayosPayment(req, res) {
  const saleId = validateId(req.params.saleId, 'saleId');
  const intentId = validateId(req.params.intentId, 'intentId');

  const { intent, sale } = await payosService.getPayosPayment({ saleId, intentId });

  res.json({
    ...paymentIntentToApi(intent),
    sale: saleToApi(sale),
    payment: {
      paymentStatus: toFrontendPaymentStatus(intent.status),
    },
  });
}

/**
 * POST /api/sales/:saleId/payments/payos/:intentId/cancel — huỷ link PayOS.
 */
export async function cancelPayosPayment(req, res) {
  const saleId = validateId(req.params.saleId, 'saleId');
  const intentId = validateId(req.params.intentId, 'intentId');
  const reason = optionalText(req.body?.reason ?? req.body?.cancellationReason, 'reason', 120);

  const intent = await payosService.cancelPayosPayment({ saleId, intentId, reason });

  res.json(paymentIntentToApi(intent));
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

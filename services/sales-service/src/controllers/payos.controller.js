import {
  validateId,
  validateIdempotencyKey,
  validateOrderCode,
  validatePayosCreatePayload,
} from '../utils/validators.js';
import { ValidationError } from '../errors/AppError.js';
import { invoiceToApi, paymentToApi, saleToApi } from '../utils/serializers.js';
import * as payosService from '../services/payos.service.js';
import * as payosClient from '../clients/payos.client.js';

/**
 * POST /api/sales/:saleId/payments/payos — tạo link thanh toán online payOS.
 */
export async function createPayosLink(req, res) {
  const saleId = validateId(req.params.saleId, 'saleId');
  const payload = validatePayosCreatePayload(req.body);
  const idempotencyKey = validateIdempotencyKey(
    req.get('idempotency-key'),
    req.body?.idempotencyKey,
  );

  const result = await payosService.createPayosPayment({
    saleId,
    userId: req.user.id,
    payload,
    idempotencyKey,
  });

  res.status(result.idempotent ? 200 : 201).json({
    payment: paymentToApi(result.payment),
    sale: saleToApi(result.sale),
    invoice: invoiceToApi(result.invoice),
    payos: result.payos,
  });
}

/**
 * GET /api/sales/:saleId/payments/payos/:orderCode — tra cứu & đồng bộ trạng thái payOS.
 */
export async function getPayosStatus(req, res) {
  const saleId = validateId(req.params.saleId, 'saleId');
  const orderCode = validateOrderCode(req.params.orderCode);

  const result = await payosService.syncPayosPaymentStatus({ saleId, orderCode });

  res.json({
    payment: paymentToApi(result.payment),
    sale: saleToApi(result.sale),
    invoice: invoiceToApi(result.invoice),
    payos: result.payos,
  });
}

/**
 * POST /api/sales/:saleId/payments/payos/:orderCode/cancel — hủy link thanh toán payOS.
 */
export async function cancelPayosLink(req, res) {
  const saleId = validateId(req.params.saleId, 'saleId');
  const orderCode = validateOrderCode(req.params.orderCode);
  const reason =
    typeof req.body?.cancellationReason === 'string'
      ? req.body.cancellationReason.trim().slice(0, 200)
      : undefined;

  const result = await payosService.cancelPayosPayment({ saleId, orderCode, reason });

  res.json({
    payment: paymentToApi(result.payment),
    payos: result.payos,
  });
}

/**
 * POST /api/payments/payos/webhook — endpoint public nhận webhook từ payOS.
 */
export async function receiveWebhook(req, res) {
  const result = await payosService.handlePayosWebhook(req.body);
  res.json(result);
}

/**
 * POST /api/payments/payos/confirm-webhook — đăng ký webhook URL với payOS.
 */
export async function confirmWebhook(req, res) {
  const webhookUrl = typeof req.body?.webhookUrl === 'string' ? req.body.webhookUrl.trim() : '';
  if (!webhookUrl) {
    throw new ValidationError('Thiếu "webhookUrl".', { field: 'webhookUrl' });
  }
  const result = await payosClient.confirmWebhook(webhookUrl);
  res.json(result);
}

/**
 * GET /api/payments/payos/return — trang/JSON trả về mặc định khi thanh toán xong.
 */
export function handleReturn(req, res) {
  res.json({
    status: 'RETURNED',
    orderCode: req.query.orderCode ?? null,
    code: req.query.code ?? null,
    cancel: req.query.cancel === 'true',
    payosStatus: req.query.status ?? null,
  });
}

/**
 * GET /api/payments/payos/cancel — trang/JSON trả về mặc định khi người dùng hủy thanh toán.
 */
export function handleCancel(req, res) {
  res.json({
    status: 'CANCELLED',
    orderCode: req.query.orderCode ?? null,
    code: req.query.code ?? null,
    cancel: req.query.cancel === 'true',
    payosStatus: req.query.status ?? null,
  });
}

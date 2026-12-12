import { fromCents } from './money.js';

/**
 * Chuyển object của tầng model (tiền tính bằng cent) sang JSON trả client
 * (tiền tính bằng đơn vị VND, khớp NUMERIC(12,2) trong tài liệu).
 */

export function saleToApi(sale) {
  if (!sale) return null;
  return {
    id: sale.id,
    subtotal: fromCents(sale.subtotalCents),
    discountAmount: fromCents(sale.discountCents),
    totalPrice: fromCents(sale.totalCents),
    status: sale.status,
    paymentStatus: sale.paymentStatus,
    paidAt: sale.paidAt,
    stockDeductedAt: sale.stockDeductedAt,
    createdAt: sale.createdAt,
    creatorUserId: sale.creatorUserId,
  };
}

export function saleDetailToApi(detail) {
  if (!detail) return null;
  return {
    id: detail.id,
    saleId: detail.saleId,
    medicineId: detail.medicineId,
    batchId: detail.batchId,
    medicineName: detail.medicineName,
    medicineUnitId: detail.medicineUnitId,
    unitName: detail.unitName,
    conversionFactor: detail.conversionFactor,
    quantity: detail.quantity,
    quantityBase: detail.quantityBase,
    unitPrice: fromCents(detail.unitPriceCents),
    lineTotal: fromCents(detail.lineTotalCents),
  };
}

export function paymentToApi(payment) {
  if (!payment) return null;
  return {
    id: payment.id,
    saleId: payment.saleId,
    method: payment.method,
    amount: fromCents(payment.amountCents),
    paymentStatus: payment.paymentStatus,
    transactionReference: payment.transactionReference,
    cashReceived:
      payment.cashReceivedCents === null ? null : fromCents(payment.cashReceivedCents),
    changeAmount: payment.changeCents === null ? null : fromCents(payment.changeCents),
    paidAt: payment.paidAt,
    createdBy: payment.createdBy,
  };
}

/**
 * Ý định thanh toán online. orderCode chính là id (khoá duy nhất gửi PayOS).
 * @param {object|null} intent
 */
export function paymentIntentToApi(intent) {
  if (!intent) return null;
  return {
    id: intent.id,
    orderCode: intent.id,
    saleId: intent.saleId,
    amount: fromCents(intent.amountCents),
    status: intent.status,
    paymentLinkId: intent.paymentLinkId,
    checkoutUrl: intent.checkoutUrl,
    qrCode: intent.qrCode,
    expiresAt: intent.expiresAt,
    createdAt: intent.createdAt,
  };
}

export function invoiceToApi(invoice) {
  if (!invoice) return null;
  return {
    id: invoice.id,
    saleId: invoice.saleId,
    invoiceNumber: invoice.invoiceNumber,
    issuedAt: invoice.issuedAt,
    totalAmount: fromCents(invoice.totalCents),
  };
}

import { env } from '../config/env.js';
import { withTransaction } from '../config/db.js';
import { ConflictError, NotFoundError, ValidationError } from '../errors/AppError.js';
import { SALE_STATUS } from '../constants/saleStatus.js';
import { PAYMENT_METHOD } from '../constants/paymentMethod.js';
import { PAYMENT_STATUS, SALE_PAYMENT_STATUS } from '../constants/paymentStatus.js';
import { fromCents } from '../utils/money.js';
import * as SaleModel from '../models/sale.model.js';
import * as SaleDetailModel from '../models/saleDetail.model.js';
import * as PaymentModel from '../models/payment.model.js';
import * as InvoiceModel from '../models/invoice.model.js';
import * as payosClient from '../clients/payos.client.js';
import { settleSaleInTransaction } from './payment.service.js';

/**
 * Sinh orderCode số nguyên dương duy nhất (< Number.MAX_SAFE_INTEGER) cho payOS.
 */
export function generateOrderCode(saleId) {
  const epochSec = Math.floor(Date.now() / 1000);
  const saleSuffix = String(saleId % 1000).padStart(3, '0');
  const randomSuffix = String(Math.floor(Math.random() * 100)).padStart(2, '0');
  return Number(`${epochSec}${saleSuffix}${randomSuffix}`);
}

/**
 * Tạo link thanh toán online payOS (VietQR) cho phiếu bán.
 */
export async function createPayosPayment({ saleId, userId, payload, idempotencyKey }) {
  if (idempotencyKey) {
    const existing = await PaymentModel.findByIdempotencyKey(idempotencyKey);
    if (existing) {
      const sale = await SaleModel.findById(existing.saleId);
      const invoice = await InvoiceModel.findBySaleId(existing.saleId);
      const payos = existing.transactionReference
        ? await payosClient.getPaymentLink(Number(existing.transactionReference)).catch(() => null)
        : null;
      return { payment: existing, sale, invoice, payos, idempotent: true };
    }
  }

  const sale = await SaleModel.findById(saleId);
  if (!sale) {
    throw new NotFoundError(`Không tìm thấy phiếu bán id = ${saleId}.`);
  }

  if (sale.status === SALE_STATUS.CANCELLED) {
    throw new ConflictError('Phiếu bán đã bị hủy, không thể tạo thanh toán.', {
      code: 'INVALID_STATE',
    });
  }

  if (sale.status === SALE_STATUS.COMPLETED) {
    throw new ConflictError('Phiếu bán đã hoàn tất thanh toán.', { code: 'INVALID_STATE' });
  }

  const paidCents = await PaymentModel.sumPaidCents(saleId);
  const dueCents = sale.totalCents - paidCents;

  if (dueCents <= 0) {
    throw new ConflictError('Phiếu bán đã được thanh toán đủ.', { code: 'INVALID_STATE' });
  }

  const amountCents = payload.amountCents ?? dueCents;
  if (amountCents > dueCents) {
    throw new ConflictError(
      `Số tiền thanh toán vượt quá số còn phải trả (còn ${fromCents(dueCents)}).`,
      { code: 'PAYMENT_EXCEEDS_DUE', details: { dueAmount: fromCents(dueCents) } },
    );
  }

  if (amountCents % 100 !== 0) {
    throw new ValidationError('payOS chỉ hỗ trợ số tiền nguyên VND (không có phần thập phân).', {
      field: 'amount',
    });
  }

  const amountVnd = Math.round(amountCents / 100);
  const orderCode = generateOrderCode(saleId);
  const description = (payload.description ?? `Thanh toan don #${saleId}`).slice(0, 25);

  let items;
  if (amountCents === sale.totalCents && sale.discountCents === 0) {
    const details = await SaleDetailModel.findBySaleId(saleId);
    const allWholeVnd = details.every((d) => d.unitPriceCents % 100 === 0);
    if (details.length > 0 && allWholeVnd) {
      items = details.map((d) => ({
        name: (d.medicineName ?? `Thuoc #${d.medicineId}`).slice(0, 100),
        quantity: d.quantity,
        price: Math.round(d.unitPriceCents / 100),
        ...(d.unitName ? { unit: d.unitName } : {}),
      }));
    }
  }

  const linkResponse = await payosClient.createPaymentLink({
    orderCode,
    amount: amountVnd,
    description,
    returnUrl: payload.returnUrl ?? env.payos.returnUrl,
    cancelUrl: payload.cancelUrl ?? env.payos.cancelUrl,
    ...(items ? { items } : {}),
    ...(payload.expiredAt ? { expiredAt: payload.expiredAt } : {}),
  });

  try {
    const payment = await PaymentModel.create({
      saleId,
      method: PAYMENT_METHOD.BANK_TRANSFER,
      amountCents,
      paymentStatus: PAYMENT_STATUS.PENDING,
      transactionReference: String(orderCode),
      idempotencyKey,
      createdBy: userId,
    });

    return { payment, sale, invoice: null, payos: linkResponse, idempotent: false };
  } catch (error) {
    await payosClient.cancelPaymentLink(orderCode, 'Rollback DB error').catch(() => {});

    if (error?.code === '23505' && idempotencyKey) {
      const existing = await PaymentModel.findByIdempotencyKey(idempotencyKey);
      if (existing) {
        const existingSale = await SaleModel.findById(existing.saleId);
        const invoice = await InvoiceModel.findBySaleId(existing.saleId);
        return { payment: existing, sale: existingSale, invoice, payos: null, idempotent: true };
      }
    }
    throw error;
  }
}

/**
 * Hoàn tất bản ghi payment PENDING từ payOS trong transaction (dùng chung cho webhook & sync).
 */
export async function completePayosPaymentByOrderCode({
  orderCode,
  verifiedAmountVnd,
  paidAt = new Date(),
}) {
  return withTransaction(async (client) => {
    const payment = await PaymentModel.findByTransactionReference(String(orderCode), client);
    if (!payment) {
      return { found: false };
    }

    const sale = await SaleModel.findByIdForUpdate(payment.saleId, client);
    if (!sale) {
      throw new NotFoundError(`Không tìm thấy phiếu bán id = ${payment.saleId}.`);
    }

    if (payment.paymentStatus === PAYMENT_STATUS.PAID) {
      const invoice = await InvoiceModel.findBySaleId(sale.id, client);
      return { found: true, alreadyProcessed: true, payment, sale, invoice };
    }

    if (payment.paymentStatus !== PAYMENT_STATUS.PENDING) {
      return { found: true, alreadyProcessed: true, payment, sale, invoice: null };
    }

    if (verifiedAmountVnd !== undefined && Math.round(payment.amountCents / 100) !== verifiedAmountVnd) {
      throw new ConflictError('Số tiền thanh toán payOS không khớp với giao dịch.', {
        code: 'AMOUNT_MISMATCH',
        details: {
          expected: fromCents(payment.amountCents),
          received: verifiedAmountVnd,
        },
      });
    }

    if (sale.status === SALE_STATUS.CANCELLED) {
      const failedPayment = await PaymentModel.markStatus(payment.id, PAYMENT_STATUS.FAILED, client);
      return { found: true, alreadyProcessed: false, payment: failedPayment, sale, invoice: null };
    }

    if (sale.status === SALE_STATUS.COMPLETED) {
      throw new ConflictError('Phiếu bán đã hoàn tất trước đó.', { code: 'INVALID_STATE' });
    }

    const updatedPayment = await PaymentModel.markPaid(payment.id, paidAt, client);
    const totalPaidCents = await PaymentModel.sumPaidCents(sale.id, client);

    if (totalPaidCents >= sale.totalCents) {
      const settled = await settleSaleInTransaction(sale, payment.createdBy, client);
      return {
        found: true,
        alreadyProcessed: false,
        payment: updatedPayment,
        sale: settled.sale,
        invoice: settled.invoice,
      };
    }

    const updatedSale = await SaleModel.updateAfterPayment(
      sale.id,
      {
        status: SALE_STATUS.PENDING,
        paymentStatus: SALE_PAYMENT_STATUS.PARTIAL,
      },
      client,
    );

    return {
      found: true,
      alreadyProcessed: false,
      payment: updatedPayment,
      sale: updatedSale,
      invoice: null,
    };
  });
}

/**
 * Xử lý webhook từ payOS (xác thực chữ ký → cập nhật payment → trừ kho & xuất hóa đơn nếu đủ).
 */
export async function handlePayosWebhook(webhookBody) {
  const verifiedData = await payosClient.verifyWebhook(webhookBody);

  if (verifiedData.code !== '00' || webhookBody?.success === false) {
    const existing = await PaymentModel.findByTransactionReference(String(verifiedData.orderCode));
    if (existing && existing.paymentStatus === PAYMENT_STATUS.PENDING) {
      await PaymentModel.markStatus(existing.id, PAYMENT_STATUS.FAILED);
    }
    return {
      success: true,
      status: 'FAILED',
      orderCode: verifiedData.orderCode,
    };
  }

  const result = await completePayosPaymentByOrderCode({
    orderCode: verifiedData.orderCode,
    verifiedAmountVnd: verifiedData.amount,
  });

  if (!result.found) {
    return {
      success: true,
      ignored: true,
      orderCode: verifiedData.orderCode,
    };
  }

  return {
    success: true,
    alreadyProcessed: result.alreadyProcessed,
    orderCode: verifiedData.orderCode,
    paymentId: result.payment.id,
    saleId: result.sale.id,
    saleStatus: result.sale.status,
  };
}

/**
 * Đồng bộ trạng thái link thanh toán payOS (hữu ích khi dev local không nhận được webhook).
 */
export async function syncPayosPaymentStatus({ saleId, orderCode }) {
  const payment = await PaymentModel.findByTransactionReference(String(orderCode));
  if (!payment || payment.saleId !== saleId) {
    throw new NotFoundError(
      `Không tìm thấy giao dịch payOS orderCode = ${orderCode} cho phiếu bán id = ${saleId}.`,
    );
  }

  const linkInfo = await payosClient.getPaymentLink(orderCode);

  if (linkInfo.status === 'PAID' && payment.paymentStatus === PAYMENT_STATUS.PENDING) {
    const result = await completePayosPaymentByOrderCode({
      orderCode,
      verifiedAmountVnd: linkInfo.amountPaid || linkInfo.amount,
    });
    return {
      payment: result.payment,
      sale: result.sale,
      invoice: result.invoice,
      payos: linkInfo,
    };
  }

  if (
    ['CANCELLED', 'EXPIRED', 'FAILED'].includes(linkInfo.status) &&
    payment.paymentStatus === PAYMENT_STATUS.PENDING
  ) {
    const updatedPayment = await PaymentModel.markStatus(payment.id, PAYMENT_STATUS.FAILED);
    const sale = await SaleModel.findById(saleId);
    return { payment: updatedPayment, sale, invoice: null, payos: linkInfo };
  }

  const sale = await SaleModel.findById(saleId);
  const invoice = await InvoiceModel.findBySaleId(saleId);
  return { payment, sale, invoice, payos: linkInfo };
}

/**
 * Hủy link thanh toán payOS đang chờ.
 */
export async function cancelPayosPayment({ saleId, orderCode, reason }) {
  const payment = await PaymentModel.findByTransactionReference(String(orderCode));
  if (!payment || payment.saleId !== saleId) {
    throw new NotFoundError(
      `Không tìm thấy giao dịch payOS orderCode = ${orderCode} cho phiếu bán id = ${saleId}.`,
    );
  }

  if (payment.paymentStatus === PAYMENT_STATUS.PAID) {
    throw new ConflictError('Giao dịch payOS đã thanh toán, không thể hủy.', {
      code: 'INVALID_STATE',
    });
  }

  let linkInfo = null;
  if (payment.paymentStatus === PAYMENT_STATUS.PENDING) {
    linkInfo = await payosClient.cancelPaymentLink(orderCode, reason);
    const updatedPayment = await PaymentModel.markStatus(payment.id, PAYMENT_STATUS.FAILED);
    return { payment: updatedPayment, payos: linkInfo };
  }

  return { payment, payos: linkInfo };
}

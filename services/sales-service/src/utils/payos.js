import { ValidationError } from '../errors/AppError.js';
import { fromCents } from './money.js';

/** PayOS giới hạn description 25 ký tự và nên dùng ASCII. */
export const PAYOS_DESCRIPTION_MAX_LENGTH = 25;

/**
 * Mô tả đơn gửi PayOS, không dấu tiếng Việt.
 * @param {number} saleId
 * @returns {string}
 */
export function buildPayosDescription(saleId) {
  return `Thanh toan don ${saleId}`.slice(0, PAYOS_DESCRIPTION_MAX_LENGTH);
}

/**
 * PayOS nhận amount là số nguyên VND. API nội bộ dùng cent nên phải chia hết cho 100.
 * @param {number} amountCents
 * @param {number} [minAmountVnd]
 * @returns {number} số tiền VND nguyên
 */
export function assertPayosAmount(amountCents, minAmountVnd = 1000) {
  const amountVnd = fromCents(amountCents);

  if (!Number.isInteger(amountVnd)) {
    throw new ValidationError('PayOS chỉ hỗ trợ số tiền VND nguyên (không có phần lẻ).', {
      field: 'amount',
    });
  }

  if (amountVnd < minAmountVnd) {
    throw new ValidationError(`Số tiền thanh toán PayOS tối thiểu là ${minAmountVnd} VND.`, {
      field: 'amount',
    });
  }

  return amountVnd;
}

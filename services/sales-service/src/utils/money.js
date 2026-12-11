import { ValidationError } from '../errors/AppError.js';

/**
 * Tiền được lưu dạng NUMERIC(12,2) theo docs/db-schema.md §3.
 * Để tránh sai số dấu phẩy động, toàn bộ phép tính thực hiện trên số nguyên "cent"
 * (đơn vị nhỏ nhất = 0,01) rồi mới chuyển lại thành chuỗi khi ghi DB.
 */

/** Giá trị lớn nhất biểu diễn được bởi NUMERIC(12,2): 9.999.999.999,99. */
export const MAX_CENTS = 999_999_999_999;

const NUMERIC_PATTERN = /^-?\d+(\.\d{1,2})?$/;

/**
 * Chuyển tiền đầu vào (number hoặc string thập phân) sang số nguyên cent.
 * @param {number|string} value
 * @param {string} [field] tên trường dùng cho thông báo lỗi
 * @returns {number} số nguyên cent
 */
export function toCents(value, field = 'amount') {
  if (value === null || value === undefined || value === '') {
    throw new ValidationError(`Thiếu giá trị "${field}".`, { field });
  }

  if (typeof value !== 'number' && typeof value !== 'string') {
    throw new ValidationError(`"${field}" phải là số.`, { field });
  }

  let numeric;
  if (typeof value === 'number') {
    numeric = value;
  } else {
    const text = value.trim();
    if (!NUMERIC_PATTERN.test(text)) {
      throw new ValidationError(
        `"${field}" phải là số hợp lệ với tối đa 2 chữ số thập phân.`,
        { field },
      );
    }
    numeric = Number(text);
  }

  if (!Number.isFinite(numeric)) {
    throw new ValidationError(`"${field}" phải là số hữu hạn.`, { field });
  }

  const cents = Math.round(numeric * 100);
  if (Math.abs(numeric * 100 - cents) > 1e-6) {
    throw new ValidationError(`"${field}" chỉ cho phép tối đa 2 chữ số thập phân.`, { field });
  }

  if (Math.abs(cents) > MAX_CENTS) {
    throw new ValidationError(`"${field}" vượt quá giới hạn NUMERIC(12,2).`, { field });
  }

  return cents;
}

/**
 * Chuyển số nguyên cent về number để trả JSON.
 * @param {number} cents
 * @returns {number}
 */
export function fromCents(cents) {
  return Number((cents / 100).toFixed(2));
}

/**
 * Chuyển số nguyên cent về chuỗi thập phân để ghi vào cột NUMERIC(12,2).
 * @param {number} cents
 * @returns {string}
 */
export function toDbAmount(cents) {
  return (cents / 100).toFixed(2);
}

/**
 * Đọc giá trị NUMERIC(12,2) từ PostgreSQL (pg trả về string) thành cent.
 * @param {string|number|null|undefined} value
 * @returns {number}
 */
export function parseDbAmount(value) {
  if (value === null || value === undefined) return 0;
  return toCents(typeof value === 'string' ? value : String(value), 'dbAmount');
}

/**
 * @param {...number} values
 * @returns {number} tổng cent
 */
export function sumCents(...values) {
  return values.reduce((total, value) => total + value, 0);
}

/**
 * @param {number} unitPriceCents
 * @param {number} quantity
 * @returns {number} thành tiền của một dòng (cent)
 */
export function lineTotalCents(unitPriceCents, quantity) {
  return unitPriceCents * quantity;
}

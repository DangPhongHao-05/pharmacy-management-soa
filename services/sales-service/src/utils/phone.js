import { ValidationError } from '../errors/AppError.js';

const VIETNAMESE_PHONE_PATTERN = /^0\d{9,10}$/;

/**
 * Chuẩn hoá số điện thoại Việt Nam: bỏ khoảng trắng/dấu chấm/gạch ngang/ngoặc,
 * đổi tiền tố +84 hoặc 84 (11-12 số) sang 0...
 * Trả về `null` nếu không hợp lệ.
 *
 * @param {unknown} raw
 * @returns {string | null}
 */
export function normalizeVietnamesePhone(raw) {
  if (raw === undefined || raw === null) return null;
  const cleaned = String(raw).trim().replace(/[\s.\-()]/g, '');
  if (!cleaned) return null;

  let normalized = cleaned;
  if (normalized.startsWith('+84')) {
    normalized = `0${normalized.slice(3)}`;
  } else if (normalized.startsWith('84') && (normalized.length === 11 || normalized.length === 12)) {
    normalized = `0${normalized.slice(2)}`;
  }

  return VIETNAMESE_PHONE_PATTERN.test(normalized) ? normalized : null;
}

/**
 * Kiểm tra và chuẩn hoá số điện thoại Việt Nam, ném ValidationError nếu sai.
 *
 * @param {unknown} value
 * @param {string} [field]
 * @returns {string}
 */
export function validatePhone(value, field = 'phone') {
  const normalized = normalizeVietnamesePhone(value);
  if (!normalized) {
    throw new ValidationError(`"${field}" phải là số điện thoại Việt Nam hợp lệ.`, { field });
  }
  return normalized;
}

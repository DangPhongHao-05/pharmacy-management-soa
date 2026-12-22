import { env } from '../config/env.js';

/**
 * Tính số điểm thưởng từ số tiền đơn hàng (đơn vị cent).
 * Mặc định: 10.000đ = 1 điểm (cấu hình qua LOYALTY_VND_PER_POINT).
 *
 * @param {number} amountCents
 * @param {number} [vndPerPoint]
 * @returns {number}
 */
export function calculateEarnedPoints(amountCents, vndPerPoint = env.loyaltyVndPerPoint) {
  if (!Number.isFinite(amountCents) || amountCents <= 0) return 0;
  if (!Number.isFinite(vndPerPoint) || vndPerPoint <= 0) return 0;

  const amountVnd = Math.floor(amountCents / 100);
  return Math.floor(amountVnd / vndPerPoint);
}

/**
 * Định dạng tiền VND để hiển thị trong tin nhắn Zalo (ví dụ: 295.000đ).
 *
 * @param {number} amountCents
 * @returns {string}
 */
export function formatVnd(amountCents) {
  const vnd = Math.round((Number(amountCents) || 0) / 100);
  return `${new Intl.NumberFormat('vi-VN').format(vnd)}đ`;
}

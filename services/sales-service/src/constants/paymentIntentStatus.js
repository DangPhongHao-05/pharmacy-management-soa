/**
 * Trạng thái của một ý định thanh toán online (bảng payment_intents).
 *
 * PENDING          — đã tạo link, chờ khách thanh toán.
 * PAID             — PayOS xác nhận và đơn đã được chốt (trừ kho + hóa đơn).
 * PAID_UNSETTLED   — tiền đã vào nhưng chưa chốt được đơn (hết tồn, phiếu đã hủy...).
 *                    Cần hoàn tiền/xử lý thủ công.
 * UNDERPAID        — webhook báo số tiền nhỏ hơn link.
 * CANCELLED        — huỷ chủ động (hết hạn hoặc khách đổi phương thức).
 * EXPIRED          — quá expires_at.
 * FAILED           — không tạo được link hoặc lỗi không thể xử lý.
 */
export const PAYMENT_INTENT_STATUS = Object.freeze({
  PENDING: 'PENDING',
  PAID: 'PAID',
  PAID_UNSETTLED: 'PAID_UNSETTLED',
  UNDERPAID: 'UNDERPAID',
  CANCELLED: 'CANCELLED',
  EXPIRED: 'EXPIRED',
  FAILED: 'FAILED',
});

export const PAYMENT_INTENT_STATUSES = Object.freeze(
  Object.values(PAYMENT_INTENT_STATUS),
);

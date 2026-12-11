/**
 * Trạng thái thanh toán của PHIẾU BÁN — cột `sales.payment_status`
 * (docs/srs.md §6.1 bảng Sales, thuộc tính PaymentStatus).
 *
 * Tách biệt với SaleStatus (PENDING / COMPLETED / CANCELLED) ở constants/saleStatus.js.
 */
export const SALE_PAYMENT_STATUS = Object.freeze({
  PENDING: 'PENDING',
  PARTIAL: 'PARTIAL',
  PAID: 'PAID',
  REFUNDED: 'REFUNDED',
});

export const SALE_PAYMENT_STATUSES = Object.freeze(Object.values(SALE_PAYMENT_STATUS));

/**
 * Trạng thái của MỘT LẦN THANH TOÁN — cột `payments.payment_status`
 * (docs/srs.md §6.1 bảng Payments, thuộc tính PaymentStatus).
 */
export const PAYMENT_STATUS = Object.freeze({
  PENDING: 'PENDING',
  PAID: 'PAID',
  FAILED: 'FAILED',
  REFUNDED: 'REFUNDED',
});

export const PAYMENT_STATUSES = Object.freeze(Object.values(PAYMENT_STATUS));

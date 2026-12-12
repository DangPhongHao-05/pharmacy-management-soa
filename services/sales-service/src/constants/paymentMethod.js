/**
 * Phương thức thanh toán — cột `payments.payment_method`
 * (docs/srs.md §6.1 bảng Payments, thuộc tính PaymentMethod).
 */
export const PAYMENT_METHOD = Object.freeze({
  CASH: 'CASH',
  BANK_TRANSFER: 'BANK_TRANSFER',
  CARD: 'CARD',
  E_WALLET: 'E_WALLET',
  // Thanh toán online qua cổng PayOS (chỉ ghi nhận qua webhook, không nhập tay).
  PAYOS: 'PAYOS',
});

export const PAYMENT_METHODS = Object.freeze(Object.values(PAYMENT_METHOD));

/**
 * Chỉ thanh toán tiền mặt mới được để trống `transaction_reference`
 * (docs/srs.md §6.1: "TransactionReference có thể NULL nếu thanh toán tiền mặt").
 */
export const METHODS_REQUIRING_REFERENCE = Object.freeze(
  PAYMENT_METHODS.filter((method) => method !== PAYMENT_METHOD.CASH),
);

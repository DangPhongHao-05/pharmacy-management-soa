/**
 * Loại giao dịch điểm thưởng — khớp CHECK constraint bảng point_transactions.
 */
export const POINT_TRANSACTION_TYPE = Object.freeze({
  EARN: 'EARN',
  REDEEM: 'REDEEM',
  ADJUST: 'ADJUST',
});

export const POINT_TRANSACTION_TYPES = Object.freeze(
  Object.values(POINT_TRANSACTION_TYPE),
);

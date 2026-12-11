/** Allowed values of the sales.status check constraint. */
export const SALE_STATUS = Object.freeze({
  PENDING: 'PENDING',
  COMPLETED: 'COMPLETED',
  CANCELLED: 'CANCELLED',
});

export const SALE_STATUSES = Object.freeze(Object.values(SALE_STATUS));

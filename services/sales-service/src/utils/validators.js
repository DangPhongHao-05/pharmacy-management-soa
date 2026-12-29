import { ValidationError } from '../errors/AppError.js';
import { toCents } from './money.js';
import { normalizeVietnamesePhone, validatePhone } from './phone.js';
import { PAYMENT_METHOD, PAYMENT_METHODS, METHODS_REQUIRING_REFERENCE } from '../constants/paymentMethod.js';
import { SALE_STATUSES } from '../constants/saleStatus.js';
import { SALE_PAYMENT_STATUSES } from '../constants/paymentStatus.js';

/** Giới hạn số dòng trên một phiếu bán (bảo vệ payload). */
export const MAX_ITEMS_PER_SALE = 50;

const INTEGER_PATTERN = /^\d+$/;
const SIGNED_INTEGER_PATTERN = /^-?\d+$/;
const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const IDEMPOTENCY_KEY_PATTERN = /^[A-Za-z0-9._:-]{1,80}$/;

/**
 * Validate UUID (dùng cho id bảng customers / point_transactions).
 * @param {unknown} value
 * @param {string} [field]
 * @returns {string}
 */
export function validateUuid(value, field = 'id') {
  const text = String(value ?? '').trim();
  if (!UUID_PATTERN.test(text)) {
    throw new ValidationError(`"${field}" phải là UUID hợp lệ.`, { field });
  }
  return text.toLowerCase();
}

/**
 * Số nguyên dương (dùng cho id, quantity, conversionFactor...).
 * @param {unknown} value
 * @param {string} [field]
 * @returns {number}
 */
export function validateId(value, field = 'id') {
  const text = String(value ?? '').trim();
  if (!INTEGER_PATTERN.test(text)) {
    throw new ValidationError(`"${field}" phải là số nguyên dương.`, { field });
  }
  const parsed = Number(text);
  if (!Number.isSafeInteger(parsed) || parsed <= 0) {
    throw new ValidationError(`"${field}" phải là số nguyên dương.`, { field });
  }
  return parsed;
}

/**
 * Chuỗi tuỳ chọn, tự cắt khoảng trắng; rỗng/không có → null.
 * @param {unknown} value
 * @param {string} field
 * @param {number} maxLength
 * @returns {string|null}
 */
export function optionalText(value, field, maxLength) {
  if (value === undefined || value === null) return null;
  const text = String(value).trim();
  if (text === '') return null;
  if (text.length > maxLength) {
    throw new ValidationError(`"${field}" tối đa ${maxLength} ký tự.`, { field });
  }
  return text;
}

/** Ngày dạng YYYY-MM-DD không kèm giờ/múi giờ. */
const DATE_ONLY_PATTERN = /^\d{4}-\d{2}-\d{2}$/;

/** Asia/Saigon không có DST, luôn là UTC+7. */
const SAIGON_OFFSET = '+07:00';

/**
 * Parse ngày lọc. Chuỗi chỉ có ngày được hiểu là ngày nghiệp vụ tại Việt Nam:
 * `fromDate` = 00:00:00.000+07:00, `toDate` = 23:59:59.999+07:00.
 * Nhờ vậy `toDate=YYYY-MM-DD` bao trùm hết ngày, không bị cắt ở 00:00 UTC.
 * @param {unknown} value
 * @param {string} field
 * @param {{ endOfDay?: boolean }} [options]
 * @returns {Date|null}
 */
function parseOptionalDate(value, field, { endOfDay = false } = {}) {
  if (value === undefined || value === null || value === '') return null;

  const text = String(value).trim();
  const parsed = DATE_ONLY_PATTERN.test(text)
    ? new Date(`${text}T${endOfDay ? '23:59:59.999' : '00:00:00.000'}${SAIGON_OFFSET}`)
    : new Date(text);

  if (Number.isNaN(parsed.getTime())) {
    throw new ValidationError(`"${field}" phải là ngày hợp lệ (ISO 8601).`, { field });
  }
  return parsed;
}

/**
 * Kiểm tra một dòng bán — srs §6.1 bảng SaleItems.
 * `quantity` là số lượng theo ĐƠN VỊ BÁN, `quantityBase` theo đơn vị cơ sở (srs §6.3).
 * @param {object} raw
 * @param {number} index
 */
function validateSaleItem(raw, index) {
  const prefix = `items[${index}]`;

  if (!raw || typeof raw !== 'object' || Array.isArray(raw)) {
    throw new ValidationError(`"${prefix}" phải là object.`, { field: prefix });
  }

  const medicineId = validateId(raw.medicineId, `${prefix}.medicineId`);
  const batchId = validateId(raw.batchId, `${prefix}.batchId`);
  const quantity = validateId(raw.quantity, `${prefix}.quantity`);

  const conversionFactor =
    raw.conversionFactor === undefined || raw.conversionFactor === null || raw.conversionFactor === ''
      ? 1
      : validateId(raw.conversionFactor, `${prefix}.conversionFactor`);

  const medicineUnitId =
    raw.medicineUnitId === undefined || raw.medicineUnitId === null || raw.medicineUnitId === ''
      ? null
      : validateId(raw.medicineUnitId, `${prefix}.medicineUnitId`);

  const unitPriceCents = toCents(raw.unitPrice, `${prefix}.unitPrice`);
  if (unitPriceCents < 0) {
    throw new ValidationError(`"${prefix}.unitPrice" không được âm.`, { field: `${prefix}.unitPrice` });
  }

  const quantityBase = quantity * conversionFactor;
  if (!Number.isSafeInteger(quantityBase) || quantityBase <= 0) {
    throw new ValidationError(`"${prefix}" quy đổi ra số lượng cơ sở không hợp lệ.`, { field: prefix });
  }

  return {
    medicineId,
    batchId,
    medicineName: optionalText(raw.medicineName, `${prefix}.medicineName`, 200),
    medicineUnitId,
    unitName: optionalText(raw.unitName, `${prefix}.unitName`, 30),
    conversionFactor,
    quantity,
    quantityBase,
    unitPriceCents,
  };
}

/**
 * Body của POST /api/sales.
 * @param {object} body
 */
export function validateCreateSalePayload(body) {
  if (!body || typeof body !== 'object' || Array.isArray(body)) {
    throw new ValidationError('Body phải là JSON object.');
  }

  if (!Array.isArray(body.items) || body.items.length === 0) {
    throw new ValidationError('"items" phải là mảng có ít nhất 1 dòng.', { field: 'items' });
  }

  if (body.items.length > MAX_ITEMS_PER_SALE) {
    throw new ValidationError(`"items" tối đa ${MAX_ITEMS_PER_SALE} dòng.`, { field: 'items' });
  }

  const items = body.items.map((raw, index) => validateSaleItem(raw, index));

  const discountCents =
    body.discountAmount === undefined || body.discountAmount === null || body.discountAmount === ''
      ? 0
      : toCents(body.discountAmount, 'discountAmount');

  if (discountCents < 0) {
    throw new ValidationError('"discountAmount" không được âm.', { field: 'discountAmount' });
  }

  const hasCustomerPhone =
    body.customerPhone !== undefined &&
    body.customerPhone !== null &&
    String(body.customerPhone).trim() !== '';
  const customerPhone = hasCustomerPhone
    ? validatePhone(body.customerPhone, 'customerPhone')
    : null;
  const customerName = optionalText(body.customerName, 'customerName', 150);

  let redeemPoints = 0;
  if (body.redeemPoints !== undefined && body.redeemPoints !== null && body.redeemPoints !== '') {
    const rawRedeem = String(body.redeemPoints).trim();
    if (!INTEGER_PATTERN.test(rawRedeem)) {
      throw new ValidationError('"redeemPoints" phải là số nguyên không âm.', { field: 'redeemPoints' });
    }
    const parsedRedeem = Number(rawRedeem);
    if (!Number.isSafeInteger(parsedRedeem) || parsedRedeem < 0) {
      throw new ValidationError('"redeemPoints" phải là số nguyên không âm.', { field: 'redeemPoints' });
    }
    redeemPoints = parsedRedeem;
  }

  if (redeemPoints > 0 && !customerPhone) {
    throw new ValidationError('Cần cung cấp "customerPhone" để đổi điểm tích lũy.', {
      field: 'customerPhone',
    });
  }

  return { items, discountCents, customerPhone, customerName, redeemPoints };
}

/**
 * Body của POST /api/sales/:id/payments.
 * @param {object} body
 */
export function validatePaymentPayload(body) {
  if (!body || typeof body !== 'object' || Array.isArray(body)) {
    throw new ValidationError('Body phải là JSON object.');
  }

  const method = String(body.method ?? '').trim().toUpperCase();
  if (!PAYMENT_METHODS.includes(method)) {
    throw new ValidationError(`"method" phải là một trong: ${PAYMENT_METHODS.join(', ')}.`, {
      field: 'method',
    });
  }

  if (method === PAYMENT_METHOD.PAYOS) {
    throw new ValidationError(
      'Phương thức PAYOS chỉ dùng qua API tạo link PayOS (/payments/payos).',
      { field: 'method' },
    );
  }

  const amountCents = toCents(body.amount, 'amount');
  if (amountCents <= 0) {
    throw new ValidationError('"amount" phải lớn hơn 0.', { field: 'amount' });
  }

  const transactionReference = optionalText(body.transactionReference, 'transactionReference', 120);
  if (METHODS_REQUIRING_REFERENCE.includes(method) && !transactionReference) {
    throw new ValidationError(
      `"transactionReference" bắt buộc khi thanh toán bằng ${method}.`,
      { field: 'transactionReference' },
    );
  }

  let cashReceivedCents = null;
  let changeCents = null;

  const hasCashReceived =
    body.cashReceived !== undefined && body.cashReceived !== null && body.cashReceived !== '';

  if (hasCashReceived && method !== PAYMENT_METHOD.CASH) {
    throw new ValidationError('"cashReceived" chỉ áp dụng cho thanh toán tiền mặt.', {
      field: 'cashReceived',
    });
  }

  if (hasCashReceived) {
    cashReceivedCents = toCents(body.cashReceived, 'cashReceived');
    if (cashReceivedCents < amountCents) {
      throw new ValidationError('"cashReceived" phải lớn hơn hoặc bằng "amount".', {
        field: 'cashReceived',
      });
    }
    changeCents = cashReceivedCents - amountCents;
  }

  return {
    method,
    amountCents,
    transactionReference,
    cashReceivedCents,
    changeCents,
    idempotencyKey: null,
  };
}

/**
 * Idempotency-Key lấy từ header hoặc body.
 * @param {string|undefined} headerValue
 * @param {unknown} bodyValue
 * @returns {string|null}
 */
export function validateIdempotencyKey(headerValue, bodyValue) {
  const raw = headerValue ?? bodyValue;
  if (raw === undefined || raw === null || raw === '') return null;

  const text = String(raw).trim();
  if (!IDEMPOTENCY_KEY_PATTERN.test(text)) {
    throw new ValidationError(
      'Idempotency-Key chỉ gồm chữ, số và các ký tự . _ : - (tối đa 80 ký tự).',
      { field: 'idempotencyKey' },
    );
  }
  return text;
}

/**
 * Query của GET /api/sales.
 * @param {object} query
 */
export function validateListQuery(query = {}) {
  const limitRaw = query.limit === undefined || query.limit === '' ? 20 : validateId(query.limit, 'limit');
  const offsetRaw = query.offset === undefined || query.offset === '' ? 0 : query.offset;

  const offsetText = String(offsetRaw).trim();
  if (!/^\d+$/.test(offsetText)) {
    throw new ValidationError('"offset" phải là số nguyên không âm.', { field: 'offset' });
  }

  const status = optionalText(query.status, 'status', 20);
  if (status && !SALE_STATUSES.includes(status)) {
    throw new ValidationError(`"status" phải là một trong: ${SALE_STATUSES.join(', ')}.`, {
      field: 'status',
    });
  }

  const paymentStatus = optionalText(query.paymentStatus, 'paymentStatus', 20);
  if (paymentStatus && !SALE_PAYMENT_STATUSES.includes(paymentStatus)) {
    throw new ValidationError(
      `"paymentStatus" phải là một trong: ${SALE_PAYMENT_STATUSES.join(', ')}.`,
      { field: 'paymentStatus' },
    );
  }

  return {
    limit: Math.min(limitRaw, 100),
    offset: Number(offsetText),
    status,
    paymentStatus,
    creatorUserId:
      query.creatorUserId === undefined || query.creatorUserId === ''
        ? null
        : validateId(query.creatorUserId, 'creatorUserId'),
    fromDate: parseOptionalDate(query.fromDate, 'fromDate'),
    toDate: parseOptionalDate(query.toDate, 'toDate', { endOfDay: true }),
  };
}

function validateOptionalHttpUrl(value, field) {
  if (value === undefined || value === null || value === '') return null;
  const text = String(value).trim();
  let parsed;
  try {
    parsed = new URL(text);
  } catch {
    throw new ValidationError(`"${field}" phải là URL hợp lệ.`, { field });
  }
  if (!['http:', 'https:'].includes(parsed.protocol)) {
    throw new ValidationError(`"${field}" phải dùng giao thức http hoặc https.`, { field });
  }
  return text;
}

/**
 * Body của POST /api/sales/:saleId/payments/payos.
 * @param {unknown} body
 */
export function validatePayosCreatePayload(body = {}) {
  const payload = body === undefined || body === null ? {} : body;
  if (typeof payload !== 'object' || Array.isArray(payload)) {
    throw new ValidationError('Body phải là JSON object.');
  }

  let amountCents = null;
  if (payload.amount !== undefined && payload.amount !== null && payload.amount !== '') {
    amountCents = toCents(payload.amount, 'amount');
    if (amountCents <= 0) {
      throw new ValidationError('"amount" phải lớn hơn 0.', { field: 'amount' });
    }
    if (amountCents % 100 !== 0) {
      throw new ValidationError('payOS chỉ hỗ trợ số tiền nguyên VND (không có phần thập phân).', {
        field: 'amount',
      });
    }
  }

  const description = optionalText(payload.description, 'description', 25);
  const returnUrl = validateOptionalHttpUrl(payload.returnUrl, 'returnUrl');
  const cancelUrl = validateOptionalHttpUrl(payload.cancelUrl, 'cancelUrl');

  let expiredAt = null;
  if (payload.expiredAt !== undefined && payload.expiredAt !== null && payload.expiredAt !== '') {
    expiredAt = validateId(payload.expiredAt, 'expiredAt');
  }

  return {
    amountCents,
    description,
    returnUrl,
    cancelUrl,
    expiredAt,
  };
}

/**
 * Validate orderCode của payOS (số nguyên dương).
 * @param {unknown} value
 */
export function validateOrderCode(value) {
  return validateId(value, 'orderCode');
}

/**
 * Body của POST /api/customers.
 * @param {unknown} body
 */
export function validateCreateCustomerPayload(body) {
  if (!body || typeof body !== 'object' || Array.isArray(body)) {
    throw new ValidationError('Body phải là JSON object.');
  }

  return {
    phone: validatePhone(body.phone, 'phone'),
    fullName: optionalText(body.fullName, 'fullName', 150),
  };
}

/**
 * Query phân trang cơ bản (limit, offset).
 * @param {object} query
 */
export function validatePaginationQuery(query = {}) {
  const limitRaw = query.limit === undefined || query.limit === '' ? 20 : validateId(query.limit, 'limit');
  const offsetRaw = query.offset === undefined || query.offset === '' ? 0 : query.offset;

  const offsetText = String(offsetRaw).trim();
  if (!INTEGER_PATTERN.test(offsetText)) {
    throw new ValidationError('"offset" phải là số nguyên không âm.', { field: 'offset' });
  }

  return {
    limit: Math.min(limitRaw, 100),
    offset: Number(offsetText),
  };
}

/**
 * Query của GET /api/customers.
 * @param {object} query
 */
export function validateCustomerListQuery(query = {}) {
  const { limit, offset } = validatePaginationQuery(query);
  const rawPhone = optionalText(query.phone, 'phone', 30);
  const phone = rawPhone ? (normalizeVietnamesePhone(rawPhone) ?? validatePhone(rawPhone, 'phone')) : null;
  const search = optionalText(query.search, 'search', 100);

  return { limit, offset, phone, search };
}

/**
 * Body của POST /api/customers/:customerId/points/redeem.
 * @param {unknown} body
 */
export function validateRedeemPointsPayload(body) {
  if (!body || typeof body !== 'object' || Array.isArray(body)) {
    throw new ValidationError('Body phải là JSON object.');
  }

  const points = validateId(body.points, 'points');

  let saleId = null;
  if (body.saleId !== undefined && body.saleId !== null && String(body.saleId).trim() !== '') {
    const rawSaleId = String(body.saleId).trim();
    if (INTEGER_PATTERN.test(rawSaleId)) {
      saleId = String(validateId(rawSaleId, 'saleId'));
    } else if (rawSaleId.length <= 100) {
      saleId = rawSaleId;
    } else {
      throw new ValidationError('"saleId" tối đa 100 ký tự.', { field: 'saleId' });
    }
  }

  const note = optionalText(body.note, 'note', 500);
  return { points, saleId, note };
}

/**
 * Body của POST /api/customers/:customerId/points/adjust.
 * @param {unknown} body
 */
export function validateAdjustPointsPayload(body) {
  if (!body || typeof body !== 'object' || Array.isArray(body)) {
    throw new ValidationError('Body phải là JSON object.');
  }

  const text = String(body.pointsChange ?? '').trim();
  if (!SIGNED_INTEGER_PATTERN.test(text)) {
    throw new ValidationError('"pointsChange" phải là số nguyên khác 0.', { field: 'pointsChange' });
  }
  const pointsChange = Number(text);
  if (!Number.isSafeInteger(pointsChange) || pointsChange === 0) {
    throw new ValidationError('"pointsChange" phải là số nguyên khác 0.', { field: 'pointsChange' });
  }

  const note = optionalText(body.note, 'note', 500);
  if (!note) {
    throw new ValidationError('"note" bắt buộc khi điều chỉnh điểm.', { field: 'note' });
  }

  return { pointsChange, note };
}

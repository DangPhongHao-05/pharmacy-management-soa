import test from 'node:test';
import assert from 'node:assert/strict';

import {
  validateId,
  validateUuid,
  validateCreateSalePayload,
  validatePaymentPayload,
  validateIdempotencyKey,
  validateListQuery,
  validateCreateCustomerPayload,
  validateRedeemPointsPayload,
  validateAdjustPointsPayload,
} from '../src/utils/validators.js';
import { ValidationError } from '../src/errors/AppError.js';

const validItem = () => ({
  medicineId: 12,
  batchId: 34,
  medicineName: 'Paracetamol 500mg',
  medicineUnitId: 5,
  unitName: 'vỉ',
  conversionFactor: 10,
  quantity: 2,
  unitPrice: 150000,
});

test('validateId: chỉ nhận số nguyên dương', () => {
  assert.equal(validateId(12), 12);
  assert.equal(validateId('12'), 12);
  assert.throws(() => validateId('12abc'), ValidationError);
  assert.throws(() => validateId('0'), ValidationError);
  assert.throws(() => validateId('-3'), ValidationError);
  assert.throws(() => validateId('1.5'), ValidationError);
});

test('validateCreateSalePayload: quy đổi đơn vị bán sang đơn vị cơ sở', () => {
  const payload = validateCreateSalePayload({ items: [validItem()], discountAmount: 5000 });

  assert.equal(payload.discountCents, 500000);
  assert.equal(payload.items[0].quantity, 2);
  assert.equal(payload.items[0].conversionFactor, 10);
  assert.equal(payload.items[0].quantityBase, 20);
  assert.equal(payload.items[0].unitPriceCents, 15000000);
  assert.equal(payload.items[0].medicineName, 'Paracetamol 500mg');
});

test('validateCreateSalePayload: mặc định bán theo đơn vị cơ sở (hệ số 1)', () => {
  const payload = validateCreateSalePayload({
    items: [{ medicineId: 1, batchId: 2, quantity: 3, unitPrice: 1000 }],
  });

  assert.equal(payload.discountCents, 0);
  assert.equal(payload.items[0].conversionFactor, 1);
  assert.equal(payload.items[0].quantityBase, 3);
  assert.equal(payload.items[0].medicineUnitId, null);
  assert.equal(payload.items[0].unitName, null);
});

test('validateCreateSalePayload: từ chối items rỗng, quá nhiều dòng, hệ số 0', () => {
  assert.throws(() => validateCreateSalePayload({ items: [] }), ValidationError);
  assert.throws(() => validateCreateSalePayload({}), ValidationError);
  assert.throws(
    () => validateCreateSalePayload({ items: Array.from({ length: 51 }, validItem) }),
    ValidationError,
  );
  assert.throws(
    () => validateCreateSalePayload({ items: [{ ...validItem(), conversionFactor: 0 }] }),
    ValidationError,
  );
});

test('validateCreateSalePayload: từ chối quantity/unitPrice không hợp lệ', () => {
  assert.throws(
    () => validateCreateSalePayload({ items: [{ ...validItem(), quantity: 0 }] }),
    ValidationError,
  );
  assert.throws(
    () => validateCreateSalePayload({ items: [{ ...validItem(), unitPrice: -1 }] }),
    ValidationError,
  );
  assert.throws(
    () => validateCreateSalePayload({ items: [validItem()], discountAmount: -1 }),
    ValidationError,
  );
});

test('validatePaymentPayload: tiền mặt được bỏ trống transactionReference', () => {
  const payload = validatePaymentPayload({
    method: 'cash',
    amount: 295000,
    cashReceived: 300000,
  });

  assert.equal(payload.method, 'CASH');
  assert.equal(payload.amountCents, 29500000);
  assert.equal(payload.transactionReference, null);
  assert.equal(payload.cashReceivedCents, 30000000);
  assert.equal(payload.changeCents, 500000);
});

test('validatePaymentPayload: chuyển khoản bắt buộc transactionReference', () => {
  assert.throws(
    () => validatePaymentPayload({ method: 'BANK_TRANSFER', amount: 100000 }),
    ValidationError,
  );

  const payload = validatePaymentPayload({
    method: 'BANK_TRANSFER',
    amount: 100000,
    transactionReference: 'FT20261209001',
  });
  assert.equal(payload.transactionReference, 'FT20261209001');
  assert.equal(payload.cashReceivedCents, null);
});

test('validatePaymentPayload: cashReceived chỉ dùng cho tiền mặt và không nhỏ hơn amount', () => {
  assert.throws(
    () =>
      validatePaymentPayload({
        method: 'CARD',
        amount: 100000,
        transactionReference: 'CARD-1',
        cashReceived: 200000,
      }),
    ValidationError,
  );

  assert.throws(
    () => validatePaymentPayload({ method: 'CASH', amount: 100000, cashReceived: 50000 }),
    ValidationError,
  );
});

test('validatePaymentPayload: từ chối phương thức lạ và amount <= 0', () => {
  assert.throws(() => validatePaymentPayload({ method: 'BITCOIN', amount: 1000 }), ValidationError);
  assert.throws(() => validatePaymentPayload({ method: 'CASH', amount: 0 }), ValidationError);
});

test('validatePaymentPayload: không cho nhập tay PAYOS (chỉ qua /payments/payos)', () => {
  assert.throws(
    () => validatePaymentPayload({ method: 'PAYOS', amount: 1000, transactionReference: 'X' }),
    ValidationError,
  );
});

test('validateIdempotencyKey: header hoặc body, giới hạn ký tự', () => {
  assert.equal(validateIdempotencyKey('pos-7-101-1', undefined), 'pos-7-101-1');
  assert.equal(validateIdempotencyKey(undefined, 'retry-1'), 'retry-1');
  assert.equal(validateIdempotencyKey(undefined, undefined), null);
  assert.throws(() => validateIdempotencyKey('có dấu cách', undefined), ValidationError);
});

test('validateListQuery: giá trị mặc định và lọc hợp lệ', () => {
  const defaults = validateListQuery({});
  assert.equal(defaults.limit, 20);
  assert.equal(defaults.offset, 0);
  assert.equal(defaults.status, null);
  assert.equal(defaults.paymentStatus, null);

  const filtered = validateListQuery({
    limit: '200',
    offset: '10',
    status: 'PENDING',
    paymentStatus: 'PAID',
    fromDate: '2026-12-01',
  });
  assert.equal(filtered.limit, 100);
  assert.equal(filtered.offset, 10);
  assert.equal(filtered.status, 'PENDING');
  assert.equal(filtered.paymentStatus, 'PAID');
  assert.equal(filtered.fromDate.toISOString(), '2026-11-30T17:00:00.000Z');
});

test('validateListQuery: biên ngày tính theo Asia/Saigon (+07:00)', () => {
  const onlyDate = validateListQuery({ fromDate: '2026-12-11', toDate: '2026-12-11' });

  // 00:00 ngày 11/12 giờ VN = 17:00 ngày 10/12 UTC
  assert.equal(onlyDate.fromDate.toISOString(), '2026-12-10T17:00:00.000Z');
  // 23:59:59.999 ngày 11/12 giờ VN = 16:59:59.999 ngày 11/12 UTC
  assert.equal(onlyDate.toDate.toISOString(), '2026-12-11T16:59:59.999Z');

  // Chuỗi có kèm giờ/offset được giữ nguyên nghĩa
  const explicit = validateListQuery({ fromDate: '2026-12-11T08:30:00+07:00' });
  assert.equal(explicit.fromDate.toISOString(), '2026-12-11T01:30:00.000Z');
});

test('validateListQuery: từ chối trạng thái lạ và ngày sai', () => {
  assert.throws(() => validateListQuery({ status: 'DONE' }), ValidationError);
  assert.throws(() => validateListQuery({ paymentStatus: 'DONE' }), ValidationError);
  assert.throws(() => validateListQuery({ fromDate: 'không-phải-ngày' }), ValidationError);
});

test('validateCreateSalePayload: chuẩn hoá customerPhone và customerName tuỳ chọn', () => {
  const payload = validateCreateSalePayload({
    items: [validItem()],
    customerPhone: '+84 901 234 567',
    customerName: '  Nguyễn Văn A  ',
  });
  assert.equal(payload.customerPhone, '0901234567');
  assert.equal(payload.customerName, 'Nguyễn Văn A');

  const withoutCustomer = validateCreateSalePayload({ items: [validItem()] });
  assert.equal(withoutCustomer.customerPhone, null);
  assert.equal(withoutCustomer.customerName, null);

  assert.throws(
    () => validateCreateSalePayload({ items: [validItem()], customerPhone: '12345' }),
    ValidationError,
  );

  // redeemPoints hợp lệ khi có customerPhone
  const withRedeem = validateCreateSalePayload({
    items: [validItem()],
    customerPhone: '0901234567',
    redeemPoints: 5,
  });
  assert.equal(withRedeem.redeemPoints, 5);

  // redeemPoints > 0 nhưng thiếu customerPhone => lỗi
  assert.throws(
    () => validateCreateSalePayload({ items: [validItem()], redeemPoints: 5 }),
    ValidationError,
  );
});

test('validateUuid: chỉ chấp nhận UUID hợp lệ', () => {
  const id = '550E8400-E29B-41D4-A716-446655440000';
  assert.equal(validateUuid(id, 'customerId'), id.toLowerCase());
  assert.throws(() => validateUuid('not-a-uuid', 'customerId'), ValidationError);
});

test('validateCreateCustomerPayload / redeem / adjust', () => {
  assert.deepEqual(
    validateCreateCustomerPayload({ phone: '090.123.4567', fullName: 'Trần B' }),
    { phone: '0901234567', fullName: 'Trần B' },
  );

  assert.deepEqual(
    validateRedeemPointsPayload({ points: 5, saleId: 101, note: 'Đổi giảm giá' }),
    { points: 5, saleId: '101', note: 'Đổi giảm giá' },
  );
  assert.throws(() => validateRedeemPointsPayload({ points: 0 }), ValidationError);

  assert.deepEqual(
    validateAdjustPointsPayload({ pointsChange: -3, note: 'Hoàn nhầm điểm' }),
    { pointsChange: -3, note: 'Hoàn nhầm điểm' },
  );
  assert.throws(() => validateAdjustPointsPayload({ pointsChange: 0, note: 'x' }), ValidationError);
  assert.throws(() => validateAdjustPointsPayload({ pointsChange: 5 }), ValidationError);
});

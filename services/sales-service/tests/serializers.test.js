import test from 'node:test';
import assert from 'node:assert/strict';

import {
  saleToApi,
  saleDetailToApi,
  paymentToApi,
  invoiceToApi,
  paymentIntentToApi,
  customerToApi,
  pointTransactionToApi,
} from '../src/utils/serializers.js';

test('saleToApi: cent → VND và giữ nguyên trạng thái', () => {
  const api = saleToApi({
    id: 101,
    subtotalCents: 30000000,
    discountCents: 500000,
    totalCents: 29500000,
    creatorUserId: 7,
    creatorUsername: 'nhanvien1',
    status: 'COMPLETED',
    paymentStatus: 'PAID',
    paidAt: '2026-12-09T05:00:00.000Z',
    stockDeductedAt: '2026-12-09T05:00:00.000Z',
    createdAt: '2026-12-09T04:59:00.000Z',
  });

  assert.equal(api.subtotal, 300000);
  assert.equal(api.discountAmount, 5000);
  assert.equal(api.totalPrice, 295000);
  assert.equal(api.status, 'COMPLETED');
  assert.equal(api.paymentStatus, 'PAID');
  assert.equal(api.creatorUsername, 'nhanvien1');
  assert.equal(api.customerId, null);
  assert.equal(api.customerPhone, null);
});

test('saleDetailToApi: trả cả đơn vị bán, số lượng cơ sở và giá vốn', () => {
  const api = saleDetailToApi({
    id: 1,
    saleId: 101,
    medicineId: 12,
    batchId: 34,
    medicineName: 'Paracetamol 500mg',
    medicineUnitId: 5,
    unitName: 'vỉ',
    conversionFactor: 10,
    quantity: 2,
    quantityBase: 20,
    unitPriceCents: 15000000,
    lineTotalCents: 30000000,
    unitCostCents: 1000000,
    totalCostCents: 20000000,
  });

  assert.equal(api.quantity, 2);
  assert.equal(api.quantityBase, 20);
  assert.equal(api.conversionFactor, 10);
  assert.equal(api.unitPrice, 150000);
  assert.equal(api.lineTotal, 300000);
  assert.equal(api.unitCost, 10000);
  assert.equal(api.totalCost, 200000);
});

test('paymentToApi: tiền mặt có tiền thối, không có reference', () => {
  const api = paymentToApi({
    id: 5,
    saleId: 101,
    method: 'CASH',
    amountCents: 29500000,
    paymentStatus: 'PAID',
    transactionReference: null,
    cashReceivedCents: 30000000,
    changeCents: 500000,
    paidAt: '2026-12-09T05:00:00.000Z',
    createdBy: 7,
  });

  assert.equal(api.amount, 295000);
  assert.equal(api.cashReceived, 300000);
  assert.equal(api.changeAmount, 5000);
  assert.equal(api.transactionReference, null);
});

test('invoiceToApi: số hóa đơn và tổng tiền', () => {
  const api = invoiceToApi({
    id: 9,
    saleId: 101,
    invoiceNumber: 'INV-20261209-101',
    issuedAt: '2026-12-09T05:00:00.000Z',
    totalCents: 29500000,
  });

  assert.equal(api.invoiceNumber, 'INV-20261209-101');
  assert.equal(api.totalAmount, 295000);
});

test('paymentIntentToApi: orderCode = intent id, tiền cent → VND', () => {
  const api = paymentIntentToApi({
    id: 12,
    saleId: 101,
    amountCents: 29500000,
    status: 'PENDING',
    paymentLinkId: 'link-1',
    checkoutUrl: 'https://pay.payos.vn/web/link-1',
    qrCode: '000201...',
    expiresAt: '2026-12-11T10:00:00.000Z',
    createdAt: '2026-12-11T09:45:00.000Z',
  });

  assert.equal(api.orderCode, 12);
  assert.equal(api.amount, 295000);
  assert.equal(api.status, 'PENDING');
  assert.equal(api.paymentLinkId, 'link-1');
});

test('serializer: null trả null', () => {
  assert.equal(saleToApi(null), null);
  assert.equal(saleDetailToApi(undefined), null);
  assert.equal(paymentToApi(null), null);
  assert.equal(invoiceToApi(null), null);
  assert.equal(customerToApi(null), null);
  assert.equal(pointTransactionToApi(null), null);
});

test('customerToApi & pointTransactionToApi: chuyển đổi đúng trường và tiền', () => {
  const customer = customerToApi({
    id: '550e8400-e29b-41d4-a716-446655440000',
    phone: '0901234567',
    fullName: 'Nguyễn Văn A',
    zaloChatId: 'zalo-1',
    totalPoints: 42,
    createdAt: '2026-12-22T00:00:00.000Z',
    updatedAt: '2026-12-22T00:00:00.000Z',
  });
  assert.equal(customer.zaloLinked, true);
  assert.equal(customer.totalPoints, 42);

  const tx = pointTransactionToApi({
    id: '660e8400-e29b-41d4-a716-446655440000',
    customerId: customer.id,
    saleId: '101',
    pointsChange: 29,
    type: 'EARN',
    orderAmountCents: 29500000,
    note: 'Tích điểm hoá đơn #101',
    createdAt: '2026-12-22T00:00:00.000Z',
  });
  assert.equal(tx.orderAmount, 295000);
  assert.equal(tx.pointsChange, 29);
  assert.equal(tx.type, 'EARN');
});

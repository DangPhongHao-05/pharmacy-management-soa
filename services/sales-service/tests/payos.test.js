import test from 'node:test';
import assert from 'node:assert/strict';
import { PayOS } from '@payos/node';

// env.js bắt buộc có URL DB; đặt giá trị giả để chạy test khi không có file .env.
process.env.SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_URL ??=
  'postgresql://test:test@localhost:5432/test';
process.env.PAYOS_CLIENT_ID ??= 'test-client-id';
process.env.PAYOS_API_KEY ??= 'test-api-key';
process.env.PAYOS_CHECKSUM_KEY ??= 'test-checksum-key';

const { buildPayosDescription, assertPayosAmount } = await import('../src/utils/payos.js');
const { isPayosConfigured, verifyPayload, createPaymentLink } = await import(
  '../src/clients/payos.client.js'
);
const { env } = await import('../src/config/env.js');
const { AppError, ValidationError } = await import('../src/errors/AppError.js');

const webhookData = {
  orderCode: 123,
  amount: 2000,
  description: 'Thanh toan don 101',
  accountNumber: '12345678',
  reference: 'FT230204212323',
  transactionDateTime: '2026-12-11 10:00:00',
  currency: 'VND',
  paymentLinkId: '124c33293c43417ab7879e14c8d9eb18',
  code: '00',
  desc: 'Thành công',
  counterAccountBankId: '',
  counterAccountBankName: '',
  counterAccountName: '',
  counterAccountNumber: '',
  virtualAccountName: '',
  virtualAccountNumber: '',
};

async function sign(data) {
  const payos = new PayOS({
    clientId: env.payosClientId,
    apiKey: env.payosApiKey,
    checksumKey: env.payosChecksumKey,
  });
  return payos.crypto.createSignatureFromObj(data, env.payosChecksumKey);
}

test('buildPayosDescription: ASCII, không dấu, tối đa 25 ký tự', () => {
  assert.equal(buildPayosDescription(101), 'Thanh toan don 101');
  const long = buildPayosDescription(9007199254740991);
  assert.ok(long.length <= 25);
  assert.match(long, /^[\x20-\x7E]+$/);
});

test('assertPayosAmount: chỉ nhận VND nguyên và >= mức tối thiểu', () => {
  assert.equal(assertPayosAmount(29_500_000), 295_000);
  assert.equal(assertPayosAmount(100_000), 1000);
  assert.throws(() => assertPayosAmount(12_345), ValidationError);
  assert.throws(() => assertPayosAmount(50_000), ValidationError);
  assert.throws(() => assertPayosAmount(0), ValidationError);
});

test('isPayosConfigured & createPaymentLink: báo lỗi 503 PAYOS_NOT_CONFIGURED khi thiếu key', async () => {
  const backup = {
    payosClientId: env.payosClientId,
    payosApiKey: env.payosApiKey,
    payosChecksumKey: env.payosChecksumKey,
  };
  env.payosClientId = null;
  env.payosApiKey = null;
  env.payosChecksumKey = null;

  try {
    assert.equal(isPayosConfigured(), false);
    await assert.rejects(
      () =>
        createPaymentLink({
          orderCode: 123,
          amountVnd: 10000,
          description: 'Test',
        }),
      (err) => err instanceof AppError && err.statusCode === 503 && err.code === 'PAYOS_NOT_CONFIGURED',
    );
  } finally {
    Object.assign(env, backup);
  }
});

test('verifyPayload: chấp nhận webhook có chữ ký đúng', async () => {
  const signature = await sign(webhookData);
  const verified = await verifyPayload({
    code: '00',
    desc: 'success',
    success: true,
    data: webhookData,
    signature,
  });

  assert.equal(verified.orderCode, 123);
  assert.equal(verified.amount, 2000);
});

test('verifyPayload: từ chối khi dữ liệu bị sửa sau khi ký', async () => {
  const signature = await sign(webhookData);

  await assert.rejects(
    () => verifyPayload({
      code: '00',
      desc: 'success',
      success: true,
      data: { ...webhookData, amount: 1000 },
      signature,
    }),
    (error) => {
      assert.equal(error.statusCode, 400);
      assert.equal(error.code, 'INVALID_WEBHOOK_SIGNATURE');
      return true;
    },
  );
});

test('verifyPayload: từ chối body thiếu data/signature', async () => {
  await assert.rejects(
    () => verifyPayload({ code: '00', desc: 'success', success: true }),
    (error) => {
      assert.equal(error.statusCode, 400);
      assert.equal(error.code, 'INVALID_WEBHOOK_SIGNATURE');
      return true;
    },
  );
});

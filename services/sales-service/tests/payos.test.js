import test from 'node:test';
import assert from 'node:assert/strict';

process.env.SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_URL ||= 'postgresql://localhost:5432/test_db';

const { validatePayosCreatePayload, validateOrderCode } = await import(
  '../src/utils/validators.js'
);
const { generateOrderCode } = await import('../src/services/payos.service.js');
const { getPayosClient, verifyWebhook, createPaymentLink } = await import(
  '../src/clients/payos.client.js'
);
const { env } = await import('../src/config/env.js');
const { AppError, ValidationError } = await import('../src/errors/AppError.js');
const { WebhookError } = await import('@payos/node');

test('validatePayosCreatePayload: cho phép body rỗng và dùng giá trị mặc định', () => {
  const result = validatePayosCreatePayload({});
  assert.deepEqual(result, {
    amountCents: null,
    description: null,
    returnUrl: null,
    cancelUrl: null,
    expiredAt: null,
  });
});

test('validatePayosCreatePayload: chấp nhận amount nguyên VND, URL hợp lệ và description <= 25 ký tự', () => {
  const result = validatePayosCreatePayload({
    amount: 150000,
    description: 'Thanh toan don #12',
    returnUrl: 'https://example.com/return',
    cancelUrl: 'https://example.com/cancel',
    expiredAt: 1800000000,
  });

  assert.equal(result.amountCents, 15000000);
  assert.equal(result.description, 'Thanh toan don #12');
  assert.equal(result.returnUrl, 'https://example.com/return');
  assert.equal(result.cancelUrl, 'https://example.com/cancel');
  assert.equal(result.expiredAt, 1800000000);
});

test('validatePayosCreatePayload: từ chối số tiền có phần thập phân và URL sai', () => {
  assert.throws(() => validatePayosCreatePayload({ amount: 1500.5 }), ValidationError);
  assert.throws(() => validatePayosCreatePayload({ returnUrl: 'not-a-url' }), ValidationError);
  assert.throws(() => validatePayosCreatePayload({ cancelUrl: 'ftp://example.com' }), ValidationError);
  assert.throws(
    () => validatePayosCreatePayload({ description: 'a'.repeat(26) }),
    ValidationError,
  );
});

test('validateOrderCode: chỉ nhận số nguyên dương', () => {
  assert.equal(validateOrderCode('123456789'), 123456789);
  assert.throws(() => validateOrderCode(0), ValidationError);
  assert.throws(() => validateOrderCode('abc'), ValidationError);
});

test('generateOrderCode: sinh số nguyên dương an toàn', () => {
  const code = generateOrderCode(42);
  assert.ok(Number.isSafeInteger(code));
  assert.ok(code > 0);
});

test('getPayosClient: báo lỗi 503 PAYOS_NOT_CONFIGURED khi thiếu key', () => {
  const backup = { ...env.payos };
  env.payos.clientId = null;
  env.payos.apiKey = null;
  env.payos.checksumKey = null;

  try {
    assert.throws(
      () => getPayosClient(),
      (err) => err instanceof AppError && err.statusCode === 503 && err.code === 'PAYOS_NOT_CONFIGURED',
    );
  } finally {
    Object.assign(env.payos, backup);
  }
});

test('createPaymentLink & verifyWebhook: ủy quyền SDK và map WebhookError sang ValidationError', async () => {
  const mockClient = {
    paymentRequests: {
      create: async (payload) => ({
        orderCode: payload.orderCode,
        checkoutUrl: 'https://pay.payos.vn/web/mock',
        qrCode: '000201010212',
      }),
    },
    webhooks: {
      verify: async () => {
        throw new WebhookError('Invalid webhook data');
      },
    },
  };

  const link = await createPaymentLink(
    {
      orderCode: 12345,
      amount: 50000,
      description: 'Test',
      returnUrl: 'https://example.com/r',
      cancelUrl: 'https://example.com/c',
    },
    mockClient,
  );
  assert.equal(link.checkoutUrl, 'https://pay.payos.vn/web/mock');

  await assert.rejects(() => verifyWebhook({ bad: true }, mockClient), ValidationError);
});

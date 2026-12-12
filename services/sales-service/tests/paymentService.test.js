import test, { after } from 'node:test';
import assert from 'node:assert/strict';

// env.js bắt buộc có URL DB; đặt giá trị giả để chạy test khi không có file .env.
process.env.SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_URL ??=
  'postgresql://test:test@localhost:5432/test';

const { assertIdempotencyKeyOwnership } = await import('../src/services/payment.service.js');
const { closeCoreClient } = await import('../src/clients/coreService.client.js');
const { ConflictError } = await import('../src/errors/AppError.js');

after(() => {
  // payment.service kéo theo Core client (tạo gRPC channel) — đóng để test process thoát sạch.
  closeCoreClient();
});

test('assertIdempotencyKeyOwnership: cùng phiếu bán thì chấp nhận replay', () => {
  assert.doesNotThrow(() =>
    assertIdempotencyKeyOwnership({ saleId: 101 }, 101),
  );
});

test('assertIdempotencyKeyOwnership: key của phiếu khác ⇒ 409 IDEMPOTENCY_KEY_CONFLICT', () => {
  assert.throws(
    () => assertIdempotencyKeyOwnership({ saleId: 202 }, 101),
    (error) => {
      assert.ok(error instanceof ConflictError);
      assert.equal(error.code, 'IDEMPOTENCY_KEY_CONFLICT');
      assert.equal(error.statusCode, 409);
      assert.equal(error.details.saleId, 202);
      return true;
    },
  );
});

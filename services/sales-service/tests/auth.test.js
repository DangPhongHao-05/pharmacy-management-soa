import test, { after } from 'node:test';
import assert from 'node:assert/strict';

process.env.SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_URL ??=
  'postgresql://test:test@localhost:5432/test';

const { normalizeRole, requireRole } = await import('../src/middlewares/auth.js');
const { assertStaffUnitPrices } = await import('../src/services/checkout.service.js');
const { closeCoreClient } = await import('../src/clients/coreService.client.js');
const { ForbiddenError, ConflictError, ValidationError } = await import('../src/errors/AppError.js');

after(() => {
  closeCoreClient();
});

function runMiddleware(middleware, req) {
  return new Promise((resolve) => {
    middleware(req, {}, (err) => resolve(err ?? null));
  });
}

test('normalizeRole: chuẩn hoá chữ hoa và bỏ tiền tố ROLE_', () => {
  assert.equal(normalizeRole('manager'), 'MANAGER');
  assert.equal(normalizeRole('ROLE_MANAGER'), 'MANAGER');
  assert.equal(normalizeRole(' staff '), 'STAFF');
  assert.equal(normalizeRole(''), null);
  assert.equal(normalizeRole(null), null);
});

test('requireRole: cho phép MANAGER và ROLE_MANAGER, chặn STAFF hoặc thiếu role', async () => {
  const guard = requireRole('MANAGER');

  assert.equal(await runMiddleware(guard, { user: { id: 1, role: 'MANAGER' } }), null);
  assert.equal(await runMiddleware(guard, { user: { id: 1, role: 'ROLE_MANAGER' } }), null);

  const staffErr = await runMiddleware(guard, { user: { id: 2, role: 'STAFF' } });
  assert.ok(staffErr instanceof ForbiddenError);
  assert.equal(staffErr.statusCode, 403);
  assert.equal(staffErr.code, 'FORBIDDEN');

  const emptyErr = await runMiddleware(guard, { user: { id: 3, role: null } });
  assert.ok(emptyErr instanceof ForbiddenError);
  assert.equal(emptyErr.statusCode, 403);
});

test('assertStaffUnitPrices: STAFF chỉ được bán đúng giá niêm yết nhân hệ số quy đổi hợp lệ', () => {
  const medicines = [{ id: 12, name: 'Paracetamol', status: 'ACTIVE', salePrice: 5000 }];
  const conversions = new Map([[12, [{ factor: 10, unitName: 'Vỉ' }]]]);

  assert.doesNotThrow(() =>
    assertStaffUnitPrices(
      [{ medicineId: 12, conversionFactor: 10, unitPriceCents: 5000000 }],
      medicines,
      conversions,
    ),
  );

  // Sai đơn giá => 403
  assert.throws(
    () =>
      assertStaffUnitPrices(
        [{ medicineId: 12, conversionFactor: 10, unitPriceCents: 4000000 }],
        medicines,
        conversions,
      ),
    (error) => error instanceof ForbiddenError && error.statusCode === 403,
  );

  // Hệ số quy đổi không tồn tại trong danh mục => 400 ValidationError
  assert.throws(
    () =>
      assertStaffUnitPrices(
        [{ medicineId: 12, conversionFactor: 20, unitPriceCents: 10000000 }],
        medicines,
        conversions,
      ),
    (error) => error instanceof ValidationError && error.statusCode === 400,
  );

  // Thuốc INACTIVE => 409 ConflictError
  assert.throws(
    () =>
      assertStaffUnitPrices(
        [{ medicineId: 12, conversionFactor: 1, unitPriceCents: 500000 }],
        [{ id: 12, name: 'Paracetamol', status: 'INACTIVE', salePrice: 5000 }],
      ),
    (error) => error instanceof ConflictError && error.code === 'MEDICINE_UNAVAILABLE',
  );
});

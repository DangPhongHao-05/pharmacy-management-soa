/**
 * Smoke test HTTP cho sales-service (không cần test framework, không cần DB cho
 * các kịch bản validate). Chạy khi service đã được start:
 *
 *   node scripts/smoke-api.mjs                       # http://localhost:8300
 *   BASE_URL=http://localhost:3999 node scripts/smoke-api.mjs
 *
 * Script chỉ kiểm tra các nhánh KHÔNG cần database (auth, validate, 404).
 * Các nhánh cần DB (tạo phiếu, thanh toán, hóa đơn) sẽ được bỏ qua kèm cảnh báo
 * nếu /health báo "db": "down".
 */

const BASE_URL = (process.env.BASE_URL ?? 'http://localhost:8300').replace(/\/+$/, '');

const scenarios = [];
const results = [];

function scenario(name, options) {
  scenarios.push({ name, ...options });
}

const identity = { 'x-user-id': '7' };

scenario('GET /api/sale/sales không có danh tính → 401', {
  method: 'GET',
  path: '/api/sale/sales',
  expectStatus: 401,
  expectCode: 'UNAUTHORIZED',
});

scenario('POST /api/sale/sales items rỗng → 400', {
  method: 'POST',
  path: '/api/sale/sales',
  headers: { ...identity, 'content-type': 'application/json' },
  body: { items: [] },
  expectStatus: 400,
  expectCode: 'VALIDATION_ERROR',
});

scenario('POST /api/sale/sales JSON hỏng → 400 INVALID_JSON', {
  method: 'POST',
  path: '/api/sale/sales',
  headers: { ...identity, 'content-type': 'application/json' },
  rawBody: '{items:[]}',
  expectStatus: 400,
  expectCode: 'INVALID_JSON',
});

scenario('POST /api/sale/sales quantity = 0 → 400', {
  method: 'POST',
  path: '/api/sale/sales',
  headers: { ...identity, 'content-type': 'application/json' },
  body: { items: [{ medicineId: 1, batchId: 2, quantity: 0, unitPrice: 1000 }] },
  expectStatus: 400,
  expectCode: 'VALIDATION_ERROR',
});

scenario('POST /api/sale/sales conversionFactor = 0 → 400', {
  method: 'POST',
  path: '/api/sale/sales',
  headers: { ...identity, 'content-type': 'application/json' },
  body: {
    items: [
      { medicineId: 1, batchId: 2, quantity: 1, unitPrice: 1000, conversionFactor: 0 },
    ],
  },
  expectStatus: 400,
  expectCode: 'VALIDATION_ERROR',
});

scenario('GET /api/sale/sales/abc → 400', {
  method: 'GET',
  path: '/api/sale/sales/abc',
  headers: identity,
  expectStatus: 400,
  expectCode: 'VALIDATION_ERROR',
});

scenario('GET /api/khong-ton-tai → 404', {
  method: 'GET',
  path: '/api/khong-ton-tai',
  headers: identity,
  expectStatus: 404,
  expectCode: 'NOT_FOUND',
});

scenario('POST payment phương thức lạ → 400', {
  method: 'POST',
  path: '/api/sale/sales/1/payments',
  headers: { ...identity, 'content-type': 'application/json' },
  body: { method: 'BITCOIN', amount: 1000 },
  expectStatus: 400,
  expectCode: 'VALIDATION_ERROR',
});

scenario('POST payment chuyển khoản thiếu reference → 400', {
  method: 'POST',
  path: '/api/sale/sales/1/payments',
  headers: { ...identity, 'content-type': 'application/json' },
  body: { method: 'BANK_TRANSFER', amount: 1000 },
  expectStatus: 400,
  expectCode: 'VALIDATION_ERROR',
});

scenario('POST payment amount = 0 → 400', {
  method: 'POST',
  path: '/api/sale/sales/1/payments',
  headers: { ...identity, 'content-type': 'application/json' },
  body: { method: 'CASH', amount: 0 },
  expectStatus: 400,
  expectCode: 'VALIDATION_ERROR',
});

scenario('POST payment cashReceived < amount → 400', {
  method: 'POST',
  path: '/api/sale/sales/1/payments',
  headers: { ...identity, 'content-type': 'application/json' },
  body: { method: 'CASH', amount: 100000, cashReceived: 50000 },
  expectStatus: 400,
  expectCode: 'VALIDATION_ERROR',
});

async function callScenario(item) {
  const headers = item.headers ?? {};
  const init = { method: item.method, headers };

  if (item.rawBody !== undefined) {
    init.body = item.rawBody;
  } else if (item.body !== undefined) {
    init.body = JSON.stringify(item.body);
  }

  const response = await fetch(`${BASE_URL}${item.path}`, init);
  const text = await response.text();

  let payload = null;
  try {
    payload = text ? JSON.parse(text) : null;
  } catch {
    payload = null;
  }

  return { status: response.status, payload, text };
}

async function main() {
  const healthResponse = await fetch(`${BASE_URL}/health`).catch(() => null);
  const health = healthResponse ? await healthResponse.json().catch(() => null) : null;
  const dbUp = health?.db === 'up';

  console.log(`Base URL : ${BASE_URL}`);
  console.log(`Health   : ${healthResponse?.status ?? 'unreachable'} (db: ${health?.db ?? 'unknown'})`);
  console.log('');

  let failed = 0;

  for (const item of scenarios) {
    try {
      const { status, payload } = await callScenario(item);
      const statusOk =
        Array.isArray(item.expectStatus)
          ? item.expectStatus.includes(status)
          : status === item.expectStatus;
      const codeOk = !item.expectCode || payload?.code === item.expectCode;

      if (statusOk && codeOk) {
        console.log(`PASS  ${item.name}  → ${status} ${payload?.code ?? ''}`);
      } else {
        failed += 1;
        console.log(
          `FAIL  ${item.name}  → nhận ${status} ${payload?.code ?? ''}, mong ${item.expectStatus} ${item.expectCode ?? ''}`,
        );
      }
    } catch (error) {
      failed += 1;
      console.log(`FAIL  ${item.name}  → lỗi gọi: ${error.message}`);
    }
  }

  if (dbUp) {
    console.log('\nDB đang sẵn sàng — chạy thêm kịch bản nghiệp vụ cần DB bằng dữ liệu thật (xem README).');
  } else {
    console.log('\nBỎ QUA kịch bản cần DB: /health báo database không kết nối được.');
  }

  results.push(failed);
  console.log(`\nTổng: ${scenarios.length - failed}/${scenarios.length} đạt.`);
  process.exit(failed === 0 ? 0 : 1);
}

main().catch((error) => {
  console.error('Smoke test lỗi:', error);
  process.exit(1);
});

import test, { after } from 'node:test';
import assert from 'node:assert/strict';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import grpc from '@grpc/grpc-js';
import protoLoader from '@grpc/proto-loader';

// env.js bắt buộc có URL DB; đặt giá trị giả để chạy được test khi không có file .env.
process.env.SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_URL ??=
  'postgresql://test:test@localhost:5432/test';
process.env.SOA_PHARMACY_MANAGEMENT_SALES_CORE_SERVICE_RETRIES ??= '2';
process.env.SOA_PHARMACY_MANAGEMENT_SALES_CORE_SERVICE_TIMEOUT_MS ??= '2000';

const currentDir = path.dirname(fileURLToPath(import.meta.url));
const protoPath = path.resolve(currentDir, '../src/protos/inventory.proto');
const packageDefinition = protoLoader.loadSync(protoPath, {
  keepCase: false,
  longs: Number,
  defaults: true,
});
const inventory = grpc.loadPackageDefinition(packageDefinition).inventory;

/**
 * Máy chủ gRPC trong tiến trình, dùng đúng proto của Core để test client
 * mà không cần Core thật hay database.
 */
let handler = (_call, callback) =>
  callback(null, { saleId: 0, success: true, deductedBatches: [] });
let restoreHandler = (_call, callback) =>
  callback(null, { saleId: 0, success: true, alreadyRestored: false, restoredBatches: [] });
let callCount = 0;
let lastRequest = null;

const server = new grpc.Server();
server.addService(inventory.InventoryGrpc.service, {
  DeductStockForSale(call, callback) {
    callCount += 1;
    lastRequest = call.request;
    handler(call, callback);
  },
  RestoreStockForSale(call, callback) {
    callCount += 1;
    lastRequest = call.request;
    restoreHandler(call, callback);
  },
});

const port = await new Promise((resolve, reject) => {
  server.bindAsync('127.0.0.1:0', grpc.ServerCredentials.createInsecure(), (error, boundPort) => {
    if (error) reject(error);
    else resolve(boundPort);
  });
});

// Phải đặt trước khi import client: channel gRPC được tạo ngay lúc import.
process.env.SOA_PHARMACY_MANAGEMENT_SALES_CORE_GRPC_URL = `127.0.0.1:${port}`;

const { deductStockForSale, restoreStockForSale, getBatchesByMedicine, closeCoreClient } = await import(
  '../src/clients/coreService.client.js'
);
const { ConflictError, UpstreamError } = await import('../src/errors/AppError.js');

after(() => {
  try {
    closeCoreClient();
  } catch {
    // Channel đã đóng thì bỏ qua.
  }
  server.forceShutdown();
});

function resetRecorder() {
  callCount = 0;
  lastRequest = null;
}

function jsonResponse(status, payload) {
  return {
    ok: status >= 200 && status < 300,
    status,
    text: async () => JSON.stringify(payload),
  };
}

function stubFetch(handlerFetch) {
  const original = globalThis.fetch;
  globalThis.fetch = handlerFetch;
  return () => {
    globalThis.fetch = original;
  };
}

const items = [{ medicineId: 12, batchId: 34, quantity: 20 }];

test('deductStockForSale: gửi quantity theo đơn vị cơ sở qua gRPC', async () => {
  resetRecorder();
  handler = (_call, callback) =>
    callback(null, { saleId: 101, success: true, deductedBatches: [] });

  const result = await deductStockForSale({ saleId: 101, userId: 7, items });

  assert.equal(result.success, true);
  assert.equal(result.alreadyDeducted, false);
  assert.equal(callCount, 1);
  assert.equal(lastRequest.saleId, 101);
  assert.equal(lastRequest.userId, 7);
  assert.deepEqual(lastRequest.items, [{ medicineId: 12, batchId: 34, quantity: 20 }]);
});

test('deductStockForSale: Core báo đã trừ trước đó ⇒ coi như thành công (idempotent)', async () => {
  resetRecorder();
  handler = (_call, callback) =>
    callback({
      code: grpc.status.FAILED_PRECONDITION,
      details: 'Đơn hàng SaleId = 101 đã được xuất kho trước đó.',
    });

  const result = await deductStockForSale({ saleId: 101, userId: 7, items });

  assert.equal(result.success, true);
  assert.equal(result.alreadyDeducted, true);
  assert.equal(callCount, 1, 'thông điệp idempotent không bị retry');
});

test('deductStockForSale: Core từ chối do hết tồn ⇒ ConflictError STOCK_REJECTED', async () => {
  resetRecorder();
  handler = (_call, callback) =>
    callback({
      code: grpc.status.FAILED_PRECONDITION,
      details: "Lô 'L001' không đủ tồn kho (Còn: 5, Cần xuất: 20).",
    });

  await assert.rejects(
    () => deductStockForSale({ saleId: 101, userId: 7, items }),
    (error) => {
      assert.ok(error instanceof ConflictError);
      assert.equal(error.code, 'STOCK_REJECTED');
      assert.match(error.message, /không đủ tồn kho/);
      return true;
    },
  );
});

test('deductStockForSale: lỗi hệ thống Core (INTERNAL) được retry rồi trả UpstreamError', async () => {
  resetRecorder();
  handler = (_call, callback) =>
    callback({ code: grpc.status.INTERNAL, details: 'Internal server error' });

  await assert.rejects(
    () => deductStockForSale({ saleId: 101, userId: 7, items }),
    (error) => {
      assert.ok(error instanceof UpstreamError);
      assert.equal(error.code, 'UPSTREAM_UNAVAILABLE');
      return true;
    },
  );
  assert.equal(callCount, 3, 'mặc định retry 2 lần ⇒ 3 lần gọi');
});

test('getBatchesByMedicine: trả mảng lô từ Core REST', async () => {
  const restore = stubFetch(async (url) => {
    assert.match(url, /\/api\/core\/inventory\/medicines\/12\/batches\?onlyInStock=true$/);
    return jsonResponse(200, [
      { batchId: 34, batchNumber: 'L001', expiryDate: '2027-01-01', quantity: 100, isExpired: false },
    ]);
  });

  try {
    const batches = await getBatchesByMedicine(12);
    assert.equal(batches.length, 1);
    assert.equal(batches[0].batchId, 34);
  } finally {
    restore();
  }
});

test('getBatchesByMedicine: Core trả null ⇒ mảng rỗng', async () => {
  const restore = stubFetch(async () => jsonResponse(200, null));

  try {
    const batches = await getBatchesByMedicine(12);
    assert.deepEqual(batches, []);
  } finally {
    restore();
  }
});

test('restoreStockForSale: gọi gRPC RestoreStockForSale thành công và idempotent', async () => {
  resetRecorder();
  restoreHandler = (_call, callback) =>
    callback(null, {
      saleId: 101,
      success: true,
      alreadyRestored: true,
      restoredBatches: [],
    });

  const result = await restoreStockForSale({ saleId: 101, userId: 1, reason: 'Rollback' });

  assert.equal(result.success, true);
  assert.equal(result.alreadyRestored, true);
  assert.equal(callCount, 1);
  assert.equal(lastRequest.saleId, 101);
  assert.equal(lastRequest.reason, 'Rollback');
});

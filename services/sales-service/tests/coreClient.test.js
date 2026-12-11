import test from 'node:test';
import assert from 'node:assert/strict';

// Đặt URL DB giả để import được config/env.js khi không có file .env (CI).
process.env.SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_URL ??=
  'postgresql://test:test@localhost:5432/test';

const { deductStockForSale, getBatchesByMedicine } = await import(
  '../src/clients/coreService.client.js'
);
const { ConflictError, UpstreamError, NotFoundError } = await import(
  '../src/errors/AppError.js'
);

function jsonResponse(status, payload) {
  return {
    ok: status >= 200 && status < 300,
    status,
    text: async () => JSON.stringify(payload),
  };
}

function stubFetch(handler) {
  const original = globalThis.fetch;
  globalThis.fetch = handler;
  return () => {
    globalThis.fetch = original;
  };
}

const items = [{ medicineId: 12, batchId: 34, quantity: 20 }];

test('deductStockForSale: gửi quantity theo đơn vị cơ sở và trả kết quả Core', async () => {
  let capturedBody = null;

  const restore = stubFetch(async (_url, init) => {
    capturedBody = JSON.parse(init.body);
    return jsonResponse(200, { saleId: 101, success: true, deductedBatches: [] });
  });

  try {
    const result = await deductStockForSale({ saleId: 101, userId: 7, items });

    assert.equal(result.success, true);
    assert.equal(result.alreadyDeducted, false);
    assert.equal(capturedBody.saleId, 101);
    assert.equal(capturedBody.userId, 7);
    assert.deepEqual(capturedBody.items, [{ medicineId: 12, batchId: 34, quantity: 20 }]);
  } finally {
    restore();
  }
});

test('deductStockForSale: Core báo đã trừ trước đó thì coi như thành công (idempotent)', async () => {
  const restore = stubFetch(async () =>
    jsonResponse(400, {
      statusCode: 400,
      message: 'Đơn hàng SaleId = 101 đã được xuất kho trước đó.',
    }),
  );

  try {
    const result = await deductStockForSale({ saleId: 101, userId: 7, items });
    assert.equal(result.success, true);
    assert.equal(result.alreadyDeducted, true);
  } finally {
    restore();
  }
});

test('deductStockForSale: Core từ chối do hết tồn → ConflictError STOCK_REJECTED', async () => {
  const restore = stubFetch(async () =>
    jsonResponse(400, {
      statusCode: 400,
      message: "Lô 'L001' không đủ tồn kho (Còn: 5, Cần xuất: 20).",
    }),
  );

  try {
    await assert.rejects(
      () => deductStockForSale({ saleId: 101, userId: 7, items }),
      (error) => {
        assert.ok(error instanceof ConflictError);
        assert.equal(error.code, 'STOCK_REJECTED');
        assert.match(error.message, /không đủ tồn kho/);
        return true;
      },
    );
  } finally {
    restore();
  }
});

test('deductStockForSale: Core 404 → NotFoundError', async () => {
  const restore = stubFetch(async () =>
    jsonResponse(404, { statusCode: 404, message: 'Không tìm thấy lô thuốc ID = 34.' }),
  );

  try {
    await assert.rejects(
      () => deductStockForSale({ saleId: 101, userId: 7, items }),
      NotFoundError,
    );
  } finally {
    restore();
  }
});

test('deductStockForSale: Core 5xx được retry rồi trả UpstreamError', async () => {
  let calls = 0;

  const restore = stubFetch(async () => {
    calls += 1;
    return jsonResponse(500, { statusCode: 500, message: 'Internal server error' });
  });

  try {
    await assert.rejects(
      () => deductStockForSale({ saleId: 101, userId: 7, items }),
      UpstreamError,
    );
    assert.equal(calls, 3, 'mặc định retry 2 lần ⇒ 3 lần gọi');
  } finally {
    restore();
  }
});

test('deductStockForSale: lỗi mạng → UpstreamError UPSTREAM_UNAVAILABLE', async () => {
  const restore = stubFetch(async () => {
    throw new Error('ECONNREFUSED');
  });

  try {
    await assert.rejects(
      () => deductStockForSale({ saleId: 101, userId: 7, items }),
      (error) => {
        assert.ok(error instanceof UpstreamError);
        assert.equal(error.code, 'UPSTREAM_UNAVAILABLE');
        return true;
      },
    );
  } finally {
    restore();
  }
});

test('getBatchesByMedicine: trả mảng lô, mảng rỗng khi Core trả null', async () => {
  const restore = stubFetch(async (url) => {
    assert.match(url, /\/api\/inventory\/medicines\/12\/batches\?onlyInStock=true$/);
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

test('getBatchesByMedicine: Core trả null → mảng rỗng', async () => {
  const restore = stubFetch(async () => jsonResponse(200, null));

  try {
    const batches = await getBatchesByMedicine(12);
    assert.deepEqual(batches, []);
  } finally {
    restore();
  }
});

import test from 'node:test';
import assert from 'node:assert/strict';

import { buildInvoiceNumber } from '../src/utils/invoiceNumber.js';

test('buildInvoiceNumber: định dạng INV-YYYYMMDD-saleId theo giờ Việt Nam', () => {
  // 05:00 UTC = 12:00 Asia/Saigon cùng ngày
  const issuedAt = new Date('2026-12-09T05:00:00.000Z');
  assert.equal(buildInvoiceNumber(101, issuedAt), 'INV-20261209-101');
});

test('buildInvoiceNumber: qua ngày theo múi giờ Việt Nam', () => {
  // 17:00 UTC = 00:00 Asia/Saigon ngày hôm sau
  const issuedAt = new Date('2026-12-09T17:00:00.000Z');
  assert.equal(buildInvoiceNumber(7, issuedAt), 'INV-20261210-7');
});

test('buildInvoiceNumber: khác saleId cùng ngày cho số khác nhau', () => {
  const issuedAt = new Date('2026-12-09T05:00:00.000Z');
  assert.notEqual(buildInvoiceNumber(1, issuedAt), buildInvoiceNumber(2, issuedAt));
});

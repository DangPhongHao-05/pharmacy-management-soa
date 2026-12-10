import test from 'node:test';
import assert from 'node:assert/strict';

import {
  toCents,
  fromCents,
  toDbAmount,
  parseDbAmount,
  sumCents,
  lineTotalCents,
  MAX_CENTS,
} from '../src/utils/money.js';
import { ValidationError } from '../src/errors/AppError.js';

test('toCents: số nguyên VND và số thập phân 2 chữ số', () => {
  assert.equal(toCents(150000), 15000000);
  assert.equal(toCents('12.34'), 1234);
  assert.equal(toCents(0), 0);
  assert.equal(toCents(-5.5), -550);
});

test('toCents: từ chối số có hơn 2 chữ số thập phân', () => {
  assert.throws(() => toCents('1.234'), ValidationError);
  assert.throws(() => toCents(0.123), ValidationError);
});

test('toCents: từ chối giá trị thiếu hoặc sai định dạng', () => {
  assert.throws(() => toCents(undefined), ValidationError);
  assert.throws(() => toCents(''), ValidationError);
  assert.throws(() => toCents('abc'), ValidationError);
  assert.throws(() => toCents(Number.NaN), ValidationError);
});

test('toCents: chặn vượt giới hạn NUMERIC(12,2)', () => {
  assert.equal(toCents(9999999999.99), MAX_CENTS);
  assert.throws(() => toCents(10000000000), ValidationError);
});

test('fromCents/toDbAmount/parseDbAmount: chuyển đổi hai chiều', () => {
  assert.equal(fromCents(29500000), 295000);
  assert.equal(toDbAmount(29500000), '295000.00');
  assert.equal(toDbAmount(1234), '12.34');
  assert.equal(parseDbAmount('150000.00'), 15000000);
  assert.equal(parseDbAmount(null), 0);
});

test('sumCents/lineTotalCents: cộng tiền chính xác', () => {
  assert.equal(sumCents(1000, 250, 5), 1255);
  assert.equal(lineTotalCents(15000000, 2), 30000000);
});

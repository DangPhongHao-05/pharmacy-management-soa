import test from 'node:test';
import assert from 'node:assert/strict';

import { normalizeVietnamesePhone, validatePhone } from '../src/utils/phone.js';
import { ValidationError } from '../src/errors/AppError.js';

test('normalizeVietnamesePhone: chuẩn hoá các định dạng hợp lệ', () => {
  assert.equal(normalizeVietnamesePhone('0901234567'), '0901234567');
  assert.equal(normalizeVietnamesePhone('090 123 4567'), '0901234567');
  assert.equal(normalizeVietnamesePhone('090.123-4567'), '0901234567');
  assert.equal(normalizeVietnamesePhone('+84901234567'), '0901234567');
  assert.equal(normalizeVietnamesePhone('+84 901 234 567'), '0901234567');
  assert.equal(normalizeVietnamesePhone('84901234567'), '0901234567');
  assert.equal(normalizeVietnamesePhone('02812345678'), '02812345678');
});

test('normalizeVietnamesePhone: trả null cho SĐT không hợp lệ', () => {
  assert.equal(normalizeVietnamesePhone(''), null);
  assert.equal(normalizeVietnamesePhone(null), null);
  assert.equal(normalizeVietnamesePhone('12345'), null);
  assert.equal(normalizeVietnamesePhone('090abc4567'), null);
  assert.equal(normalizeVietnamesePhone('1901234567'), null);
  assert.equal(normalizeVietnamesePhone('090123456789'), null);
});

test('validatePhone: ném ValidationError khi SĐT sai', () => {
  assert.equal(validatePhone('+84 901 234 567', 'customerPhone'), '0901234567');
  assert.throws(() => validatePhone('abc', 'customerPhone'), ValidationError);
});

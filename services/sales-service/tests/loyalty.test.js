import test from 'node:test';
import assert from 'node:assert/strict';

process.env.SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_URL ??=
  'postgresql://test:test@localhost:5432/test';

const { calculateEarnedPoints, formatVnd } = await import('../src/utils/loyalty.js');
const {
  extractIncomingMessage,
  extractUnsupportedMessage,
  extractEventDedupeKey,
  isDuplicateWebhookEvent,
  clearWebhookDedupeCache,
  parseBotCommand,
  verifyZaloWebhookSecret,
} = await import('../src/services/zaloBot.service.js');
const { setWebhook } = await import('../src/clients/zaloBot.client.js');
const { zaloWebhook } = await import('../src/controllers/zaloWebhook.controller.js');
const { env } = await import('../src/config/env.js');
const { AppError, ValidationError } = await import('../src/errors/AppError.js');

test('calculateEarnedPoints: làm tròn xuống theo tỷ lệ VND/điểm', () => {
  assert.equal(calculateEarnedPoints(0, 10000), 0);
  assert.equal(calculateEarnedPoints(-500000, 10000), 0);
  assert.equal(calculateEarnedPoints(999900, 10000), 0); // 9.999đ
  assert.equal(calculateEarnedPoints(1000000, 10000), 1); // 10.000đ
  assert.equal(calculateEarnedPoints(29500000, 10000), 29); // 295.000đ
  assert.equal(calculateEarnedPoints(10000000, 20000), 5); // 100.000đ @ 20k/điểm
});

test('formatVnd: định dạng tiền Việt Nam', () => {
  assert.equal(formatVnd(29500000), '295.000đ');
  assert.equal(formatVnd(0), '0đ');
});

test('extractIncomingMessage: hỗ trợ payload webhook và getUpdates wrapper', () => {
  const direct = extractIncomingMessage({
    event_name: 'message.text.received',
    message: {
      chat: { id: 'chat-123' },
      from: { id: 'user-123', display_name: 'Nguyễn Văn A', is_bot: false },
      text: '  0901234567  ',
    },
  });
  assert.deepEqual(direct, {
    chatId: 'chat-123',
    text: '0901234567',
    displayName: 'Nguyễn Văn A',
    eventName: 'message.text.received',
  });

  const wrapped = extractIncomingMessage({
    ok: true,
    result: {
      event_name: 'message.text.received',
      message: {
        chat: { id: 'chat-456' },
        from: { id: 'user-456', first_name: 'Lan', is_bot: false },
        text: 'diem',
      },
    },
  });
  assert.equal(wrapped.chatId, 'chat-456');
  assert.equal(wrapped.text, 'diem');
  assert.equal(wrapped.displayName, 'Lan');
});

test('extractIncomingMessage: bỏ qua tin nhắn từ bot hoặc không phải text', () => {
  assert.equal(
    extractIncomingMessage({
      event_name: 'message.image.received',
      message: { chat: { id: 'c1' }, from: { id: 'u1', is_bot: false }, text: 'hi' },
    }),
    null,
  );
  assert.equal(
    extractIncomingMessage({
      event_name: 'message.text.received',
      message: { chat: { id: 'c1' }, from: { id: 'u1', is_bot: true }, text: 'hi' },
    }),
    null,
  );
  assert.equal(extractIncomingMessage(null), null);
});

test('extractUnsupportedMessage: bắt sự kiện message.unsupported.received (danh thiếp Zalo)', () => {
  assert.deepEqual(
    extractUnsupportedMessage({
      event_name: 'message.unsupported.received',
      message: { chat: { id: 'chat-789' }, from: { id: 'user-789', is_bot: false } },
    }),
    { chatId: 'chat-789', eventName: 'message.unsupported.received' },
  );

  assert.deepEqual(
    extractUnsupportedMessage({
      ok: true,
      result: {
        event_name: 'message.unsupported.received',
        sender: { id: 'sender-1' },
      },
    }),
    { chatId: 'sender-1', eventName: 'message.unsupported.received' },
  );

  assert.equal(
    extractUnsupportedMessage({
      event_name: 'message.image.received',
      message: { chat: { id: 'c1' }, from: { id: 'u1', is_bot: false } },
    }),
    null,
  );
  assert.equal(
    extractUnsupportedMessage({
      event_name: 'message.unsupported.received',
      message: { chat: { id: 'c1' }, from: { id: 'u1', is_bot: true } },
    }),
    null,
  );
});

test('parseBotCommand: nhận diện đầy đủ lệnh', () => {
  assert.deepEqual(parseBotCommand('/start'), { type: 'help' });
  assert.deepEqual(parseBotCommand('Xin chào'), { type: 'help' });
  assert.deepEqual(parseBotCommand('menu'), { type: 'help' });
  assert.deepEqual(parseBotCommand('/menu'), { type: 'help' });
  assert.deepEqual(parseBotCommand('0'), { type: 'help' });
  assert.deepEqual(parseBotCommand('1'), { type: 'points', phone: null });
  assert.deepEqual(parseBotCommand('2'), { type: 'history', phone: null });
  assert.deepEqual(parseBotCommand('3'), { type: 'list' });
  assert.deepEqual(parseBotCommand('4'), { type: 'link_guide' });
  assert.deepEqual(parseBotCommand('5'), { type: 'unlink', phone: null, all: false });
  assert.deepEqual(parseBotCommand('090 123 4567'), {
    type: 'link',
    phone: '0901234567',
    fullName: null,
  });
  assert.deepEqual(parseBotCommand('lienket +84901234567 Tran Van B'), {
    type: 'link',
    phone: '0901234567',
    fullName: 'Tran Van B',
  });
  assert.deepEqual(parseBotCommand('lk 0901234567'), {
    type: 'link',
    phone: '0901234567',
    fullName: null,
  });
  assert.deepEqual(parseBotCommand('/lk 0901234567 Nguyen A'), {
    type: 'link',
    phone: '0901234567',
    fullName: 'Nguyen A',
  });
  assert.deepEqual(parseBotCommand('lk 0901234567 123456'), {
    type: 'link_with_otp',
    phone: '0901234567',
    otp: '123456',
    fullName: null,
  });
  assert.deepEqual(parseBotCommand('/dk 0912345678'), {
    type: 'link',
    phone: '0912345678',
    fullName: null,
  });
  assert.deepEqual(parseBotCommand('diem'), { type: 'points', phone: null });
  assert.deepEqual(parseBotCommand('/diem'), { type: 'points', phone: null });
  assert.deepEqual(parseBotCommand('diem 0901234567'), { type: 'points', phone: '0901234567' });
  assert.deepEqual(parseBotCommand('lịch sử'), { type: 'history', phone: null });
  assert.deepEqual(parseBotCommand('lichsu 0901234567'), { type: 'history', phone: '0901234567' });
  assert.deepEqual(parseBotCommand('list'), { type: 'list' });
  assert.deepEqual(parseBotCommand('/list'), { type: 'list' });
  assert.deepEqual(parseBotCommand('danh sách'), { type: 'list' });
  assert.deepEqual(parseBotCommand('123456'), { type: 'verify_otp', otp: '123456' });
  assert.deepEqual(parseBotCommand('otp 654321'), { type: 'verify_otp', otp: '654321' });
  assert.deepEqual(parseBotCommand('/xacnhan 001122'), { type: 'verify_otp', otp: '001122' });
  assert.deepEqual(parseBotCommand('lienket 0901234567 123456 Nguyen A'), {
    type: 'link_with_otp',
    phone: '0901234567',
    otp: '123456',
    fullName: 'Nguyen A',
  });
  assert.deepEqual(parseBotCommand('0901234567 123456'), {
    type: 'link_with_otp',
    phone: '0901234567',
    otp: '123456',
    fullName: null,
  });
  assert.deepEqual(parseBotCommand('/huylienket'), { type: 'unlink', phone: null, all: false });
  assert.deepEqual(parseBotCommand('huylienket 0901234567'), {
    type: 'unlink',
    phone: '0901234567',
    all: false,
  });
  assert.deepEqual(parseBotCommand('huylienket tatca'), {
    type: 'unlink',
    phone: null,
    all: true,
  });
  assert.deepEqual(parseBotCommand('abc xyz'), { type: 'unknown' });
});

test('verifyZaloWebhookSecret: cho qua khi không cấu hình hoặc khớp token, chặn khi sai', () => {
  assert.doesNotThrow(() => verifyZaloWebhookSecret(undefined, null));
  assert.doesNotThrow(() => verifyZaloWebhookSecret('secret-12345', 'secret-12345'));

  assert.throws(
    () => verifyZaloWebhookSecret('wrong-token', 'secret-12345'),
    (error) => {
      assert.ok(error instanceof AppError);
      assert.equal(error.statusCode, 401);
      assert.equal(error.code, 'INVALID_WEBHOOK_SIGNATURE');
      return true;
    },
  );

  assert.throws(
    () => verifyZaloWebhookSecret(undefined, 'secret-12345'),
    (error) => error instanceof AppError && error.statusCode === 401,
  );

  // Bắt buộc có secret ở production
  assert.throws(
    () => verifyZaloWebhookSecret(undefined, null, { requireSecret: true }),
    (error) =>
      error instanceof AppError &&
      error.statusCode === 503 &&
      error.code === 'ZALO_WEBHOOK_SECRET_REQUIRED',
  );
});

test('extractEventDedupeKey & isDuplicateWebhookEvent: chống xử lý trùng sự kiện webhook', () => {
  clearWebhookDedupeCache();

  assert.equal(
    extractEventDedupeKey({ message: { message_id: 'msg-001' } }),
    'msg-001',
  );
  assert.equal(
    extractEventDedupeKey({ result: { message: { msg_id: 'msg-002' } } }),
    'msg-002',
  );
  assert.equal(extractEventDedupeKey({ update_id: 999 }), '999');
  assert.equal(extractEventDedupeKey({}), null);

  assert.equal(isDuplicateWebhookEvent('msg-001', 1000), false);
  assert.equal(isDuplicateWebhookEvent('msg-001', 1000), true);
  assert.equal(isDuplicateWebhookEvent('msg-002', 1000), false);
  assert.equal(isDuplicateWebhookEvent(null, 1000), false);
});

test('setWebhook: kiểm tra bắt buộc URL https:// và độ dài secret token 8-256 ký tự', async () => {
  await assert.rejects(
    () => setWebhook({ url: 'http://example.com/webhook' }),
    (error) => error instanceof ValidationError && error.statusCode === 400,
  );
  await assert.rejects(
    () => setWebhook({ url: 'not-a-url' }),
    (error) => error instanceof ValidationError && error.statusCode === 400,
  );
  await assert.rejects(
    () => setWebhook({ url: 'https://example.com/webhook', secretToken: 'short' }),
    (error) => error instanceof ValidationError && error.statusCode === 400,
  );
});

test('zaloWebhook controller: Fast ACK, dedupe và chặn secret sai', async () => {
  clearWebhookDedupeCache();
  const prevSecret = env.zaloWebhookSecret;
  env.zaloWebhookSecret = 'test-secret-1234';

  const makeMockRes = () => {
    const out = { statusCode: 200, body: null };
    return {
      out,
      status(code) {
        out.statusCode = code;
        return this;
      },
      json(data) {
        out.body = data;
        return this;
      },
    };
  };

  try {
    // Sai secret => 401
    await assert.rejects(
      () =>
        zaloWebhook(
          {
            get: () => 'wrong-secret',
            body: { message: { message_id: 'dup-1' } },
          },
          makeMockRes(),
        ),
      (error) => error instanceof AppError && error.statusCode === 401,
    );

    // Hợp lệ lần 1 => 200 accepted
    const res1 = makeMockRes();
    await zaloWebhook(
      {
        get: () => 'test-secret-1234',
        body: { message: { message_id: 'dup-1' } },
      },
      res1,
    );
    assert.equal(res1.out.statusCode, 200);
    assert.deepEqual(res1.out.body, { ok: true, accepted: true });

    // Hợp lệ lần 2 trùng message_id => 200 duplicate
    const res2 = makeMockRes();
    await zaloWebhook(
      {
        get: () => 'test-secret-1234',
        body: { message: { message_id: 'dup-1' } },
      },
      res2,
    );
    assert.equal(res2.out.statusCode, 200);
    assert.deepEqual(res2.out.body, { ok: true, duplicate: true });
  } finally {
    env.zaloWebhookSecret = prevSecret;
    clearWebhookDedupeCache();
  }
});

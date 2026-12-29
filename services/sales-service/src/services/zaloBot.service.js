import crypto from 'node:crypto';
import { withTransaction } from '../config/db.js';
import { env } from '../config/env.js';
import { AppError } from '../errors/AppError.js';
import { normalizeVietnamesePhone } from '../utils/phone.js';
import { generateSixDigitOtp, getLoyaltyRuleSummary } from './loyalty.service.js';
import * as CustomerModel from '../models/customer.model.js';
import * as PointTransactionModel from '../models/pointTransaction.model.js';
import * as ZaloLinkOtpModel from '../models/zaloLinkOtp.model.js';
import * as zaloBotClient from '../clients/zaloBot.client.js';

const HELP_KEYWORDS = new Set([
  '/start',
  '/help',
  'start',
  'help',
  'menu',
  '/menu',
  '0',
  'hi',
  'hello',
  'xin chào',
  'xin chao',
  'chào',
  'chao',
  'hướng dẫn',
  'huong dan',
]);

const POINTS_KEYWORDS = new Set([
  '/diem',
  'diem',
  'điểm',
  'xem điểm',
  'xem diem',
  'tra cứu',
  'tra cuu',
  'điểm thưởng',
  'diem thuong',
  '1',
]);

const HISTORY_KEYWORDS = new Set([
  '/lichsu',
  'lichsu',
  'lịch sử',
  'lich su',
  'lịch sử điểm',
  'lich su diem',
  '2',
]);

const LIST_KEYWORDS = new Set([
  '/list',
  'list',
  'ds',
  '/ds',
  'danh sách',
  'danh sach',
  'sdt',
  '/sdt',
  '3',
]);

const LINK_GUIDE_KEYWORDS = new Set(['4']);

const UNLINK_KEYWORDS = new Set([
  '/huylienket',
  'huylienket',
  'hủy liên kết',
  'huỷ liên kết',
  'huy lien ket',
  '5',
]);

const LINK_WITH_OTP_PREFIX_PATTERN = /^(?:\/?lienket|\/?lk|\/?dk)\s+(\S+)\s+(\d{6})(?:\s+(.+))?$/i;
const BARE_PHONE_WITH_OTP_PATTERN = /^(\S+)\s+(\d{6})$/;
const OTP_COMMAND_PATTERN = /^\/?(?:otp|xacnhan)\s+(\d{6})$/i;
const SIX_DIGIT_OTP_PATTERN = /^\d{6}$/;
const LINK_PREFIX_PATTERN = /^(?:\/?lienket|\/?lk|\/?dk)\s+(\S+)(?:\s+(.+))?$/i;
const POINTS_PHONE_PATTERN = /^\/?(?:diem|điểm)\s+(\S+)$/i;
const HISTORY_PHONE_PATTERN = /^\/?(?:lichsu|lịch\s*sử)\s+(\S+)$/i;
const UNLINK_ALL_PATTERN = /^\/?(?:huylienket|hủy\s*liên\s*kết|huỷ\s*liên\s*kết)\s+(?:tatca|all|tất\s*cả)$/i;
const UNLINK_PHONE_PATTERN = /^\/?(?:huylienket|hủy\s*liên\s*kết|huỷ\s*liên\s*kết)\s+(\S+)$/i;

const webhookDedupeCache = new Map();
const WEBHOOK_DEDUPE_MAX_SIZE = 5000;
const WEBHOOK_DEDUPE_PRUNE_THRESHOLD = 1000;

/**
 * Trích xuất khóa chống xử lý trùng cho sự kiện webhook Zalo.
 * @param {object} payload
 * @returns {string|null}
 */
export function extractEventDedupeKey(payload) {
  if (!payload || typeof payload !== 'object') return null;
  const body =
    payload.result && typeof payload.result === 'object' && !Array.isArray(payload.result)
      ? payload.result
      : payload;

  const rawKey =
    body.message?.message_id ??
    body.message?.msg_id ??
    body.update_id ??
    null;

  if (rawKey === null || rawKey === undefined) return null;
  const key = String(rawKey).trim();
  return key || null;
}

/**
 * Kiểm tra xem sự kiện webhook có bị trùng trong cửa sổ TTL hay không.
 * Nếu chưa trùng thì lưu khóa vào cache bộ nhớ.
 *
 * @param {string|null} key
 * @param {number} [ttlMs]
 * @returns {boolean}
 */
export function isDuplicateWebhookEvent(key, ttlMs = 300_000) {
  if (!key) return false;
  const now = Date.now();

  if (webhookDedupeCache.size > WEBHOOK_DEDUPE_PRUNE_THRESHOLD) {
    for (const [entryKey, expiresAt] of webhookDedupeCache.entries()) {
      if (expiresAt <= now) {
        webhookDedupeCache.delete(entryKey);
      }
    }
  }

  const existingExpiry = webhookDedupeCache.get(key);
  if (existingExpiry !== undefined && existingExpiry > now) {
    return true;
  }

  if (webhookDedupeCache.size >= WEBHOOK_DEDUPE_MAX_SIZE) {
    const oldestKey = webhookDedupeCache.keys().next().value;
    if (oldestKey !== undefined) {
      webhookDedupeCache.delete(oldestKey);
    }
  }

  webhookDedupeCache.set(key, now + ttlMs);
  return false;
}

/**
 * Xóa cache chống trùng webhook (chủ yếu dùng trong unit test).
 */
export function clearWebhookDedupeCache() {
  webhookDedupeCache.clear();
}

/**
 * Xác thực header `X-Bot-Api-Secret-Token` của webhook Zalo Bot.
 * Nếu `expectedSecret` để trống: bỏ qua khi `requireSecret` = false, ngược lại trả 503.
 *
 * @param {string | undefined} headerValue
 * @param {string | null} [expectedSecret]
 * @param {{ requireSecret?: boolean }} [options]
 */
export function verifyZaloWebhookSecret(
  headerValue,
  expectedSecret = env.zaloWebhookSecret,
  { requireSecret = false } = {},
) {
  if (!expectedSecret) {
    if (requireSecret) {
      throw new AppError(
        'Chưa cấu hình ZALO_WEBHOOK_SECRET bắt buộc cho webhook Zalo ở môi trường production.',
        {
          statusCode: 503,
          code: 'ZALO_WEBHOOK_SECRET_REQUIRED',
        },
      );
    }
    return;
  }

  const actual = String(headerValue ?? '');
  const expectedBuf = Buffer.from(expectedSecret, 'utf8');
  const actualBuf = Buffer.from(actual, 'utf8');

  if (expectedBuf.length !== actualBuf.length || !crypto.timingSafeEqual(expectedBuf, actualBuf)) {
    throw new AppError('Webhook Zalo không hợp lệ (sai secret token).', {
      statusCode: 401,
      code: 'INVALID_WEBHOOK_SIGNATURE',
    });
  }
}

/**
 * Trích xuất tin nhắn văn bản đến từ payload Webhook hoặc getUpdates của Zalo Bot.
 * Bỏ qua tin nhắn từ bot (`is_bot: true`) hoặc không phải văn bản.
 *
 * @param {object} payload
 * @returns {{ chatId: string, text: string, displayName: string|null, eventName: string|null } | null}
 */
export function extractIncomingMessage(payload) {
  if (!payload || typeof payload !== 'object') return null;

  const body =
    payload.result && typeof payload.result === 'object' && !Array.isArray(payload.result)
      ? payload.result
      : payload;

  const eventName = typeof body.event_name === 'string' ? body.event_name : null;
  if (eventName && eventName !== 'message.text.received') {
    return null;
  }

  const message = body.message;
  if (!message || typeof message !== 'object') return null;
  if (message.from?.is_bot === true) return null;

  const chatId = message.chat?.id ?? message.from?.id;
  const text = typeof message.text === 'string' ? message.text.trim() : '';

  if (!chatId || !text) return null;

  const displayNameRaw =
    message.from?.display_name ?? message.from?.first_name ?? message.from?.name ?? null;
  const displayName = displayNameRaw ? String(displayNameRaw).trim().slice(0, 150) || null : null;

  return {
    chatId: String(chatId),
    text,
    displayName,
    eventName,
  };
}

/**
 * Phát hiện sự kiện tin nhắn Zalo không hỗ trợ (`message.unsupported.received`),
 * ví dụ khi Zalo tự chuyển số điện thoại đã kết bạn thành danh thiếp.
 *
 * @param {object} payload
 * @returns {{ chatId: string, eventName: string } | null}
 */
export function extractUnsupportedMessage(payload) {
  if (!payload || typeof payload !== 'object') return null;

  const body =
    payload.result && typeof payload.result === 'object' && !Array.isArray(payload.result)
      ? payload.result
      : payload;

  if (body.event_name !== 'message.unsupported.received') {
    return null;
  }

  if (body.message?.from?.is_bot === true) {
    return null;
  }

  const chatId = body.message?.chat?.id ?? body.message?.from?.id ?? body.sender?.id;
  if (!chatId) return null;

  return {
    chatId: String(chatId),
    eventName: body.event_name,
  };
}

/**
 * Phân tích câu lệnh người dùng gửi cho Zalo Bot.
 *
 * @param {string} rawText
 * @returns {{ type: 'help' | 'link' | 'link_with_otp' | 'link_guide' | 'verify_otp' | 'points' | 'history' | 'list' | 'unlink' | 'unknown', phone?: string|null, otp?: string, fullName?: string|null, all?: boolean }}
 */
export function parseBotCommand(rawText) {
  const text = String(rawText ?? '').trim();
  if (!text) return { type: 'unknown' };

  const normalized = text.toLowerCase().replace(/\s+/g, ' ');

  if (HELP_KEYWORDS.has(normalized)) {
    return { type: 'help' };
  }
  if (POINTS_KEYWORDS.has(normalized)) {
    return { type: 'points', phone: null };
  }
  if (HISTORY_KEYWORDS.has(normalized)) {
    return { type: 'history', phone: null };
  }
  if (LIST_KEYWORDS.has(normalized)) {
    return { type: 'list' };
  }
  if (LINK_GUIDE_KEYWORDS.has(normalized)) {
    return { type: 'link_guide' };
  }
  if (UNLINK_KEYWORDS.has(normalized)) {
    return { type: 'unlink', phone: null, all: false };
  }

  if (UNLINK_ALL_PATTERN.test(normalized)) {
    return { type: 'unlink', phone: null, all: true };
  }

  const unlinkPhoneMatch = text.match(UNLINK_PHONE_PATTERN);
  if (unlinkPhoneMatch) {
    const phone = normalizeVietnamesePhone(unlinkPhoneMatch[1]);
    return phone ? { type: 'unlink', phone, all: false } : { type: 'unknown' };
  }

  const pointsPhoneMatch = text.match(POINTS_PHONE_PATTERN);
  if (pointsPhoneMatch) {
    const phone = normalizeVietnamesePhone(pointsPhoneMatch[1]);
    return phone ? { type: 'points', phone } : { type: 'unknown' };
  }

  const historyPhoneMatch = text.match(HISTORY_PHONE_PATTERN);
  if (historyPhoneMatch) {
    const phone = normalizeVietnamesePhone(historyPhoneMatch[1]);
    return phone ? { type: 'history', phone } : { type: 'unknown' };
  }

  if (SIX_DIGIT_OTP_PATTERN.test(text)) {
    return { type: 'verify_otp', otp: text };
  }

  const otpCmdMatch = text.match(OTP_COMMAND_PATTERN);
  if (otpCmdMatch) {
    return { type: 'verify_otp', otp: otpCmdMatch[1] };
  }

  const linkWithOtpMatch = text.match(LINK_WITH_OTP_PREFIX_PATTERN);
  if (linkWithOtpMatch) {
    const phone = normalizeVietnamesePhone(linkWithOtpMatch[1]);
    if (phone) {
      const fullName = linkWithOtpMatch[3] ? linkWithOtpMatch[3].trim().slice(0, 150) || null : null;
      return { type: 'link_with_otp', phone, otp: linkWithOtpMatch[2], fullName };
    }
    return { type: 'unknown' };
  }

  const barePhoneOtpMatch = text.match(BARE_PHONE_WITH_OTP_PATTERN);
  if (barePhoneOtpMatch) {
    const phone = normalizeVietnamesePhone(barePhoneOtpMatch[1]);
    if (phone) {
      return { type: 'link_with_otp', phone, otp: barePhoneOtpMatch[2], fullName: null };
    }
  }

  const linkMatch = text.match(LINK_PREFIX_PATTERN);
  if (linkMatch) {
    const phone = normalizeVietnamesePhone(linkMatch[1]);
    if (phone) {
      const fullName = linkMatch[2] ? linkMatch[2].trim().slice(0, 150) || null : null;
      return { type: 'link', phone, fullName };
    }
    return { type: 'unknown' };
  }

  const barePhone = normalizeVietnamesePhone(text);
  if (barePhone) {
    return { type: 'link', phone: barePhone, fullName: null };
  }

  return { type: 'unknown' };
}

function buildHelpMessage() {
  return [
    '💊 Bot tích điểm Nhà thuốc — MENU',
    `Tỷ lệ tích điểm: ${getLoyaltyRuleSummary()}`,
    '',
    'Gửi số tương ứng để chọn nhanh:',
    '1️⃣ Xem điểm hiện tại (diem [SĐT])',
    '2️⃣ Lịch sử 5 giao dịch gần nhất (lichsu [SĐT])',
    '3️⃣ SĐT đã liên kết với Zalo này (list)',
    '4️⃣ Hướng dẫn liên kết thêm SĐT bằng OTP 6 số',
    '5️⃣ Hủy liên kết SĐT (huylienket <SĐT|tatca>)',
    '0️⃣ Mở lại menu (menu / help)',
  ].join('\n');
}

function buildLinkGuideMessage() {
  const ttlMinutes = Math.max(1, Math.round(env.zaloOtpTtlSeconds / 60));
  return [
    '🔐 Hướng dẫn liên kết SĐT bằng OTP 6 số:',
    '1. Gửi: lk 0901234567 (hoặc lienket 0901234567)',
    '   Mẹo: thêm "lk " phía trước để tránh Zalo tự chuyển SĐT thành danh thiếp.',
    `2. Hỏi nhân viên nhà thuốc để nhận mã OTP 6 số (hiệu lực ${ttlMinutes} phút)`,
    '3. Gửi lại mã 6 số (vd: 123456 hoặc "otp 123456") để hoàn tất',
    '   Hoặc gửi nhanh: "lk 0901234567 123456"',
    '   (1 Zalo có thể liên kết nhiều SĐT khác nhau)',
    '',
    'Gửi 0 hoặc "menu" để quay lại menu.',
  ].join('\n');
}

function formatHistoryDate(value) {
  const date = value instanceof Date ? value : new Date(value);
  if (Number.isNaN(date.getTime())) return '';
  return new Intl.DateTimeFormat('vi-VN', {
    timeZone: 'Asia/Saigon',
    day: '2-digit',
    month: '2-digit',
    year: 'numeric',
  }).format(date);
}

function isOtpMatch(expectedOtp, inputOtp) {
  const expectedBuf = Buffer.from(String(expectedOtp), 'utf8');
  const actualBuf = Buffer.from(String(inputOtp), 'utf8');
  if (expectedBuf.length !== actualBuf.length) return false;
  return crypto.timingSafeEqual(expectedBuf, actualBuf);
}

async function handleLinkCommand({ chatId, phone, fullName, displayName }) {
  const resolvedName = fullName || displayName || null;
  const ttlMinutes = Math.max(1, Math.round(env.zaloOtpTtlSeconds / 60));

  return withTransaction(async (client) => {
    const ensured = await CustomerModel.findOrCreateByPhone(
      { phone, fullName: resolvedName },
      client,
    );
    const customer = await CustomerModel.findByIdForUpdate(ensured.id, client);

    if (customer.zaloChatId && customer.zaloChatId !== chatId) {
      return [
        `Số điện thoại ${phone} đã được liên kết với một tài khoản Zalo khác.`,
        'Vui lòng liên hệ nhân viên nhà thuốc để được hỗ trợ.',
      ].join('\n');
    }

    if (customer.zaloChatId === chatId) {
      return [
        `Số điện thoại ${customer.phone} đã được liên kết với Zalo của bạn.`,
        `• Tổng điểm hiện tại: ${customer.totalPoints} điểm`,
      ].join('\n');
    }

    const existingStaffOtp = await ZaloLinkOtpModel.findActiveByCustomerId(customer.id, client);
    await ZaloLinkOtpModel.invalidateActiveForChat(chatId, client);

    if (existingStaffOtp && !existingStaffOtp.zaloChatId) {
      // Nhân viên đã cấp sẵn OTP trước khi khách nhắn → giữ nguyên mã trên màn hình nhân viên.
      await ZaloLinkOtpModel.attachChatId(
        existingStaffOtp.id,
        { zaloChatId: chatId, fullName: resolvedName },
        client,
      );
    } else {
      await ZaloLinkOtpModel.invalidateActiveForCustomer(customer.id, client);
      const expiresAt = new Date(Date.now() + env.zaloOtpTtlSeconds * 1000);
      await ZaloLinkOtpModel.create(
        {
          customerId: customer.id,
          phone: customer.phone,
          zaloChatId: chatId,
          fullName: resolvedName,
          otpCode: generateSixDigitOtp(),
          maxAttempts: env.zaloOtpMaxAttempts,
          expiresAt,
          createdBy: null,
        },
        client,
      );
    }

    return [
      `🔐 Đã tạo yêu cầu liên kết SĐT ${customer.phone}.`,
      `Vui lòng hỏi nhân viên nhà thuốc để nhận mã OTP 6 số (hiệu lực ${ttlMinutes} phút).`,
      'Sau đó gửi mã 6 số vào đây (vd: 123456) để hoàn tất liên kết.',
    ].join('\n');
  });
}

async function verifyAndCompleteLink({ chatId, otpRecord, inputOtp, fallbackFullName }, client) {
  if (!otpRecord) {
    return [
      'Không tìm thấy yêu cầu liên kết OTP nào đang chờ.',
      'Hãy gửi "lk 0901234567" trước để tạo yêu cầu.',
    ].join('\n');
  }

  const expiresAt = otpRecord.expiresAt instanceof Date
    ? otpRecord.expiresAt
    : new Date(otpRecord.expiresAt);
  if (Number.isNaN(expiresAt.getTime()) || expiresAt.getTime() <= Date.now()) {
    await ZaloLinkOtpModel.markUsed(otpRecord.id, client);
    return [
      `Mã OTP cho SĐT ${otpRecord.phone} đã hết hạn.`,
      'Vui lòng gửi lại số điện thoại hoặc nhờ nhân viên cấp mã mới.',
    ].join('\n');
  }

  if (otpRecord.attempts >= otpRecord.maxAttempts) {
    await ZaloLinkOtpModel.markUsed(otpRecord.id, client);
    return [
      `Bạn đã nhập sai OTP quá ${otpRecord.maxAttempts} lần.`,
      'Vui lòng gửi lại số điện thoại hoặc nhờ nhân viên cấp mã mới.',
    ].join('\n');
  }

  if (!isOtpMatch(otpRecord.otpCode, inputOtp)) {
    const updatedOtp = await ZaloLinkOtpModel.incrementAttempts(otpRecord.id, client);
    const remaining = updatedOtp.maxAttempts - updatedOtp.attempts;
    if (remaining <= 0) {
      await ZaloLinkOtpModel.markUsed(otpRecord.id, client);
      return [
        `Mã OTP không đúng. Bạn đã vượt quá số lần thử tối đa (${updatedOtp.maxAttempts} lần).`,
        'Vui lòng gửi lại số điện thoại hoặc nhờ nhân viên cấp mã mới.',
      ].join('\n');
    }
    return `Mã OTP không đúng. Bạn còn ${remaining} lần thử.`;
  }

  const customer = await CustomerModel.findByIdForUpdate(otpRecord.customerId, client);
  if (!customer) {
    await ZaloLinkOtpModel.markUsed(otpRecord.id, client);
    return 'Không tìm thấy hồ sơ khách hàng cho mã OTP này.';
  }

  if (customer.zaloChatId && customer.zaloChatId !== chatId) {
    await ZaloLinkOtpModel.markUsed(otpRecord.id, client);
    return [
      `Số điện thoại ${customer.phone} đã được liên kết với một tài khoản Zalo khác.`,
      'Vui lòng liên hệ nhân viên nhà thuốc để được hỗ trợ.',
    ].join('\n');
  }

  const updated =
    customer.zaloChatId === chatId
      ? customer
      : await CustomerModel.linkZaloChatId(
          customer.id,
          { zaloChatId: chatId, fullName: otpRecord.fullName || fallbackFullName || null },
          client,
        );

  await ZaloLinkOtpModel.markUsed(otpRecord.id, client);

  return [
    '✅ Xác thực OTP và liên kết thành công!',
    `• Số điện thoại: ${updated.phone}`,
    updated.fullName ? `• Khách hàng: ${updated.fullName}` : null,
    `• Tổng điểm hiện tại: ${updated.totalPoints} điểm`,
    '',
    'Mỗi khi thanh toán đủ tại quầy bằng SĐT này, điểm sẽ tự động cộng và báo qua đây.',
  ]
    .filter(Boolean)
    .join('\n');
}

async function handleVerifyOtpCommand({ chatId, otp, displayName }) {
  return withTransaction(async (client) => {
    const otpRecord = await ZaloLinkOtpModel.findActiveByChatId(chatId, client);
    return verifyAndCompleteLink(
      { chatId, otpRecord, inputOtp: otp, fallbackFullName: displayName },
      client,
    );
  });
}

async function handleLinkWithOtpCommand({ chatId, phone, otp, fullName, displayName }) {
  return withTransaction(async (client) => {
    const otpRecord = await ZaloLinkOtpModel.findActiveByPhone(phone, client);
    if (otpRecord && otpRecord.zaloChatId && otpRecord.zaloChatId !== chatId) {
      return [
        `Mã OTP cho SĐT ${phone} đang gắn với một tài khoản Zalo khác.`,
        'Vui lòng liên hệ nhân viên nhà thuốc để được hỗ trợ.',
      ].join('\n');
    }

    return verifyAndCompleteLink(
      {
        chatId,
        otpRecord,
        inputOtp: otp,
        fallbackFullName: fullName || displayName || null,
      },
      client,
    );
  });
}

async function handlePointsCommand(chatId, targetPhone = null) {
  const customers = await CustomerModel.findAllByZaloChatId(chatId);
  if (customers.length === 0) {
    return [
      'Bạn chưa liên kết số điện thoại tích điểm.',
      'Hãy gửi "lk 0901234567" để tạo yêu cầu liên kết.',
    ].join('\n');
  }

  if (targetPhone) {
    const customer = customers.find((c) => c.phone === targetPhone);
    if (!customer) {
      return `Số điện thoại ${targetPhone} chưa được liên kết với Zalo này.`;
    }
    return [
      `💳 Thông tin tích điểm`,
      customer.fullName ? `• Khách hàng: ${customer.fullName}` : null,
      `• SĐT: ${customer.phone}`,
      `• Tổng điểm hiện tại: ${customer.totalPoints} điểm`,
      `Tỷ lệ: ${getLoyaltyRuleSummary()}`,
    ]
      .filter(Boolean)
      .join('\n');
  }

  if (customers.length === 1) {
    const customer = customers[0];
    return [
      `💳 Thông tin tích điểm`,
      customer.fullName ? `• Khách hàng: ${customer.fullName}` : null,
      `• SĐT: ${customer.phone}`,
      `• Tổng điểm hiện tại: ${customer.totalPoints} điểm`,
      `Tỷ lệ: ${getLoyaltyRuleSummary()}`,
    ]
      .filter(Boolean)
      .join('\n');
  }

  const totalCombined = customers.reduce((sum, c) => sum + c.totalPoints, 0);
  const lines = customers.map((c, idx) => {
    const namePart = c.fullName ? ` (${c.fullName})` : '';
    return `${idx + 1}. ${c.phone}${namePart}: ${c.totalPoints} điểm`;
  });

  return [
    `💳 Điểm tích lũy các SĐT đã liên kết (${customers.length}):`,
    ...lines,
    `• Tổng cộng: ${totalCombined} điểm`,
    `Tỷ lệ: ${getLoyaltyRuleSummary()}`,
  ].join('\n');
}

async function handleHistoryCommand(chatId, targetPhone = null) {
  const customers = await CustomerModel.findAllByZaloChatId(chatId);
  if (customers.length === 0) {
    return [
      'Bạn chưa liên kết số điện thoại tích điểm.',
      'Hãy gửi "lk 0901234567" để tạo yêu cầu liên kết.',
    ].join('\n');
  }

  if (targetPhone || customers.length === 1) {
    const customer = targetPhone
      ? customers.find((c) => c.phone === targetPhone)
      : customers[0];
    if (!customer) {
      return `Số điện thoại ${targetPhone} chưa được liên kết với Zalo này.`;
    }

    const transactions = await PointTransactionModel.findByCustomerId(customer.id, {
      limit: 5,
      offset: 0,
    });

    if (transactions.length === 0) {
      return [
        `📋 Lịch sử điểm (${customer.phone})`,
        'Chưa có giao dịch điểm nào.',
        `Tổng điểm hiện tại: ${customer.totalPoints} điểm`,
      ].join('\n');
    }

    const lines = transactions.map((tx) => {
      const sign = tx.pointsChange > 0 ? `+${tx.pointsChange}` : `${tx.pointsChange}`;
      const dateStr = formatHistoryDate(tx.createdAt);
      const label = tx.note || tx.type;
      return `• ${dateStr}: ${sign} điểm — ${label}`;
    });

    return [
      `📋 5 giao dịch điểm gần nhất (${customer.phone})`,
      ...lines,
      `Tổng điểm hiện tại: ${customer.totalPoints} điểm`,
    ].join('\n');
  }

  const phoneById = new Map(customers.map((c) => [c.id, c.phone]));
  const transactions = await PointTransactionModel.findByCustomerIds(
    customers.map((c) => c.id),
    { limit: 5, offset: 0 },
  );

  if (transactions.length === 0) {
    return [
      `📋 Lịch sử điểm (${customers.length} SĐT đã liên kết)`,
      'Chưa có giao dịch điểm nào.',
    ].join('\n');
  }

  const lines = transactions.map((tx) => {
    const sign = tx.pointsChange > 0 ? `+${tx.pointsChange}` : `${tx.pointsChange}`;
    const dateStr = formatHistoryDate(tx.createdAt);
    const phone = phoneById.get(tx.customerId) ?? '';
    const label = tx.note || tx.type;
    return `• ${dateStr} [${phone}]: ${sign} điểm — ${label}`;
  });

  return [
    `📋 5 giao dịch điểm gần nhất (${customers.length} SĐT):`,
    ...lines,
    'Gửi "lichsu <SĐT>" để lọc riêng 1 số.',
  ].join('\n');
}

async function handleListCommand(chatId) {
  const customers = await CustomerModel.findAllByZaloChatId(chatId);
  if (customers.length === 0) {
    return [
      'Tài khoản Zalo này chưa liên kết số điện thoại nào.',
      'Hãy gửi "lk 0901234567" để tạo yêu cầu liên kết.',
    ].join('\n');
  }

  const lines = customers.map((c, idx) => {
    const namePart = c.fullName ? ` — ${c.fullName}` : '';
    return `${idx + 1}. ${c.phone}${namePart} (${c.totalPoints} điểm)`;
  });

  return [
    `📱 Danh sách SĐT đã liên kết (${customers.length}):`,
    ...lines,
  ].join('\n');
}

async function handleUnlinkCommand(chatId, { phone = null, all = false } = {}) {
  if (phone) {
    const unlinked = await CustomerModel.unlinkPhoneForZaloChatId(chatId, phone);
    if (!unlinked) {
      return `Số điện thoại ${phone} hiện không liên kết với tài khoản Zalo này.`;
    }
    return `Đã hủy liên kết Zalo khỏi số điện thoại ${unlinked.phone}. Điểm thưởng của số này vẫn được bảo lưu (${unlinked.totalPoints} điểm).`;
  }

  if (all) {
    const unlinkedList = await CustomerModel.unlinkZaloChatId(chatId);
    if (unlinkedList.length === 0) {
      return 'Tài khoản Zalo này hiện chưa liên kết với số điện thoại nào.';
    }
    const phones = unlinkedList.map((c) => c.phone).join(', ');
    return `Đã hủy liên kết toàn bộ ${unlinkedList.length} SĐT (${phones}). Điểm thưởng của các số này vẫn được bảo lưu.`;
  }

  const customers = await CustomerModel.findAllByZaloChatId(chatId);
  if (customers.length === 0) {
    return 'Tài khoản Zalo này hiện chưa liên kết với số điện thoại nào.';
  }

  if (customers.length === 1) {
    const unlinked = await CustomerModel.unlinkPhoneForZaloChatId(chatId, customers[0].phone);
    return `Đã hủy liên kết Zalo khỏi số điện thoại ${unlinked.phone}. Điểm thưởng của bạn vẫn được bảo lưu (${unlinked.totalPoints} điểm).`;
  }

  const lines = customers.map((c, idx) => `${idx + 1}. ${c.phone} (${c.totalPoints} điểm)`);
  return [
    `Zalo của bạn đang liên kết ${customers.length} SĐT:`,
    ...lines,
    'Gửi "huylienket <SĐT>" để hủy riêng 1 số, hoặc "huylienket tatca" để hủy tất cả.',
  ].join('\n');
}

/**
 * Xử lý một update từ Zalo Bot (dùng chung cho Webhook và Long Polling).
 *
 * @param {object} payload
 * @returns {Promise<{ handled: boolean, command?: string, chatId?: string, reason?: string }>}
 */
export async function handleZaloUpdate(payload) {
  const incoming = extractIncomingMessage(payload);
  if (!incoming) {
    const unsupported = extractUnsupportedMessage(payload);
    if (unsupported) {
      const hintText = [
        '⚠️ Zalo vừa chuyển tin nhắn của bạn thành danh thiếp hoặc định dạng bot chưa đọc được.',
        'Để liên kết số điện thoại, vui lòng thêm chữ "lk" phía trước:',
        '• Ví dụ: lk 0901234567',
        '• Hoặc kèm mã OTP: lk 0901234567 123456',
        '',
        'Gửi 0 hoặc "menu" để xem các lệnh hỗ trợ.',
      ].join('\n');

      if (zaloBotClient.isZaloBotConfigured()) {
        try {
          await zaloBotClient.sendMessage(unsupported.chatId, hintText);
        } catch (error) {
          console.error(
            `[sales-service] Không gửi được hướng dẫn Zalo tới chat ${unsupported.chatId}:`,
            error.message,
          );
        }
      }

      return {
        handled: true,
        command: 'unsupported_hint',
        chatId: unsupported.chatId,
      };
    }

    return { handled: false, reason: 'ignored_event' };
  }

  const command = parseBotCommand(incoming.text);
  let replyText;

  switch (command.type) {
    case 'help':
      replyText = buildHelpMessage();
      break;
    case 'link_guide':
      replyText = buildLinkGuideMessage();
      break;
    case 'link':
      replyText = await handleLinkCommand({
        chatId: incoming.chatId,
        phone: command.phone,
        fullName: command.fullName,
        displayName: incoming.displayName,
      });
      break;
    case 'verify_otp':
      replyText = await handleVerifyOtpCommand({
        chatId: incoming.chatId,
        otp: command.otp,
        displayName: incoming.displayName,
      });
      break;
    case 'link_with_otp':
      replyText = await handleLinkWithOtpCommand({
        chatId: incoming.chatId,
        phone: command.phone,
        otp: command.otp,
        fullName: command.fullName,
        displayName: incoming.displayName,
      });
      break;
    case 'points':
      replyText = await handlePointsCommand(incoming.chatId, command.phone);
      break;
    case 'history':
      replyText = await handleHistoryCommand(incoming.chatId, command.phone);
      break;
    case 'list':
      replyText = await handleListCommand(incoming.chatId);
      break;
    case 'unlink':
      replyText = await handleUnlinkCommand(incoming.chatId, {
        phone: command.phone,
        all: command.all,
      });
      break;
    default:
      replyText = [
        'Xin lỗi, tôi chưa hiểu yêu cầu của bạn.',
        'Gửi 0 hoặc "menu" để mở danh sách chọn nhanh (1–5).',
      ].join('\n');
      break;
  }

  if (zaloBotClient.isZaloBotConfigured()) {
    try {
      await zaloBotClient.sendMessage(incoming.chatId, replyText);
    } catch (error) {
      console.error(
        `[sales-service] Không gửi được phản hồi Zalo tới chat ${incoming.chatId}:`,
        error.message,
      );
    }
  }

  return {
    handled: true,
    command: command.type,
    chatId: incoming.chatId,
  };
}

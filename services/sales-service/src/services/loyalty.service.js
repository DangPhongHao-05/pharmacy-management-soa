import crypto from 'node:crypto';
import { withTransaction } from '../config/db.js';
import { env } from '../config/env.js';
import { ConflictError, NotFoundError } from '../errors/AppError.js';
import { POINT_TRANSACTION_TYPE } from '../constants/pointTransactionType.js';
import { calculateEarnedPoints, formatVnd } from '../utils/loyalty.js';
import * as CustomerModel from '../models/customer.model.js';
import * as PointTransactionModel from '../models/pointTransaction.model.js';
import * as ZaloLinkOtpModel from '../models/zaloLinkOtp.model.js';
import * as zaloBotClient from '../clients/zaloBot.client.js';

/**
 * Sinh mã OTP 6 chữ số ngẫu nhiên mật mã học.
 * @returns {string}
 */
export function generateSixDigitOtp() {
  return String(crypto.randomInt(100000, 1000000));
}

/**
 * Cộng điểm tích luỹ cho hoá đơn đã thanh toán đủ (chạy TRONG transaction chốt đơn).
 *
 * Idempotent theo `sale_id` nhờ partial unique index `idx_point_tx_unique_earn_sale`:
 * gọi lại (ví dụ PayOS gửi lặp webhook) sẽ không cộng trùng điểm.
 *
 * @param {object} sale phiếu bán đã chốt (có totalCents, customerId/customerPhone)
 * @param {import('pg').PoolClient} client
 * @returns {Promise<{ customer: object, transaction: object, pointsEarned: number } | null>}
 */
export async function awardPointsForSaleInTransaction(sale, client) {
  if (!sale) return null;

  const pointsEarned = calculateEarnedPoints(sale.totalCents);
  if (pointsEarned <= 0) return null;

  let customer = null;
  if (sale.customerId) {
    customer = await CustomerModel.findByIdForUpdate(sale.customerId, client);
  } else if (sale.customerPhone) {
    const ensured = await CustomerModel.findOrCreateByPhone({ phone: sale.customerPhone }, client);
    customer = await CustomerModel.findByIdForUpdate(ensured.id, client);
  }

  if (!customer) return null;

  const transaction = await PointTransactionModel.createEarnIfAbsent(
    {
      customerId: customer.id,
      saleId: sale.id,
      pointsChange: pointsEarned,
      orderAmountCents: sale.totalCents,
      note: `Tích điểm hoá đơn #${sale.id}`,
    },
    client,
  );

  // Đã từng cộng điểm cho hoá đơn này ⇒ không cộng lại.
  if (!transaction) {
    return null;
  }

  const updatedCustomer = await CustomerModel.adjustPoints(customer.id, pointsEarned, client);

  return {
    customer: updatedCustomer,
    transaction,
    pointsEarned,
  };
}

/**
 * Gửi thông báo Zalo sau khi cộng điểm (best-effort, không chặn/lỗi response thanh toán).
 * @param {{ customer: object, sale: object, invoice?: object|null, pointsEarned: number }} params
 */
export async function notifyPointsEarned({ customer, sale, invoice = null, pointsEarned }) {
  if (!zaloBotClient.isZaloBotConfigured()) return;
  if (!customer?.zaloChatId || !pointsEarned || pointsEarned <= 0) return;

  const orderLabel = invoice?.invoiceNumber || `#${sale.id}`;
  const message = [
    `🎉 Cảm ơn quý khách đã mua hàng tại nhà thuốc!`,
    `• Hoá đơn: ${orderLabel}`,
    `• Giá trị: ${formatVnd(sale.totalCents)}`,
    `• Điểm cộng: +${pointsEarned} điểm`,
    `• Tổng điểm hiện tại: ${customer.totalPoints} điểm`,
    `Gõ "diem" để tra cứu hoặc "lichsu" để xem lịch sử tích điểm.`,
  ].join('\n');

  try {
    await zaloBotClient.sendMessage(customer.zaloChatId, message);
  } catch (error) {
    console.warn(
      `[sales-service] Không gửi được thông báo tích điểm Zalo cho customer ${customer.id}:`,
      error.message,
    );
  }
}

/**
 * Gửi thông báo Zalo sau khi đổi/điều chỉnh điểm (best-effort).
 * @param {{ customer: object, pointsChange: number, type: string, note?: string|null }} params
 */
export async function notifyPointsChanged({ customer, pointsChange, type, note = null }) {
  if (!zaloBotClient.isZaloBotConfigured()) return;
  if (!customer?.zaloChatId || !pointsChange) return;

  const title =
    type === POINT_TRANSACTION_TYPE.REDEEM
      ? '🎁 Đổi điểm thành công'
      : 'ℹ️ Cập nhật điểm thưởng';
  const sign = pointsChange > 0 ? `+${pointsChange}` : `${pointsChange}`;
  const lines = [
    title,
    `• Biến động: ${sign} điểm`,
    `• Tổng điểm hiện tại: ${customer.totalPoints} điểm`,
  ];
  if (note) {
    lines.push(`• Ghi chú: ${note}`);
  }

  try {
    await zaloBotClient.sendMessage(customer.zaloChatId, lines.join('\n'));
  } catch (error) {
    console.warn(
      `[sales-service] Không gửi được thông báo biến động điểm Zalo cho customer ${customer.id}:`,
      error.message,
    );
  }
}

/**
 * Danh sách khách hàng tích điểm có lọc & phân trang.
 * @param {object} filters
 */
export async function listCustomers(filters) {
  const [items, total] = await Promise.all([
    CustomerModel.findAll(filters),
    CustomerModel.count(filters),
  ]);
  return { items, total };
}

/**
 * Tạo mới hoặc lấy lại khách hàng theo SĐT.
 * @param {{ phone: string, fullName?: string|null }} payload
 */
export async function createOrGetCustomer({ phone, fullName = null }) {
  const existing = await CustomerModel.findByPhone(phone);
  if (existing) {
    if (!existing.fullName && fullName) {
      const updated = await CustomerModel.findOrCreateByPhone({ phone, fullName });
      return { customer: updated, created: false };
    }
    return { customer: existing, created: false };
  }

  const customer = await CustomerModel.findOrCreateByPhone({ phone, fullName });
  return { customer, created: true };
}

/**
 * Lấy chi tiết khách hàng kèm lịch sử điểm gần nhất.
 * @param {string} customerId UUID
 * @param {{ limit?: number, offset?: number }} [pagination]
 */
export async function getCustomerWithTransactions(customerId, pagination = { limit: 20, offset: 0 }) {
  const customer = await CustomerModel.findById(customerId);
  if (!customer) {
    throw new NotFoundError(`Không tìm thấy khách hàng id = ${customerId}.`);
  }

  const [transactions, totalTransactions] = await Promise.all([
    PointTransactionModel.findByCustomerId(customerId, pagination),
    PointTransactionModel.countByCustomerId(customerId),
  ]);

  return { customer, transactions, totalTransactions };
}

/**
 * Lịch sử cộng/trừ điểm của một khách hàng.
 * @param {string} customerId UUID
 * @param {{ limit?: number, offset?: number }} [pagination]
 */
export async function listCustomerPointTransactions(customerId, pagination = {}) {
  const customer = await CustomerModel.findById(customerId);
  if (!customer) {
    throw new NotFoundError(`Không tìm thấy khách hàng id = ${customerId}.`);
  }

  const [items, total] = await Promise.all([
    PointTransactionModel.findByCustomerId(customerId, pagination),
    PointTransactionModel.countByCustomerId(customerId),
  ]);

  return { customer, items, total };
}

/**
 * Đổi/trừ điểm của khách hàng.
 * @param {{ customerId: string, points: number, saleId?: string|null, note?: string|null }} params
 */
export async function redeemPoints({ customerId, points, saleId = null, note = null }) {
  const result = await withTransaction(async (client) => {
    const customer = await CustomerModel.findByIdForUpdate(customerId, client);
    if (!customer) {
      throw new NotFoundError(`Không tìm thấy khách hàng id = ${customerId}.`);
    }

    if (customer.totalPoints < points) {
      throw new ConflictError(
        `Số điểm không đủ để đổi (hiện có ${customer.totalPoints}, cần ${points}).`,
        {
          code: 'INSUFFICIENT_POINTS',
          details: { totalPoints: customer.totalPoints, requestedPoints: points },
        },
      );
    }

    const transaction = await PointTransactionModel.create(
      {
        customerId,
        saleId,
        pointsChange: -points,
        type: POINT_TRANSACTION_TYPE.REDEEM,
        orderAmountCents: 0,
        note: note || (saleId ? `Đổi điểm cho hoá đơn #${saleId}` : 'Đổi điểm thưởng'),
      },
      client,
    );

    const updatedCustomer = await CustomerModel.adjustPoints(customerId, -points, client);
    return { customer: updatedCustomer, transaction };
  });

  void notifyPointsChanged({
    customer: result.customer,
    pointsChange: result.transaction.pointsChange,
    type: result.transaction.type,
    note: result.transaction.note,
  });

  return result;
}

/**
 * Điều chỉnh điểm thủ công (cộng hoặc trừ) kèm lý do.
 * @param {{ customerId: string, pointsChange: number, note: string }} params
 */
export async function adjustPoints({ customerId, pointsChange, note }) {
  const result = await withTransaction(async (client) => {
    const customer = await CustomerModel.findByIdForUpdate(customerId, client);
    if (!customer) {
      throw new NotFoundError(`Không tìm thấy khách hàng id = ${customerId}.`);
    }

    if (customer.totalPoints + pointsChange < 0) {
      throw new ConflictError(
        `Không thể trừ quá số điểm hiện có (hiện có ${customer.totalPoints}, điều chỉnh ${pointsChange}).`,
        {
          code: 'INSUFFICIENT_POINTS',
          details: { totalPoints: customer.totalPoints, pointsChange },
        },
      );
    }

    const transaction = await PointTransactionModel.create(
      {
        customerId,
        saleId: null,
        pointsChange,
        type: POINT_TRANSACTION_TYPE.ADJUST,
        orderAmountCents: 0,
        note,
      },
      client,
    );

    const updatedCustomer = await CustomerModel.adjustPoints(customerId, pointsChange, client);
    return { customer: updatedCustomer, transaction };
  });

  void notifyPointsChanged({
    customer: result.customer,
    pointsChange: result.transaction.pointsChange,
    type: result.transaction.type,
    note: result.transaction.note,
  });

  return result;
}

/**
 * Trả về cấu hình quy đổi điểm hiện tại.
 */
export function getLoyaltyRuleSummary() {
  return `${new Intl.NumberFormat('vi-VN').format(env.loyaltyVndPerPoint)}đ = 1 điểm`;
}

/**
 * Lấy mã OTP liên kết Zalo đang còn hiệu lực của khách hàng (cho nhân viên đọc).
 * @param {string} customerId UUID
 */
export async function getActiveZaloOtp(customerId) {
  const customer = await CustomerModel.findById(customerId);
  if (!customer) {
    throw new NotFoundError(`Không tìm thấy khách hàng id = ${customerId}.`);
  }

  const otp = await ZaloLinkOtpModel.findActiveByCustomerId(customerId);
  return { customer, otp };
}

/**
 * Nhân viên cấp mã OTP 6 số mới để khách hàng liên kết Zalo Bot.
 * Nếu đang có yêu cầu liên kết chờ từ một Zalo chat_id, giữ lại chat_id đó để khách chỉ cần gửi mã mới.
 *
 * @param {{ customerId: string, userId?: number|null }} params
 */
export async function issueZaloOtp({ customerId, userId = null }) {
  return withTransaction(async (client) => {
    const customer = await CustomerModel.findByIdForUpdate(customerId, client);
    if (!customer) {
      throw new NotFoundError(`Không tìm thấy khách hàng id = ${customerId}.`);
    }

    if (customer.zaloChatId) {
      throw new ConflictError(
        `Số điện thoại ${customer.phone} đã được liên kết với Zalo.`,
        { code: 'ZALO_ALREADY_LINKED' },
      );
    }

    const previousOtp = await ZaloLinkOtpModel.findActiveByCustomerId(customerId, client);
    await ZaloLinkOtpModel.invalidateActiveForCustomer(customerId, client);

    const expiresAt = new Date(Date.now() + env.zaloOtpTtlSeconds * 1000);
    const otp = await ZaloLinkOtpModel.create(
      {
        customerId: customer.id,
        phone: customer.phone,
        zaloChatId: previousOtp?.zaloChatId ?? null,
        fullName: previousOtp?.fullName ?? null,
        otpCode: generateSixDigitOtp(),
        maxAttempts: env.zaloOtpMaxAttempts,
        expiresAt,
        createdBy: userId,
      },
      client,
    );

    return { customer, otp };
  });
}

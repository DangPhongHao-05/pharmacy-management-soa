import {
  validateUuid,
  validateCreateCustomerPayload,
  validateCustomerListQuery,
  validatePaginationQuery,
  validateRedeemPointsPayload,
  validateAdjustPointsPayload,
} from '../utils/validators.js';
import {
  customerToApi,
  pointTransactionToApi,
  zaloLinkOtpToApi,
} from '../utils/serializers.js';
import * as loyaltyService from '../services/loyalty.service.js';

/**
 * GET /api/customers — danh sách khách hàng tích điểm.
 */
export async function listCustomers(req, res) {
  const filters = validateCustomerListQuery(req.query);
  const { items, total } = await loyaltyService.listCustomers(filters);

  res.json({
    items: items.map(customerToApi),
    total,
    limit: filters.limit,
    offset: filters.offset,
  });
}

/**
 * POST /api/customers — tạo mới hoặc trả lại khách hàng theo SĐT.
 */
export async function createCustomer(req, res) {
  const payload = validateCreateCustomerPayload(req.body);
  const { customer, created } = await loyaltyService.createOrGetCustomer(payload);

  res.status(created ? 201 : 200).json(customerToApi(customer));
}

/**
 * GET /api/customers/:customerId — thông tin khách hàng + lịch sử điểm gần nhất.
 */
export async function getCustomer(req, res) {
  const customerId = validateUuid(req.params.customerId, 'customerId');
  const pagination = validatePaginationQuery(req.query);
  const { customer, transactions, totalTransactions } =
    await loyaltyService.getCustomerWithTransactions(customerId, pagination);

  res.json({
    ...customerToApi(customer),
    transactions: transactions.map(pointTransactionToApi),
    totalTransactions,
  });
}

/**
 * GET /api/customers/:customerId/points — lịch sử cộng/trừ điểm.
 */
export async function listCustomerPoints(req, res) {
  const customerId = validateUuid(req.params.customerId, 'customerId');
  const pagination = validatePaginationQuery(req.query);
  const { customer, items, total } = await loyaltyService.listCustomerPointTransactions(
    customerId,
    pagination,
  );

  res.json({
    customerId: customer.id,
    totalPoints: customer.totalPoints,
    items: items.map(pointTransactionToApi),
    total,
    limit: pagination.limit,
    offset: pagination.offset,
  });
}

/**
 * POST /api/customers/:customerId/points/redeem — đổi/trừ điểm.
 */
export async function redeemPoints(req, res) {
  const customerId = validateUuid(req.params.customerId, 'customerId');
  const payload = validateRedeemPointsPayload(req.body);
  const { customer, transaction } = await loyaltyService.redeemPoints({
    customerId,
    ...payload,
  });

  res.status(201).json({
    customer: customerToApi(customer),
    transaction: pointTransactionToApi(transaction),
  });
}

/**
 * POST /api/customers/:customerId/points/adjust — điều chỉnh điểm thủ công.
 */
export async function adjustPoints(req, res) {
  const customerId = validateUuid(req.params.customerId, 'customerId');
  const payload = validateAdjustPointsPayload(req.body);
  const { customer, transaction } = await loyaltyService.adjustPoints({
    customerId,
    ...payload,
  });

  res.status(201).json({
    customer: customerToApi(customer),
    transaction: pointTransactionToApi(transaction),
  });
}

/**
 * GET /api/customers/:customerId/zalo-otp — xem mã OTP 6 số đang hiệu lực (nhân viên cung cấp cho khách).
 */
export async function getCustomerZaloOtp(req, res) {
  const customerId = validateUuid(req.params.customerId, 'customerId');
  const { customer, otp } = await loyaltyService.getActiveZaloOtp(customerId);

  res.json({
    customerId: customer.id,
    phone: customer.phone,
    zaloLinked: Boolean(customer.zaloChatId),
    otp: zaloLinkOtpToApi(otp),
  });
}

/**
 * POST /api/customers/:customerId/zalo-otp — cấp (hoặc tạo lại) mã OTP 6 số liên kết Zalo.
 */
export async function issueCustomerZaloOtp(req, res) {
  const customerId = validateUuid(req.params.customerId, 'customerId');
  const { customer, otp } = await loyaltyService.issueZaloOtp({
    customerId,
    userId: req.user?.id ?? null,
  });

  res.status(201).json({
    customerId: customer.id,
    phone: customer.phone,
    zaloLinked: Boolean(customer.zaloChatId),
    otp: zaloLinkOtpToApi(otp),
  });
}

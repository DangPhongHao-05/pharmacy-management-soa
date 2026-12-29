import path from "node:path";
import { fileURLToPath } from "node:url";
import dotenv from "dotenv";

const currentDir = path.dirname(fileURLToPath(import.meta.url));
const envFile = path.resolve(currentDir, "../../.env");

dotenv.config({ path: envFile });

const REQUIRED_VARIABLES = ["SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_URL"];

const missing = REQUIRED_VARIABLES.filter((key) => !process.env[key]);
if (missing.length > 0) {
  throw new Error(
    `Missing required environment variables: ${missing.join(", ")}. ` +
      "Copy .env.example to .env and fill in the values.",
  );
}

const toBoolean = (value, fallback) => {
  if (value === undefined || value === "") return fallback;
  return !["false", "0", "no", "off"].includes(String(value).toLowerCase());
};

const toPositiveInt = (value, fallback) => {
  const parsed = Number.parseInt(value, 10);
  return Number.isFinite(parsed) && parsed > 0 ? parsed : fallback;
};

const toNonNegativeInt = (value, fallback) => {
  const parsed = Number.parseInt(value, 10);
  return Number.isFinite(parsed) && parsed >= 0 ? parsed : fallback;
};

const port = Number(process.env.SOA_PHARMACY_MANAGEMENT_SALES_PORT ?? 8300);
const publicUrl = (
  process.env.SOA_PHARMACY_MANAGEMENT_SALES_PUBLIC_URL ??
  `http://localhost:${port}`
).replace(/\/+$/, "");

export const env = {
  nodeEnv: process.env.NODE_ENV ?? "development",
  port,
  databaseUrl: process.env.SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_URL,
  databaseSsl: toBoolean(
    process.env.SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_SSL,
    true,
  ),

  // Core Service: source of truth for medicine stock and expiry dates.
  coreServiceUrl: (
    process.env.SOA_PHARMACY_MANAGEMENT_SALES_CORE_SERVICE_URL ??
    "http://localhost:8200"
  ).replace(/\/+$/, ""),
  coreGrpcUrl: (
    process.env.SOA_PHARMACY_MANAGEMENT_SALES_CORE_GRPC_URL ?? "localhost:5001"
  ).replace(/^https?:\/\//, ""), // Tự động loại bỏ http:// nếu lỡ nhập nhầm trong .env
  coreServiceTimeoutMs: toPositiveInt(
    process.env.SOA_PHARMACY_MANAGEMENT_SALES_CORE_SERVICE_TIMEOUT_MS,
    5000,
  ),
  coreServiceRetries: toPositiveInt(
    process.env.SOA_PHARMACY_MANAGEMENT_SALES_CORE_SERVICE_RETRIES,
    2,
  ),
  stockPrecheck: toBoolean(
    process.env.SOA_PHARMACY_MANAGEMENT_SALES_STOCK_PRECHECK,
    true,
  ),

  // HS512 signer key shared with auth-service (optional, see middlewares/auth.js).
  jwtSignerKey:
    process.env.SOA_PHARMACY_MANAGEMENT_SALES_JWT_SIGNER_KEY || null,

  // PayOS online payment (optional: thiếu khoá thì API PayOS trả 503).
  payosClientId:
    process.env.SOA_PHARMACY_MANAGEMENT_SALES_PAYOS_CLIENT_ID ||
    process.env.PAYOS_CLIENT_ID ||
    null,
  payosApiKey:
    process.env.SOA_PHARMACY_MANAGEMENT_SALES_PAYOS_API_KEY ||
    process.env.PAYOS_API_KEY ||
    null,
  payosChecksumKey:
    process.env.SOA_PHARMACY_MANAGEMENT_SALES_PAYOS_CHECKSUM_KEY ||
    process.env.PAYOS_CHECKSUM_KEY ||
    null,
  payosPublicUrl: publicUrl,
  payosReturnUrl:
    process.env.SOA_PHARMACY_MANAGEMENT_SALES_PAYOS_RETURN_URL ||
    process.env.PAYOS_RETURN_URL ||
    `${publicUrl}/api/sale/payos/return`,
  payosCancelUrl:
    process.env.SOA_PHARMACY_MANAGEMENT_SALES_PAYOS_CANCEL_URL ||
    process.env.PAYOS_CANCEL_URL ||
    `${publicUrl}/api/sale/payos/cancel`,
  payosLinkTtlSeconds: toPositiveInt(process.env.PAYOS_LINK_TTL_SECONDS, 900),
  payosMinAmount: toPositiveInt(process.env.PAYOS_MIN_AMOUNT, 1000),
  payosTimeoutMs: toPositiveInt(process.env.PAYOS_TIMEOUT_MS, 10000),

  // Zalo Bot loyalty points (optional: thiếu token thì tắt gửi/nhận tin Zalo).
  zaloBotToken: process.env.ZALO_BOT_TOKEN || null,
  zaloBotApiBaseUrl: (
    process.env.ZALO_BOT_API_BASE_URL ?? "https://bot-api.zaloplatforms.com"
  ).replace(/\/+$/, ""),
  zaloWebhookSecret: process.env.ZALO_WEBHOOK_SECRET || null,
  zaloWebhookUrl:
    process.env.ZALO_WEBHOOK_URL?.trim() ||
    (publicUrl.startsWith("https://")
      ? `${publicUrl}/api/sale/webhooks/zalo`
      : null),
  zaloWebhookAutoRegister: toBoolean(
    process.env.ZALO_WEBHOOK_AUTO_REGISTER,
    true,
  ),
  zaloBotMode: String(process.env.ZALO_BOT_MODE ?? "webhook")
    .trim()
    .toLowerCase(),
  zaloBotTimeoutMs: toPositiveInt(process.env.ZALO_BOT_TIMEOUT_MS, 10000),
  zaloOtpTtlSeconds: toPositiveInt(process.env.ZALO_OTP_TTL_SECONDS, 300),
  zaloOtpMaxAttempts: toPositiveInt(process.env.ZALO_OTP_MAX_ATTEMPTS, 5),
  loyaltyVndPerPoint: toPositiveInt(process.env.LOYALTY_VND_PER_POINT, 10000),
  loyaltyRedeemVndPerPoint: toPositiveInt(process.env.LOYALTY_REDEEM_VND_PER_POINT, 1000),
  staffMaxDiscountPercent: toNonNegativeInt(
    process.env.SOA_PHARMACY_MANAGEMENT_SALES_STAFF_MAX_DISCOUNT_PERCENT,
    0,
  ),
  sweeperIntervalMs: toPositiveInt(
    process.env.SOA_PHARMACY_MANAGEMENT_SALES_SWEEPER_INTERVAL_MS,
    60000,
  ),
  pendingSaleTtlMinutes: toPositiveInt(
    process.env.SOA_PHARMACY_MANAGEMENT_SALES_PENDING_TTL_MINUTES,
    60,
  ),
};

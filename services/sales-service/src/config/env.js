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

export const env = {
  nodeEnv: process.env.NODE_ENV ?? "development",
  port: Number(process.env.SOA_PHARMACY_MANAGEMENT_SALES_PORT ?? 3000),
  databaseUrl: process.env.SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_URL,
  databaseSsl: toBoolean(
    process.env.SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_SSL,
    true,
  ),

  // Core Service: source of truth for medicine stock and expiry dates.
  coreServiceUrl: (
    process.env.SOA_PHARMACY_MANAGEMENT_SALES_CORE_SERVICE_URL ??
    "http://localhost:5000"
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

  // HS256 signer key shared with auth-service (optional, see middlewares/auth.js).
  jwtSignerKey:
    process.env.SOA_PHARMACY_MANAGEMENT_SALES_JWT_SIGNER_KEY || null,

  // payOS online payment gateway (optional; required only when using payOS endpoints).
  payos: {
    clientId:
      process.env.SOA_PHARMACY_MANAGEMENT_SALES_PAYOS_CLIENT_ID ||
      process.env.PAYOS_CLIENT_ID ||
      null,
    apiKey:
      process.env.SOA_PHARMACY_MANAGEMENT_SALES_PAYOS_API_KEY ||
      process.env.PAYOS_API_KEY ||
      null,
    checksumKey:
      process.env.SOA_PHARMACY_MANAGEMENT_SALES_PAYOS_CHECKSUM_KEY ||
      process.env.PAYOS_CHECKSUM_KEY ||
      null,
    returnUrl:
      process.env.SOA_PHARMACY_MANAGEMENT_SALES_PAYOS_RETURN_URL ||
      process.env.PAYOS_RETURN_URL ||
      "http://localhost:3000/api/payments/payos/return",
    cancelUrl:
      process.env.SOA_PHARMACY_MANAGEMENT_SALES_PAYOS_CANCEL_URL ||
      process.env.PAYOS_CANCEL_URL ||
      "http://localhost:3000/api/payments/payos/cancel",
  },
};

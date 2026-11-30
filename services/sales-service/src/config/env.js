import path from 'node:path';
import { fileURLToPath } from 'node:url';
import dotenv from 'dotenv';

const currentDir = path.dirname(fileURLToPath(import.meta.url));
const envFile = path.resolve(currentDir, '../../.env');

dotenv.config({ path: envFile });

const REQUIRED_VARIABLES = ['SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_URL'];

const missing = REQUIRED_VARIABLES.filter((key) => !process.env[key]);
if (missing.length > 0) {
  throw new Error(
    `Missing required environment variables: ${missing.join(', ')}. ` +
      'Copy .env.example to .env and fill in the values.',
  );
}

const toBoolean = (value, fallback) => {
  if (value === undefined || value === '') return fallback;
  return !['false', '0', 'no', 'off'].includes(String(value).toLowerCase());
};

export const env = {
  nodeEnv: process.env.NODE_ENV ?? 'development',
  port: Number(process.env.SOA_PHARMACY_MANAGEMENT_SALES_PORT ?? 3000),
  databaseUrl: process.env.SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_URL,
  databaseSsl: toBoolean(process.env.SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_SSL, true),
};

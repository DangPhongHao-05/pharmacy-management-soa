-- ============================================================================
-- 000_base_sales.sql — Base schema cho sales-service (chạy trước 001_payment.sql)
--
-- Khắc phục khoảng trống thiếu base DDL đã ghi nhận trong:
--   docs/report/2026-12-11-sales-missing-base-schema.md
-- Script idempotent: an toàn khi chạy lại trên DB đã có bảng.
-- ============================================================================

BEGIN;

CREATE TABLE IF NOT EXISTS sales (
  id              BIGSERIAL PRIMARY KEY,
  creator_user_id BIGINT NOT NULL,
  total_price     NUMERIC(12,2) NOT NULL DEFAULT 0,
  status          VARCHAR(20) NOT NULL DEFAULT 'PENDING',
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS sale_details (
  id          BIGSERIAL PRIMARY KEY,
  sale_id     BIGINT NOT NULL REFERENCES sales (id) ON DELETE CASCADE,
  medicine_id BIGINT NOT NULL,
  batch_id    BIGINT NOT NULL,
  quantity    INTEGER NOT NULL CHECK (quantity > 0),
  unit_price  NUMERIC(12,2) NOT NULL CHECK (unit_price >= 0)
);

CREATE INDEX IF NOT EXISTS idx_sale_details_sale_id ON sale_details (sale_id);
CREATE INDEX IF NOT EXISTS idx_sales_created_at ON sales (created_at DESC);

COMMIT;

-- ============================================================================
-- 002_payos.sql — Thanh toán online qua PayOS (sales-service)
--
-- Phạm vi:
--   1. Bảng payment_intents: ý định thanh toán online (chưa phải tiền đã thu).
--   2. Thêm 'PAYOS' vào CHECK payment_method của payments.
--   3. Liên kết payments.payos_intent_id -> payment_intents (UNIQUE).
--
-- Chạy thủ công trên Supabase SQL Editor (xem db/README.md). Script idempotent.
-- Tham chiếu thiết kế: docs/payos-online-payment-report.md
-- ============================================================================

BEGIN;

-- 1. Ý định thanh toán online ------------------------------------------------
CREATE TABLE IF NOT EXISTS payment_intents (
  intent_id             BIGSERIAL PRIMARY KEY,
  sale_id               BIGINT NOT NULL REFERENCES sales (id) ON DELETE CASCADE,
  amount                NUMERIC(12,2) NOT NULL CHECK (amount > 0),
  status                VARCHAR(20) NOT NULL DEFAULT 'PENDING'
                        CHECK (status IN (
                          'PENDING', 'PAID', 'PAID_UNSETTLED', 'UNDERPAID',
                          'CANCELLED', 'EXPIRED', 'FAILED'
                        )),
  -- orderCode gửi PayOS chính là intent_id, nên không cần cột riêng.
  payos_payment_link_id VARCHAR(120),
  checkout_url          TEXT,
  qr_code               TEXT,
  expires_at            TIMESTAMPTZ,
  last_error            TEXT,
  created_by            BIGINT NOT NULL,
  created_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at            TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Mỗi phiếu bán chỉ có tối đa một link PayOS đang chờ.
CREATE UNIQUE INDEX IF NOT EXISTS uq_payment_intents_pending_sale
  ON payment_intents (sale_id)
  WHERE status = 'PENDING';

CREATE UNIQUE INDEX IF NOT EXISTS uq_payment_intents_link
  ON payment_intents (payos_payment_link_id)
  WHERE payos_payment_link_id IS NOT NULL;

-- 2. Cho phép phương thức PAYOS trong sổ thanh toán --------------------------
ALTER TABLE payments DROP CONSTRAINT IF EXISTS payments_payment_method_check;
ALTER TABLE payments ADD CONSTRAINT payments_payment_method_check
  CHECK (payment_method IN ('CASH', 'BANK_TRANSFER', 'CARD', 'E_WALLET', 'PAYOS'));

-- 3. Liên kết payment với intent --------------------------------------------
ALTER TABLE payments ADD COLUMN IF NOT EXISTS payos_intent_id BIGINT;

ALTER TABLE payments DROP CONSTRAINT IF EXISTS payments_payos_intent_id_fkey;
ALTER TABLE payments ADD CONSTRAINT payments_payos_intent_id_fkey
  FOREIGN KEY (payos_intent_id) REFERENCES payment_intents (intent_id);

CREATE UNIQUE INDEX IF NOT EXISTS uq_payments_payos_intent
  ON payments (payos_intent_id)
  WHERE payos_intent_id IS NOT NULL;

COMMIT;
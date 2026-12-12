-- ============================================================================
-- 001_payment.sql — Chức năng thanh toán (sales-service)
--
-- Nguồn tài liệu:
--   docs/srs.md            §6.1 (bảng Sales / SaleItems / Payments / Invoices)
--                          §6.2 (quan hệ 1–N, 1–0..1)
--                          §6.3 (quy tắc toàn vẹn dữ liệu)
--   docs/db-schema.md      §3 (sales_db), §7 (ghi chú thiết kế)
--
-- Kiểu tiền: NUMERIC(12,2) theo docs/db-schema.md §3.
-- Chạy file này trên Supabase SQL Editor (xem db/README.md).
-- Script idempotent: có thể chạy lại nhiều lần.
-- ============================================================================

BEGIN;

-- ----------------------------------------------------------------------------
-- 0. Đồng bộ kiểu tiền của các cột đã có về DECIMAL(12,2) (docs/db-schema.md §3)
--    ALTER TYPE chỉ nới rộng kiểu, không mất dữ liệu.
-- ----------------------------------------------------------------------------
ALTER TABLE sales
  ALTER COLUMN total_price TYPE NUMERIC(12,2) USING total_price::numeric;

ALTER TABLE sale_details
  ALTER COLUMN unit_price TYPE NUMERIC(12,2) USING unit_price::numeric;

-- ----------------------------------------------------------------------------
-- 1. Sales — srs §6.1: Subtotal, DiscountAmount, TotalAmount, PaymentStatus
-- ----------------------------------------------------------------------------
ALTER TABLE sales
  ADD COLUMN IF NOT EXISTS subtotal          NUMERIC(12,2) NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS discount_amount   NUMERIC(12,2) NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS payment_status    VARCHAR(20)  NOT NULL DEFAULT 'PENDING',
  ADD COLUMN IF NOT EXISTS paid_at           TIMESTAMPTZ,
  -- Bổ sung ngoài tài liệu: mốc xác nhận đã trừ kho (phục vụ đối soát).
  ADD COLUMN IF NOT EXISTS stock_deducted_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS updated_at        TIMESTAMPTZ  NOT NULL DEFAULT now();

-- Dữ liệu cũ: cột subtotal mới mặc định 0 sẽ vi phạm sales_amounts_check
-- (total_price = subtotal - discount_amount) với mọi phiếu đã có total_price > 0.
-- Coi các phiếu cũ là không giảm giá để bảo toàn total_price.
UPDATE sales
   SET subtotal        = total_price,
       discount_amount = 0
 WHERE subtotal = 0
   AND discount_amount = 0
   AND total_price <> 0;

-- Phiếu đã COMPLETED trước khi có payment_status được coi là đã thanh toán
-- (dùng created_at làm mốc paid_at gần đúng, không ghi đè paid_at đã có).
UPDATE sales
   SET payment_status = 'PAID',
       paid_at        = COALESCE(paid_at, created_at)
 WHERE status = 'COMPLETED'
   AND payment_status = 'PENDING';

-- PaymentStatus tách khỏi SaleStatus (srs §6.1)
ALTER TABLE sales DROP CONSTRAINT IF EXISTS sales_payment_status_check;
ALTER TABLE sales ADD CONSTRAINT sales_payment_status_check
  CHECK (payment_status IN ('PENDING', 'PARTIAL', 'PAID', 'REFUNDED'));

-- TotalAmount = Subtotal − DiscountAmount (srs §6.1 + §6.3)
ALTER TABLE sales DROP CONSTRAINT IF EXISTS sales_amounts_check;
ALTER TABLE sales ADD CONSTRAINT sales_amounts_check
  CHECK (
    subtotal >= 0
    AND discount_amount >= 0
    AND discount_amount <= subtotal
    AND total_price = subtotal - discount_amount
  );

-- ----------------------------------------------------------------------------
-- 2. SaleItems (bảng sale_details) — srs §6.1:
--    MedicineUnitID, Quantity (theo đơn vị bán), QuantityBase, UnitPrice, LineTotal
--    srs §6.3: mọi số lượng tồn/bán tính theo đơn vị cơ sở (QuantityBase).
-- ----------------------------------------------------------------------------
ALTER TABLE sale_details
  ADD COLUMN IF NOT EXISTS medicine_unit_id  BIGINT,
  ADD COLUMN IF NOT EXISTS unit_name         VARCHAR(30),
  ADD COLUMN IF NOT EXISTS conversion_factor INTEGER NOT NULL DEFAULT 1,
  ADD COLUMN IF NOT EXISTS quantity_base     INTEGER,
  ADD COLUMN IF NOT EXISTS line_total        NUMERIC(12,2),
  -- Bổ sung ngoài tài liệu: snapshot tên thuốc để in lại hóa đơn (srs §6.3
  -- "lịch sử hóa đơn không thay đổi").
  ADD COLUMN IF NOT EXISTS medicine_name     VARCHAR(200);

-- Dữ liệu cũ (nếu có) được coi là bán theo đơn vị cơ sở: hệ số 1.
UPDATE sale_details
   SET quantity_base = quantity
 WHERE quantity_base IS NULL;

UPDATE sale_details
   SET line_total = quantity * unit_price
 WHERE line_total IS NULL;

ALTER TABLE sale_details ALTER COLUMN quantity_base SET NOT NULL;
ALTER TABLE sale_details ALTER COLUMN line_total    SET NOT NULL;

ALTER TABLE sale_details DROP CONSTRAINT IF EXISTS sale_details_factor_positive;
ALTER TABLE sale_details ADD CONSTRAINT sale_details_factor_positive
  CHECK (conversion_factor > 0);

ALTER TABLE sale_details DROP CONSTRAINT IF EXISTS sale_details_quantity_base_positive;
ALTER TABLE sale_details ADD CONSTRAINT sale_details_quantity_base_positive
  CHECK (quantity_base > 0);

ALTER TABLE sale_details DROP CONSTRAINT IF EXISTS sale_details_unit_consistency;
ALTER TABLE sale_details ADD CONSTRAINT sale_details_unit_consistency
  CHECK (quantity * conversion_factor = quantity_base);

ALTER TABLE sale_details DROP CONSTRAINT IF EXISTS sale_details_line_total_check;
ALTER TABLE sale_details ADD CONSTRAINT sale_details_line_total_check
  CHECK (line_total = quantity * unit_price);

-- ----------------------------------------------------------------------------
-- 3. Payments — srs §6.1: PaymentMethod, Amount, PaidAt, PaymentStatus,
--    TransactionReference (NULL nếu thanh toán tiền mặt)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS payments (
  payment_id            BIGSERIAL PRIMARY KEY,
  sale_id               BIGINT NOT NULL REFERENCES sales (id) ON DELETE CASCADE,
  payment_method        VARCHAR(20) NOT NULL
                        CHECK (payment_method IN ('CASH', 'BANK_TRANSFER', 'CARD', 'E_WALLET')),
  amount                NUMERIC(12,2) NOT NULL CHECK (amount > 0),
  paid_at               TIMESTAMPTZ NOT NULL DEFAULT now(),
  payment_status        VARCHAR(20) NOT NULL DEFAULT 'PAID'
                        CHECK (payment_status IN ('PENDING', 'PAID', 'FAILED', 'REFUNDED')),
  transaction_reference VARCHAR(120),
  -- Bổ sung ngoài tài liệu: tiền mặt thối lại + chống thu trùng + người thu.
  cash_received         NUMERIC(12,2) CHECK (cash_received IS NULL OR cash_received >= amount),
  change_amount         NUMERIC(12,2) CHECK (change_amount IS NULL OR change_amount >= 0),
  idempotency_key       VARCHAR(80) UNIQUE,
  created_by            BIGINT NOT NULL,
  -- srs §6.1: TransactionReference có thể NULL nếu thanh toán tiền mặt.
  CONSTRAINT payments_reference_required
    CHECK (payment_method = 'CASH' OR transaction_reference IS NOT NULL),
  CONSTRAINT payments_change_consistency
    CHECK (
      (change_amount IS NULL AND cash_received IS NULL)
      OR (change_amount = cash_received - amount)
    )
);

CREATE INDEX IF NOT EXISTS idx_payments_sale_id ON payments (sale_id, paid_at DESC);

-- ----------------------------------------------------------------------------
-- 4. Invoices — srs §6.1: SaleID (FK, UNIQUE), InvoiceNumber, IssuedAt, TotalAmount
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS invoices (
  invoice_id     BIGSERIAL PRIMARY KEY,
  sale_id        BIGINT NOT NULL UNIQUE REFERENCES sales (id) ON DELETE CASCADE,
  invoice_number VARCHAR(40) NOT NULL UNIQUE,
  issued_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  total_amount   NUMERIC(12,2) NOT NULL CHECK (total_amount >= 0)
);

COMMIT;

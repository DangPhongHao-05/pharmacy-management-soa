-- 1. Tạo bảng khách hàng tích điểm & liên kết Zalo Bot
CREATE TABLE IF NOT EXISTS customers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    phone VARCHAR(20) NOT NULL UNIQUE,
    full_name VARCHAR(150),
    zalo_chat_id VARCHAR(100) UNIQUE,
    total_points INTEGER NOT NULL DEFAULT 0 CHECK (total_points >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. Tạo bảng lịch sử cộng / trừ điểm
CREATE TABLE IF NOT EXISTS point_transactions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_id UUID NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
    sale_id VARCHAR(100),
    points_change INTEGER NOT NULL CHECK (points_change <> 0),
    type VARCHAR(20) NOT NULL CHECK (type IN ('EARN', 'REDEEM', 'ADJUST')),
    order_amount NUMERIC(15, 2) DEFAULT 0,
    note TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. Index tối ưu tra cứu & chống cộng trùng điểm khi PayOS gọi lặp Webhook
CREATE INDEX IF NOT EXISTS idx_customers_phone ON customers (phone);
CREATE INDEX IF NOT EXISTS idx_customers_zalo_chat_id ON customers (zalo_chat_id);
CREATE INDEX IF NOT EXISTS idx_point_tx_customer_created ON point_transactions (customer_id, created_at DESC);
CREATE UNIQUE INDEX IF NOT EXISTS idx_point_tx_unique_earn_sale
ON point_transactions (sale_id)
WHERE type = 'EARN' AND sale_id IS NOT NULL;

-- 4. Tự động cập nhật updated_at cho bảng customers
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_customers_updated_at ON customers;
CREATE TRIGGER trg_customers_updated_at
BEFORE UPDATE ON customers
FOR EACH ROW
EXECUTE FUNCTION update_updated_at_column();

-- 5. Gắn thêm cột khách hàng vào bảng hóa đơn (sales)
ALTER TABLE sales
ADD COLUMN IF NOT EXISTS customer_id UUID REFERENCES customers(id) ON DELETE SET NULL,
ADD COLUMN IF NOT EXISTS customer_phone VARCHAR(20);

CREATE INDEX IF NOT EXISTS idx_sales_customer_id ON sales (customer_id);

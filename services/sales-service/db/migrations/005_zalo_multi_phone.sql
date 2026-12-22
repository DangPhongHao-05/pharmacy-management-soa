-- Cho phép 1 tài khoản Zalo (zalo_chat_id) liên kết nhiều số điện thoại
ALTER TABLE customers
DROP CONSTRAINT IF EXISTS customers_zalo_chat_id_key;

CREATE INDEX IF NOT EXISTS idx_customers_zalo_chat_id ON customers (zalo_chat_id);

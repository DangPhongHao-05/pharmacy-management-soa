-- Bổ sung bảng lưu mã OTP 6 số do nhân viên cấp để xác thực liên kết Zalo Bot
CREATE TABLE IF NOT EXISTS zalo_link_otps (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_id UUID NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
    phone VARCHAR(20) NOT NULL,
    zalo_chat_id VARCHAR(100),
    full_name VARCHAR(150),
    otp_code VARCHAR(6) NOT NULL CHECK (otp_code ~ '^\d{6}$'),
    attempts INTEGER NOT NULL DEFAULT 0 CHECK (attempts >= 0),
    max_attempts INTEGER NOT NULL DEFAULT 5 CHECK (max_attempts > 0),
    expires_at TIMESTAMPTZ NOT NULL,
    used_at TIMESTAMPTZ,
    created_by INTEGER,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_zalo_link_otps_customer_active
ON zalo_link_otps (customer_id, created_at DESC)
WHERE used_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_zalo_link_otps_chat_active
ON zalo_link_otps (zalo_chat_id, created_at DESC)
WHERE used_at IS NULL AND zalo_chat_id IS NOT NULL;

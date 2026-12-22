# Database — sales-service (`sales_db`)

## Cấu trúc

| Bảng | Nguồn tài liệu | Mô tả |
|---|---|---|
| `sales` | `docs/srs.md` §6.1, `docs/db-schema.md` §3.1 | Phiếu bán: Subtotal / DiscountAmount / TotalAmount / PaymentStatus / SaleStatus |
| `sale_details` | `docs/srs.md` §6.1, `docs/db-schema.md` §3.2 | Dòng bán: lô xuất, đơn vị bán, quy đổi đơn vị cơ sở, giá tại thời điểm bán |
| `payments` | `docs/srs.md` §6.1 | Thanh toán đã thu (1 phiếu bán – N lần), gồm `PAYOS` |
| `payment_intents` | Bổ sung cho PayOS — `docs/payos-online-payment-report.md` | Ý định thanh toán online: link/QR, trạng thái, hết hạn, lỗi |
| `invoices` | `docs/srs.md` §6.1 | Hóa đơn (1 phiếu bán – 0..1 hóa đơn) |
| `customers` | Bổ sung cho tích điểm Zalo Bot (`003_loyalty_zalo.sql`) | Khách hàng tích điểm & liên kết `zalo_chat_id` |
| `point_transactions` | Bổ sung cho tích điểm Zalo Bot (`003_loyalty_zalo.sql`) | Lịch sử cộng / trừ / điều chỉnh điểm (`EARN` / `REDEEM` / `ADJUST`) |
| `zalo_link_otps` | Bổ sung xác thực OTP 6 số (`004_zalo_link_otp.sql`) | Mã OTP do nhân viên cấp để xác nhận liên kết SĐT với Zalo Bot |

## Chạy migration

Migration được viết để chạy **thủ công** trên Supabase SQL Editor (service không có
công cụ migration tự động, không thêm dependency ngoài phạm vi).

1. Mở Supabase Dashboard → SQL Editor.
2. Dán và chạy lần lượt nội dung các file trong `db/migrations/` theo thứ tự tăng dần.
3. Kiểm tra lại:

```sql
\d sales
\d sale_details
\d payments
\d payment_intents
\d invoices
\d customers
\d point_transactions
\d zalo_link_otps
```

Script dùng `IF NOT EXISTS` / `DROP CONSTRAINT IF EXISTS` nên **chạy lại nhiều lần vẫn an toàn**.

## Lưu ý

- Kiểu tiền là `NUMERIC(12,2)` theo `docs/db-schema.md` §3.
- `payments.transaction_reference` được phép `NULL` **chỉ khi** `payment_method = 'CASH'`
  (`docs/srs.md` §6.1).
- `invoices.sale_id` có `UNIQUE` để bảo đảm quan hệ 1–0..1 (`docs/srs.md` §6.2).
- `payments.payment_method` nhận thêm `'PAYOS'`; `payments.payos_intent_id` trỏ tới
  `payment_intents` và có partial UNIQUE (mỗi intent chỉ sinh tối đa một payment).
- `payment_intents` có partial UNIQUE `(sale_id) WHERE status = 'PENDING'`: mỗi phiếu chỉ có
  tối đa một link PayOS đang chờ.
- `orderCode` gửi PayOS chính là `payment_intents.intent_id`, không cần cột riêng.
- `payment_intents.status`: `PENDING | PAID | PAID_UNSETTLED | UNDERPAID | CANCELLED | EXPIRED | FAILED`.
  `PAID_UNSETTLED` = tiền đã vào nhưng chưa chốt được đơn (cần hoàn tiền thủ công).
- Các cột không có trong tài liệu (`cash_received`, `change_amount`, `idempotency_key`,
  `created_by`, `stock_deducted_at`, `medicine_name`, `unit_name`, `conversion_factor`,
  `updated_at`) là phần bổ sung có chủ đích — xem báo cáo trong `docs/report/`.
- Migration `003_loyalty_zalo.sql` bổ sung bảng `customers`, `point_transactions`, trigger
  `trg_customers_updated_at`, partial unique index `idx_point_tx_unique_earn_sale` (chống cộng
  trùng điểm khi webhook PayOS gọi lặp), và hai cột `customer_id`, `customer_phone` trên `sales`.
- Migration `004_zalo_link_otp.sql` bổ sung bảng `zalo_link_otps` lưu mã OTP 6 số có thời hạn
  và giới hạn số lần thử sai để chống người khác cướp liên kết SĐT trên Zalo Bot.
- Migration `005_zalo_multi_phone.sql` gỡ ràng buộc `UNIQUE` trên `customers.zalo_chat_id` để
  1 tài khoản Zalo có thể liên kết nhiều SĐT (mỗi SĐT vẫn chỉ gắn với tối đa 1 Zalo).

## Trạng thái môi trường hiện tại

Cập nhật 2026-12-11: host trong `.env` đã phân giải được; `001_payment.sql` và
`002_payos.sql` **đã được áp dụng** (`sales`, `sale_details`, `payments`, `payment_intents`,
`invoices` tồn tại, đủ cột/CHECK/index; đã có giao dịch bán hoàn tất).
Báo cáo cũ về `ENOTFOUND` (`docs/report/2026-12-09-payment-db-unreachable.md`) chỉ còn giá trị lịch sử.

Migration đã được làm cứng thêm cho DB **đang có dữ liệu**: trước khi thêm `sales_amounts_check`,
script backfill `subtotal = total_price`/`discount_amount = 0` cho phiếu cũ, và đánh dấu
`payment_status = 'PAID'` cho các phiếu `COMPLETED` cũ. Nhờ vậy chạy lại/lần đầu trên dữ liệu cũ
không bị rollback vì CHECK constraint.

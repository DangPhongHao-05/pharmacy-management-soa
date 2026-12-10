# Database — sales-service (`sales_db`)

## Cấu trúc

| Bảng | Nguồn tài liệu | Mô tả |
|---|---|---|
| `sales` | `docs/srs.md` §6.1, `docs/db-schema.md` §3.1 | Phiếu bán: Subtotal / DiscountAmount / TotalAmount / PaymentStatus / SaleStatus |
| `sale_details` | `docs/srs.md` §6.1, `docs/db-schema.md` §3.2 | Dòng bán: lô xuất, đơn vị bán, quy đổi đơn vị cơ sở, giá tại thời điểm bán |
| `payments` | `docs/srs.md` §6.1 | Thanh toán (1 phiếu bán – N lần thanh toán) |
| `invoices` | `docs/srs.md` §6.1 | Hóa đơn (1 phiếu bán – 0..1 hóa đơn) |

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
\d invoices
```

Script dùng `IF NOT EXISTS` / `DROP CONSTRAINT IF EXISTS` nên **chạy lại nhiều lần vẫn an toàn**.

## Lưu ý

- Kiểu tiền là `NUMERIC(12,2)` theo `docs/db-schema.md` §3.
- `payments.transaction_reference` được phép `NULL` **chỉ khi** `payment_method = 'CASH'`
  (`docs/srs.md` §6.1).
- `invoices.sale_id` có `UNIQUE` để bảo đảm quan hệ 1–0..1 (`docs/srs.md` §6.2).
- Các cột không có trong tài liệu (`cash_received`, `change_amount`, `idempotency_key`,
  `created_by`, `stock_deducted_at`, `medicine_name`, `unit_name`, `conversion_factor`,
  `updated_at`) là phần bổ sung có chủ đích — xem báo cáo trong `docs/report/`.

## Trạng thái môi trường hiện tại

`SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_URL` trong `.env` đang trỏ tới host không phân giải
được DNS (`ENOTFOUND`) nên migration **chưa được áp dụng/chưa kiểm thử được trên Supabase**.
Xem `docs/report/2026-12-09-payment-db-unreachable.md`.

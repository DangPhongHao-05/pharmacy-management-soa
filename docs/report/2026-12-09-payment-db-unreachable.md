# Báo cáo môi trường: database không truy cập được

- **Ngày:** 2026-12-09
- **Feature:** payment (sales-service)
- **Loại:** chặn kiểm thử / chặn áp dụng migration (không phải lỗi code)

---

## 1. Hiện tượng

`services/sales-service/.env` trỏ tới:

```
SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_URL=postgresql://...@db.oyenbjsbfqlpkkclqwef.supabase.co:5432/postgres
```

- `GET /health` trả HTTP 503:

```json
{
  "status": "error",
  "service": "sales-service",
  "db": "down",
  "message": "getaddrinfo ENOTFOUND db.oyenbjsbfqlpkkclqwef.supabase.co",
  "timestamp": "2026-12-09T15:06:00.775Z"
}
```

- Kiểm tra DNS độc lập:

```
Resolve-DnsName db.oyenbjsbfqlpkkclqwef.supabase.co
→ DNS name does not exist
```

Máy vẫn phân giải được tên miền khác (`google.com` OK), nên đây không phải lỗi mạng cục bộ —
host Supabase của project không còn tồn tại (project bị xoá/pause, hoặc tên project đã đổi).

---

## 2. Ảnh hưởng

| Hạng mục | Trạng thái |
|---|---|
| Áp dụng `db/migrations/001_payment.sql` | ❌ chưa chạy được |
| Kiểm thử tích hợp: tạo phiếu, thanh toán, trừ tồn, hóa đơn | ❌ chưa chạy được |
| Unit test (không cần DB) | ✅ 34 test đạt |
| Smoke test HTTP (nhánh validate/auth/404) | ✅ 11/11 đạt |

Nghĩa là: **toàn bộ logic đã viết xong nhưng chưa được chạy với dữ liệu thật**; các lỗi SQL
(tên cột, kiểu dữ liệu, ràng buộc) chỉ có thể phát hiện sau khi kết nối lại.

---

## 3. Cần làm để mở khoá

1. Unpause project Supabase hoặc tạo project mới.
2. Cập nhật `SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_URL` (và `..._SSL`) trong
   `services/sales-service/.env`.
3. Chạy `services/sales-service/db/migrations/001_payment.sql` trên SQL Editor
   (script idempotent, chạy lại an toàn).
4. Kiểm tra bảng/cột: `\d sales`, `\d sale_details`, `\d payments`, `\d invoices`.
5. `npm start` → `GET /health` phải trả `"db": "up"`.
6. Chạy kịch bản kiểm chứng ở `2026-12-09-payment-implementation.md` mục 7.

---

## 4. Ghi chú kỹ thuật

- Migration nới kiểu hai cột tiền đã có (`sales.total_price`, `sale_details.unit_price`) sang
  `NUMERIC(12,2)`. Nếu cột hiện tại đã là `numeric` thì câu lệnh không thay đổi gì (an toàn).
- Backfill cho `sale_details` giả định dữ liệu cũ bán theo **đơn vị cơ sở** (hệ số 1). Nếu bảng đã
  có dữ liệu bán theo đơn vị khác, cần rà lại trước khi chạy — hiện chưa xác minh được vì DB không
  truy cập được.
- Rủi ro nếu chạy migration trên dữ liệu cũ: CHECK `quantity * conversion_factor = quantity_base`
  sẽ chặn nếu có dòng lệch. Cách xử lý: chạy `SELECT ... WHERE quantity * conversion_factor <> quantity_base`
  sau backfill để kiểm tra trước khi thêm constraint.

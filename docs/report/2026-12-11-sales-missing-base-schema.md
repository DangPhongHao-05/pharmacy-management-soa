# Báo cáo thiếu schema gốc `sales_db` trong repo — database/

- **Ngày:** 2026-12-11
- **Service/Folder:** `services/sales-service/` (phụ thuộc); chủ sở hữu cần chốt: `database/`
- **Feature:** database / onboarding
- **Loại:** decision-needed (thiếu nguồn schema)
- **Phạm vi thay đổi:** chỉ ghi báo cáo; đã làm cứng migration trong folder service
- **Liên quan:** `database/README.md`, `services/sales-service/db/README.md`, `services/sales-service/db/migrations/001_payment.sql`

---

## 1. Hiện tượng / bối cảnh

Repo không có DDL tạo hai bảng gốc `sales` và `sale_details`. Migration duy nhất
(`001_payment.sql`) chỉ `ALTER TABLE` hai bảng này và `CREATE` thêm `payments`, `invoices`.
Vì vậy một máy mới/clone sạch không thể dựng `sales_db` từ repo, dù DB đang chạy đã có đủ 4 bảng.

## 2. Bằng chứng

- `database/README.md` chỉ có một dòng `database`, không có script.
- `services/sales-service/db/migrations/001_payment.sql` mở đầu bằng
  `ALTER TABLE sales ...` / `ALTER TABLE sale_details ...`, không có `CREATE TABLE sales/sale_details`.
- `services/sales-service/db/README.md` yêu cầu: "Cần có các bảng `sales`, `sale_details` (đã tồn tại)".
- Kiểm tra DB ngày 2026-12-11: `to_regclass` trả về đủ `sales`, `sale_details`, `payments`, `invoices`;
  dữ liệu thật đã có (2 phiếu bán hoàn tất). Nghĩa là schema tồn tại nhưng không có nguồn versioned.
- Vì vậy `sale_details` hiện có các cột gốc (`quantity`, `unit_price`, FK tới `sales`) không được ghi lại
  ở bất kỳ file SQL nào trong repo.

## 3. Ảnh hưởng

- Không thể dựng môi trường dev/CI từ repo, không thể disaster recovery, dễ schema drift giữa các máy.
- Người mới không biết cấu trúc gốc của `sales`/`sale_details`, dễ sửa migration sai giả định.
- Migration hiện tại không chạy được trên DB trống (đúng như tài liệu đã cảnh báo).

## 4. Cách xử lý tạm trong folder hiện tại

- Dùng DB hiện có làm nguồn tham chiếu.
- Đã làm cứng `001_payment.sql` để chạy được trên DB **đang có dữ liệu cũ**: backfill `subtotal`/`discount_amount`
  và `payment_status` trước khi thêm CHECK constraint (dry-run kèm ROLLBACK ngày 2026-12-11 đã pass).
- Không tự tạo `000_base.sql` vì có thể trùng trách nhiệm với `database/` và dễ sai so với schema thật.

## 5. Đề xuất / cần chốt

- Chốt nơi sở hữu schema gốc: `database/schema/sales_db/*.sql` (khuyến nghị) hay
  `services/sales-service/db/migrations/000_base.sql` (nếu service tự sở hữu DB).
- Nếu chọn `database/`: xuất DDL hiện tại của `sales`, `sale_details`, `payments`, `invoices` thành file versioned,
  kèm seed tối thiểu; migration service chỉ còn phần bổ sung.
- Nếu chọn `000_base.sql` trong service: cần quyết định vì thay đổi phạm vi sở hữu schema và thứ tự chạy migration.

## 6. Việc cần làm ở phần khác

- `database/` hoặc lead: chốt và cung cấp DDL gốc.
- Sau khi chốt: cập nhật `db/README.md`, `README.md`, và quy trình áp dụng migration (thủ công hay runner).
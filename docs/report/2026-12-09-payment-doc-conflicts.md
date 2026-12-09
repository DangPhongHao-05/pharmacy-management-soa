# Báo cáo mâu thuẫn tài liệu — Chức năng thanh toán

- **Ngày:** 2026-12-09
- **Feature:** payment (sales-service)
- **Loại:** tài liệu không thống nhất với nhau hoặc với code hiện có
- **Nguyên tắc áp dụng:** tài liệu được coi là đúng. Khi hai tài liệu nói khác nhau, bản triển khai
  chọn theo tài liệu đầy đủ hơn (`docs/srs.md`) và ghi lại tại đây để lead chốt.

---

## M1. Kiểu dữ liệu tiền: `DECIMAL(12,2)` (tài liệu) vs `long` (code Core)

**Bằng chứng**

- `docs/db-schema.md` §2.1 (dòng 25): `sale_price DECIMAL(12,2)`.
- `docs/db-schema.md` §3.1/§3.2: `total_amount DECIMAL(12,2)`, `unit_price DECIMAL(12,2)`.
- Nhưng `services/core-service/Core_Service/Core_Service/Models/Medicine.cs` dòng 16:
  `public long SalePrice { get; set; }` → cột thực tế là số nguyên (`bigint`).
- `services/sales-service/src/models/saleDetail.model.js` (bản trước khi sửa) cast
  `$4::bigint[]` cho `unit_price` → xác nhận cột hiện tại là số nguyên.

**Ảnh hưởng:** hai nguồn dữ liệu tiền khác kiểu; nếu ghi số thập phân vào cột `bigint` sẽ lỗi/truncate.

**Cách xử lý hiện tại**

- Bám tài liệu: tạo cột tiền mới là `NUMERIC(12,2)`; migration **nới rộng** `sales.total_price` và
  `sale_details.unit_price` từ kiểu số nguyên sang `NUMERIC(12,2)` (`db/migrations/001_payment.sql` mục 0).
- Trong code, tiền được tính bằng số nguyên cent (`src/utils/money.js`) để tránh sai số, chỉ đổi sang
  chuỗi `"123.45"` khi ghi DB.
- Snapshot đơn giá lấy từ client (số nguyên VND) vẫn ghi được vào `NUMERIC(12,2)`.

**Cần chốt:** giữ `NUMERIC(12,2)` (theo tài liệu) và đề nghị nhóm Core chuyển `SalePrice` sang
`decimal` — hay chấp nhận VND nguyên và cập nhật tài liệu thành `BIGINT`?

---

## M2. Số lần thanh toán: `1–N` (srs) vs “thanh toán một lần” (db-schema)

**Bằng chứng**

- `docs/srs.md` §6.2 (dòng 205): “Sales 1–N Payments; Sales 1–0..1 Invoices”.
- `docs/db-schema.md` §7 (dòng 144): “Thiết kế giả định một nhà thuốc, **thanh toán một lần** và hai vai trò cố định”.

**Ảnh hưởng:** quyết định này thay đổi thiết kế bảng `payments` (có hay không `UNIQUE(sale_id)`)
và luồng trạng thái `PENDING → PARTIAL → PAID`.

**Cách xử lý hiện tại:** theo `srs.md` (1–N) vì đây là tài liệu đặc tả đầy đủ; trường hợp
“một lần” chỉ là trường hợp riêng (1 bản ghi `payments`).

**Cần chốt:** giữ 1–N (hiện tại) hay siết thành đúng 1 lần? Nếu siết: thêm
`ALTER TABLE payments ADD CONSTRAINT payments_sale_unique UNIQUE (sale_id);` — ảnh hưởng
`services/sales-service/src/services/payment.service.js` (bỏ nhánh PARTIAL).

---

## M3. Ngữ nghĩa `sale_details.quantity`: đơn vị cơ sở (db-schema) vs đơn vị bán (srs)

**Bằng chứng**

- `docs/db-schema.md` §3.2 (dòng 98): `quantity INT — Số lượng theo đơn vị cơ sở`;
  §7 (dòng 136): “Số lượng trong ... SaleDetails luôn tính theo đơn vị cơ sở”.
- `docs/srs.md` §6.1 (dòng 171): `SaleItems` có **cả** `Quantity` và `QuantityBase`;
  §6.3 (dòng 213): “Mọi số lượng tồn được lưu theo đơn vị cơ sở (QuantityBase); khi nhập hoặc bán
  theo hộp/vỉ/viên, quy đổi bằng ConversionToBase”.

**Ảnh hưởng:** nếu giữ nghĩa cũ, không thể ghi nhận “bán 2 vỉ” (mất thông tin đơn vị bán);
nếu đổi nghĩa, dữ liệu cũ (nếu có) bị hiểu sai.

**Cách xử lý hiện tại:** theo `srs.md` — `quantity` = số lượng theo đơn vị bán,
`quantity_base` = số lượng theo đơn vị cơ sở; migration backfill `quantity_base = quantity`
cho dữ liệu cũ (coi như bán theo đơn vị cơ sở, hệ số 1) và thêm CHECK
`quantity * conversion_factor = quantity_base`.

**Cần chốt:** xác nhận `quantity` mang nghĩa “theo đơn vị bán” để cập nhật `docs/db-schema.md` §3.2.

---

## M4. Tên bảng/cột: srs (PascalCase) vs db-schema (snake_case) vs code hiện có

**Bằng chứng**

| Khái niệm | `srs.md` §6.1 | `db-schema.md` §3 | Code hiện có (trước khi sửa) |
|---|---|---|---|
| Phiếu bán | `Sales` | `Sales` | `sales` |
| Khoá chính phiếu bán | `SaleID` | `sale_id` | `id` |
| Người bán | `EmployeeID` | `user_id` | `creator_user_id` |
| Thời điểm bán | `SoldAt` | `sale_date` | `created_at` |
| Tổng tiền | `TotalAmount` | `total_amount` | `total_price` |
| Dòng bán | `SaleItems` | `SaleDetails` | `sale_details` |
| Lô xuất | `LotID` | `batch_id` | `batch_id` |

Thêm: `srs.md` §6.1 tham chiếu `EmployeeID (FK)` tới bảng `Employees` của Core, nhưng
`db-schema.md` §7 (dòng 134) quy định “FK chỉ áp dụng trong cùng database; ID thuộc service khác
kiểm tra qua API” và `Employees` không nằm trong 9 bảng của `db-schema.md`.

**Ảnh hưởng:** không thể đúng cả ba nguồn; đổi tên cột vật lý làm ảnh hưởng code và dữ liệu hiện có.

**Cách xử lý hiện tại:** giữ tên vật lý đang chạy (`id`, `creator_user_id`, `created_at`,
`total_price`, `sale_details`, `batch_id`) và **map** sang tên tài liệu trong API/JSDoc; bảng mới
(`payments`, `invoices`) đặt tên theo tài liệu (`payment_method`, `payment_status`, `paid_at`,
`transaction_reference`, `invoice_number`, `issued_at`, `total_amount`). Không tạo FK xuyên database.

**Cần chốt:** có đổi tên cột vật lý cho khớp tài liệu không (cần migration + sửa model)?
Đề xuất: **không đổi**, cập nhật `docs/db-schema.md` thành nguồn tên vật lý duy nhất.

---

## M5. Số bảng của `sales_db`: 2 (db-schema) vs 4 (srs)

**Bằng chứng**

- `docs/db-schema.md` §1 (dòng 11): “sales_db | 2 bảng | Phiếu bán và chi tiết bán”.
- `docs/srs.md` §6.1: Sales, SaleItems, **Payments**, **Invoices**.

**Ảnh hưởng:** tài liệu tham chiếu hiện tại (`db-schema.md`) sẽ thiếu 2 bảng sau khi triển khai.

**Cách xử lý hiện tại:** theo `srs.md` → `sales_db` có 4 bảng.

**Cần chốt:** cho phép cập nhật `docs/db-schema.md` để bổ sung `payments`/`invoices` (hiện nằm ngoài
phạm vi được sửa).

---

## M6. Đơn vị bán khi lập phiếu: tài liệu yêu cầu quy đổi, nhưng Core không cung cấp hệ số

Không phải mâu thuẫn giữa hai tài liệu mà là **mâu thuẫn giữa tài liệu và API hiện có** —
đã tách riêng trong `2026-12-09-payment-core-api-gap.md` (mục G1, G2).

---

## Tổng hợp cần lead chốt

| # | Vấn đề | Đề xuất |
|---|---|---|
| M1 | Kiểu tiền `NUMERIC(12,2)` vs `long` | Giữ tài liệu (`NUMERIC(12,2)`), yêu cầu Core đổi `SalePrice` sang decimal |
| M2 | Thanh toán 1 lần hay nhiều lần | Giữ nhiều lần (superset, tương thích cả hai) |
| M3 | Nghĩa `quantity` | Giữ nghĩa “đơn vị bán” + `quantity_base`; cập nhật db-schema §3.2 |
| M4 | Tên cột | Giữ tên vật lý hiện tại, coi `db-schema.md` là chuẩn tên; API dùng tên tài liệu |
| M5 | 2 hay 4 bảng | Giữ 4 bảng; cần quyền cập nhật `docs/db-schema.md` |

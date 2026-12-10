# Các vấn đề cần lead chốt — Chức năng thanh toán

- **Ngày:** 2026-12-09
- **Feature:** payment (sales-service)
- **Trạng thái code:** đã triển khai xong theo kế hoạch, đang chờ các quyết định dưới đây để hoàn thiện
  (một số quyết định có thể làm thay đổi schema/luồng nghiệp vụ, nên **chưa** tự ý đổi).

Xếp theo mức ưu tiên. Mỗi mục ghi rõ: bối cảnh → ảnh hưởng → đề xuất → ai cần làm.

---

## Q1. [Chặn kiểm thử] Khôi phục kết nối database

- **Bối cảnh:** host Supabase trong `.env` không phân giải được (`ENOTFOUND`) — xem
  `2026-12-09-payment-db-unreachable.md`.
- **Ảnh hưởng:** chưa áp dụng được migration; toàn bộ nhánh cần DB chưa được kiểm thử.
- **Đề xuất:** cấp connection string mới (hoặc unpause project), sau đó chạy
  `services/sales-service/db/migrations/001_payment.sql`.
- **Ai làm:** chủ project Supabase / lead.

---

## Q2. [Thiết kế] Kiểu dữ liệu tiền: `NUMERIC(12,2)` hay `BIGINT`

- **Bối cảnh:** `docs/db-schema.md` ghi `DECIMAL(12,2)`, nhưng Core đã triển khai
  `public long SalePrice` (`Models/Medicine.cs` dòng 16) và `unit_price` hiện là số nguyên.
- **Hiện tại:** code bám tài liệu — cột mới là `NUMERIC(12,2)`, tiền tính bằng cent trong JS.
- **Ảnh hưởng nếu đổi:** phải sửa `src/utils/money.js` và 2 cột đã có.
- **Đề xuất:** giữ `NUMERIC(12,2)` (theo tài liệu) và đề nghị Core đổi `SalePrice` sang `decimal`.
- **Cần chốt:** giữ tài liệu, hay chấp nhận VND nguyên và cập nhật tài liệu?

---

## Q3. [Thiết kế] Một phiếu bán được thanh toán 1 lần hay nhiều lần

- **Bối cảnh:** `docs/srs.md` §6.2 là 1–N; `docs/db-schema.md` §7 giả định “thanh toán một lần”.
- **Hiện tại:** hỗ trợ N lần, có trạng thái `PARTIAL` (tương thích cả trường hợp 1 lần).
- **Đề xuất:** giữ N lần.
- **Nếu siết 1 lần:** thêm `UNIQUE (sale_id)` trên `payments` + bỏ nhánh `PARTIAL` trong
  `payment.service.js` (~20 dòng).

---

## Q4. [Thiết kế] `sale_details.quantity` nghĩa là đơn vị bán hay đơn vị cơ sở

- **Bối cảnh:** `docs/db-schema.md` §3.2 nói “theo đơn vị cơ sở”; `docs/srs.md` §6.1 lại có
  cả `Quantity` và `QuantityBase`.
- **Hiện tại:** `quantity` = đơn vị bán, `quantity_base` = đơn vị cơ sở (backfill dữ liệu cũ = hệ số 1).
- **Cần chốt:** xác nhận để cập nhật `docs/db-schema.md` §3.2.

---

## Q5. [Tài liệu] Có được cập nhật `docs/db-schema.md` không

- **Bối cảnh:** `db-schema.md` vẫn ghi `sales_db` có 2 bảng; triển khai hiện có 4 bảng
  (`sales`, `sale_details`, `payments`, `invoices`). Tên cột vật lý cũng khác tên tài liệu
  (`total_price` vs `total_amount`, `creator_user_id` vs `user_id`, `created_at` vs `sale_date`).
- **Hiện tại:** **không** sửa (ngoài phạm vi được giao).
- **Đề xuất:** cho phép cập nhật `docs/db-schema.md` §3 + §1 để mô tả đúng 4 bảng và tên cột thực tế,
  đồng thời ghi rõ mapping sang tên trong `srs.md`.
- **Cần chốt:** đồng ý cho sửa tài liệu, hay giữ nguyên và coi mapping trong
  `services/sales-service/README.md` là nguồn?

---

## Q6. [Phụ thuộc Core] Thiếu API đọc giá bán

- **Bối cảnh:** `sale_price` có trong DB Core nhưng không endpoint nào trả; hiện `unitPrice` do client
  gửi (đã validate + snapshot) → không kiểm chứng được với giá niêm yết.
- **Ảnh hưởng:** rủi ro bán sai giá.
- **Đề xuất:** Core bổ sung `GET /api/inventory/medicines/{id}` (trả `salePrice`, `baseUnit`, `status`)
  hoặc `?ids=`; khi có, sales-service tự tính tiền và bỏ `unitPrice` khỏi request.
- **Cần chốt:** có mở phạm vi sửa Core cho việc này không (nếu không, chấp nhận rủi ro).

---

## Q7. [Phụ thuộc Core] Thiếu API đọc hệ số quy đổi đơn vị

- **Bối cảnh:** bảng `UnitConversions` có trong DB Core nhưng không có controller/DTO; hiện
  `conversionFactor` do client gửi.
- **Ảnh hưởng:** hệ số sai → `quantity_base` sai → trừ kho sai số lượng.
- **Đề xuất:** Core bổ sung `GET /api/medicines/{id}/units`; khi có, server tự quy đổi.
- **Cần chốt:** như Q6.

---

## Q8. [Phụ thuộc Core] Mã lỗi ổn định khi phiếu bán đã trừ kho

- **Bối cảnh:** Core báo trùng bằng **câu thông báo** (“Đơn hàng SaleId = ... đã được xuất kho trước đó.”);
  sales-service nhận diện theo chuỗi này để retry an toàn. Core đổi câu chữ là hỏng logic.
- **Đề xuất:** Core trả HTTP 409 kèm `code` ổn định, hoặc cho phép
  `GET /api/inventory/movements?referenceId=...`.
- **Cần chốt:** mức độ ưu tiên (hiện code vẫn chạy đúng, chỉ dễ vỡ khi Core đổi message).

---

## Q9. [Bảo mật] Phân quyền theo vai trò

- **Bối cảnh:** `docs/simple-srs.md` §2.5 yêu cầu phân quyền theo vai trò; hiện sales-service chỉ xác
  thực danh tính (JWT HS512 của auth-service, hoặc `x-user-id` khi dev), **chưa** giới hạn theo
  MANAGER/STAFF — mọi người dùng đã đăng nhập đều gọi được mọi API.
- **Đề xuất:** chốt danh sách quyền tối thiểu (ví dụ chỉ STAFF/MANAGER được tạo phiếu và thu tiền;
  chỉ MANAGER được hủy phiếu), rồi bổ sung kiểm tra `role`.
- **Cần chốt:** có làm trong phạm vi này không.

---

## Q10. [Nghiệp vụ] Hoàn tiền / hủy sau khi đã thanh toán

- **Bối cảnh:** tài liệu không mô tả nghiệp vụ hoàn tiền; hiện hủy phiếu chỉ cho phép khi chưa thu đồng nào.
- **Ảnh hưởng:** nếu khách trả lại thuốc sau khi thanh toán, chưa có đường xử lý trong hệ thống.
- **Đề xuất:** ghi nhận là hạng mục mở rộng (thêm trạng thái `REFUNDED` + bảng/ghi nhận hoàn tiền);
  không làm trong phạm vi thanh toán cơ bản.
- **Cần chốt:** chấp nhận để ngoài phạm vi?

---

## Q11. [Nghiệp vụ] Phiếu bán tổng tiền 0 (giảm giá 100%)

- **Bối cảnh:** `discountAmount = subtotal` là hợp lệ theo tài liệu; khi đó không thể “thanh toán”
  thêm (mọi khoản > 0 đều vượt số phải trả).
- **Hiện tại:** phiếu tổng 0 được **chốt ngay khi tạo** (trừ tồn + COMPLETED + hóa đơn), không sinh
  bản ghi `payments` để giữ bất biến `Σ payments = total`.
- **Cần chốt:** chấp nhận hành vi này, hay cấm tạo phiếu tổng 0?

---

## Q12. [Vận hành] Pre-check tồn kho làm chặn tạo phiếu khi Core sập

- **Bối cảnh:** `docs/simple-srs.md` §2.3 yêu cầu kiểm tra tồn trước khi ghi nhận bán; hiện nếu Core
  không phản hồi thì `POST /api/sales` trả `502` (fail-closed) chứ không tạo phiếu “mù”.
- **Cần chốt:** giữ fail-closed (khuyến nghị), hay cho phép tắt pre-check bằng
  `SOA_PHARMACY_MANAGEMENT_SALES_STOCK_PRECHECK=false` khi Core bảo trì?

---

## Q13. [Chi tiết] Múi giờ của số hóa đơn

- **Bối cảnh:** số hóa đơn dạng `INV-YYYYMMDD-<saleId>`, ngày lấy theo `Asia/Saigon`.
- **Cần chốt:** đồng ý dùng giờ Việt Nam (khuyến nghị), hay dùng UTC như log hệ thống?

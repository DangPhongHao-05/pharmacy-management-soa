# Báo cáo lệch mã phương thức thanh toán — frontend ↔ sales-service

- **Ngày:** 2026-12-11
- **Service/Folder:** `services/sales-service/` (API), `frontend/frontend/` (client)
- **Feature:** payment
- **Loại:** blocker (tích hợp)
- **Phạm vi thay đổi:** chỉ ghi báo cáo; không sửa frontend, không nới lỏng validator
- **Liên quan:** `frontend/.../features/sales/views/sales_pos_view.dart`, `src/constants/paymentMethod.js`, `src/utils/validators.js`, `db/migrations/001_payment.sql`

---

## 1. Hiện tượng / bối cảnh

Trên màn hình POS, chọn phương thức "Chuyển khoản" rồi xác nhận thu tiền luôn nhận
`400 VALIDATION_ERROR`: phương thức gửi lên là `TRANSFER`, trong khi API chỉ chấp nhận `BANK_TRANSFER`.

## 2. Bằng chứng

- UI gán `method = 'TRANSFER'` tại `sales_pos_view.dart:272` và `:274`; nhãn hiển thị vẫn là "Chuyển khoản".
- `data/repositories/sales_repository.dart` gửi nguyên giá trị: `'method': method`.
- Backend: `PAYMENT_METHOD` chỉ có `CASH`, `BANK_TRANSFER`, `CARD`, `E_WALLET`
  (`src/constants/paymentMethod.js:5-10`).
- `validatePaymentPayload` kiểm tra `PAYMENT_METHODS.includes(method)` và ném `ValidationError` (`src/utils/validators.js`),
  `errorHandler` trả 400.
- DB cũng chặn giá trị lạ: `payments_payment_method_check` chỉ cho 4 giá trị trên
  (`db/migrations/001_payment.sql`), nên thêm alias ở DB sẽ vi phạm 23514.
- Dữ liệu hiện tại (2026-12-11): 2 payment, **cả hai đều CASH/PAID**, chưa có `BANK_TRANSFER` nào.
- Kịch bản smoke chứng minh backend đúng hợp đồng: `BANK_TRANSFER` thiếu `transactionReference` → 400,
  có reference → hợp lệ.

## 3. Ảnh hưởng

- Không thể thu tiền chuyển khoản/thẻ ngân hàng từ UI, dù backend đã hỗ trợ đầy đủ
  (bắt buộc `transactionReference`, lưu `transaction_reference`).
- Người dùng chỉ thấy lỗi validate chung, khó đoán nguyên nhân.

## 4. Cách xử lý tạm trong folder hiện tại

- Không sửa validator để nhận `TRANSFER`: làm vậy sẽ lệch SRS/constant và vẫn bị CHECK constraint DB chặn
  nếu dữ liệu đi tới tầng ghi.
- Tạm thời chỉ dùng `CASH`/`CARD` trên UI cho tới khi frontend sửa.

## 5. Đề xuất / cần chốt

- Frontend đổi giá trị gửi lên thành `BANK_TRANSFER` (giữ nhãn hiển thị "Chuyển khoản") tại
  `sales_pos_view.dart:272-274`; kiểm tra thêm mọi nơi so sánh `== 'TRANSFER'`.
- Nếu sản phẩm muốn chấp nhận alias `TRANSFER`, phải chốt ở tài liệu + đổi `PAYMENT_METHODS`,
  CHECK constraint và test; không nên map ngầm ở một phía.

## 6. Việc cần làm ở phần khác

- `frontend/frontend/`: sửa `sales_pos_view.dart` (và test/widget test nếu có).
- `services/sales-service/`: chỉ cập nhật tài liệu nếu alias được chốt.
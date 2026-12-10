# Báo cáo triển khai — Chức năng thanh toán (sales-service)

- **Ngày:** 2026-12-09
- **Service:** `services/sales-service/`
- **Phạm vi thay đổi:** chỉ trong `services/sales-service/` + thư mục báo cáo `docs/report/` (theo yêu cầu).
  Không sửa `core-service`, `auth-service`, `reporting-service`, `database/`, `docs/srs.md`, `docs/db-schema.md`.
- **Kế hoạch gốc:** `services/sales-service/docs/payment-feature-plan.md`

---

## 1. Tổng quan kết quả

Đã hoàn thành trọn vẹn luồng **bán hàng → thanh toán → trừ tồn kho → phát hành hóa đơn**:

| Hạng mục | Trạng thái |
|---|---|
| Lập phiếu bán, quy đổi đơn vị bán → đơn vị cơ sở | ✅ |
| Kiểm tra lô còn hạn / đủ tồn trước khi ghi nhận bán | ✅ |
| Ghi nhận thanh toán (nhiều lần, 4 phương thức) | ✅ |
| Chốt đơn: gọi Core trừ tồn theo lô + `COMPLETED` | ✅ |
| Phát hành hóa đơn + API dữ liệu in | ✅ |
| Tra cứu phiếu bán / lịch sử thu tiền | ✅ |
| Hủy phiếu chưa thu tiền | ✅ |
| Chống thu trùng (`Idempotency-Key`) | ✅ |
| Migration DB (payments, invoices, cột thanh toán) | ✅ (chưa áp dụng được — xem báo cáo DB) |
| Unit test | ✅ 34 test |
| Smoke test HTTP | ✅ 11/11 kịch bản |
| Test tích hợp có DB thật | ❌ chưa chạy được (DB không truy cập được) |

---

## 2. Commit (mỗi phần nhỏ một commit)

| Commit | Nội dung |
|---|---|
| `d3ded60` | Kế hoạch + traceability với `srs.md` |
| `2f5c451` | Cấu hình Core Service, JWT key, script test |
| `b8bbccb` | Migration `payments`/`invoices` + constants phương thức/trạng thái |
| `e9ce7f1` | `AppError`, money/invoice/validator utils + test đơn vị |
| `5d53094` | Model `sale`, `sale_detail`, `payment`, `invoice` |
| `09650ab` | Core Service client (kiểm tra lô, tra thuốc, trừ tồn) |
| `03efbc9` | Service: lập phiếu, thanh toán, hóa đơn, truy vấn |
| `5c39b22` | Controller, route, middleware xác thực (+ `utils/serializers.js`) |
| `feb8d93` | Fix `INVALID_JSON` + smoke test API |
| `37ff28d` | Test serializer + Core client |
| `5d4ef56` | README hướng dẫn API |
| `aae8e61` | Báo cáo triển khai + các vấn đề cần chốt |

### Kiểm chứng tính nguyên tử của từng commit

Một lỗi đã xảy ra trong quá trình làm: `src/utils/serializers.js` được tạo nhưng chưa được `git add`
ở commit controller, khiến commit đó thiếu file. Đã xử lý bằng `git commit --fixup` + `git rebase
--autosquash` để gộp vào đúng commit (`5c39b22`), không để lại commit thiếu file.

Sau khi rebase, mỗi commit được kiểm chứng trong một `git worktree` tách rời:

- `node --check` toàn bộ file `.js` của từng commit: **0 lỗi cú pháp** ở cả 12 commit.
- Kiểm tra mọi import tương đối (`from './...'`) đều trỏ tới file tồn tại ở đúng commit đó: **OK** ở cả 12 commit.

Do rebase, hash của 5 commit (từ `5c39b22` trở đi) khác bản trước — đây là hash hiện hành.

---

## 3. Đối chiếu tài liệu → code

| Tài liệu | Yêu cầu | Nơi triển khai |
|---|---|---|
| `srs.md` §6.1 Sales | Subtotal, DiscountAmount, TotalAmount, PaymentStatus, SaleStatus | `db/migrations/001_payment.sql` (mục 1), `models/sale.model.js` |
| `srs.md` §6.1 SaleItems | MedicineUnitID, Quantity, QuantityBase, UnitPrice, LineTotal, LotID | `db/migrations/001_payment.sql` (mục 2), `models/saleDetail.model.js` |
| `srs.md` §6.1 Payments | PaymentMethod, Amount, PaidAt, PaymentStatus, TransactionReference | mục 3 migration, `models/payment.model.js` |
| `srs.md` §6.1 Invoices | SaleID UNIQUE, InvoiceNumber, IssuedAt, TotalAmount | mục 4 migration, `models/invoice.model.js`, `utils/invoiceNumber.js` |
| `srs.md` §6.2 | Sales 1–N Payments; 1–0..1 Invoices | FK + `UNIQUE(sale_id)` trên invoices |
| `srs.md` §6.3 | Mọi số lượng theo đơn vị cơ sở; quy đổi bằng ConversionToBase | `utils/validators.js` (`quantityBase = quantity × conversionFactor`), CHECK trong migration |
| `srs.md` §6.3 | Không bán lô hết hạn, kiểm tra tồn khi chốt | `services/checkout.service.js` (pre-check) + Core `deduct` (chốt) |
| `srs.md` §6.3 | Lưu giá bán tại thời điểm bán | `sale_details.unit_price`, `line_total` snapshot |
| `srs.md` §6.3 | Ghi nhận người thực hiện, thời điểm | `payments.created_by`, `paid_at`, `invoices.issued_at`, `sales.creator_user_id` |
| `simple-srs.md` §2.3 | Chọn đơn vị bán, kiểm tra tồn lô, tính tiền, thanh toán, in hóa đơn | `checkout.service.js`, `payment.service.js`, `invoice.service.js` |
| `simple-srs.md` §2.5 | Phân quyền theo vai trò | Mới ở mức xác thực danh tính (`middlewares/auth.js`), **chưa** phân quyền theo role — xem báo cáo quyết định |
| `db-schema.md` §3, §7 | sales_db là nơi Sales Service sở hữu dữ liệu bán; không FK xuyên DB | Không có FK tới `medicine_id`/`batch_id` (chỉ lưu ID tham chiếu) |

---

## 4. Kiến trúc đã thêm

```
src/clients/coreService.client.js   → gọi Core: batches, stocks, deduct
src/errors/AppError.js              → 400/401/404/409/502 có mã lỗi ổn định
src/middlewares/auth.js             → JWT HS512 (auth-service) hoặc x-user-id khi dev
src/services/checkout.service.js    → lập phiếu + quy đổi + pre-check + tính tiền
src/services/payment.service.js     → thanh toán, chốt đơn, hủy phiếu
src/services/invoice.service.js     → phát hành hóa đơn, dữ liệu in
src/services/sale.service.js        → truy vấn phiếu bán
src/utils/                          → money (cent), validators, serializers, invoiceNumber
```

### Luồng thanh toán (đã cài đặt)

```
POST /api/sales/:id/payments
 ├─ Idempotency-Key đã tồn tại?            → trả 200 bản ghi cũ
 ├─ BEGIN
 ├─ SELECT sale FOR UPDATE                 → 404 nếu không có; 409 nếu CANCELLED/COMPLETED
 ├─ due = total − Σ payments(PAID)         → 409 PAYMENT_EXCEEDS_DUE nếu amount > due
 ├─ INSERT payments (PAID)                 → trả thiếu ⇒ PARTIAL, kết thúc
 ├─ nếu amount = due:
 │    ├─ Core POST /api/internal/inventory/deduct (quantity = quantityBase)
 │    │    lỗi ⇒ ROLLBACK, 409 STOCK_REJECTED / 502 UPSTREAM_UNAVAILABLE
 │    ├─ sales → COMPLETED, payment_status = PAID, paid_at, stock_deducted_at
 │    └─ invoices: INV-YYYYMMDD-<saleId>
 └─ COMMIT                                  → 201
```

---

## 5. Bằng chứng kiểm thử

**Unit test** (`node tests/*.test.js`) — 34 test đạt:

| File | Số test | Nội dung |
|---|---|---|
| `tests/money.test.js` | 6 | Cent conversion, chặn >2 chữ số thập phân, giới hạn NUMERIC(12,2) |
| `tests/validators.test.js` | 12 | Quy đổi đơn vị, validate thanh toán, idempotency key, query filter |
| `tests/invoiceNumber.test.js` | 3 | Định dạng số hóa đơn, múi giờ Asia/Saigon |
| `tests/serializers.test.js` | 5 | cent → VND khi trả API |
| `tests/coreClient.test.js` | 8 | Idempotency theo SaleId, map lỗi Core, retry 5xx, lỗi mạng |

**Smoke test HTTP** (`node scripts/smoke-api.mjs` với server chạy ở cổng 3999) — 11/11 đạt:
401 khi thiếu danh tính; 400 cho items rỗng / quantity 0 / conversionFactor 0 / JSON hỏng /
phương thức lạ / thiếu reference / amount 0 / cashReceived < amount; 400 cho saleId không hợp lệ;
404 cho route lạ.

**Chưa kiểm thử được:** toàn bộ nhánh cần database (tạo phiếu, thanh toán, trừ tồn, hóa đơn).
Nguyên nhân và cách xử lý: xem `2026-12-09-payment-db-unreachable.md`.

---

## 6. Giới hạn đã biết của bản triển khai

1. `unitPrice` và `conversionFactor` do client gửi (phải vậy vì Core chưa có API đọc giá/quy đổi) —
   xem `2026-12-09-payment-core-api-gap.md`.
2. Chưa phân quyền theo vai trò MANAGER/STAFF; mọi người dùng đã xác thực đều gọi được mọi API.
3. Chưa có hoàn tiền/hủy sau khi đã thu tiền (tài liệu không yêu cầu).
4. Phiếu bán có tổng tiền 0 (giảm giá 100%) được chốt ngay khi tạo, không sinh bản ghi `payments`
   để giữ bất biến `Σ payments = total`.
5. Nếu Core Service không chạy, **không thể** tạo phiếu bán (pre-check fail-closed) — đúng yêu cầu
   “kiểm tra số lượng còn lại của lô trước khi ghi nhận bán”.

---

## 7. Cách kiểm chứng khi DB đã kết nối lại

1. Chạy `db/migrations/001_payment.sql` trên Supabase SQL Editor.
2. `npm start`, kiểm tra `GET /health` trả `"db": "up"`.
3. Lấy một `medicineId` + `batchId` còn tồn từ Core: `GET {CORE}/api/inventory/stocks`.
4. Tạo phiếu: `POST /api/sales` (mẫu trong README).
5. Thanh toán thiếu một phần → kiểm tra `payment_status = PARTIAL`, chưa có hóa đơn.
6. Thanh toán phần còn lại → `COMPLETED`, có `INV-...`, Core đã trừ đúng lô
   (`GET {CORE}/api/inventory/movements?movementType=SALE`).
7. Gửi lại cùng `Idempotency-Key` → 200, không sinh thêm bản ghi.

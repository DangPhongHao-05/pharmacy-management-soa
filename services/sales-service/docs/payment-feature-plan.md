# KẾ HOẠCH THỰC HIỆN — CHỨC NĂNG THANH TOÁN (sales-service)

> Phạm vi thay đổi: **chỉ trong `services/sales-service/`**.
> Không sửa `core-service`, `auth-service`, `reporting-service` hay `database/`.
> Giao tiếp liên service chỉ qua HTTP API đã có sẵn của Core.

---

## 0. Tài liệu gốc & thứ tự ưu tiên

| Tài liệu | Vai trò | Dùng cho |
|---|---|---|
| `docs/srs.md` §6.1–§6.3 | **Chuẩn chính** (mô hình logic đầy đủ) | Tên bảng/cột, quan hệ, quy tắc toàn vẹn |
| `docs/simple-srs.md` §2.3, §4.2 | Chuẩn nghiệp vụ | Luồng bán, đơn vị bán, trách nhiệm service |
| `docs/db-schema.md` §3, §7 | **Bản rút gọn** (2 bảng sales_db) | Chỉ dùng khi srs không nói; nếu xung đột → theo srs |

Ghi chú: `srs.md` §4 (dòng 83) nói rõ tài liệu **“chưa quy định công nghệ triển khai, API cụ thể”** ⇒
tên endpoint/HTTP method là do ta thiết kế, **không phải** điểm lệch tài liệu.

---

## 1. ĐỐI CHIẾU TÀI LIỆU ↔ THIẾT KẾ (traceability)

Ký hiệu: ✅ đúng tài liệu · ~ đúng nghĩa nhưng khác tên (do bảng đã tồn tại) · ➕ bổ sung ngoài tài liệu · ❌ **thiếu, đã vá ở bản v2**

### 1.1. `Sales` — srs §6.1 dòng 170

| Field tài liệu | Thiết kế v2 | Trạng thái |
|---|---|---|
| `SaleID` (PK) | `sales.id` | ✅ |
| `EmployeeID` (FK) | `sales.creator_user_id` | ~ tài liệu gọi `EmployeeID` (srs) / `user_id` (db-schema dòng 85) / code gọi `creator_user_id` — **cùng một người thực hiện** |
| `SoldAt` | `sales.created_at` | ~ |
| `Subtotal` | `sales.subtotal` (mới) | ✅ |
| `DiscountAmount` | `sales.discount_amount` (mới) | ✅ |
| `TotalAmount` | `sales.total_price` (giữ nguyên) | ~ |
| `PaymentStatus` | `sales.payment_status` (mới) | ✅ |
| `SaleStatus` | `sales.status` | ~ |

Ràng buộc bổ sung: `subtotal >= 0`, `0 <= discount_amount <= subtotal`, `total_price = subtotal - discount_amount`.

### 1.2. `SaleItems` — srs §6.1 dòng 171 (bảng thực tế tên `sale_details`)

| Field tài liệu | Thiết kế v2 | Trạng thái |
|---|---|---|
| `SaleItemID` (PK) | `sale_details.id` | ~ |
| `SaleID` (FK) | `sale_details.sale_id` | ✅ |
| `LotID` (FK) | `sale_details.batch_id` | ~ (db-schema gọi `batch_id`) |
| `MedicineUnitID` (FK) | `sale_details.medicine_unit_id` (mới) | ❌→✅ **vá** |
| `Quantity` (đơn vị bán) | `sale_details.quantity` (đổi ngữ nghĩa) | ❌→✅ **vá** |
| `QuantityBase` | `sale_details.quantity_base` (mới) | ❌→✅ **vá** |
| `UnitPrice` | `sale_details.unit_price` | ✅ |
| `LineTotal` | `sale_details.line_total` (mới) | ❌→✅ **vá** |
| (MedicineID — db-schema dòng 96) | `sale_details.medicine_id` | ✅ (không FK vì khác DB — db-schema §7 dòng 134) |

Bất biến: `quantity > 0`, `quantity_base = quantity × conversion_factor`, `line_total = quantity × unit_price`.

### 1.3. `Payments` — srs §6.1 dòng 172

| Field tài liệu | Thiết kế v2 | Trạng thái |
|---|---|---|
| `PaymentID` (PK) | `payments.id` | ~ |
| `SaleID` (FK) | `payments.sale_id` | ✅ |
| `PaymentMethod` | `payments.payment_method` | ❌→✅ **vá** (v1 đặt tên `method`) |
| `Amount` | `payments.amount` | ✅ |
| `PaidAt` | `payments.paid_at` | ✅ |
| `PaymentStatus` | `payments.payment_status` | ❌→✅ **vá** (v1 đặt tên `status`) |
| `TransactionReference` (NULL nếu CASH) | `payments.transaction_reference` + CHECK | ✅ |

### 1.4. `Invoices` — srs §6.1 dòng 173

| Field tài liệu | Thiết kế v2 | Trạng thái |
|---|---|---|
| `InvoiceID` (PK) | `invoices.id` | ~ |
| `SaleID` (FK, UNIQUE) | `invoices.sale_id UNIQUE` | ✅ |
| `InvoiceNumber` | `invoices.invoice_number UNIQUE` | ✅ |
| `IssuedAt` | `invoices.issued_at` | ✅ |
| `TotalAmount` | `invoices.total_amount` | ✅ |

### 1.5. Quan hệ & quy tắc toàn vẹn

| Quy tắc (srs) | Cách đáp ứng |
|---|---|
| Sales 1–N SaleItems (dòng 203) | `sale_details.sale_id` FK + CHECK dòng > 0 |
| Sales 1–N Payments (dòng 205) | `payments.sale_id` FK, không UNIQUE |
| Sales 1–0..1 Invoices (dòng 205) | `invoices.sale_id UNIQUE` |
| Mọi số lượng theo đơn vị cơ sở; quy đổi bằng ConversionToBase (dòng 213) | `quantity_base` snapshot; **payload gửi Core dùng `quantity_base`** |
| Quantity/QuantityBase > 0, không tồn âm (dòng 215) | CHECK trên `sale_details` + `payments.amount > 0`; Core chặn tồn âm |
| Mỗi dòng bán tham chiếu đúng LotID; lô thuộc đúng MedicineID (dòng 217) | Core `deduct` kiểm tra (400 nếu lô không thuộc thuốc) + pre-check khi tạo phiếu |
| Không bán lô hết hạn; kiểm tra hạn & tồn lúc xác nhận (dòng 219) | Core `deduct` chặn lô hết hạn + pre-check `IsExpired`/`Quantity` |
| Lưu giá bán tại thời điểm bán (dòng 223) | `unit_price`, `line_total` snapshot |
| Dùng FK/UNIQUE/CHECK; ghi nhận người thực hiện & thời điểm (dòng 225) | FK trong `sales_db`; `created_by`, `paid_at`, `issued_at` |

### 1.6. Mâu thuẫn **trong chính tài liệu** — cần biết khi bảo vệ đồ án

| # | Mâu thuẫn | Nguồn | Cách xử lý đã chọn |
|---|---|---|---|
| C1 | **Số lần thanh toán**: “Sales 1–N Payments” vs “thiết kế giả định … thanh toán một lần” | srs §6.2 dòng 205 ↔ db-schema §7 dòng 144 | Thiết kế **hỗ trợ N lần** (superset của “1 lần”): thực tế dùng 1 lần vẫn chạy đúng 1 bản ghi `payments` |
| C2 | **Kiểu tiền**: `DECIMAL(12,2)` vs thực tế triển khai `long` | db-schema §2.1/§3 ↔ `Medicine.cs` dòng 16 `public long SalePrice`; `saleDetail.model.js` cast `$5::bigint[]` | Dùng **BIGINT (VND nguyên)** cho cột tiền mới, đồng bộ Core. Nếu bắt buộc theo tài liệu: `ALTER TYPE … NUMERIC(12,2)` và đổi `utils/money.js` sang cents |
| C3 | **Tên người thực hiện**: `EmployeeID` (srs) vs `user_id` (db-schema) | srs dòng 170 ↔ db-schema dòng 85 | Giữ `creator_user_id` (đã có); API trả `cashierUserId` |
| C4 | **Sales domain có 2 hay 4 bảng**: db-schema “sales_db: 2 bảng” vs srs có thêm Payments + Invoices | db-schema dòng 11 ↔ srs §6.1 | Theo srs (đầy đủ hơn) → `payments`, `invoices` là **bảng mới**, không nằm trong 9 bảng tối giản |

### 1.7. Khoảng trống phía Core (lý do phải lệch có kiểm soát)

| # | Thiếu gì | Hệ quả | Giải pháp trong phạm vi sales-service |
|---|---|---|---|
| G1 | Core **không expose** `Medicine.SalePrice` (không DTO/endpoint nào trả giá) | Không thể tự tính “đơn giá bán đã khai báo” (simple-srs dòng 50) | Nhận `unitPrice` từ client, **validate** số nguyên ≥ 0, **snapshot** vào `sale_details`; ghi TODO: khi Core có `GET /api/inventory/medicines/{id}` thì đổi sang server-side |
| G2 | Core **không expose** `UnitConversion` (bảng có, API không) | Không thể tự quy đổi hộp→viên | Client gửi `unitName` + `conversionFactor`, validate nguyên > 0, snapshot cả 3 cột; đơn vị cơ sở ⇒ factor = 1 |
| G3 | Core **không expose** tên thuốc theo id (chỉ có list `stocks`) | Hóa đơn in lại cần tên | `medicineName` optional từ client; nếu thiếu → lấy từ `GET /api/inventory/stocks` (cache ngắn) |
| G4 | Không có endpoint tra `stock_movements` theo `referenceId` | Khó đối soát khi retry sau rollback | Đọc `GET /api/inventory/movements?movementType=SALE` và so `referenceId` phía client |

### 1.8. Cột **bổ sung ngoài tài liệu** (➕) và lý do

| Cột | Bảng | Lý do |
|---|---|---|
| `medicine_name`, `unit_name`, `conversion_factor` | `sale_details` | Hóa đơn in lại phải hiển thị đúng “2 vỉ × 150.000đ” kể cả khi Core không phản hồi / đổi tên thuốc — phù hợp tinh thần srs dòng 223 (lịch sử hóa đơn bất biến) |
| `cash_received`, `change_amount` | `payments` | Tiền mặt thối lại (tài liệu không nhắc tới) |
| `idempotency_key` | `payments` | Chống thu tiền 2 lần khi client retry (simple-srs dòng 73 “toàn vẹn dữ liệu”) |
| `created_by` | `payments` | srs dòng 225 “ghi nhận người thực hiện” |
| `stock_deducted_at`, `updated_at` | `sales` | Đối soát trạng thái trừ kho |

---

## 2. Hiện trạng code trong `services/sales-service/`

| Hạng mục | Trạng thái thực tế |
|---|---|
| Express app, env, pool, `withTransaction()` | ✅ Có sẵn (`src/config/*`, `src/app.js`, `src/server.js`) |
| `sale.model.js`, `saleDetail.model.js` | ✅ CRUD cơ bản; **chưa** có `findByIdForUpdate`, chưa có subtotal/discount/payment_status/quantity_base |
| Constants | Chỉ có `SALE_STATUS` (PENDING/COMPLETED/CANCELLED) |
| Controllers/Routes nghiệp vụ | ❌ **Chưa có** (README: “chưa triển khai”) |
| Error handling | ❌ `errorHandler` luôn 500 → cần map 400/404/409/502 |
| Validation | ❌ Chưa có |
| Bảng `payments`, `invoices` | ❌ **Chưa tồn tại** trong DB |
| Gọi Core Service | ❌ Chưa có HTTP client, chưa có `CORE_SERVICE_URL` |
| Test | ❌ Chưa có script test |

**Core đã sẵn sàng:** `POST /api/internal/inventory/deduct` (`InternalInventoryController`) →
`DeductStockForSaleAsync`: trừ theo `batchId` hoặc FEFO, chặn lô hết hạn/thiếu tồn/lô không thuộc thuốc,
**idempotent theo `SaleId`**, lỗi trả `{ statusCode, message }` (400/404/500).

**Cảnh báo môi trường:** `SUPABASE_URL` đang trỏ `db.oyenbjsbfqlpkkclqwef.supabase.co` — DNS `ENOTFOUND`
⇒ chưa chạy được migration/test tích hợp cho tới khi URL được cập nhật.

---

## 3. Phạm vi

**Trong phạm vi:** toàn bộ code trong `services/sales-service/`; migration SQL ở `services/sales-service/db/migrations/`;
chỉ đọc/ghi `sales_db`; gọi Core qua HTTP.

**Ngoài phạm vi:** sửa Core/auth/reporting; xác thực JWT đầy đủ theo role (chỉ middleware tuỳ chọn §5.8);
hoàn tiền sau thanh toán; UI (`frontend/` trống); cập nhật `docs/db-schema.md` (ngoài folder — đề xuất riêng).

---

## 4. Quyết định thiết kế

| # | Quyết định | Căn cứ |
|---|---|---|
| D1 | Tiền = số nguyên VND (`BIGINT`), hỗ trợ tối đa 2 chữ số thập phân ở API nếu sau này đổi | C2 §1.6 — đồng bộ `long SalePrice` của Core |
| D2 | `sales.total_price` ≡ `TotalAmount`; thêm `subtotal`, `discount_amount` | Không phá model hiện có |
| D3 | `payment_status`: `PENDING/PARTIAL/PAID/REFUNDED`; `sales.status`: `PENDING/COMPLETED/CANCELLED` | srs tách PaymentStatus vs SaleStatus |
| D4 | Cho phép trả nhiều lần; chỉ chốt đơn (gọi Core + xuất hóa đơn) ở lần cuối | C1 §1.6 |
| D5 | Hủy phiếu chỉ khi chưa thu đồng nào (`payment_status = PENDING`) | Tránh phải xử lý hoàn tiền trong phạm vi này |
| D6 | Gọi Core `deduct` **trong transaction SQL** trước COMMIT; timeout 5s, retry 2 | srs dòng 203 “một giao dịch nghiệp vụ nhất quán”; ưu tiên toàn vẹn kho |
| D7 | `Idempotency-Key` (header) → `payments.idempotency_key UNIQUE` | Chống thu 2 lần |
| D8 | Số hóa đơn `INV-YYYYMMDD-{saleId}`, `invoices.sale_id UNIQUE` | Duy nhất, không cần sequence |
| D9 | Không thêm dependency mới (`fetch`, validator tay) | Giữ stack tối giản |
| D10 | `batchId` bắt buộc khi tạo dòng bán | srs dòng 217 “tham chiếu đúng LotID” |
| D11 | `quantity` = số lượng theo **đơn vị bán**; `quantity_base` = quy đổi; gửi Core `quantity_base` | srs dòng 213–215 |
| D12 | Giá & hệ số quy đổi nhận từ client nhưng **snapshot + validate** | G1/G2 §1.7 |

---

## 5. Thiết kế chi tiết

### 5.1. Máy trạng thái

```
sales.status:         PENDING ──(thu đủ)──► COMPLETED
                           └──(hủy khi chưa thu)──► CANCELLED
sales.payment_status: PENDING ──(thu 1 phần)──► PARTIAL ──(thu đủ)──► PAID
payments.payment_status: PENDING ──► PAID | FAILED | REFUNDED
```

Bất biến:
- `Σ amount (PAID) = sales.total_price` ⇔ `payment_status = PAID`;
- `0 < Σ amount (PAID) < total_price` ⇔ `PARTIAL`;
- Không ghi nhận thanh toán khi `sales.status ∈ {COMPLETED, CANCELLED}`;
- `sales.status = COMPLETED` chỉ khi đã trừ kho thành công.

### 5.2. DDL — `db/migrations/001_payment.sql`

```sql
BEGIN;

-- (1) sales: Subtotal / DiscountAmount / PaymentStatus (srs §6.1)
ALTER TABLE sales
  ADD COLUMN IF NOT EXISTS subtotal          BIGINT NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS discount_amount   BIGINT NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS payment_status    VARCHAR(20) NOT NULL DEFAULT 'PENDING',
  ADD COLUMN IF NOT EXISTS paid_at           TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS stock_deducted_at TIMESTAMPTZ,   -- ➕ đối soát
  ADD COLUMN IF NOT EXISTS updated_at        TIMESTAMPTZ NOT NULL DEFAULT now();

ALTER TABLE sales DROP CONSTRAINT IF EXISTS sales_payment_status_check;
ALTER TABLE sales ADD CONSTRAINT sales_payment_status_check
  CHECK (payment_status IN ('PENDING','PARTIAL','PAID','REFUNDED'));
ALTER TABLE sales DROP CONSTRAINT IF EXISTS sales_amounts_check;
ALTER TABLE sales ADD CONSTRAINT sales_amounts_check
  CHECK (subtotal >= 0 AND discount_amount >= 0 AND discount_amount <= subtotal);

-- (2) sale_details: MedicineUnitID / QuantityBase / LineTotal (srs §6.1)
ALTER TABLE sale_details
  ADD COLUMN IF NOT EXISTS medicine_unit_id  BIGINT,
  ADD COLUMN IF NOT EXISTS unit_name         VARCHAR(30),
  ADD COLUMN IF NOT EXISTS conversion_factor INTEGER NOT NULL DEFAULT 1,
  ADD COLUMN IF NOT EXISTS quantity_base     INTEGER,
  ADD COLUMN IF NOT EXISTS line_total        BIGINT,
  ADD COLUMN IF NOT EXISTS medicine_name     VARCHAR(200);

UPDATE sale_details SET quantity_base = quantity                  WHERE quantity_base IS NULL;
UPDATE sale_details SET line_total    = quantity * unit_price     WHERE line_total    IS NULL;

ALTER TABLE sale_details ALTER COLUMN quantity_base SET NOT NULL;
ALTER TABLE sale_details ALTER COLUMN line_total    SET NOT NULL;

ALTER TABLE sale_details ADD CONSTRAINT sale_details_factor_positive
  CHECK (conversion_factor > 0);
ALTER TABLE sale_details ADD CONSTRAINT sale_details_quantity_base_positive
  CHECK (quantity_base > 0);
ALTER TABLE sale_details ADD CONSTRAINT sale_details_unit_consistency
  CHECK (quantity * conversion_factor = quantity_base);
ALTER TABLE sale_details ADD CONSTRAINT sale_details_line_total_check
  CHECK (line_total = quantity * unit_price);

-- (3) Payments (srs §6.1)
CREATE TABLE IF NOT EXISTS payments (
  id                    BIGSERIAL PRIMARY KEY,
  sale_id               BIGINT NOT NULL REFERENCES sales(id) ON DELETE CASCADE,
  payment_method        VARCHAR(20) NOT NULL
                        CHECK (payment_method IN ('CASH','BANK_TRANSFER','CARD','E_WALLET')),
  amount                BIGINT NOT NULL CHECK (amount > 0),
  payment_status        VARCHAR(20) NOT NULL DEFAULT 'PAID'
                        CHECK (payment_status IN ('PENDING','PAID','FAILED','REFUNDED')),
  transaction_reference VARCHAR(120),
  cash_received         BIGINT CHECK (cash_received IS NULL OR cash_received >= amount),
  change_amount         BIGINT CHECK (change_amount IS NULL OR change_amount >= 0),
  idempotency_key       VARCHAR(80) UNIQUE,
  created_by            BIGINT NOT NULL,
  paid_at               TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT payments_reference_required
    CHECK (payment_method = 'CASH' OR transaction_reference IS NOT NULL),
  CONSTRAINT payments_change_consistency
    CHECK ((change_amount IS NULL AND cash_received IS NULL)
        OR (change_amount = cash_received - amount))
);

CREATE INDEX IF NOT EXISTS idx_payments_sale_id ON payments (sale_id, paid_at DESC);

-- (4) Invoices (srs §6.1: SaleID UNIQUE)
CREATE TABLE IF NOT EXISTS invoices (
  id             BIGSERIAL PRIMARY KEY,
  sale_id        BIGINT NOT NULL UNIQUE REFERENCES sales(id) ON DELETE CASCADE,
  invoice_number VARCHAR(40) NOT NULL UNIQUE,
  issued_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  total_amount   BIGINT NOT NULL CHECK (total_amount >= 0)
);

COMMIT;
```

> Nếu chốt theo tài liệu (C2) là `NUMERIC(12,2)`: đổi 6 cột tiền `BIGINT → NUMERIC(12,2)` và bỏ ràng buộc
> `line_total = quantity * unit_price` (sẽ cần so sánh với sai số), đồng thời `utils/money.js` chuyển sang cents.

### 5.3. API (mount dưới `/api`) — tài liệu không quy định, đây là thiết kế đề xuất

| Method | Path | Mục đích | Mã lỗi |
|---|---|---|---|
| POST | `/api/sales` | Tạo phiếu bán (PENDING): quy đổi đơn vị, pre-check tồn/hạn, tính tiền | 400, 409, 502 |
| GET | `/api/sales` | Danh sách phiếu (lọc `status`, `paymentStatus`, `fromDate`, `toDate`, `creatorUserId`) | 400 |
| GET | `/api/sales/:id` | Chi tiết: dòng bán + payments + invoice + tổng tiền | 404 |
| POST | `/api/sales/:id/payments` | **Ghi nhận thanh toán** | 400, 404, 409, 502 |
| GET | `/api/sales/:id/payments` | Lịch sử thu tiền | 404 |
| GET | `/api/sales/:id/invoice` | Dữ liệu in hóa đơn | 404, 409 |
| POST | `/api/sales/:id/cancel` | Hủy phiếu (chỉ khi chưa thu tiền) | 404, 409 |

**POST `/api/sales`**
```json
{
  "items": [
    {
      "medicineId": 12,
      "batchId": 34,
      "medicineName": "Paracetamol 500mg",   // optional (G3)
      "medicineUnitId": 5,                   // optional nếu bán theo đơn vị cơ sở
      "unitName": "vỉ",
      "conversionFactor": 10,                // = 1 nếu đơn vị cơ sở
      "quantity": 2,                         // theo đơn vị bán
      "unitPrice": 150000                    // theo đơn vị bán, VND nguyên
    }
  ],
  "discountAmount": 5000
}
// 201
{
  "id": 101, "subtotal": 300000, "discountAmount": 5000, "totalPrice": 295000,
  "status": "PENDING", "paymentStatus": "PENDING", "paidAt": null,
  "createdAt": "...", "creatorUserId": 7,
  "details": [{
    "id": 1, "medicineId": 12, "batchId": 34, "medicineName": "Paracetamol 500mg",
    "medicineUnitId": 5, "unitName": "vỉ", "conversionFactor": 10,
    "quantity": 2, "quantityBase": 20, "unitPrice": 150000, "lineTotal": 300000
  }],
  "payments": [], "invoice": null
}
```
Validate: 1..50 dòng; `quantity` nguyên > 0; `quantityBase = quantity × factor`; `unitPrice` nguyên ≥ 0;
`discountAmount` nguyên ≥ 0 và ≤ subtotal; `factor = 1` khi không truyền `medicineUnitId`.
Pre-check Core cho từng dòng: `GET /api/inventory/medicines/{medicineId}/batches?onlyInStock=true`
→ lô phải tồn tại, `IsExpired = false`, `Quantity ≥ Σ quantityBase của các dòng cùng lô`; vi phạm ⇒ 409 `STOCK_REJECTED`
(không trừ tồn — chỉ kiểm tra trước; trừ thật khi chốt thanh toán).

**POST `/api/sales/:id/payments`**
```json
{
  "method": "CASH",
  "amount": 295000,
  "cashReceived": 300000,          // optional, chỉ CASH
  "transactionReference": null,     // bắt buộc nếu method != CASH
  "idempotencyKey": "pos-7-101-1"   // optional (hoặc header Idempotency-Key)
}
// 201
{
  "payment": { "id": 5, "saleId": 101, "paymentMethod": "CASH", "amount": 295000,
               "paymentStatus": "PAID", "transactionReference": null,
               "cashReceived": 300000, "changeAmount": 5000,
               "paidAt": "...", "createdBy": 7 },
  "sale":    { "id": 101, "status": "COMPLETED", "paymentStatus": "PAID",
               "totalPrice": 295000, "paidAt": "...", "stockDeductedAt": "..." },
  "invoice": { "invoiceNumber": "INV-20261209-101", "issuedAt": "...", "totalAmount": 295000 }
}
```

### 5.4. Luồng chốt thanh toán

```
POST /api/sales/:id/payments
  │
  ├─(0) có idempotencyKey ⇒ đã tồn tại payment? trả 200 (không xử lý lại)
  │
  ├─(1) withTransaction()
  │      ├─ SELECT * FROM sales WHERE id=$1 FOR UPDATE
  │      ├─ 404 nếu không có; 409 nếu status ∈ {COMPLETED, CANCELLED}
  │      ├─ due = total_price − Σ amount(PAID); 400 nếu amount ≤ 0 hoặc > due
  │      ├─ CASH: change = cashReceived − amount (≥ 0)
  │      └─ nếu amount = due:
  │            ├─ POST {CORE}/api/internal/inventory/deduct
  │            │    { saleId, userId, items: [{ medicineId, batchId, quantity: quantityBase }] }
  │            │    retry ≤ 2, timeout 5s; lỗi ⇒ throw ⇒ ROLLBACK (không ghi nhận gì)
  │            └─ INSERT payments(PAID) / UPDATE sales(payment_status, paid_at,
  │               status='COMPLETED', stock_deducted_at) / INSERT invoices
  │
  └─(2) COMMIT → 201
```

Thanh toán **một phần**: không gọi Core, chỉ ghi payment + `payment_status = PARTIAL`.
Lỗi Core ⇒ 409 `STOCK_REJECTED` (hết tồn/lô hết hạn) hoặc 502 `UPSTREAM_UNAVAILABLE`, rollback sạch.

### 5.5. Bảng mã lỗi

| Tình huống | HTTP | `code` |
|---|---|---|
| Sai kiểu, items rỗng, quantity ≤ 0, factor ≤ 0, method lạ, thiếu `transactionReference` khi không phải CASH | 400 | `VALIDATION_ERROR` |
| Không tìm thấy phiếu/hóa đơn | 404 | `NOT_FOUND` |
| Phiếu đã COMPLETED/CANCELLED, đã thu đủ, hủy phiếu đã thu tiền | 409 | `INVALID_STATE` |
| `amount` > số còn phải trả | 409 | `PAYMENT_EXCEEDS_DUE` |
| Core từ chối: hết tồn / lô hết hạn / lô không thuộc thuốc | 409 | `STOCK_REJECTED` (+ `upstreamMessage`) |
| Core không phản hồi / 5xx | 502 | `UPSTREAM_UNAVAILABLE` |

Response lỗi: `{ "code": "...", "message": "...", "details": {...} }`. Sửa `errorHandler` để map `AppError`.

### 5.6. Hóa đơn & dữ liệu in

`GET /api/sales/:id/invoice`:
```json
{
  "invoiceNumber": "INV-20261209-101", "issuedAt": "...", "saleId": 101,
  "cashier": { "userId": 7 },
  "lines": [{
    "medicineId": 12, "medicineName": "Paracetamol 500mg", "batchId": 34, "batchNumber": null,
    "unitName": "vỉ", "conversionFactor": 10,
    "quantity": 2, "quantityBase": 20, "unitPrice": 150000, "lineTotal": 300000
  }],
  "subtotal": 300000, "discountAmount": 5000, "totalAmount": 295000,
  "payments": [{ "paymentMethod": "CASH", "amount": 295000, "paidAt": "...", "transactionReference": null }],
  "changeAmount": 5000
}
```

### 5.7. Chống trùng & retry

- `Idempotency-Key` unique trên `payments`; trùng ⇒ 200 trả bản ghi cũ.
- Core idempotent theo `SaleId`; nếu Core đã trừ mà DB rollback (hiếm): lần retry nhận 400 “đã được xuất kho trước đó”
  → xác minh qua `GET /api/inventory/movements?movementType=SALE` (`ReferenceId = saleId`) rồi mới coi là đã trừ.

### 5.8. Danh tính người thu tiền

- Có `SOA_PHARMACY_MANAGEMENT_SALES_JWT_SIGNER_KEY` ⇒ verify HS256 bằng `node:crypto` (cùng khoá auth-service), lấy `sub` = userId.
- Chưa cấu hình ⇒ fallback `x-user-id` (dev, có log cảnh báo). Thiếu cả hai ⇒ 401.

---

## 6. Kế hoạch thực hiện theo phase

| Phase | Công việc | File chính | DoD |
|---|---|---|---|
| **P0 — Chuẩn bị** | `.env`: thêm `CORE_SERVICE_URL` (mặc định `http://localhost:5077`), `CORE_SERVICE_TIMEOUT_MS`, `JWT_SIGNER_KEY`; `"test": "node --test"` | `.env.example`, `src/config/env.js`, `package.json` | `npm start` chạy; `/health` OK |
| **P1 — DB & constants** | Migration §5.2; `paymentMethod.js`, `paymentStatus.js` (thêm `SALE_PAYMENT_STATUS`) | `db/migrations/001_payment.sql`, `db/README.md`, `src/constants/*` | Bảng + cột mới tồn tại, CHECK hoạt động |
| **P2 — Lỗi & tiện ích** | `AppError`, map lỗi; `money.js` (int guard); `validators.js` (unit conversion, payment); `invoiceNumber.js` | `src/errors/*`, `src/utils/*`, `src/middlewares/errorHandler.js` | Unit test P2 pass |
| **P3 — Model** | `payment.model.js`, `invoice.model.js`; `sale.model.js` (+`findByIdForUpdate`, `updateAfterPayment`); `saleDetail.model.js` (+`quantity_base`, `unit_*`, `line_total`, `medicine_name`) | `src/models/*`, `src/models/index.js` | Ghi/đọc trong `withTransaction` OK |
| **P4 — Core client** | `coreService.client.js`: `getBatchesByMedicine`, `deductStockForSale`, `getMovements`; timeout + retry + map lỗi | `src/clients/coreService.client.js` | Gọi Core local trả đúng, lỗi map đúng |
| **P5 — Service nghiệp vụ** | `checkout.service.js` (quy đổi + pre-check + tính tiền), `payment.service.js` (§5.4), `invoice.service.js` | `src/services/*` | Chạy end-to-end với DB |
| **P6 — Controller & route** | `sale.controller.js`, `payment.controller.js`, `sale.routes.js`, `payment.routes.js`, mount `/api` | `src/controllers/*`, `src/routes/*` | 7 endpoint đúng hợp đồng §5.3 |
| **P7 — Auth tuỳ chọn** | Middleware JWT/`x-user-id` | `src/middlewares/auth.js` | Thiếu danh tính ⇒ 401 |
| **P8 — Test & tài liệu** | Unit test + integration (skip khi không có DB); cập nhật `README.md` | `tests/*.test.js`, `README.md` | `npm test` xanh; README có curl đầy đủ |

**Thứ tự:** P0 → P1 → P2 → P3 → P4 → P5 → P6 → P7 → P8. P1 chặn test tích hợp (DB đang không truy cập được);
P2/P3/P4/P8 làm song song được.

---

## 7. Kịch bản kiểm thử

**Unit (không cần DB):**
1. `money`: cộng tiền, từ chối số âm/thập phân (khi chế độ nguyên).
2. Validator: `conversionFactor = 0` → 400; `quantityBase ≠ quantity × factor` → 400; thiếu `transactionReference` với `BANK_TRANSFER` → 400; `discount > subtotal` → 400.
3. Máy trạng thái: `PENDING → PARTIAL → PAID` OK; `CANCELLED → PAID` chặn.
4. `invoiceNumber(101, 2026-12-09)` → `INV-20261209-101`.

**Tích hợp (cần DB + Core):**
5. Tạo phiếu 2 dòng, 1 dòng bán theo vỉ (factor 10) → `quantity_base` = 20, `line_total` đúng, DB lưu snapshot.
6. Thanh toán thiếu → `PARTIAL`, **chưa** gọi Core, chưa có invoice.
7. Thanh toán đủ CASH có `cashReceived` → `COMPLETED`, có invoice, `changeAmount` đúng, Core trừ đúng lô.
8. Gửi lại cùng `Idempotency-Key` → 200, không tạo payment thứ 2.
9. Thanh toán vượt số còn lại → 409 `PAYMENT_EXCEEDS_DUE`.
10. Dòng bán vượt tồn (pre-check) → 409 `STOCK_REJECTED` ngay khi tạo phiếu.
11. Lô hết hạn → 409 khi tạo phiếu **và** khi chốt (Core chặn lần 2).
12. Core tắt → 502 `UPSTREAM_UNAVAILABLE`, rollback sạch (không payment, không invoice, phiếu vẫn PENDING).
13. Hủy phiếu đã thu tiền → 409; hủy phiếu chưa thu → 200.
14. `GET /api/sales/:id/invoice` đủ dữ liệu in, số hóa đơn khớp.

---

## 8. Rủi ro

| Rủi ro | Mức | Biện pháp |
|---|---|---|
| DB Supabase không truy cập được (`ENOTFOUND`) | **Cao** | Cần cập nhật URL/unpause; migration chạy bằng SQL Editor |
| `conversionFactor`/`unitPrice` do client gửi (G1/G2) → có thể khai sai giá | **Cao** | Snapshot + validate; ghi TODO; đề xuất Core bổ sung 2 endpoint (ngoài phạm vi lần này) |
| Gọi HTTP Core trong lúc giữ row lock | TB | Timeout 5s, retry 2; nếu cần mở rộng → chuyển saga 2 pha |
| Core trừ xong nhưng commit DB lỗi | Thấp | Idempotency `SaleId` + đối soát `movements.referenceId` |
| Pre-check N lần gọi Core khi tạo phiếu (N ≤ 50) | Thấp | Cache batch theo `medicineId` trong 1 request; pre-check có thể tắt bằng env |
| Thiếu xác thực → giả mạo `userId` | TB | P7 middleware JWT |

---

## 9. Giả định & điểm cần chốt

| # | Giả định | Nếu khác |
|---|---|---|
| A1 | Làm luôn `POST /api/sales` (bắt buộc, vì chưa có API nào để thanh toán) | Không làm ⇒ P5 rút ~60% |
| A2 | Trả nhiều lần (PARTIAL) — hỗ trợ cả trường hợp 1 lần | Chỉ 1 lần ⇒ bỏ `PARTIAL` |
| A3 | Phương thức: `CASH`, `BANK_TRANSFER`, `CARD`, `E_WALLET` | Sửa CHECK + constant |
| A4 | Tiền nguyên VND (C2) | Đổi sang `NUMERIC(12,2)` + money theo cents |
| A5 | Không làm hoàn tiền/hủy sau thanh toán | Thêm API refund (Phase 9) |
| A6 | Không sửa Core dù thiếu G1/G2 | Nếu được sửa: thêm 2 endpoint đọc giá + quy đổi, bỏ phụ thuộc client |
| A7 | Không cập nhật `docs/db-schema.md` | Nếu được phép: bổ sung mục Payments/Invoices cho khớp srs |

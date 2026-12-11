# sales-service

Sales & Payment service của hệ thống **Pharmacy Management SOA**, viết bằng **Express.js** và kết nối
**Supabase PostgreSQL** qua `pg`.

Service này sở hữu `sales_db` và chịu trách nhiệm toàn bộ nghiệp vụ bán hàng tại điểm bán:
lập phiếu bán, tính tiền, thanh toán, phát hành hóa đơn, tra cứu và hủy phiếu bán
(`docs/srs.md` §4.2, `docs/simple-srs.md` §4.2).

## Yêu cầu

- Node.js >= 20
- npm
- Core Service (inventory) đang chạy — mặc định `http://localhost:5077`

## Cài đặt

```bash
cd services/sales-service
npm install
```

## Cấu hình môi trường

1. Copy file mẫu:

```bash
copy .env.example .env
```

2. Điền thông tin:

```dotenv
SOA_PHARMACY_MANAGEMENT_SALES_PORT=3000
SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_URL=postgresql://<user>:<password>@<host>:<port>/<database>
SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_SSL=true

# Core Service (trừ tồn kho, kiểm tra lô)
SOA_PHARMACY_MANAGEMENT_SALES_CORE_SERVICE_URL=http://localhost:5077
SOA_PHARMACY_MANAGEMENT_SALES_CORE_SERVICE_TIMEOUT_MS=5000
SOA_PHARMACY_MANAGEMENT_SALES_CORE_SERVICE_RETRIES=2
SOA_PHARMACY_MANAGEMENT_SALES_STOCK_PRECHECK=true

# Xác thực (để trống khi dev → dùng header x-user-id)
SOA_PHARMACY_MANAGEMENT_SALES_JWT_SIGNER_KEY=
```

> `.env` đã nằm trong `.gitignore`, không commit file này.

## Chuẩn bị database

Chạy migration thủ công trên Supabase SQL Editor — xem [`db/README.md`](db/README.md).
Cần có các bảng `sales`, `sale_details` (đã tồn tại) và bổ sung `payments`, `invoices`
cùng các cột thanh toán.

## Chạy service

```bash
npm run dev     # tự restart khi sửa code
npm start       # production
```

## Kiểm tra

```bash
curl http://localhost:3000/health
```

## Xác thực

- Nếu cấu hình `JWT_SIGNER_KEY`: gửi `Authorization: Bearer <access token>` (HS512, cấp bởi auth-service,
  `sub` = userId).
- Nếu chưa cấu hình (dev): gửi header `x-user-id: <userId>`.

## API

| Method | Path | Mô tả |
|---|---|---|
| POST | `/api/sales` | Lập phiếu bán (PENDING) — tính tiền, quy đổi đơn vị, kiểm tra tồn/hạn |
| GET | `/api/sales` | Danh sách phiếu bán (lọc `status`, `paymentStatus`, `fromDate`, `toDate`, `creatorUserId`) |
| GET | `/api/sales/:saleId` | Chi tiết phiếu bán + thanh toán + hóa đơn |
| POST | `/api/sales/:saleId/payments` | **Ghi nhận thanh toán** (CASH / BANK_TRANSFER / CARD / E_WALLET) |
| GET | `/api/sales/:saleId/payments` | Lịch sử thu tiền |
| GET | `/api/sales/:saleId/invoice` | Dữ liệu in hóa đơn |
| POST | `/api/sales/:saleId/cancel` | Hủy phiếu bán (chỉ khi chưa thu tiền) |

### Ví dụ: lập phiếu bán

```bash
curl -X POST http://localhost:3000/api/sales \
  -H "content-type: application/json" \
  -H "x-user-id: 7" \
  -d '{
    "items": [
      {
        "medicineId": 12,
        "batchId": 34,
        "medicineName": "Paracetamol 500mg",
        "medicineUnitId": 5,
        "unitName": "vỉ",
        "conversionFactor": 10,
        "quantity": 2,
        "unitPrice": 150000
      }
    ],
    "discountAmount": 5000
  }'
```

`quantity` là số lượng theo **đơn vị bán**; hệ thống lưu thêm `quantityBase = quantity × conversionFactor`
(theo đơn vị cơ sở) và gửi số lượng cơ sở cho Core khi trừ kho.

### Ví dụ: thanh toán đủ bằng tiền mặt

```bash
curl -X POST http://localhost:3000/api/sales/101/payments \
  -H "content-type: application/json" \
  -H "x-user-id: 7" \
  -H "Idempotency-Key: pos-7-101-1" \
  -d '{"method":"CASH","amount":295000,"cashReceived":300000}'
```

Kết quả: `payments` ghi `PAID`, `sales.status = COMPLETED`, `payment_status = PAID`,
`stock_deducted_at` được set, `invoices` có số `INV-YYYYMMDD-101`, Core đã trừ tồn đúng lô.

### Ví dụ: in hóa đơn

```bash
curl http://localhost:3000/api/sales/101/invoice -H "x-user-id: 7"
```

## Quy tắc nghiệp vụ

- `sales.status`: `PENDING` → `COMPLETED` (khi thu đủ) hoặc `CANCELLED` (khi chưa thu tiền).
- `sales.payment_status`: `PENDING` → `PARTIAL` → `PAID` (tách khỏi SaleStatus — `docs/srs.md` §6.1).
- Cho phép trả nhiều lần; chỉ lần thanh toán cuối mới trừ tồn và phát hành hóa đơn.
- Không thanh toán vượt số còn phải trả (`409 PAYMENT_EXCEEDS_DUE`).
- Lần thanh toán cuối gọi Core `POST /api/internal/inventory/deduct` **trong transaction**:
  Core từ chối (hết tồn / lô hết hạn) ⇒ rollback toàn bộ, trả `409 STOCK_REJECTED`.
- Hủy phiếu khi đã thu tiền ⇒ `409`; hoàn tiền là nghiệp vụ ngoài phạm vi hiện tại.
- `Idempotency-Key` (header) chống thu trùng khi client retry.
- Số hóa đơn `INV-YYYYMMDD-<saleId>` (múi giờ Asia/Saigon), `invoices.sale_id` là UNIQUE.

## Mã lỗi

| HTTP | `code` | Ý nghĩa |
|---|---|---|
| 400 | `VALIDATION_ERROR` | Dữ liệu đầu vào sai |
| 400 | `INVALID_JSON` | Body không phải JSON hợp lệ |
| 401 | `UNAUTHORIZED` | Thiếu/sai danh tính |
| 404 | `NOT_FOUND` | Không tìm thấy phiếu bán / hóa đơn / lô |
| 409 | `INVALID_STATE` | Phiếu đã hủy/đã xong, hủy phiếu đã thu tiền, chưa có hóa đơn |
| 409 | `PAYMENT_EXCEEDS_DUE` | Thanh toán vượt số còn phải trả |
| 409 | `STOCK_REJECTED` | Core từ chối: hết tồn / lô hết hạn / lô không thuộc thuốc |
| 502 | `UPSTREAM_UNAVAILABLE` | Không gọi được Core Service |

## Cấu trúc (MVC)

```text
src/
├── config/
│   ├── env.js                      # Load & validate biến môi trường
│   └── db.js                       # PostgreSQL pool + withTransaction()
├── clients/
│   └── coreService.client.js       # Gọi Core: kiểm tra lô, tra thuốc, trừ tồn kho
├── constants/
│   ├── saleStatus.js               # PENDING | COMPLETED | CANCELLED
│   ├── paymentStatus.js            # PaymentStatus của Sales và của Payments
│   └── paymentMethod.js            # CASH | BANK_TRANSFER | CARD | E_WALLET
├── errors/
│   └── AppError.js                 # ValidationError / NotFoundError / ConflictError / UpstreamError
├── middlewares/
│   ├── auth.js                     # JWT HS512 hoặc x-user-id (dev)
│   ├── errorHandler.js             # Map AppError + lỗi PostgreSQL → JSON thống nhất
│   └── notFound.js
├── models/
│   ├── sale.model.js               # sales (+ FOR UPDATE, cập nhật sau thanh toán)
│   ├── saleDetail.model.js         # sale_details (+ đơn vị bán, quy đổi, line_total)
│   ├── payment.model.js            # payments
│   └── invoice.model.js            # invoices
├── services/
│   ├── checkout.service.js         # Lập phiếu: quy đổi, pre-check tồn, tính tiền
│   ├── payment.service.js          # Ghi nhận thanh toán, chốt đơn, hủy phiếu
│   ├── invoice.service.js          # Phát hành hóa đơn, dữ liệu in
│   └── sale.service.js             # Truy vấn phiếu bán
├── controllers/
│   ├── sale.controller.js
│   ├── payment.controller.js
│   └── health.controller.js
├── routes/
│   ├── index.js                    # /health, /api/sales
│   ├── sale.routes.js
│   └── payment.routes.js
├── utils/
│   ├── money.js                    # Tiền dạng cent, tránh sai số dấu phẩy động
│   ├── validators.js               # Validate payload/query
│   ├── serializers.js              # cent → VND khi trả JSON
│   ├── invoiceNumber.js            # INV-YYYYMMDD-<saleId>
│   └── asyncHandler.js
├── app.js
└── server.js
```

- Tầng model dùng tiền là **cent** (số nguyên) và ghi DB dạng `NUMERIC(12,2)`.
- Mọi hàm model nhận `client` tuỳ chọn để chạy trong `withTransaction()`.

## Kiểm thử

```bash
npm test                                   # unit test (node:test)
node scripts/smoke-api.mjs                 # smoke test HTTP khi service đang chạy
BASE_URL=http://localhost:3999 node scripts/smoke-api.mjs
```

Nếu môi trường chặn `node --test` spawn tiến trình con (`spawn EPERM` trong sandbox),
chạy từng file:

```bash
node tests/money.test.js
node tests/validators.test.js
node tests/invoiceNumber.test.js
node tests/serializers.test.js
node tests/coreClient.test.js
```

## Báo cáo

Các vấn đề phát hiện trong quá trình làm (mâu thuẫn tài liệu, thiếu API phía Core, môi trường DB)
được ghi tại `docs/report/` ở thư mục gốc repo.

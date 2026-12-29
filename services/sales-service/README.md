# sales-service

Sales & Payment service của hệ thống **Pharmacy Management SOA**, viết bằng **Express.js** và kết nối
**Supabase PostgreSQL** qua `pg`.

Service này sở hữu `sales_db` và chịu trách nhiệm toàn bộ nghiệp vụ bán hàng tại điểm bán:
lập phiếu bán, tính tiền, thanh toán, phát hành hóa đơn, tra cứu và hủy phiếu bán
(`docs/srs.md` §4.2, `docs/simple-srs.md` §4.2).

## Yêu cầu

- Node.js >= 20
- npm
- Core Service (inventory) đang chạy — REST mặc định `http://localhost:5000`, gRPC `localhost:5001`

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

# Core Service (kiểm tra lô/tồn qua REST, trừ tồn kho qua gRPC)
SOA_PHARMACY_MANAGEMENT_SALES_CORE_SERVICE_URL=http://localhost:5000
SOA_PHARMACY_MANAGEMENT_SALES_CORE_GRPC_URL=localhost:5001
SOA_PHARMACY_MANAGEMENT_SALES_CORE_SERVICE_TIMEOUT_MS=5000
SOA_PHARMACY_MANAGEMENT_SALES_CORE_SERVICE_RETRIES=2
SOA_PHARMACY_MANAGEMENT_SALES_STOCK_PRECHECK=true

# Xác thực (để trống khi dev → dùng header x-user-id)
SOA_PHARMACY_MANAGEMENT_SALES_JWT_SIGNER_KEY=

# PayOS thanh toán online (để trống cả 3 khoá ⇒ endpoint PayOS trả 503)
PAYOS_CLIENT_ID=
PAYOS_API_KEY=
PAYOS_CHECKSUM_KEY=
SOA_PHARMACY_MANAGEMENT_SALES_PUBLIC_URL=http://localhost:3000
PAYOS_LINK_TTL_SECONDS=900
PAYOS_MIN_AMOUNT=1000

# Zalo Bot tích điểm khách hàng (để trống ZALO_BOT_TOKEN để tắt gửi/nhận tin Zalo)
ZALO_BOT_TOKEN=
ZALO_BOT_API_BASE_URL=https://bot-api.zaloplatforms.com
ZALO_WEBHOOK_SECRET=
ZALO_WEBHOOK_URL=        # tùy chọn; mặc định <PUBLIC_URL>/api/sale/webhooks/zalo nếu là https://
ZALO_WEBHOOK_AUTO_REGISTER=true
ZALO_BOT_MODE=webhook   # webhook | polling | off
ZALO_BOT_TIMEOUT_MS=10000
LOYALTY_VND_PER_POINT=10000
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
| POST | `/api/sales/:saleId/payments/payos` | Tạo/trả lại link + QR PayOS cho số còn phải trả |
| GET | `/api/sales/:saleId/payments/payos/:intentId` | Trạng thái link PayOS + phiếu bán |
| POST | `/api/sales/:saleId/payments/payos/:intentId/cancel` | Huỷ link PayOS đang chờ |
| POST | `/api/webhooks/payos` | **Public** — PayOS gọi khi khách trả tiền (verify chữ ký) |
| GET | `/api/payos/return` · `/api/payos/cancel` | **Public** — trang PayOS chuyển khách về |
| GET | `/api/sales/:saleId/invoice` | Dữ liệu in hóa đơn |
| POST | `/api/sales/:saleId/cancel` | Hủy phiếu bán (chỉ khi chưa thu tiền) |
| GET | `/api/customers` | Danh sách khách hàng tích điểm (lọc `phone`, `search`) |
| POST | `/api/customers` | Tạo mới hoặc lấy khách hàng theo SĐT |
| GET | `/api/customers/:customerId` | Chi tiết khách hàng + lịch sử điểm gần nhất |
| GET | `/api/customers/:customerId/points` | Lịch sử cộng/trừ/điều chỉnh điểm |
| POST | `/api/customers/:customerId/points/redeem` | Đổi/trừ điểm |
| POST | `/api/customers/:customerId/points/adjust` | Điều chỉnh điểm thủ công (bắt buộc `note`) |
| GET | `/api/customers/:customerId/zalo-otp` | Xem mã OTP 6 số đang hiệu lực để liên kết Zalo |
| POST | `/api/customers/:customerId/zalo-otp` | Cấp (hoặc tạo lại) mã OTP 6 số liên kết Zalo |
| POST | `/api/sale/webhooks/zalo` (alias `/api/webhooks/zalo`) | **Public** — Webhook nhận tin từ Zalo Bot Platform (Fast ACK + dedupe) |
| GET | `/api/sale/zalo/webhook` | **MANAGER** — Xem trạng thái bot & webhook trên Zalo Bot Platform |
| POST | `/api/sale/zalo/webhook/register` | **MANAGER** — Đăng ký / cập nhật URL webhook (HTTPS) |
| DELETE | `/api/sale/zalo/webhook` | **MANAGER** — Hủy đăng ký webhook hiện tại |

### Quản lý Zalo Bot Webhook qua CLI

```bash
npm run zalo:webhook -- https://<domain-cua-ban>/api/sale/webhooks/zalo
npm run zalo:webhook:info
npm run zalo:webhook:delete
```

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

### Ví dụ: thanh toán online PayOS

```bash
# 1) Tạo link + QR cho số còn phải trả
curl -X POST http://localhost:3000/api/sales/101/payments/payos \
  -H "x-user-id: 7"

# 2) Trả QR/link cho khách; POS poll trạng thái
curl http://localhost:3000/api/sales/101/payments/payos/12 -H "x-user-id: 7"
```

Kết quả bước 1 (201): `orderCode`, `checkoutUrl`, `qrCode`, `amount`, `expiresAt`, `status: "PENDING"`.
Khi khách trả tiền, PayOS gọi `POST /api/webhooks/payos`; service tự chốt đơn (trừ kho + hóa đơn)
và intent chuyển `PAID`.

### Ví dụ: in hóa đơn

```bash
curl http://localhost:3000/api/sales/101/invoice -H "x-user-id: 7"
```

## Quy tắc nghiệp vụ

- `sales.status`: `PENDING` → `COMPLETED` (khi thu đủ) hoặc `CANCELLED` (khi chưa thu tiền).
- `sales.payment_status`: `PENDING` → `PARTIAL` → `PAID` (tách khỏi SaleStatus — `docs/srs.md` §6.1).
- Cho phép trả nhiều lần; chỉ lần thanh toán cuối mới trừ tồn và phát hành hóa đơn.
- Không thanh toán vượt số còn phải trả (`409 PAYMENT_EXCEEDS_DUE`).
- Lần thanh toán cuối gọi Core gRPC `InventoryGrpc/DeductStockForSale` **trong transaction**:
  Core từ chối (hết tồn / lô hết hạn) ⇒ rollback toàn bộ, trả `409 STOCK_REJECTED`.
- `fromDate`/`toDate` của `GET /api/sales`: chuỗi chỉ có ngày (`YYYY-MM-DD`) được hiểu là
  ngày nghiệp vụ tại Việt Nam (00:00 → 23:59:59.999, UTC+7).
- Hủy phiếu khi đã thu tiền ⇒ `409`; hoàn tiền là nghiệp vụ ngoài phạm vi hiện tại.
- `Idempotency-Key` (header) chống thu trùng khi client retry.
- Số hóa đơn `INV-YYYYMMDD-<saleId>` (múi giờ Asia/Saigon), `invoices.sale_id` là UNIQUE.

### Thanh toán online PayOS

- `POST .../payments/payos` tạo link cho **toàn bộ số còn phải trả** của phiếu `PENDING`.
  Gọi lại khi link còn hạn sẽ trả lại link cũ (200); link hết hạn/không lưu được URL sẽ được
  đánh dấu `EXPIRED`/`FAILED` rồi tạo link mới.
- `orderCode` gửi PayOS chính là `payment_intents.intent_id` (BIGSERIAL) nên duy nhất.
- **Chỉ webhook là nguồn xác nhận thanh toán**; `returnUrl` chỉ để hiển thị, không chốt đơn.
  Webhook được xác thực bằng `PAYOS_CHECKSUM_KEY`, idempotent theo intent.
- Tiền về nhưng không chốt được đơn (hết tồn, phiếu đã hủy/đã xong, số tiền lệch) ⇒ intent
  `PAID_UNSETTLED`, trả 200 để PayOS không retry, **cần hoàn tiền thủ công**.
- Khách thu bằng phương thức khác khi đang có link PayOS ⇒ service tự huỷ link (best-effort).
- Huỷ phiếu đang có `PAID_UNSETTLED` bị chặn để tránh mất dấu khoản tiền đã thu.

### Tích điểm khách hàng qua Zalo Bot

- Migration: chạy `db/migrations/003_loyalty_zalo.sql` trên Supabase SQL Editor.
- Khi lập phiếu `POST /api/sales`, có thể truyền thêm `customerPhone` và `customerName` (tuỳ chọn);
  hệ thống tự tìm/tạo khách hàng trong bảng `customers` và gắn `customer_id`, `customer_phone` vào `sales`.
- Khi thanh toán đủ (tiền mặt/chuyển khoản/PayOS), service tự cộng điểm **trong transaction chốt đơn**
  theo tỷ lệ `LOYALTY_VND_PER_POINT` (mặc định `10000`đ = `1` điểm, làm tròn xuống).
- Partial unique index `idx_point_tx_unique_earn_sale` bảo đảm **không cộng trùng điểm** khi PayOS gọi lặp webhook.
- Sau khi commit transaction, service gửi tin nhắn Zalo (best-effort) nếu khách đã liên kết `zalo_chat_id`.
- Chế độ nhận tin Zalo (`ZALO_BOT_MODE`):
  - `webhook` (khuyến nghị production): đăng ký `POST <PUBLIC_URL>/api/webhooks/zalo` qua `setWebhook` kèm `secret_token` = `ZALO_WEBHOOK_SECRET`.
  - `polling` (dev/local): tự kéo tin nhắn bằng `getUpdates` khi server chạy (không dùng đồng thời với webhook).
  - `off`: chỉ gửi thông báo chủ động khi cộng/trừ điểm, không lắng nghe tin đến.
- Các lệnh Zalo Bot hỗ trợ: gửi `lk <SĐT>` (hoặc `lienket <SĐT>`, `dk <SĐT>`, hoặc gửi thẳng SĐT nếu Zalo không tự đổi thành danh thiếp) để tạo yêu cầu OTP, gửi `lk <SĐT> <OTP>` hoặc mã 6 số (`123456` / `otp 123456`) để xác nhận liên kết, `list`, `diem [SĐT]`, `lichsu [SĐT]`, `huylienket <SĐT|tatca>`, `menu`/`help` (hoặc số `0`–`5`).
- Bảo mật liên kết Zalo bằng OTP 6 số (migration `004_zalo_link_otp.sql`): mặc định hiệu lực `ZALO_OTP_TTL_SECONDS=300` (5 phút), tối đa `ZALO_OTP_MAX_ATTEMPTS=5` lần nhập sai. Nhân viên xem/cấp OTP qua `GET/POST /api/customers/:customerId/zalo-otp`.
- Migration `005_zalo_multi_phone.sql` cho phép **1 tài khoản Zalo liên kết nhiều SĐT** (mỗi SĐT vẫn chỉ gắn với tối đa 1 Zalo).

## Mã lỗi

| HTTP | `code` | Ý nghĩa |
|---|---|---|
| 400 | `VALIDATION_ERROR` | Dữ liệu đầu vào sai |
| 400 | `INVALID_JSON` | Body không phải JSON hợp lệ |
| 401 | `UNAUTHORIZED` | Thiếu/sai danh tính |
| 404 | `NOT_FOUND` | Không tìm thấy phiếu bán / hóa đơn / lô |
| 409 | `INVALID_STATE` | Phiếu đã hủy/đã xong, hủy phiếu đã thu tiền, chưa có hóa đơn |
| 409 | `PAYMENT_EXCEEDS_DUE` | Thanh toán vượt số còn phải trả |
| 409 | `IDEMPOTENCY_KEY_CONFLICT` | `Idempotency-Key` đã dùng cho phiếu bán khác |
| 409 | `PAYMENT_INTENT_PENDING` | Link PayOS đang được khởi tạo, thử lại sau vài giây |
| 400 | `INVALID_WEBHOOK_SIGNATURE` | Webhook PayOS sai chữ ký/thiếu dữ liệu |
| 503 | `PAYOS_NOT_CONFIGURED` | Chưa cấu hình đủ 3 khoá PayOS |
| 502 | `PAYOS_UNAVAILABLE` | Không gọi được API PayOS |
| 409 | `STOCK_REJECTED` | Core từ chối: hết tồn / lô hết hạn / lô không thuộc thuốc |
| 409 | `DUPLICATE_RECORD` | Vi phạm ràng buộc UNIQUE (mã PostgreSQL 23505) |
| 409 | `INVALID_REFERENCE` | Vi phạm khóa ngoại (mã PostgreSQL 23503) |
| 409 | `CONFLICT_RETRY` | Xung đột giao dịch, client có thể thử lại (mã PostgreSQL 40001) |
| 400 | `CONSTRAINT_VIOLATION` | Vi phạm CHECK constraint (mã PostgreSQL 23514) |
| 400 | `INVALID_INPUT_SYNTAX` | Dữ liệu sai định dạng (mã PostgreSQL 22P02) |
| 413 | `PAYLOAD_TOO_LARGE` | Body vượt quá giới hạn của Express |
| 502 | `UPSTREAM_UNAVAILABLE` | Không gọi được Core Service |
| 500 | `INTERNAL_ERROR` | Lỗi không lường trước (đã log phía server) |

## Cấu trúc (MVC)

```text
src/
├── config/
│   ├── env.js                      # Load & validate biến môi trường
│   └── db.js                       # PostgreSQL pool + withTransaction()
├── clients/
│   ├── coreService.client.js       # Gọi Core: kiểm tra lô, tra thuốc, trừ tồn kho (gRPC)
│   └── payos.client.js             # PayOS: tạo/huỷ link, verify webhook
├── constants/
│   ├── saleStatus.js               # PENDING | COMPLETED | CANCELLED
│   ├── paymentStatus.js            # PaymentStatus của Sales và của Payments
│   ├── paymentIntentStatus.js      # Trạng thái payment_intents (PayOS)
│   └── paymentMethod.js            # CASH | BANK_TRANSFER | CARD | E_WALLET | PAYOS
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
│   ├── paymentIntent.model.js      # payment_intents (PayOS)
│   └── invoice.model.js            # invoices
├── services/
│   ├── checkout.service.js         # Lập phiếu: quy đổi, pre-check tồn, tính tiền
│   ├── payment.service.js          # Ghi nhận thanh toán, chốt đơn, hủy phiếu
│   ├── payos.service.js            # Tạo/huỷ/tra cứu link PayOS
│   ├── payosWebhook.service.js     # Xác thực webhook → chốt đơn
│   ├── invoice.service.js          # Phát hành hóa đơn, dữ liệu in
│   └── sale.service.js             # Truy vấn phiếu bán
├── controllers/
│   ├── sale.controller.js
│   ├── payment.controller.js
│   ├── payosWebhook.controller.js
│   └── health.controller.js
├── routes/
│   ├── index.js                    # /health, /api/sales, PayOS public
│   ├── sale.routes.js
│   ├── payment.routes.js
│   └── payos.routes.js             # webhook + trang return/cancel (public)
├── utils/
│   ├── money.js                    # Tiền dạng cent, tránh sai số dấu phẩy động
│   ├── validators.js               # Validate payload/query
│   ├── serializers.js              # cent → VND khi trả JSON
│   ├── payos.js                    # Mô tả đơn + validate amount PayOS
│   ├── invoiceNumber.js            # INV-YYYYMMDD-<saleId>
│   └── asyncHandler.js
├── app.js
└── server.js
```

- Tầng model dùng tiền là **cent** (số nguyên) và ghi DB dạng `NUMERIC(12,2)`.
- Mọi hàm model nhận `client` tuỳ chọn để chạy trong `withTransaction()`.

## Kiểm thử

```bash
npm test                                   # toàn bộ unit test (node --test, không cần DB)
node scripts/smoke-api.mjs                 # smoke test HTTP khi service đang chạy
BASE_URL=http://localhost:3999 node scripts/smoke-api.mjs
```

`tests/coreClient.test.js` dựng một gRPC server trong tiến trình từ `src/protos/inventory.proto`,
nên kiểm thử được cả đường trừ kho thật mà không cần Core chạy.

Nếu môi trường chặn `node --test` spawn tiến trình con (`spawn EPERM` trong sandbox),
chạy từng file:

```bash
node tests/money.test.js
node tests/validators.test.js
node tests/invoiceNumber.test.js
node tests/serializers.test.js
node tests/paymentService.test.js
node tests/payos.test.js
node tests/coreClient.test.js
```

## Báo cáo

- Báo cáo tính năng thanh toán online: [`docs/payos-online-payment-report.md`](docs/payos-online-payment-report.md).
- Các vấn đề liên service (gateway, Core, frontend, schema) được ghi tại `docs/report/` ở thư mục gốc repo.

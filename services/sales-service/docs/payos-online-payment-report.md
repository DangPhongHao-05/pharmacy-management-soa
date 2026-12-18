# Báo cáo triển khai thanh toán online PayOS — sales-service

- **Ngày:** 2026-12-11
- **Service/Folder:** `services/sales-service/`
- **Feature:** thanh toán online (PayOS) cho phiếu bán
- **Loại:** tính năng mới + thay đổi schema cục bộ
- **Phạm vi thay đổi:** `services/sales-service/` (code, migration, test, docs). Không sửa service khác.
- **Quyết định đã chốt:** D1 thêm method `PAYOS`; D2 bảng `payment_intents`; D3 chỉ thanh toán toàn bộ số còn phải trả; **D4 tự huỷ link khi thu bằng phương thức khác**; D5 `PAID_UNSETTLED` + hoàn tiền thủ công; D6 webhook public trực tiếp; D7 TTL 15 phút; D8 làm backend + API.

---

## 1. Mục tiêu

Cho phép thu tiền qua PayOS (QR/chuyển khoản) ngay trên phiếu bán `PENDING`:

1. Tạo link + QR PayOS cho số còn phải trả.
2. Xác nhận thanh toán **chỉ bằng webhook có chữ ký**, không tin `returnUrl`.
3. Chốt đơn theo đúng luồng cũ: trừ kho gRPC + phát hành hoá đơn trong cùng transaction.
4. Idempotent khi PayOS gửi lại webhook; không thu trùng khi client bấm lại.
5. Khi khách đổi sang tiền mặt/thẻ, tự huỷ link PayOS đang chờ (D4).

---

## 2. Đã thêm mới

### 2.1. API

| Method | Path | Auth | Mô tả |
|---|---|---|---|
| POST | `/api/sales/:saleId/payments/payos` | Có | Tạo/trả lại link + QR PayOS cho số còn phải trả |
| GET | `/api/sales/:saleId/payments/payos/:intentId` | Có | Trạng thái intent + phiếu bán (POS poll) |
| POST | `/api/sales/:saleId/payments/payos/:intentId/cancel` | Có | Huỷ link PayOS |
| POST | `/api/webhooks/payos` | **Không** | PayOS server-to-server, verify chữ ký |
| GET | `/api/payos/return` · `/api/payos/cancel` | **Không** | Trang PayOS chuyển khách về (HTML tối giản) |

- Gọi lại `POST .../payos` khi link còn hạn trả **200** kèm link cũ; tạo mới trả **201**.
- `PAYOS` bị từ chối ở endpoint thu tiền nhập tay `POST /api/sales/:saleId/payments`
  (`400 VALIDATION_ERROR`) — chỉ webhook mới được ghi method này.

### 2.2. File mới

```text
src/clients/payos.client.js              # bọc @payos/node v2: create/get/cancel/verify
src/constants/paymentIntentStatus.js     # PENDING|PAID|PAID_UNSETTLED|UNDERPAID|CANCELLED|EXPIRED|FAILED
src/models/paymentIntent.model.js        # SQL payment_intents
src/services/payos.service.js            # tạo/huỷ/tra cứu link, huỷ link best-effort
src/services/payosWebhook.service.js     # verify webhook → chốt đơn
src/controllers/payosWebhook.controller.js
src/routes/payos.routes.js               # webhook + trang return/cancel (public)
src/utils/payos.js                       # description ASCII ≤25, validate amount VND
db/migrations/002_payos.sql
tests/payos.test.js
docs/payos-online-payment-report.md      # báo cáo này
```

### 2.3. Database (`002_payos.sql`, đã áp dụng)

- Bảng `payment_intents`: `intent_id`, `sale_id`, `amount`, `status`, `payos_payment_link_id`,
  `checkout_url`, `qr_code`, `expires_at`, `last_error`, `created_by`, `created_at`, `updated_at`.
- `orderCode` gửi PayOS = `intent_id` (BIGSERIAL), không cần cột riêng.
- Partial UNIQUE `payment_intents (sale_id) WHERE status='PENDING'` ⇒ mỗi phiếu tối đa 1 link chờ.
- UNIQUE `payos_payment_link_id` (khi có).
- `payments.payment_method` thêm `'PAYOS'`.
- `payments.payos_intent_id` (FK → `payment_intents`, partial UNIQUE) ⇒ mỗi intent tối đa 1 payment.
- Đã chạy migration trên DB Supabase ngày 2026-12-11; kiểm tra lại có đủ 3 index mới:
  `uq_payment_intents_pending_sale`, `uq_payment_intents_link`, `uq_payments_payos_intent`.
- Sau khi test, `payment_intents` = 0 dòng, không phát sinh payment `PAYOS` thật.

---

## 3. Đã thay đổi

| File | Thay đổi |
|---|---|
| `package.json` / lock | thêm `@payos/node@2.0.6` |
| `src/config/env.js` | đọc `PAYOS_*`, `PUBLIC_URL`, TTL/min/timeout; return/cancel URL mặc định |
| `src/constants/paymentMethod.js` | thêm `PAYOS` (vẫn bắt buộc `transaction_reference`) |
| `src/models/payment.model.js` | map/ghi `payos_intent_id` |
| `src/models/index.js` | export `PaymentIntentModel`, trạng thái intent |
| `src/utils/serializers.js` | `paymentIntentToApi` (orderCode = id, tiền cent → VND) |
| `src/utils/validators.js` | chặn nhập tay `PAYOS` |
| `src/services/payment.service.js` | D4: tự huỷ link sau khi thu bằng phương thức khác/huỷ phiếu; chặn thu thêm/huỷ phiếu khi có `PAID_UNSETTLED` |
| `src/controllers/payment.controller.js` | 3 handler PayOS |
| `src/routes/payment.routes.js`, `src/routes/index.js` | mount route PayOS + public routes |
| `.env.example` | bật section PayOS thật (trước đây ghi “chưa dùng”) |
| `README.md`, `AGENTS.md`, `db/README.md` | API, luồng, invariant, mã lỗi, cấu hình, bảng mới |

---

## 4. Luồng hoạt động

### 4.1. Tạo link

```
POST /api/sales/:id/payments/payos
 → assert cấu hình PayOS
 → transaction:
    ├─ lock sale; chỉ PENDING
    ├─ chặn nếu có intent PAID_UNSETTLED
    ├─ có intent PENDING còn hạn + có checkoutUrl ⇒ trả lại (200)
    ├─ intent hết hạn ⇒ EXPIRED; intent thiếu URL > 2 phút ⇒ FAILED
    ├─ due = total − Σ payments PAID; due > 0; VND nguyên; ≥ PAYOS_MIN_AMOUNT
    └─ INSERT payment_intents (PENDING) → COMMIT
 → gọi PayOS paymentRequests.create(orderCode=intent.id, amount, description ASCII, expiredAt)
 → UPDATE checkoutUrl/qrCode/paymentLinkId
 → lỗi PayOS ⇒ intent FAILED + trả 502 PAYOS_UNAVAILABLE
```

Intent được commit **trước** khi gọi PayOS: nếu response tạo link bị mất, webhook vẫn tìm được
intent theo `orderCode`, tránh mất tiền oan.

### 4.2. Webhook

```
POST /api/webhooks/payos (public)
 → payos.webhooks.verify(body) (chỉ tin data đã ký)
 → tìm intent theo orderCode; không có ⇒ 200 ignored
 → intent đã PAID ⇒ 200 already_paid
 → kiểm tra data.code='00', currency=VND, amount khớp intent, paymentLinkId khớp
    ✗ ⇒ UNDERPAID/FAILED + 200 mismatch
 → transaction:
    ├─ lock intent + sale
    ├─ sale CANCELLED/COMPLETED ⇒ ConflictError → rollback
    ├─ due hiện tại ≠ amount của intent ⇒ ConflictError (đã thu cách khác)
    ├─ INSERT payments (PAYOS, PAID, reference PayOS, idempotency_key=payos:<id>)
    ├─ settleSaleInTransaction(): Core gRPC trừ kho + COMPLETED + invoice
    └─ intent PAID
 → lỗi nghiệp vụ ⇒ rollback, đánh dấu PAID_UNSETTLED, trả 200 (hoàn tiền thủ công)
 → lỗi hạ tầng (Core/DB) ⇒ 5xx để PayOS retry
```

### 4.3. Huỷ link / D4

- `POST .../payos/:intentId/cancel`: gọi PayOS cancel; nếu link vừa được trả tiền ⇒ `409 INVALID_STATE`.
- Khi thu tiền bằng `CASH/BANK_TRANSFER/CARD/E_WALLET` thành công, service **tự huỷ link PayOS đang chờ**
  (best-effort, không chặn response và không làm hỏng giao dịch đã commit).
- Khi huỷ phiếu: sau khi phiếu `CANCELLED`, tự huỷ link đang chờ.
- Có `PAID_UNSETTLED` ⇒ chặn thu thêm, chặn tạo link mới, chặn huỷ phiếu cho tới khi hoàn tiền.

---

## 5. Cấu hình

`.env` (các khoá PayOS đã có sẵn trong môi trường local):

```dotenv
PAYOS_CLIENT_ID=...
PAYOS_API_KEY=...
PAYOS_CHECKSUM_KEY=...
SOA_PHARMACY_MANAGEMENT_SALES_PUBLIC_URL=http://localhost:3000   # đổi thành URL tunnel khi test webhook
# PAYOS_RETURN_URL=...   # mặc định <PUBLIC_URL>/api/payos/return
# PAYOS_CANCEL_URL=...   # mặc định <PUBLIC_URL>/api/payos/cancel
PAYOS_LINK_TTL_SECONDS=900
PAYOS_MIN_AMOUNT=1000
PAYOS_TIMEOUT_MS=10000
```

- Thiếu 1 trong 3 khoá ⇒ endpoint PayOS trả `503 PAYOS_NOT_CONFIGURED`, luồng quầy vẫn chạy.
- Đăng ký webhook (một lần, sau khi có URL public):
  `POST /confirm-webhook` của PayOS hoặc dashboard; URL: `<PUBLIC_URL>/api/webhooks/payos`.
- Return/cancel URL mặc định trỏ về trang HTML của service; có thể override sang app Flutter.

---

## 6. Kiểm thử đã chạy

| Kiểm tra | Kết quả |
|---|---|
| `npm test` | **42/42 pass** (thêm 7 test PayOS: description, amount, chữ ký đúng/sai, thiếu data, serializer, chặn PAYOS nhập tay) |
| Service start + `/health` | 200, `db: up` |
| `scripts/smoke-api.mjs` | 11/11 |
| `POST .../payos` trên phiếu COMPLETED | 409 `INVALID_STATE` (không gọi PayOS) |
| `POST .../payos` phiếu không tồn tại | 404 `NOT_FOUND` |
| `GET /api/payos/return?orderCode=123` | 200 HTML |
| Webhook chữ ký hợp lệ, orderCode lạ | 200 `{success:true,status:"ignored"}` |
| Webhook sửa amount sau khi ký | 400 `INVALID_WEBHOOK_SIGNATURE` |
| Giả lập tiền về cho phiếu đã COMPLETED (intent tạm) | intent → `PAID_UNSETTLED`, không tạo payment, sale không đổi; đã xoá intent test |

**Chưa chạy:** thanh toán thật end-to-end qua PayOS (không có sandbox; cần trả tiền thật + tunnel HTTPS).

---

## 7. Vấn đề còn lại / việc cần làm

### 7.1. Bắt buộc trước khi dùng thật

1. **Frontend Flutter chưa có UI**: cần màn hình chọn “Thanh toán online”, hiển thị `qrCode`/`checkoutUrl`,
   poll `GET .../payos/:intentId`, và xử lý khi quay lại từ PayOS. Hiện chỉ có API.
2. **URL public + webhook**: đặt `SOA_PHARMACY_MANAGEMENT_SALES_PUBLIC_URL` thành URL HTTPS/tunnel,
   đăng ký `https://<host>/api/webhooks/payos` trên PayOS. Gateway auth hiện không route được sang sales
   (xem `docs/report/2026-12-11-sales-auth-gateway-routing.md`) nên webhook phải đi trực tiếp.
3. **Kiểm thử thật**: tạo đơn PayOS 2.000đ, quét QR bằng app ngân hàng, xác nhận webhook về,
   kiểm tra `payments(PAYOS)`, `sales COMPLETED`, `invoices`, tồn kho Core.
4. **Bảo mật khoá**: `.env` đang chứa khoá thật (đã gitignore). Không commit; nếu đã chia sẻ file,
   nên rotate khoá PayOS.

### 7.2. Nghiệp vụ / kỹ thuật nên bổ sung sau

5. **Hoàn tiền**: chưa có API refund. `PAID_UNSETTLED` phải xử lý thủ công trên PayOS/ngân hàng,
   sau đó cập nhật trạng thái (hiện chưa có endpoint đánh dấu đã hoàn tiền).
6. **Đối soát webhook bị mất / UNDERPAID**: có thể thêm cron hoặc `?refresh=1` gọi
   `paymentRequests.get(orderCode)` để đồng bộ trạng thái PayOS.
7. **Giữ tồn**: link PayOS không giữ tồn; TTL 15 phút giảm rủi ro nhưng khách trả muộn vẫn có thể
   gặp `PAID_UNSETTLED` nếu lô đã bán hết.
8. **Đua D4**: nếu tiền mặt và PayOS về sát nhau, có thể phát sinh thu hai lần → `PAID_UNSETTLED`
   và cần hoàn tiền. Có thể giảm bằng cách chặn thu tiền mặt khi có link chờ, nhưng sẽ làm POS
   kém linh hoạt; hiện chọn tự huỷ link (best-effort).
9. **`payments.paid_at`** đang lấy `now()` của DB, chưa dùng `transactionDateTime` của PayOS;
   nếu cần đối soát chính xác theo giờ giao dịch ngân hàng, cân nhắc truyền thêm.
10. **Kiểm thử tự động tầng service/DB**: repo chưa có integration test DB; luồng tạo link/settle
    hiện được kiểm chứng bằng unit + thủ công. Nếu cần CI ổn định, nên tách repository để inject
    fake hoặc dựng DB test riêng.

---

## 8. Cách chạy thử nhanh

```bash
cd services/sales-service
npm test

# chạy service
npm run dev

# tạo link cho một phiếu PENDING (thay 101 bằng id thật)
curl -X POST http://localhost:3000/api/sales/101/payments/payos -H "x-user-id: 7"

# poll trạng thái
curl http://localhost:3000/api/sales/101/payments/payos/12 -H "x-user-id: 7"
```

Khi test webhook local, dùng tunnel (ngrok/cloudflared), cập nhật `PUBLIC_URL`, đăng ký webhook,
rồi thanh toán thật với số tiền nhỏ (2.000đ).
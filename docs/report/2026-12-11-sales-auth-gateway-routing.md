# Báo cáo lỗi định tuyến gateway → sales-service — auth-service

- **Ngày:** 2026-12-11
- **Service/Folder:** `services/sales-service/` (nơi phát hiện); chủ sở hữu cần sửa: `services/auth-service/`
- **Feature:** payment / tích hợp gateway
- **Loại:** blocker (tích hợp)
- **Phạm vi thay đổi:** chỉ ghi báo cáo; không sửa auth-service, frontend hay cấu hình port
- **Liên quan:** `services/auth-service/.../GatewayConfig.java`, `src/routes/index.js`, `src/config/env.js`, `frontend/frontend/lib/core/constants/api_constants.dart`

---

## 1. Hiện tượng / bối cảnh

auth-service đóng vai trò API gateway: `/api/sale/**` được proxy tới `localhost:8082` và **giữ nguyên path**.
sales-service lại chỉ expose `/api/sales` và mặc định chạy cổng `3000`.
Vì vậy không có request nào đi qua gateway tới được sales-service: sai cả prefix lẫn cổng.

## 2. Bằng chứng

- `services/auth-service/PharmacyManagement-Auth/src/main/java/com/thienbao/pharmacymanagementauth/GatewayConfig.java:48`
  khai báo `SALE(8082)`.
- Cùng file, dòng 105: predicate `path("/api/" + name + "/**")` với `name = "sale"` ⇒ chỉ khớp `/api/sale/**`.
- Hàm `buildURI(...)` dùng `serverRequest.uri().getRawPath()` ⇒ path `/api/sale/...` được giữ nguyên khi proxy
  (không bỏ prefix, không rewrite).
- sales-service: `src/routes/index.js:8` mount `/api/sales`; `src/config/env.js:31-32` cổng mặc định `3000`.
- Ví dụ thực tế: `GET /api/sale/sales` → gateway → `http://localhost:8082/api/sale/sales`
  → sales-service không có route này ⇒ `404 NOT_FOUND` (`src/middlewares/notFound.js`).
- Frontend hiện bỏ qua gateway: `frontend/frontend/lib/core/constants/api_constants.dart:25` đặt
  `salesBaseUrl = http://<host>:3000` và gọi thẳng `/api/sales`.

## 3. Ảnh hưởng

- Sales không dùng được các tiện ích của gateway: rate limit (`RateLimiterConfig`), chuẩn hoá header
  `X-User-Id/X-Username/X-Role`, một điểm vào chung cho client.
- Nếu chỉ đổi cổng sales sang 8082 thì vẫn 404 vì path; nếu chỉ sửa path thì connection refused vì port.
- Tài liệu/onboarding dễ hiểu sai rằng sales chạy sau gateway.

## 4. Cách xử lý tạm trong folder hiện tại

- Giữ sales-service ở cổng 3000 với `/api/sales`.
- Client gọi trực tiếp và gửi `Authorization: Bearer ...` và/hoặc `x-user-id` (dev).
- Không đổi `SOA_PHARMACY_MANAGEMENT_SALES_PORT` vì gateway chưa có route tương thích.

## 5. Đề xuất / cần chốt

- Chốt public path cho sales. Khuyến nghị `/api/sales/**` (khớp route hiện có) thay vì `/api/sale/**`.
- Nếu vẫn giữ `/api/sale/**`: gateway phải rewrite bỏ prefix trước khi proxy, và sales phải chạy ở 8082
  (`SOA_PHARMACY_MANAGEMENT_SALES_PORT=8082`) hoặc sửa `Service.SALE`.
- Chốt mô hình xác thực: sales tự verify JWT (đặt `JWT_SIGNER_KEY`) hay tin header do gateway chèn.
  Nếu tin header thì phải chặn truy cập trực tiếp cổng 3000.

## 6. Việc cần làm ở phần khác

- `services/auth-service/`: sửa `GatewayConfig` (path/port/rewrite).
- `frontend/frontend/`: chuyển `salesBaseUrl` sang gateway sau khi gateway chốt.
- `services/sales-service/`: chỉ cập nhật `.env`/README sau khi có quyết định, không tự đổi port.
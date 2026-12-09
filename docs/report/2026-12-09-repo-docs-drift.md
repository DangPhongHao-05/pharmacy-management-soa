# Báo cáo: README gốc lệch so với trạng thái repo

- **Ngày:** 2026-12-09
- **Feature:** repo
- **Loại:** tài liệu không khớp thực tế triển khai
- **Nguyên tắc:** tài liệu là chuẩn nên **không tự sửa** `README.md` gốc; ghi nhận tại đây để lead quyết định.

---

## 1. Hiện tượng

`README.md` ở thư mục gốc mô tả cấu trúc/port khác với những gì đang có trong repo.

## 2. Bằng chứng

| Nội dung trong `README.md` | Thực tế trong repo |
|---|---|
| Bảng Tech Stack: Report Service = **FastAPI** | `services/reporting-service/` chỉ có `README.md`, **chưa có code** |
| Cây thư mục: `services/sale-service/`, `services/report-service/` | Thực tế: `services/sales-service/`, `services/reporting-service/` |
| Cây thư mục có `docker-compose.yml` ở root | **Không tồn tại** file này |
| Port: Core `8081`, Sale `8082`, Report `8083` | Core: `5077` (http) / `7068` (https) — `services/core-service/Core_Service/Core_Service/Properties/launchSettings.json`; Sales: `3000` — `services/sales-service/.env.example` (`SOA_PHARMACY_MANAGEMENT_SALES_PORT=3000`); Auth: `8080` — `services/auth-service/PharmacyManagement-Auth/src/main/resources/application.properties` |
| API prefix: `/api/core`, `/api/sale`, `/api/report` | Core thực tế: `/api/inventory`, `/api/internal/inventory`, `/api/import-receipts`, `/api/supplier`, `/api/medicinecategory` (thuộc tính `[Route(...)]` trong `Controllers/*.cs`); Sales thực tế: `/api/sales` + `/health` |
| Frontend dùng Next.js (badge “Next.js” nhưng trỏ tới Express) | `frontend/` chưa có code |

## 3. Ảnh hưởng

- Người mới/agent cấu hình sai cổng, gọi sai prefix API → mất thời gian debug.
- Tài liệu gốc và `docs/srs.md` (`§4` ghi rõ “chưa quy định công nghệ triển khai, API cụ thể”)
  không xung đột, nhưng README lại khẳng định những chi tiết chưa đúng.

## 4. Cách xử lý hiện tại

- **Không sửa `README.md`** (ngoài phạm vi được giao).
- Bảng thông tin thực tế đã được ghi trong `AGENT.MD` mục 2 (service · công nghệ · cổng · prefix)
  để agent/người dùng tạm thời có nguồn đúng.

## 5. Đề xuất / cần lead chốt

1. Cho phép cập nhật `README.md` gốc: sửa tên folder (`sales-service`, `reporting-service`), bảng port
   (3000 / 5077 / 8080), prefix API thực tế, bỏ `docker-compose.yml` (hoặc bổ sung file đó).
2. Chốt công nghệ dự kiến cho `reporting-service` (README ghi FastAPI nhưng chưa có code) và cập nhật badge.
3. Nếu chốt lại port theo README (8081/8082/8083) thì phải đổi cấu hình 3 service — **không nên**,
   vì hiện tại đã chạy được với port thật; đề xuất sửa README theo thực tế.

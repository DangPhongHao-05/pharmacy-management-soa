# Reporting Service (FastAPI)

Service thống kê & báo cáo cho hệ thống Pharmacy Management SOA. Service không dùng bảng database riêng (theo `docs/db-schema.md` §5) mà tổng hợp dữ liệu trực tiếp qua HTTP API từ `core-service` (`:8200`) và `sales-service` (`:8300`).

## Endpoints

| Method | Path | Mô tả |
| ------ | ---- | ----- |
| `GET` | `/health` | Kiểm tra trạng thái service |
| `GET` | `/api/report/health` | Kiểm tra trạng thái qua API Gateway |
| `GET` | `/api/report/summary` | Tổng quan doanh thu hôm nay, tháng, số đơn hôm nay, tổng thuốc, lô sắp hết hạn, thuốc tồn thấp (`expiringDays`, `lowStockThreshold`, `completedOnly`) |
| `GET` | `/api/report/revenue` | Chuỗi doanh thu & chi phí nhập kho theo ngày (`days=7`, `completedOnly`) |
| `GET` | `/api/report/top-medicines` | Top thuốc bán chạy từ chi tiết phiếu bán (`limit=5`, `days=30`, `completedOnly`) |
| `GET` | `/api/report/inventory` | Báo cáo tồn kho kèm danh sách lô sắp hết hạn và thuốc tồn thấp (`expiringDays`, `lowStockThreshold`) |

Các response JSON sử dụng **camelCase** khớp trực tiếp với frontend (`frontend/frontend/lib/data/repositories/reporting_repository.dart`).

## Biến môi trường

Sao chép `.env.example` thành `.env` và điều chỉnh khi cần:

| Biến | Mặc định | Mô tả |
| ---- | -------- | ----- |
| `SOA_PHARMACY_MANAGEMENT_REPORT_PORT` | `8400` | Port chạy service |
| `SOA_PHARMACY_MANAGEMENT_REPORT_HOST` | `0.0.0.0` | Host bind |
| `SOA_PHARMACY_MANAGEMENT_REPORT_CORE_SERVICE_URL` | `http://localhost:8200` | URL của Core Service |
| `SOA_PHARMACY_MANAGEMENT_REPORT_SALES_SERVICE_URL` | `http://localhost:8300` | URL của Sales Service |
| `REPORT_REQUEST_TIMEOUT_SECONDS` | `10.0` | Timeout khi gọi service upstream |
| `REPORT_TIMEZONE` | `Asia/Ho_Chi_Minh` | Múi giờ tổng hợp ngày/tháng |
| `REPORT_MAX_SALES_PAGES` | `20` | Giới hạn số trang khi phân trang `/api/sale/sales` (`limit=100`/trang) |
| `REPORT_MAX_DETAIL_SALES` | `200` | Giới hạn số phiếu bán mới nhất được lấy chi tiết cho `/top-medicines` |
| `REPORT_DETAIL_CONCURRENCY` | `10` | Số request chi tiết phiếu bán gọi song song tối đa |
| `REPORT_ALLOW_DEV_USER_FALLBACK` | `true` | Gắn `X-User-Id` mặc định khi thiếu cả `Authorization` và `X-User-Id` (chỉ dev) |
| `REPORT_DEV_USER_ID` | `1` | Giá trị `X-User-Id` fallback trong môi trường dev |

## Chạy local

```powershell
cd services/reporting-service
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
uvicorn app.main:app --host 0.0.0.0 --port 8400 --reload
```

Tài liệu Swagger UI: `http://localhost:8400/docs`

## Chạy test

```powershell
.\.venv\Scripts\pytest.exe -v
```

## Build & chạy với Docker

```bash
docker build -t pharmacy-reporting-service .
docker run --rm -p 8400:8400 \
  -e SOA_PHARMACY_MANAGEMENT_REPORT_CORE_SERVICE_URL=http://host.docker.internal:8200 \
  -e SOA_PHARMACY_MANAGEMENT_REPORT_SALES_SERVICE_URL=http://host.docker.internal:8300 \
  pharmacy-reporting-service
```

# sales-service

Sales & Payment service của hệ thống **Pharmacy Management SOA**, viết bằng **Express.js** và kết nối **Supabase PostgreSQL** qua `pg`.

## Yêu cầu

- Node.js >= 20
- npm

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

2. Điền thông tin kết nối Supabase trong `.env`:

```dotenv
SOA_PHARMACY_MANAGEMENT_SALES_PORT=3000
SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_URL=postgresql://<user>:<password>@<host>:<port>/<database>
SOA_PHARMACY_MANAGEMENT_SALES_SUPABASE_SSL=true
```

> `.env` đã nằm trong `.gitignore`, không commit file này.

## Chạy service

```bash
# development (tự restart khi sửa code)
npm run dev

# production
npm start
```

## Kiểm tra

```bash
curl http://localhost:3000/health
```

Kết quả mong đợi:

```json
{
  "status": "ok",
  "service": "sales-service",
  "db": "up",
  "timestamp": "..."
}
```

Nếu không kết nối được database, endpoint trả về HTTP `503` với `"db": "down"`.

## Cấu trúc (MVC)

```text
src/
├── config/
│   ├── env.js              # Load & validate biến môi trường
│   └── db.js               # PostgreSQL pool (Supabase SSL)
├── controllers/
│   └── health.controller.js
├── routes/
│   ├── index.js
│   └── health.routes.js
├── middlewares/
│   ├── notFound.js
│   └── errorHandler.js
├── app.js                  # Express app + gắn routes/middlewares
└── server.js               # Khởi động server + graceful shutdown
```

Các thư mục `models/`, `services/` và route nghiệp vụ sẽ được bổ sung khi triển khai tính năng bán hàng.

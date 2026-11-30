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
│   └── db.js               # PostgreSQL pool + withTransaction()
├── constants/
│   └── saleStatus.js       # PENDING | COMPLETED | CANCELLED
├── models/
│   ├── index.js
│   ├── sale.model.js       # Bảng sales
│   └── saleDetail.model.js # Bảng sale_details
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

## Tầng model

`sale.model.js`:
```js
findAll({ limit, offset, status, creatorUserId })
count({ status, creatorUserId })
findById(id)
findByIdWithDetails(id)
create({ totalPrice, creatorUserId, status })
updateStatus(id, status)
remove(id)
```

`saleDetail.model.js`:
```js
findBySaleId(saleId)
findById(id)
createMany(saleId, items)
deleteBySaleId(saleId)
```

- Tất cả hàm nhận tham số `client` tuỳ chọn để chạy trong transaction (`withTransaction` trong `config/db.js`).
- Dữ liệu trả về dùng camelCase; cột `bigint` được chuyển sang `Number`.
- Ràng buộc DB: `status ∈ {PENDING, COMPLETED, CANCELLED}`, `quantity > 0`, `unit_price >= 0`, `total_price >= 0`.
- Controller/route nghiệp vụ **chưa triển khai** (theo yêu cầu hiện tại).

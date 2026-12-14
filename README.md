<div align="center">

# 💊 Pharmacy Management System

### Service-Oriented Architecture (SOA)

**Hệ thống quản lý nhà thuốc theo kiến trúc hướng dịch vụ**

![Spring Boot](https://img.shields.io/badge/Spring_Boot-6DB33F?style=for-the-badge&logo=springboot&logoColor=white)
![Spring Cloud Gateway](https://img.shields.io/badge/Spring_Cloud_Gateway-6DB33F?style=for-the-badge&logo=spring&logoColor=white)
![ASP.NET Core](https://img.shields.io/badge/ASP.NET_Core-512BD4?style=for-the-badge&logo=dotnet&logoColor=white)
![Express.js](https://img.shields.io/badge/Express.js-000000?style=for-the-badge&logo=express&logoColor=white)
![FastAPI](https://img.shields.io/badge/FastAPI-009688?style=for-the-badge&logo=fastapi&logoColor=white)

![Status](https://img.shields.io/badge/Status-In_Development-orange)
![Architecture](https://img.shields.io/badge/Architecture-SOA-blue)

</div>

---

## 📖 Introduction

Hệ thống quản lý nhà thuốc được xây dựng theo kiến trúc **SOA**, gồm **API Gateway** đứng trước 4 services độc lập, hỗ trợ quản lý thuốc, kho, bán hàng, tài khoản và thống kê.

## 🛠️ Tech Stack

| Component         | Framework            | Responsibility                                 |
| ----------------- | -------------------- | ---------------------------------------------- |
| 🚪 API Gateway    | Spring Cloud Gateway | Routing, JWT Verification, Rate Limiting, CORS |
| 🔐 Auth Service   | Spring Boot          | Authentication, Token & Account Management     |
| 💊 Core Service   | ASP.NET Core         | Medicine & Inventory Management                |
| 🛒 Sale Service   | Express.js           | Sales & Payment                                |
| 📊 Report Service | FastAPI              | Statistics & Reporting                         |

## 🌐 Service Ports & API Prefixes

| Component         | Port   | API Prefix / Route                                            |
| ----------------- | ------ | ------------------------------------------------------------- |
| 🚪 API Gateway    | `8000` | `/api/auth/**`, `/api/core/**`, `/api/sale/**`, `/api/report/**` |
| 🧭 Eureka Server  | `8761` | `/eureka/`                                                    |
| 🔐 Auth Service   | `8100` (3 instances: `8100-8102`) | `/api/auth`                                |
| 💊 Core Service   | `8200` | `/api/core`                                                   |
| 🛒 Sale Service   | `8300` | `/api/sale`                                                   |
| 📊 Report Service | `8400` | `/api/report`                                                 |

## 🔄 Request Flow

`API Gateway` (`gateway/PharmacyManagement-Gateway`, cổng `8000`) sử dụng **Spring Cloud Gateway (WebMVC)**, tách riêng khỏi `Auth Service` (`:8100`). Mọi request từ client đi qua cổng `8000` trước khi được định tuyến tới các service nội bộ:

```text
Client
  │  HTTP Request (+ Bearer JWT)
  ▼
API Gateway (:8000) — Verify JWT + Rate Limit (5 req / 20s / IP) + Header Sanitization
  ├─ /api/auth/**   ──► Auth Service (:8100)   ──┐
  ├─ /api/core/**   ──► Core Service (:8200)   ──┼──► PostgreSQL (Supabase)
  ├─ /api/sale/**   ──► Sale Service (:8300)   ──┤
  └─ /api/report/** ──► Report Service (:8400) ──┘
```

1. **Tiếp nhận & Kiểm soát tại API Gateway (`:8000`)**: Client gửi request kèm JWT Access Token tới cổng `8000`. Gateway xử lý CORS, xác thực JWT (HS512, kiểm tra claim `type = "access"` bằng `SOA_PHARMACY_MANAGEMENT_AUTH_JWT_SIGNER_KEY`) và áp dụng giới hạn tần suất bằng Bucket4j + Caffeine (`5` requests / `20` giây theo IP cho từng service, trả về header `X-RateLimit-Remaining` và `X-Retry-After`).
2. **Chuẩn hóa Header & Định tuyến**: Gateway xóa các header định danh cũ (`X-User-Id`, `X-Username`, `X-Role`) từ client để tránh giả mạo; với request đã xác thực JWT, Gateway trích xuất thông tin người dùng (`sub`, `username`, `role`) và gắn lại các header tương ứng trước khi chuyển tiếp theo prefix (`/api/auth`, `/api/core`, `/api/sale`, `/api/report`) đến service đích.
3. **Xử lý tại Auth Service (`:8100`)**: `Auth Service` tiếp nhận các request `/api/auth/**` (`/signin`, `/signup`, `/signout`, `/refresh`, `/validate`, OAuth), quản lý tài khoản, phát hành/thu hồi JWT và kết nối PostgreSQL (Supabase).
4. **Xử lý tại Service nội bộ & Giao tiếp liên dịch vụ**: Các service nghiệp vụ nhận request kèm header định danh từ Gateway, thực thi logic nghiệp vụ với database và gọi HTTP/gRPC API nội bộ khi cần phối hợp dữ liệu giữa các service trước khi trả response qua Gateway về cho client.

## 📁 Project Structure

```text
pharmacy-management-soa/
├── gateway/
│   ├── PharmacyManagement-Eureka/    # Netflix Eureka Server (:8761)
│   └── PharmacyManagement-Gateway/   # Spring Cloud Gateway (:8000)
├── services/
│   ├── auth-service/
│   │   └── PharmacyManagement-Auth/  # Spring Boot Auth Service (:8100)
│   ├── core-service/                 # ASP.NET Core
│   ├── sales-service/                # Express.js
│   └── reporting-service/            # FastAPI
├── frontend/
├── database/
├── docs/
├── docker-compose.yml
└── README.md
```

## ✨ Features

- 🚪 Centralized API Gateway (Routing, JWT Verification, Rate Limiting & CORS)
- 🔐 Authentication & Role-Based Authorization
- 💊 Medicine & Supplier Management
- 📦 Inventory & Batch Tracking
- 🛒 Sales & Invoice Management
- 📅 Expiration Date Monitoring
- 📊 Revenue & Inventory Reports

## 🚀 Getting Started

### 1. Clone repository

```bash
git clone https://github.com/OWNER/pharmacy-management-soa.git
cd pharmacy-management-soa
```

### 2. Cấu hình biến môi trường

**Auth Service** và **API Gateway** sử dụng file `.env` riêng. Tạo các file `.env` từ file mẫu:

```bash
cp services/auth-service/PharmacyManagement-Auth/.env.example services/auth-service/PharmacyManagement-Auth/.env
cp gateway/PharmacyManagement-Gateway/.env.example gateway/PharmacyManagement-Gateway/.env
```

Điền đầy đủ các giá trị trong `services/auth-service/PharmacyManagement-Auth/.env`:

- `SOA_PHARMACY_MANAGEMENT_AUTH_SUPABASE_URL`
- `SOA_PHARMACY_MANAGEMENT_AUTH_SUPABASE_USERNAME`
- `SOA_PHARMACY_MANAGEMENT_AUTH_SUPABASE_PASSWORD`
- `SOA_PHARMACY_MANAGEMENT_AUTH_JWT_SIGNER_KEY`

Điền các giá trị trong `gateway/PharmacyManagement-Gateway/.env`:

- `SOA_PHARMACY_MANAGEMENT_AUTH_JWT_SIGNER_KEY` *(phải trùng với key của Auth Service)*
- `SOA_PHARMACY_MANAGEMENT_GATEWAY_AUTH_URL`, `SOA_PHARMACY_MANAGEMENT_GATEWAY_CORE_URL`, `SOA_PHARMACY_MANAGEMENT_GATEWAY_SALE_URL`, `SOA_PHARMACY_MANAGEMENT_GATEWAY_REPORT_URL` *(mặc định dùng `localhost` khi chạy ngoài Docker; trong Docker Compose sẽ tự động được override)*

### 3. Chạy Eureka, Gateway & 3 instances Auth Service với Docker Compose

`docker-compose.yml` khởi chạy `eureka-server` (`:8761`), `auth-service` (**3 replicas**, ánh xạ port host `8100-8102:8100`) và `gateway` (`:8000`) trên network `pharmacy-network`. Gateway sử dụng Spring Cloud LoadBalancer + Eureka để cân bằng tải các request `/api/auth/**` qua cả 3 instance `PharmacyManagement-Auth`, còn các service chưa container hoá còn lại định tuyến tới `host.docker.internal` (có thể override qua biến `SOA_PHARMACY_MANAGEMENT_GATEWAY_*_URL`):

```bash
docker compose up --build -d
```

- **API Gateway**: `http://localhost:8000`
- **Eureka Dashboard**: `http://localhost:8761`
- **Auth Service (3 instances)**: `http://localhost:8100`, `http://localhost:8101`, `http://localhost:8102` (kiểm tra load balancing qua `GET http://localhost:8000/api/auth/instance`)

Nếu chạy trực tiếp ngoài Docker (3 tiến trình local), khởi chạy Eureka Server trước rồi chạy 3 instance Auth Service với `SERVER_PORT=8100`, `8101`, `8102`.

Dừng và gỡ containers:

```bash
docker compose down
```

## 👥 Team

Developed by the Pharmacy Management SOA Team.

1. Đặng Phong Hào
2. Nguyễn Trần Thiên Bảo
3. Bùi Thế Sơn
4. Phạm Hoàng An Khang
5. Tô Hoàng Hào

---

<div align="center">

**Spring Cloud Gateway • Spring Boot • ASP.NET Core • Express.js • FastAPI**

_Built for educational purposes._

</div>

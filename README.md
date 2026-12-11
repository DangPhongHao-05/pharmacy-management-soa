<div align="center">

# 💊 Pharmacy Management System

### Service-Oriented Architecture (SOA)

**Hệ thống quản lý nhà thuốc theo kiến trúc hướng dịch vụ**

![Spring Boot](https://img.shields.io/badge/Spring_Boot-6DB33F?style=for-the-badge&logo=springboot&logoColor=white)
![ASP.NET Core](https://img.shields.io/badge/ASP.NET_Core-512BD4?style=for-the-badge&logo=dotnet&logoColor=white)
![Next.js](https://img.shields.io/badge/Express.js-000000?style=for-the-badge&logo=nextdotdotjs&logoColor=white)
![FastAPI](https://img.shields.io/badge/FastAPI-009688?style=for-the-badge&logo=fastapi&logoColor=white)

![Status](https://img.shields.io/badge/Status-In_Development-orange)
![Architecture](https://img.shields.io/badge/Architecture-SOA-blue)

</div>

---

## 📖 Introduction

Hệ thống quản lý nhà thuốc được xây dựng theo kiến trúc **SOA**, gồm 4 services độc lập, hỗ trợ quản lý thuốc, kho, bán hàng, tài khoản và thống kê.

## 🛠️ Tech Stack

| Service           | Framework    | Responsibility                  |
| ----------------- | ------------ | ------------------------------- |
| 🔐 Auth Service   | Spring Boot  | Authentication & Authorization  |
| 💊 Core Service   | ASP.NET Core | Medicine & Inventory Management |
| 🛒 Sale Service   | Express.js   | Sales & Payment                 |
| 📊 Report Service | FastAPI      | Statistics & Reporting          |

## 🌐 Service Ports & API Prefixes

| Service           | Port   | API Prefix    |
| ----------------- | ------ | ------------- |
| 🔐 Auth Service   | `8080` | `/api/auth`   |
| 💊 Core Service   | `8081` | `/api/core`   |
| 🛒 Sale Service   | `8082` | `/api/sale`   |
| 📊 Report Service | `8083` | `/api/report` |

## 🔄 Request Flow

`Auth Service` (`:8080`) đóng vai trò là **API Gateway** (Spring Cloud Gateway) kiêm dịch vụ xác thực. Mọi request từ client đều đi qua cổng `8080` trước khi tới các service nội bộ:

```text
Client
  │  HTTP Request (+ Bearer JWT)
  ▼
Auth Service / API Gateway (:8080)
  ├─ /api/auth/**   ──► Xử lý trực tiếp (Sign in, Sign up, Refresh Token...)
  ├─ /api/core/**   ──► Verify JWT + Rate Limit + Gắn Header ──► Core Service (:8081)   ──┐
  ├─ /api/sale/**   ──► Verify JWT + Rate Limit + Gắn Header ──► Sale Service (:8082)   ──┼──► PostgreSQL (Supabase)
  └─ /api/report/** ──► Verify JWT + Rate Limit + Gắn Header ──► Report Service (:8083) ──┘
```

1. **Tiếp nhận & Xác thực tại Gateway (`:8080`)**: Client gửi request kèm JWT Access Token. Gateway xác thực token và áp dụng giới hạn tần suất (`100` requests/phút theo IP cho mỗi service).
2. **Chuẩn hóa Header & Định tuyến**: Gateway xóa các header định danh cũ từ client để tránh giả mạo, trích xuất thông tin người dùng từ JWT và gắn lại các header `X-User-Id`, `X-Username`, `X-Role`, sau đó chuyển tiếp request theo prefix (`/api/core`, `/api/sale`, `/api/report`) đến service tương ứng.
3. **Xử lý tại Service nội bộ**: Service đích nhận request kèm thông tin định danh từ header, thực thi logic nghiệp vụ và thao tác với database PostgreSQL (Supabase).
4. **Giao tiếp liên dịch vụ & Phản hồi**: Với các nghiệp vụ cần phối hợp dữ liệu (ví dụ **Sale Service** gọi API nội bộ `/api/internal/inventory/deduct` của **Core Service** để trừ tồn kho, hoặc **Report Service** tổng hợp dữ liệu từ Core và Sale), các service gọi trực tiếp qua HTTP API nội bộ trước khi trả response qua Gateway về cho client.

## 📁 Project Structure

```text
pharmacy-management-soa/
├── services/
│   ├── auth-service/        # Spring Boot
│   ├── core-service/        # ASP.NET Core
│   ├── sale-service/        # Express.js
│   └── report-service/      # FastAPI
├── frontend/
├── database/
├── docs/
├── docker-compose.yml
└── README.md
```

## ✨ Features

- 🔐 Authentication & Role-Based Authorization
- 💊 Medicine & Supplier Management
- 📦 Inventory & Batch Tracking
- 🛒 Sales & Invoice Management
- 📅 Expiration Date Monitoring
- 📊 Revenue & Inventory Reports

## 🚀 Getting Started

```bash
git clone https://github.com/OWNER/pharmacy-management-soa.git
cd pharmacy-management-soa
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

**Spring Boot • ASP.NET Core • Next.js • FastAPI**

_Built for educational purposes._

</div>

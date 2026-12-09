# THIẾT KẾ CƠ SỞ DỮ LIỆU
## HỆ THỐNG QUẢN LÝ NHÀ THUỐC THEO SOA

Phiên bản tối giản: 4 services, 9 bảng chính và 1 bảng khuyến nghị để truy vết biến động kho.

# 1. Tổng quan

| Cơ sở dữ liệu | Số bảng      | Mô tả                                                 |
|---------------|--------------|-------------------------------------------------------|
| core_db      | 6 bảng chính | Danh mục thuốc, quy đổi, nhà cung cấp, lô và nhập kho |
| sales_db     | 2 bảng       | Phiếu bán và chi tiết bán                             |
| account_db   | 1 bảng       | Tài khoản và vai trò                                  |
| reporting_db | 0 bảng       | Tổng hợp báo cáo qua API của Core và Sales            |

# 2. Core Service – core_db

## 2.1. Medicines – Danh mục thuốc

| Tên cột     | Kiểu dữ liệu  | Mô tả                             |
|-------------|---------------|-----------------------------------|
| medicine_id | INT, PK       | Mã thuốc                          |
| name        | VARCHAR(200)  | Tên thuốc                         |
| category    | VARCHAR(100)  | Loại thuốc                        |
| base_unit   | VARCHAR(30)   | Đơn vị cơ sở (viên, gói, tuýp...) |
| sale_price  | DECIMAL(12,2) | Giá bán mỗi đơn vị cơ sở          |
| status      | BOOLEAN       | Trạng thái kinh doanh             |

## 2.2. UnitConversions – Quy đổi đơn vị

| Tên cột       | Kiểu dữ liệu        | Mô tả                     |
|---------------|---------------------|---------------------------|
| conversion_id | INT, PK             | Mã quy đổi                |
| medicine_id   | INT, FK → Medicines | Mã thuốc                  |
| unit_name     | VARCHAR(30)         | Tên đơn vị (vỉ, hộp...)   |
| factor        | INT                 | Số đơn vị cơ sở tương ứng |

## 2.3. Suppliers – Nhà cung cấp

| Tên cột     | Kiểu dữ liệu | Mô tả            |
|-------------|--------------|------------------|
| supplier_id | INT, PK      | Mã nhà cung cấp  |
| name        | VARCHAR(150) | Tên nhà cung cấp |
| phone       | VARCHAR(20)  | Số điện thoại    |
| address     | VARCHAR(255) | Địa chỉ          |

## 2.4. MedicineBatches – Lô thuốc

| Tên cột      | Kiểu dữ liệu        | Mô tả                     |
|--------------|---------------------|---------------------------|
| batch_id     | INT, PK             | Mã lô nội bộ              |
| medicine_id  | INT, FK → Medicines | Mã thuốc                  |
| batch_number | VARCHAR(50)         | Số lô của nhà sản xuất    |
| expiry_date  | DATE                | Hạn sử dụng               |
| quantity     | INT                 | Tồn kho theo đơn vị cơ sở |

## 2.5. ImportReceipts – Phiếu nhập

| Tên cột     | Kiểu dữ liệu        | Mô tả                                |
|-------------|---------------------|--------------------------------------|
| import_id   | INT, PK             | Mã phiếu nhập                        |
| supplier_id | INT, FK → Suppliers | Nhà cung cấp                         |
| created_by  | INT                 | ID người lập phiếu (Account Service) |
| import_date | DATETIME            | Ngày lập phiếu                       |
| status      | VARCHAR(20)         | PENDING / CONFIRMED                  |

## 2.6. ImportDetails – Chi tiết phiếu nhập

| Tên cột      | Kiểu dữ liệu             | Mô tả                         |
|--------------|--------------------------|-------------------------------|
| detail_id    | INT, PK                  | Mã chi tiết                   |
| import_id    | INT, FK → ImportReceipts | Mã phiếu nhập                 |
| medicine_id  | INT, FK → Medicines      | Mã thuốc                      |
| batch_number | VARCHAR(50)              | Số lô                         |
| expiry_date  | DATE                     | Hạn sử dụng                   |
| quantity     | INT                      | Số lượng theo đơn vị cơ sở    |
| import_price | DECIMAL(12,2)            | Đơn giá nhập mỗi đơn vị cơ sở |

# 3. Sales Service – sales_db

## 3.1. Sales – Phiếu bán

| Tên cột      | Kiểu dữ liệu  | Mô tả                           |
|--------------|---------------|---------------------------------|
| sale_id      | INT, PK       | Mã phiếu bán                    |
| user_id      | INT           | ID nhân viên (Account Service)  |
| sale_date    | DATETIME      | Thời gian bán                   |
| total_amount | DECIMAL(12,2) | Tổng tiền                       |
| status       | VARCHAR(20)   | PENDING / COMPLETED / CANCELLED |

## 3.2. SaleDetails – Chi tiết phiếu bán

| Tên cột     | Kiểu dữ liệu    | Mô tả                         |
|-------------|-----------------|-------------------------------|
| detail_id   | INT, PK         | Mã chi tiết                   |
| sale_id     | INT, FK → Sales | Mã phiếu bán                  |
| medicine_id | INT             | Mã thuốc (Core Service)       |
| batch_id    | INT             | Mã lô xuất (Core Service)     |
| quantity    | INT             | Số lượng theo đơn vị cơ sở    |
| unit_price  | DECIMAL(12,2)   | Đơn giá bán tại thời điểm bán |

# 4. Account & Authorization Service – account_db

## 4.1. Users – Tài khoản người dùng

| Tên cột       | Kiểu dữ liệu        | Mô tả                |
|---------------|---------------------|----------------------|
| user_id       | INT, PK             | Mã người dùng        |
| full_name     | VARCHAR(100)        | Họ tên               |
| username      | VARCHAR(50), UNIQUE | Tên đăng nhập        |
| password_hash | VARCHAR(255)        | Mật khẩu đã băm      |
| role          | VARCHAR(20)         | MANAGER / STAFF      |
| status        | BOOLEAN             | Trạng thái hoạt động |

# 5. Reporting Service – reporting_db

Ở phiên bản tối giản, Reporting Service không cần bảng riêng. Service tổng hợp doanh thu và số lượng bán từ Sales Service; dữ liệu nhập hàng, tồn kho và hạn sử dụng từ Core Service thông qua API.

# 6. Bảng khuyến nghị bổ sung (để đáp ứng truy vết)

## 6.1. StockMovements – Lịch sử biến động kho (Core Service)

| Tên cột         | Kiểu dữ liệu              | Mô tả                           |
|-----------------|---------------------------|---------------------------------|
| movement_id     | INT, PK                   | Mã biến động                    |
| batch_id        | INT, FK → MedicineBatches | Lô bị tác động                  |
| movement_type   | VARCHAR(20)               | IMPORT / SALE / RECALL / ADJUST |
| quantity_change | INT                       | Số lượng tăng (+) hoặc giảm (−) |
| reference_id    | INT                       | ID phiếu nghiệp vụ liên quan    |
| created_by      | INT                       | ID nhân viên thao tác           |
| created_at      | DATETIME                  | Thời điểm phát sinh             |

# 7. Ghi chú thiết kế

• Các khóa ngoại (FK) chỉ áp dụng trong cùng database; ID thuộc service khác được kiểm tra qua API, không tạo FK xuyên database.

• Số lượng trong MedicineBatches, ImportDetails và SaleDetails luôn tính theo đơn vị cơ sở; hệ số quy đổi phải lớn hơn 0.

• Chỉ cộng tồn khi phiếu nhập được xác nhận; phải chống xác nhận trùng và xử lý bằng transaction.

• Khi bán, Core Service phải kiểm tra lô còn hạn và đủ tồn, đồng thời trừ tồn nguyên tử để tránh xuất vượt số lượng.

• Đối với thu hồi/điều chỉnh, nên sử dụng StockMovements để có lịch sử đối soát; đây là bảng thứ 10, không nằm trong 9 bảng chính.

• Thiết kế giả định một nhà thuốc, thanh toán một lần và hai vai trò cố định.
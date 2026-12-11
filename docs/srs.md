# TÀI LIỆU MÔ TẢ VÀ ĐẶC TẢ
## HỆ THỐNG QUẢN LÝ NHÀ THUỐC THEO SOA

# 1. Mô tả bài toán

Hệ thống phục vụ hoạt động quản lý của một nhà thuốc. Người quản lý quản lý nhân viên/dược sĩ, danh mục thuốc, nhà cung cấp, nhập kho và thống kê. Nhân viên nhà thuốc tra cứu thuốc, lập phiếu bán, thanh toán, in hóa đơn và theo dõi tồn kho.

Điểm quan trọng của nghiệp vụ là quản lý tồn kho theo từng thuốc, số lô và hạn sử dụng; một loại thuốc có thể tồn tại ở nhiều lô khác nhau. Khi nhập thuốc từ nhà cung cấp, nhân viên ghi nhận phiếu nhập và cập nhật tồn kho sau khi xác nhận hàng nhận được. Khi bán, thu hồi hoặc điều chỉnh thuốc, hệ thống phải ghi nhận thay đổi đúng số lượng của lô tương ứng.

Hệ thống hỗ trợ quy đổi đơn vị: thuốc có thể được nhập theo hộp/thùng nhưng bán theo đơn vị nhỏ hơn như viên, vỉ, gói hoặc tuýp. Nhà thuốc sử dụng một danh mục thuốc thống nhất.

# 2. Phân tích các chức năng

## 2.1. Quản lý nhà thuốc

- Quản lý nhân viên/dược sĩ làm việc tại nhà thuốc.

- Quản lý thông tin cơ bản của nhà thuốc.

- Quản lý danh mục thuốc, loại thuốc và các thuộc tính cần thiết của thuốc.

- Theo dõi nhập kho, tồn kho và xem thống kê hoạt động của nhà thuốc.

## 2.2. Quản lý kho và danh mục thuốc

- Ghi nhận thuốc nhập vào kho nhà thuốc, gồm thuốc, nhà cung cấp, số lô, hạn sử dụng, số lượng và đơn vị nhập.

- Hiển thị tổng số lượng theo thuốc và cho phép xem chi tiết số lượng theo từng lô, hạn sử dụng.

- Lập phiếu nhập kho từ nhà cung cấp, xác định thuốc, lô, hạn sử dụng và số lượng.

- Nhân viên kiểm tra và xác nhận hàng nhận được trước khi cập nhật số lượng tồn kho.

- Duy trì danh mục thuốc duy nhất; nếu thuốc đã có trong danh mục thì chỉ cập nhật lô và tồn kho, không tạo trùng thuốc.

- Hỗ trợ quy đổi đơn vị nhập và đơn vị bán theo hệ số đã thiết lập.

- Theo dõi và cảnh báo các lô thuốc sắp hết hạn.

- Ghi nhận thu hồi/giảm tồn theo đúng thuốc, lô và số lượng.

## 2.3. Bán hàng

- Tra cứu thuốc và số lượng tồn tại nhà thuốc.

- Lập phiếu bán, lựa chọn thuốc, số lượng, đơn vị bán và lô thuốc được xuất.

- Kiểm tra số lượng còn lại của lô trước khi ghi nhận bán.

- Tính tiền theo số lượng và đơn giá bán đã khai báo.

- Thực hiện thanh toán và tạo/in hóa đơn cho giao dịch bán.

## 2.4. Thống kê và báo cáo

- Người quản lý xem báo cáo doanh thu, nhập hàng và tồn kho của nhà thuốc.

- Nhân viên được phân quyền xem các thống kê cần thiết phục vụ công việc.

- Tổng hợp dữ liệu từ nghiệp vụ bán hàng và nghiệp vụ kho để phục vụ báo cáo.

## 2.5. Tài khoản và phân quyền

- Quản lý tài khoản người dùng của nhà thuốc.

- Phân quyền để người dùng chỉ thực hiện các chức năng và truy cập dữ liệu phù hợp với vai trò.

# 3. Yêu cầu phi chức năng

| **Yêu cầu**               | **Mô tả**                                                                                                           |
|---------------------------|---------------------------------------------------------------------------------------------------------------------|
| Bảo mật                   | Người dùng cần được xác thực và chỉ được sử dụng chức năng, dữ liệu phù hợp với quyền được cấp.                     |
| Toàn vẹn dữ liệu kho      | Số lượng tồn phải nhất quán theo thuốc và lô; không ghi nhận xuất vượt quá số lượng khả dụng của lô.                |
| Nhất quán nghiệp vụ       | Nhập kho, bán hàng, thu hồi và điều chỉnh phải cập nhật đúng lô, đúng số lượng và đúng trạng thái.                  |
| Truy vết                  | Các nghiệp vụ nhập kho, bán và thu hồi cần có thông tin để tra cứu, kiểm tra và đối soát.                           |
| Hiệu năng                 | Tra cứu thuốc, kiểm tra tồn kho và lập phiếu cần phản hồi phù hợp với quy mô sử dụng thực tế.                       |
| Dễ sử dụng                | Giao diện cần giúp nhân viên tìm thuốc nhanh, xem tổng tồn, xem chi tiết lô và nhận biết cảnh báo hạn sử dụng.      |
| Khả năng bảo trì, mở rộng | Các nhóm nghiệp vụ được phân chia thành services có trách nhiệm rõ ràng để thuận tiện bảo trì và mở rộng chức năng. |
| Sao lưu và phục hồi       | Dữ liệu cần có phương án sao lưu và khôi phục khi xảy ra sự cố.                                                     |

# 4. Xây dựng và phân chia services theo kiến trúc SOA

Hệ thống được chia thành bốn services chính theo nhóm nghiệp vụ. Việc phân chia dưới đây mô tả trách nhiệm ở mức chức năng; chưa quy định công nghệ triển khai, API cụ thể hoặc mỗi service phải chạy trên một máy chủ riêng.

## 4.1. Core Service – Service lõi quản lý thuốc và kho

Chịu trách nhiệm về danh mục dùng chung và nghiệp vụ kho.

- Quản lý danh mục thuốc, loại thuốc và thông tin thuộc tính thuốc.

- Quản lý thông tin nhà thuốc và dữ liệu nhân viên.

- Quản lý kho của nhà thuốc, số lượng tồn theo thuốc/lô/hạn sử dụng.

- Ghi nhận nhập kho từ nhà cung cấp, cập nhật tồn kho và quản lý điều chỉnh/thu hồi thuốc.

- Quản lý đơn vị quy đổi; ghi nhận thu hồi hoặc giảm tồn; cung cấp dữ liệu lô sắp hết hạn.

## 4.2. Sales Service – Service bán hàng

Chịu trách nhiệm về quy trình bán thuốc tại nhà thuốc.

- Tra cứu thuốc và tồn kho thông qua Core Service.

- Lập phiếu bán, xác định lô xuất, số lượng, đơn vị bán và đơn giá.

- Tính tiền, phối hợp xử lý thanh toán và lưu thông tin giao dịch bán.

- Cung cấp dữ liệu giao dịch và thông tin cần thiết để in hóa đơn.

## 4.3. Account & Authorization Service – Service tài khoản và phân quyền

Chịu trách nhiệm quản lý người dùng và kiểm soát quyền truy cập.

- Quản lý tài khoản người dùng.

- Xác thực người dùng khi đăng nhập.

- Quản lý vai trò/quyền và kiểm soát quyền thực hiện các chức năng theo vai trò.

## 4.4. Reporting Service – Service thống kê và báo cáo

Chịu trách nhiệm tổng hợp dữ liệu phục vụ theo dõi và ra quyết định.

- Cung cấp thống kê doanh thu, số lượng bán, nhập hàng và tồn kho của nhà thuốc.

- Tổng hợp dữ liệu bán hàng từ Sales Service.

- Tổng hợp dữ liệu danh mục, nhập kho, tồn kho và lô thuốc từ Core Service.

- Hỗ trợ xem tình hình tồn kho và các lô thuốc sắp hết hạn.

# 5. Quan hệ phối hợp giữa các services

- Sales Service lấy thông tin thuốc và tồn kho từ Core Service trước khi hoàn tất nghiệp vụ bán.

- Khi giao dịch bán hoàn tất, nghiệp vụ bán phối hợp với Core Service để ghi nhận giảm tồn đúng lô.

- Reporting Service tổng hợp dữ liệu từ Core Service và Sales Service để tạo báo cáo.

- Account & Authorization Service hỗ trợ xác định người dùng và quyền trước khi cho phép thực hiện nghiệp vụ.

# 6. Thiết kế cơ sở dữ liệu

Phần này đề xuất mô hình cơ sở dữ liệu quan hệ cho các nghiệp vụ đã nêu trong tài liệu. Tên bảng và thuộc tính ở mức thiết kế logic, có thể điều chỉnh khi lựa chọn hệ quản trị cơ sở dữ liệu.

Định hướng tổ chức dữ liệu: mỗi service chịu trách nhiệm nghiệp vụ và dữ liệu thuộc phạm vi của mình. Ở giai đoạn triển khai ban đầu có thể đặt các bảng trong cùng một hệ quản trị cơ sở dữ liệu, nhưng cần phân định quyền ghi và trách nhiệm dữ liệu theo service. Nếu triển khai độc lập hoàn toàn, có thể tách cơ sở dữ liệu theo service và trao đổi dữ liệu qua API/sự kiện.

## 6.1. Các bảng dữ liệu chính

### Core Service – Danh mục thuốc và kho

| **Bảng**           | **Thuộc tính chính**                                                                                        | **Mục đích**                                                                    |
|--------------------|-------------------------------------------------------------------------------------------------------------|---------------------------------------------------------------------------------|
| Employees          | EmployeeID (PK), FullName, Phone, Status                                                                    | Thông tin nhân viên/dược sĩ của nhà thuốc.                                      |
| MedicineCategories | CategoryID (PK), CategoryName, Description                                                                  | Danh mục loại thuốc.                                                            |
| Medicines          | MedicineID (PK), CategoryID (FK), MedicineName, ActiveIngredient, Manufacturer, BaseUnit, SalePrice, Status | Danh mục thuốc dùng chung; BaseUnit là đơn vị cơ sở để quy đổi tồn kho.         |
| MedicineUnits      | MedicineUnitID (PK), MedicineID (FK), UnitName, ConversionToBase                                            | Các đơn vị của thuốc và hệ số quy đổi về đơn vị cơ sở, ví dụ hộp → viên.        |
| Suppliers          | SupplierID (PK), SupplierName, Phone, Address                                                               | Thông tin công ty cung cấp nếu áp dụng.                                         |
| StockLots          | LotID (PK), MedicineID (FK), LotNumber, ExpiryDate, UnitCost, UNIQUE(MedicineID, LotNumber)                 | Lô thuốc và hạn sử dụng. Một thuốc có thể có nhiều lô.                          |
| InventoryBalances  | InventoryID (PK), LotID (FK), QuantityBase, UNIQUE(LotID)                                                   | Tồn khả dụng của từng lô thuốc tại nhà thuốc; số lượng lưu theo đơn vị cơ sở.   |
| StockReceipts      | ReceiptID (PK), SupplierID (FK, có thể NULL), ReceivedAt, CreatedBy, Status                                 | Phiếu nhập thuốc từ nhà cung cấp vào kho nhà thuốc.                             |
| StockReceiptItems  | ReceiptItemID (PK), ReceiptID (FK), LotID (FK), Quantity, MedicineUnitID (FK), QuantityBase, UnitCost       | Chi tiết thuốc/lô/số lượng của phiếu nhập.                                      |
| StockAdjustments   | AdjustmentID (PK), LotID (FK), QuantityChangeBase, Reason, CreatedAt, CreatedBy                             | Ghi nhận thu hồi, giảm tồn hoặc điều chỉnh có lý do tại nhà thuốc; cần lưu vết. |

### Sales Service – Bán hàng

| **Bảng**  | **Thuộc tính chính**                                                                                        | **Mục đích**                                                                    |
|-----------|-------------------------------------------------------------------------------------------------------------|---------------------------------------------------------------------------------|
| Sales     | SaleID (PK), EmployeeID (FK), SoldAt, Subtotal, DiscountAmount, TotalAmount, PaymentStatus, SaleStatus      | Thông tin chung của giao dịch bán.                                              |
| SaleItems | SaleItemID (PK), SaleID (FK), LotID (FK), MedicineUnitID (FK), Quantity, QuantityBase, UnitPrice, LineTotal | Chi tiết từng thuốc, đơn vị bán, lô xuất và giá bán tại thời điểm giao dịch.    |
| Payments  | PaymentID (PK), SaleID (FK), PaymentMethod, Amount, PaidAt, PaymentStatus, TransactionReference             | Thông tin thanh toán; TransactionReference có thể NULL nếu thanh toán tiền mặt. |
| Invoices  | InvoiceID (PK), SaleID (FK, UNIQUE), InvoiceNumber, IssuedAt, TotalAmount                                   | Thông tin hóa đơn phát hành cho giao dịch.                                      |

### Account & Authorization Service – Tài khoản và phân quyền

| **Bảng**        | **Thuộc tính chính**                                                                   | **Mục đích**                                         |
|-----------------|----------------------------------------------------------------------------------------|------------------------------------------------------|
| Users           | UserID (PK), EmployeeID (FK, có thể NULL), Username, PasswordHash, IsActive, CreatedAt | Tài khoản đăng nhập; không lưu mật khẩu dạng rõ.     |
| Roles           | RoleID (PK), RoleName, Description                                                     | Ví dụ Admin, Pharmacist/Staff.                       |
| Permissions     | PermissionID (PK), PermissionCode, Description                                         | Các quyền cụ thể trong hệ thống.                     |
| UserRoles       | UserID (PK, FK), RoleID (PK, FK)                                                       | Bảng liên kết nhiều-nhiều giữa tài khoản và vai trò. |
| RolePermissions | RoleID (PK, FK), PermissionID (PK, FK)                                                 | Bảng liên kết nhiều-nhiều giữa vai trò và quyền.     |

### Reporting Service – Thống kê và báo cáo

| **Bảng**                                | **Thuộc tính chính**                                                                                               | **Mục đích**                                                                                                                                                                |
|-----------------------------------------|--------------------------------------------------------------------------------------------------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Không bắt buộc tạo bảng nghiệp vụ riêng | Đọc/tổng hợp dữ liệu từ Sales Service và Core Service thông qua API, truy vấn được cấp quyền hoặc dữ liệu đồng bộ. | Báo cáo doanh thu, số lượng bán, tồn kho và lô sắp hết hạn có thể được tính từ dữ liệu nghiệp vụ. Nếu cần lưu lịch sử tổng hợp, có thể bổ sung bảng báo cáo/snapshot riêng. |

## 6.2. Các quan hệ dữ liệu

- MedicineCategories 1–N Medicines: một loại thuốc có nhiều thuốc.

- Medicines 1–N MedicineUnits và Medicines 1–N StockLots: một thuốc có nhiều đơn vị quy đổi và nhiều lô.

- InventoryBalances liên kết với StockLots để quản lý tồn kho của nhà thuốc theo từng lô.

- StockReceipts 1–N StockReceiptItems; mỗi chi tiết nhập tham chiếu một lô thuốc.

- StockReceipts 1–N StockReceiptItems; phiếu nhập chỉ cập nhật tồn sau khi hàng được kiểm tra và xác nhận.

- Sales 1–N SaleItems; mỗi dòng bán tham chiếu đúng lô xuất. Khi hoàn tất bán, phải kiểm tra tồn và giảm tồn theo lô trong một giao dịch nghiệp vụ nhất quán.

- Sales 1–N Payments; Sales 1–0..1 Invoices theo mô hình hóa đơn được đề xuất.

- Users và Roles liên kết nhiều-nhiều qua UserRoles; Roles và Permissions liên kết nhiều-nhiều qua RolePermissions.

- Employees có thể liên kết với Users để xác định người thực hiện nghiệp vụ; quyền truy cập dữ liệu được giới hạn theo vai trò.

## 6.3. Quy tắc toàn vẹn dữ liệu

- Mọi số lượng tồn được lưu theo đơn vị cơ sở (QuantityBase); khi nhập hoặc bán theo hộp/vỉ/viên, quy đổi bằng ConversionToBase.

- QuantityBase và Quantity phải lớn hơn 0 ở các chi tiết nhập và bán; không cho phép tồn kho âm.

- Mỗi dòng bán và dòng nhập phải tham chiếu đúng LotID; lô phải thuộc đúng MedicineID của thuốc được chọn.

- Không cho phép bán lô đã hết hạn; cần kiểm tra hạn sử dụng và số lượng khả dụng tại thời điểm xác nhận giao dịch.

- Chỉ cập nhật tồn kho sau khi phiếu nhập được xác nhận. Các thao tác cập nhật trạng thái phiếu và tồn kho phải nhất quán, tránh ghi nhận nhập trùng.

- Lưu giá bán tại thời điểm bán trong SaleItems để lịch sử hóa đơn không thay đổi khi giá danh mục được cập nhật.

- Dùng khóa ngoại, ràng buộc UNIQUE và CHECK phù hợp; ghi nhận người thực hiện và thời điểm cho các nghiệp vụ nhập kho, bán, thu hồi/điều chỉnh.

- Không lưu mật khẩu dạng rõ; PasswordHash cần được tạo bằng thuật toán băm mật khẩu phù hợp.
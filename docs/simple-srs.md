# TÀI LIỆU MÔ TẢ VÀ ĐẶC TẢ
## HỆ THỐNG QUẢN LÝ NHÀ THUỐC THEO SOA

# 1. Mô tả bài toán

Hệ thống quản lý nhà thuốc phục vụ hoạt động quản lý tập trung và vận hành nhiều điểm bán lẻ. Admin quản lý nhân viên/dược sĩ, các điểm bán, danh mục thuốc, kho tổng và thống kê. Tại mỗi điểm bán, nhân viên quản lý lượng thuốc được nhận, lập phiếu bán, thanh toán, in hóa đơn và theo dõi thống kê của điểm bán.

Điểm quan trọng của nghiệp vụ là quản lý tồn kho theo từng thuốc, số lô và hạn sử dụng; một loại thuốc có thể tồn tại ở nhiều lô khác nhau. Khi cấp thuốc từ kho tổng xuống điểm bán, thông tin phiếu cấp được gửi đến điểm bán và nhân viên phải xác nhận nhận hàng trước khi lượng thuốc được cộng vào tồn khả dụng của điểm bán. Khi bán hoặc thu hồi thuốc, hệ thống phải ghi nhận giảm đúng số lượng của lô tương ứng.

Hệ thống cũng cần hỗ trợ quy đổi đơn vị: thuốc có thể được nhập theo hộp/thùng nhưng bán theo đơn vị nhỏ hơn như viên, vỉ, gói hoặc tuýp. Danh mục thuốc và loại thuốc phải được dùng thống nhất giữa kho tổng và các điểm bán.

# 2. Phân tích các chức năng

## 2.1. Quản lý tập trung (Admin)

- Quản lý nhân viên/dược sĩ của các nhà thuốc bán lẻ.

- Quản lý thông tin các điểm bán.

- Quản lý danh mục thuốc, loại thuốc và các thuộc tính cần thiết của thuốc.

- Theo dõi kho tổng, hoạt động cấp thuốc cho điểm bán và xem thống kê toàn hệ thống.

## 2.2. Quản lý kho và danh mục thuốc

- Ghi nhận thuốc nhập vào kho tổng, gồm thuốc, số lô, hạn sử dụng, số lượng và đơn vị nhập; có thể lưu thông tin công ty cung cấp nếu áp dụng.

- Hiển thị tổng số lượng theo thuốc và cho phép xem chi tiết số lượng theo từng lô, hạn sử dụng.

- Lập phiếu cấp thuốc từ kho tổng đến một điểm bán, xác định rõ thuốc, lô và số lượng.

- Gửi phiếu cấp đến điểm bán; nhân viên điểm bán xác nhận nhận hàng trước khi cộng số lượng vào kho điểm bán.

- Duy trì danh mục dùng chung; khi nhận thuốc đã có trong danh mục, chỉ cập nhật tồn kho tương ứng, không tạo lại thuốc.

- Hỗ trợ quy đổi đơn vị nhập và đơn vị bán theo hệ số đã thiết lập.

- Theo dõi và cảnh báo các lô thuốc sắp hết hạn.

- Ghi nhận thu hồi/giảm tồn theo đúng thuốc, lô và số lượng.

## 2.3. Bán hàng tại điểm bán

- Tra cứu các thuốc đang có tại điểm bán.

- Lập phiếu bán, lựa chọn thuốc, số lượng, đơn vị bán và lô thuốc được xuất.

- Kiểm tra số lượng còn lại của lô trước khi ghi nhận bán.

- Tính tiền theo số lượng và đơn giá bán đã khai báo.

- Thực hiện thanh toán và tạo/in hóa đơn cho giao dịch bán.

## 2.4. Thống kê và báo cáo

- Admin xem thống kê tổng thể của hệ thống và thống kê riêng theo từng điểm bán.

- Điểm bán xem thống kê hoạt động tại điểm bán của mình.

- Tổng hợp dữ liệu từ nghiệp vụ bán hàng và nghiệp vụ kho để phục vụ báo cáo.

## 2.5. Tài khoản và phân quyền

- Quản lý tài khoản người dùng theo phạm vi được phân công.

- Phân quyền để người dùng chỉ thực hiện các chức năng và truy cập dữ liệu phù hợp với vai trò.

# 3. Yêu cầu phi chức năng

| **Yêu cầu**               | **Mô tả**                                                                                                                      |
|---------------------------|--------------------------------------------------------------------------------------------------------------------------------|
| Bảo mật                   | Người dùng cần được xác thực và chỉ được sử dụng chức năng, dữ liệu phù hợp với quyền được cấp.                                |
| Toàn vẹn dữ liệu kho      | Số lượng tồn phải nhất quán theo thuốc, lô và điểm bán; không ghi nhận xuất vượt quá số lượng khả dụng của lô.                 |
| Nhất quán nghiệp vụ       | Nhập kho, cấp thuốc, xác nhận nhận hàng, bán hàng và thu hồi phải cập nhật đúng kho, đúng lô và đúng trạng thái.               |
| Truy vết                  | Các nghiệp vụ nhập, điều chuyển, bán và thu hồi cần có thông tin để tra cứu, kiểm tra và đối soát.                             |
| Hiệu năng                 | Tra cứu thuốc, kiểm tra tồn kho và lập phiếu cần phản hồi phù hợp với quy mô sử dụng thực tế.                                  |
| Dễ sử dụng                | Giao diện cần giúp nhân viên tìm thuốc nhanh, xem tổng tồn, xem chi tiết lô và nhận biết cảnh báo hạn sử dụng.                 |
| Khả năng bảo trì, mở rộng | Các nhóm nghiệp vụ được phân chia thành services có trách nhiệm rõ ràng để thuận tiện bảo trì và mở rộng khi có thêm điểm bán. |
| Sao lưu và phục hồi       | Dữ liệu cần có phương án sao lưu và khôi phục khi xảy ra sự cố.                                                                |

# 4. Xây dựng và phân chia services theo kiến trúc SOA

Hệ thống được chia thành bốn services chính theo nhóm nghiệp vụ. Việc phân chia dưới đây mô tả trách nhiệm ở mức chức năng; chưa quy định công nghệ triển khai, API cụ thể hoặc mỗi service phải chạy trên một máy chủ riêng.

## 4.1. Core Service – Service lõi quản lý thuốc và kho

Chịu trách nhiệm về danh mục dùng chung và nghiệp vụ kho.

- Quản lý danh mục thuốc, loại thuốc và thông tin thuộc tính thuốc.

- Quản lý điểm bán và dữ liệu nhân viên nếu hệ thống gom nhóm dữ liệu này vào service lõi.

- Quản lý kho tổng, kho tại từng điểm bán, số lượng tồn theo thuốc/lô/hạn sử dụng.

- Ghi nhận nhập kho, lập phiếu cấp/điều chuyển, tiếp nhận xác nhận nhận hàng và cập nhật tồn.

- Quản lý đơn vị quy đổi; ghi nhận thu hồi hoặc giảm tồn; cung cấp dữ liệu lô sắp hết hạn.

## 4.2. Sales Service – Service bán hàng

Chịu trách nhiệm về quy trình bán thuốc tại các điểm bán.

- Tra cứu thuốc và tồn kho tại điểm bán thông qua Core Service.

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

- Cung cấp thống kê tổng thể toàn hệ thống và thống kê theo từng điểm bán.

- Tổng hợp dữ liệu bán hàng từ Sales Service.

- Tổng hợp dữ liệu danh mục, kho, điều chuyển và lô thuốc từ Core Service.

- Hỗ trợ xem tình hình tồn kho và các lô thuốc sắp hết hạn.

## 4.5. Quan hệ phối hợp giữa các services

- Sales Service lấy thông tin thuốc và tồn kho từ Core Service trước khi hoàn tất nghiệp vụ bán.

- Khi giao dịch bán hoàn tất, nghiệp vụ bán phối hợp với Core Service để ghi nhận giảm tồn đúng lô.

- Reporting Service tổng hợp dữ liệu từ Core Service và Sales Service để tạo báo cáo.

- Account & Authorization Service hỗ trợ xác định người dùng và quyền trước khi cho phép thực hiện nghiệp vụ.
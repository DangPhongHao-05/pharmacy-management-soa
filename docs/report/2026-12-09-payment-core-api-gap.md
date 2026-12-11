# Báo cáo thiếu API phía Core Service — Chức năng thanh toán

- **Ngày:** 2026-12-09
- **Feature:** payment (sales-service)
- **Loại:** tài liệu yêu cầu dữ liệu mà Core Service chưa cung cấp API (Core không được phép sửa trong task này)
- **Nguyên tắc:** tài liệu đúng → sales-service phải lấy giá bán và hệ số quy đổi từ Core, nhưng
  hiện không có endpoint nào để lấy. Báo cáo này ghi lại 4 khoảng trống và cách xử lý tạm.

---

## G1. Không có API đọc giá bán (`Medicine.SalePrice`)

**Tài liệu yêu cầu**

- `docs/simple-srs.md` §2.3 (dòng 50): “Tính tiền theo số lượng và **đơn giá bán đã khai báo**”.
- `docs/srs.md` §4.2: “Lập phiếu bán ... và đơn giá”; giá thuộc danh mục thuốc do Core quản lý.

**Thực tế Core Service**

- `Medicine` có `SalePrice` (`Models/Medicine.cs` dòng 16) nhưng **không DTO/endpoint nào trả giá**:
  - `MedicineStockSummaryDto` (`DTOs/InventoryDtos.cs` dòng 3–11) chỉ có `MedicineId`, `MedicineName`,
    `BaseUnit`, `Status`, `TotalQuantity`, `AvailableQuantity`, `ExpiredQuantity`.
  - `BatchDetailDto` (dòng 13–21) không có giá.
  - `InventoryController` không có route nào trả giá thuốc.

**Ảnh hưởng:** sales-service không thể tự tính tiền theo giá danh mục.

**Cách xử lý hiện tại:** `POST /api/sales` nhận `unitPrice` từ client, validate là số ≥ 0 (tối đa 2
chữ số thập phân) rồi **snapshot** vào `sale_details.unit_price` — phù hợp `docs/srs.md` §6.3
(“lưu giá bán tại thời điểm bán”) nhưng **không kiểm chứng** được giá với danh mục.

**Rủi ro:** nhân viên có thể gửi giá khác giá niêm yết.

**Cần lead chốt:** bổ sung API `GET /api/inventory/medicines/{id}` (trả `salePrice`, `baseUnit`,
`status`) hoặc `GET /api/inventory/medicines?ids=...`; khi có, sales-service sẽ tự tính giá và bỏ
tham số `unitPrice` khỏi request.

---

## G2. Không có API đọc bảng quy đổi đơn vị (`UnitConversions`)

**Tài liệu yêu cầu**

- `docs/srs.md` §6.3 (dòng 213): “quy đổi bằng `ConversionToBase`”.
- `docs/simple-srs.md` §2.3 (dòng 46): “lựa chọn thuốc, số lượng, **đơn vị bán** và lô thuốc”.
- Bảng `UnitConversions` có trong `docs/db-schema.md` §2.2.

**Thực tế Core Service**

- Model `UnitConversion` tồn tại (`Models/UnitConversion.cs`: `UnitName`, `Factor`) nhưng
  **không có controller/DTO** nào expose; `AppDbContext` có DbSet nhưng không có route.

**Ảnh hưởng:** sales-service không thể biết “1 vỉ = 10 viên”.

**Cách xử lý hiện tại:** client gửi `conversionFactor` + `unitName` (+ `medicineUnitId` nếu có);
sales-service validate `conversionFactor` nguyên > 0, lưu snapshot 3 cột và ràng buộc DB
`quantity * conversion_factor = quantity_base`.

**Rủi ro:** hệ số sai → `quantity_base` sai → Core trừ tồn sai số lượng (Core sẽ chặn nếu vượt tồn,
nhưng nếu thiếu tồn thì vẫn trừ được và gây lệch kho).

**Cần lead chốt:** bổ sung `GET /api/medicines/{id}/units` (trả `unitName`, `factor`);
khi có, `conversionFactor` do server tra cứu, client chỉ gửi `medicineUnitId`.

---

## G3. Không có API tra tên thuốc theo id

**Thực tế Core Service**

- Chỉ có danh sách tổng hợp `GET /api/inventory/stocks` (có `medicineName`) và
  `GET /api/inventory/alerts/expiring` (có tên); `GET /api/inventory/medicines/{id}/batches`
  **không** trả tên thuốc.

**Ảnh hưởng:** hóa đơn in lại cần tên thuốc; nếu chỉ lưu `medicine_id` thì phải gọi Core mỗi lần in
và tên có thể thay đổi về sau (trái tinh thần `docs/srs.md` §6.3 “lịch sử hóa đơn không thay đổi”).

**Cách xử lý hiện tại:** `POST /api/sales` nhận `medicineName` (tuỳ chọn) và snapshot vào
`sale_details.medicine_name`; nếu client không gửi, service gọi `GET /api/inventory/stocks` để tra
một lần; nếu Core lỗi thì để `null` (không chặn nghiệp vụ bán).

**Cần lead chốt:** chấp nhận tên do client gửi + fallback (hiện tại), hay yêu cầu Core bổ sung
endpoint tra thuốc theo id để server tự điền.

---

## G4. Không tra được `stock_movements` theo `referenceId`

**Thực tế Core Service**

- `GET /api/inventory/movements` chỉ lọc theo `medicineId`, `batchId`, `movementType`, `fromDate`,
  `toDate` (`Controllers/InventoryController.cs`, route `movements`), **không** có tham số `referenceId`
  dù `StockMovementDto` có trả `ReferenceId`.

**Ảnh hưởng:** khi cần đối soát “phiếu bán X đã trừ kho chưa”, sales-service phải tải toàn bộ
movement loại `SALE` rồi tự lọc — không hiệu quả và có thể sai nếu dữ liệu lớn.

**Cách xử lý hiện tại:** dựa vào idempotency sẵn có của Core
(`Repositories/InventoryRepository.cs` dòng 282–288): nếu `SaleId` đã có movement `SALE` thì Core trả
HTTP 400 với message “Đơn hàng SaleId = ... đã được xuất kho trước đó.”; sales-service nhận diện
**theo nội dung message** (`src/clients/coreService.client.js`, hằng `ALREADY_DEDUCTED_MARKER`) và coi
như đã trừ thành công.

**Rủi ro:** phụ thuộc chuỗi thông báo — Core đổi câu chữ là logic retry sai.

**Cần lead chốt:** Core trả mã lỗi ổn định (ví dụ HTTP 409 + `code: "SALE_ALREADY_DEDUCTED"`) hoặc
cho phép lọc `movements?referenceId=`.

---

## Ghi chú thêm (không chặn, nhưng nên biết)

### G5. Core so sánh hạn dùng theo ngày UTC

`Repositories/InventoryRepository.cs` dòng 276: `DateOnly.FromDateTime(DateTime.UtcNow)`.
Việt Nam là UTC+7, nên trong khoảng 00:00–07:00 giờ Việt Nam, “hôm nay” theo Core vẫn là hôm qua →
một lô hết hạn đúng ngày hôm nay có thể vẫn được coi là còn hạn. Ảnh hưởng nhỏ nhưng lệch nghiệp vụ
khi kiểm tra hạn dùng.

Đề xuất: Core dùng múi giờ cấu hình (hoặc `Asia/Saigon`) khi lấy “hôm nay”.

### G6. Core chưa có xác thực

`InternalInventoryController` (`/api/internal/inventory/deduct`) không kiểm tra danh tính;
`userId` lấy từ body do phía gọi gửi. Với sales-service, `userId` được lấy từ token/header đã xác
thực nên không bị giả mạo từ client, nhưng endpoint nội bộ vẫn mở với bất kỳ ai gọi trực tiếp.

Đề xuất: đặt sau mạng nội bộ hoặc thêm shared key/service token.

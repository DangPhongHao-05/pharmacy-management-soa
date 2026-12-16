# Báo cáo Core gRPC gộp mọi lỗi thành FAILED_PRECONDITION — core-service

- **Ngày:** 2026-12-11
- **Service/Folder:** `services/sales-service/` (nơi chịu ảnh hưởng); chủ sở hữu cần sửa: `services/core-service/`
- **Feature:** payment / trừ tồn kho
- **Loại:** decision-needed (contract lỗi gRPC)
- **Phạm vi thay đổi:** chỉ ghi báo cáo và giữ cách xử lý tạm ở sales
- **Liên quan:** `Core_Service/GrpcServices/InventoryGrpcService.cs`, `Core_Service/Repositories/InventoryRepository.cs`, `src/clients/coreService.client.js`

---

## 1. Hiện tượng / bối cảnh

Khi chốt thanh toán, sales gọi gRPC `InventoryGrpc/DeductStockForSale`. Core bắt **mọi** exception
và trả cùng một mã `FAILED_PRECONDITION`; sales map mã này thành `409 STOCK_REJECTED`.
Hệ quả: lỗi hệ thống (DB Core down, lỗi code) bị báo cho người dùng như lỗi nghiệp vụ "hết tồn/lô hết hạn".

## 2. Bằng chứng

- `services/core-service/Core_Service/Core_Service/GrpcServices/InventoryGrpcService.cs`:
  `catch (Exception ex) { throw new RpcException(new Status(StatusCode.FailedPrecondition, ex.Message)); }`
  → không phân biệt `KeyNotFoundException`, `InvalidOperationException`, lỗi Npgsql, lỗi bất ngờ.
- `src/clients/coreService.client.js:134-141`: `FAILED_PRECONDITION` → `ConflictError` với `code = 'STOCK_REJECTED'`.
- Retry của sales chỉ áp dụng cho `UpstreamError` (`coreService.client.js:196-205`), nên lỗi nội bộ Core
  (INTERNAL) **không được retry**, dù có thể chỉ là lỗi tạm thời.
- Ví dụ: lô không tồn tại → Core ném `KeyNotFoundException` (`InventoryRepository.cs`) → cũng thành 409,
  trong khi ngữ nghĩa đúng là 404.
- Việc nhận diện "đã trừ trước đó" hiện dựa vào so khớp chuỗi tiếng Việt
  (`ALREADY_DEDUCTED_MARKER` trong `coreService.client.js`) — dễ vỡ nếu Core đổi thông điệp.

## 3. Ảnh hưởng

- Thông điệp và HTTP status sai: client/quầy thuốc tưởng hết hàng, có thể hủy phiếu hoặc đổi lô không cần thiết.
- Monitoring/alert không phân biệt được sự cố hạ tầng Core với nghiệp vụ bình thường.
- Không tận dụng được retry cho lỗi tạm thời.

## 4. Cách xử lý tạm trong folder hiện tại

- Giữ nguyên map hiện tại; chỉ coi chuỗi "đã được xuất kho trước đó" là idempotent thành công.
- Không thể phân biệt system error vs business error ở sales vì Core không gửi mã máy đọc.

## 5. Đề xuất / cần chốt

- Core trả mã gRPC theo ngữ nghĩa:
  - `FAILED_PRECONDITION` chỉ cho lỗi nghiệp vụ (hết tồn, lô hết hạn, lô không thuộc thuốc);
  - `NOT_FOUND` cho lô không tồn tại;
  - `INTERNAL` cho lỗi hệ thống;
  - `UNAVAILABLE`/`RESOURCE_EXHAUSTED` cho lỗi tạm thời để client retry.
- Bổ sung metadata/details có mã máy đọc (ví dụ `errorCode=STOCK_INSUFFICIENT`) để sales không phải so khớp
  chuỗi tiếng Việt; giữ thông điệp người dùng ở `details`.
- Chốt xong thì sales cập nhật mapping + bổ sung test tương ứng.

## 6. Việc cần làm ở phần khác

- `services/core-service/`: `InventoryGrpcService` + `InventoryRepository` (mã lỗi, metadata).
- `services/sales-service/`: sau khi Core đổi, cập nhật `src/clients/coreService.client.js` và test.
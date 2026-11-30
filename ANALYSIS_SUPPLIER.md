# Phân tích ch?c n?ng nhà cung c?p (Supplier)

## T?ng quan

Ch?c n?ng qu?n lý nhà cung c?p n?m trong `Core_Service` (ASP.NET Core), s? d?ng mô hình phân l?p Controller ? Service ? Repository ? Entity Framework Core/PostgreSQL. Các ??ng ký DI ???c c?u hình trong `Program.cs`.

## C?u trúc và trách nhi?m

| Thành ph?n | T?p | Trách nhi?m |
|---|---|---|
| API | `services/core-service/Core_Service/Core_Service/Controllers/SupplierController.cs` | Nh?n HTTP request, g?i service và tr? mã tr?ng thái/response. |
| DTO | `services/core-service/Core_Service/Core_Service/DTOs/SupplierDTO.cs` | D? li?u ??u vào cho thao tác t?o và c?p nh?t; không bao g?m ID. |
| Service | `services/core-service/Core_Service/Core_Service/Services/SupplierService.cs` | Chuy?n DTO thành entity, chu?n hóa tên và ?i?u ph?i repository. |
| Repository | `services/core-service/Core_Service/Core_Service/Repositories/SupplierRepository.cs` | Truy v?n và ghi d? li?u nhà cung c?p qua `AppDbContext`. |
| Interface | `services/core-service/Core_Service/Core_Service/Interfaces/Services/ISupplierService.cs`, `services/core-service/Core_Service/Core_Service/Interfaces/Repositories/ISupplierRepository.cs` | Khai báo h?p ??ng gi?a các l?p. |
| Entity | `services/core-service/Core_Service/Core_Service/Models/Supplier.cs` | Mô hình nhà cung c?p và quan h? v?i phi?u nh?p. |
| EF Core mapping | `services/core-service/Core_Service/Core_Service/Data/AppDbContext.cs` | Ánh x? entity `Supplier` vào b?ng `suppliers` và c?u hình quan h?. |

## API hi?n có

Base route: `api/supplier`

| Method | Route | Hành vi |
|---|---|---|
| `GET` | `/api/supplier` | L?y toàn b? nhà cung c?p. |
| `GET` | `/api/supplier/{id}` | L?y nhà cung c?p theo ID; tr? `404` n?u không tìm th?y. |
| `POST` | `/api/supplier` | T?o nhà cung c?p; tr? `201` cùng ??a ch? resource m?i. |
| `PUT` | `/api/supplier/{id}` | C?p nh?t tên, s? ?i?n tho?i và ??a ch?; tr? `404` n?u ID không t?n t?i. |
| `DELETE` | `/api/supplier/{id}` | Xóa nhà cung c?p; tr? `404` n?u không t?n t?i, `409` n?u b? phi?u nh?p liên quan tham chi?u. |

## D? li?u và quan h?

- `Supplier` có các tr??ng `Id` (`long`), `Name` (b?t bu?c ? entity), `Phone` và `Address` (nullable).
- DTO ??u vào có `Name`, `Phone`, `Address`; `Name` ???c ?ánh d?u `[Required]`. ID do c? s? d? li?u t?o.
- `AppDbContext` ánh x? entity vào b?ng `suppliers`; `Id` dùng c?t identity.
- M?t nhà cung c?p có th? liên k?t v?i nhi?u `ImportReceipt`. Quan h? dùng khóa ngo?i `supplier_id` v?i `DeleteBehavior.Restrict`; vì v?y không th? xóa nhà cung c?p còn phi?u nh?p liên quan.

## Lu?ng x? lý

1. Controller nh?n request và chuy?n d? li?u DTO cho `ISupplierService`.
2. V?i thao tác t?o/c?p nh?t, service t?o entity m?i và g?i `Trim()` trên `Name`; `Phone` và `Address` ???c gi? nguyên.
3. Repository ??c d? li?u qua `AppDbContext`. Các thao tác ??c dùng `AsNoTracking()`; thao tác c?p nh?t/xóa t?i entity ?ang ???c theo dõi tr??c khi l?u.
4. Các thao tác ghi g?i `SaveChangesAsync()`.
5. Khi xóa, l?i `DbUpdateException` ???c controller ??i thành response `409 Conflict` v?i thông báo nhà cung c?p ?ang ???c phi?u nh?p s? d?ng.

## Nh?n xét t? code hi?n t?i

- `GET` danh sách hi?n tr? toàn b? b?n ghi, ch?a có phân trang, tìm ki?m ho?c s?p x?p.
- DTO ch? ki?m tra tên không r?ng theo `[Required]`; ch?a khai báo gi?i h?n ?? dài ho?c quy t?c ??nh d?ng cho s? ?i?n tho?i.
- Tên ???c trim ? service, nh?ng không có b??c ki?m tra tên ch? ch?a kho?ng tr?ng tr??c khi l?u. Theo `[Required]`, chu?i kho?ng tr?ng không nh?t thi?t b? lo?i b? tr??c validation, do trim di?n ra sau khi Controller x? lý ModelState.
- `ModelState` ???c ki?m tra t??ng minh trong POST/PUT; v?i `[ApiController]`, ASP.NET Core c?ng t? ??ng tr? l?i validation cho model không h?p l?.
- `Program.cs` ??ng ký `ISupplierRepository` và `ISupplierService` theo scoped lifetime; k?t n?i d? li?u dùng PostgreSQL qua `AppDbContext`.

# Báo cáo: credential database nằm trong file được track

- **Ngày:** 2026-12-09
- **Feature:** repo
- **Loại:** bảo mật — bí mật bị commit vào git
- **Mức độ:** cao (rò rỉ thông tin truy cập database)

---

## 1. Hiện tượng

`services/core-service/Core_Service/Core_Service/appsettings.json` **được track bởi git** và chứa
**chuỗi kết nối PostgreSQL đầy đủ, bao gồm mật khẩu** tới Supabase pooler
(host dạng `aws-0-<region>.pooler.supabase.com`, user `postgres.<project-ref>`).

Giá trị cụ thể **không được chép lại trong báo cáo này** để tránh phát tán thêm.

## 2. Bằng chứng

- `git ls-files services/core-service/Core_Service/Core_Service/appsettings.json` → file có trong git.
- Nội dung file có khoá `ConnectionStrings:Supabase` chứa `Password=...`.
- `.gitignore` chỉ bỏ qua `**/appsettings.Development.json` và `**/appsettings.Local.json`,
  **không** bỏ qua `appsettings.json`.
- Ngược lại, `services/sales-service/.env` **đã** được git-ignore đúng (`.env` trong `.gitignore`),
  và `services/auth-service/PharmacyManagement-Auth/.env.example` chỉ là file mẫu — OK.

## 3. Ảnh hưởng

- Ai có quyền đọc repo (kể cả sau này repo được public, hoặc qua lịch sử git) đều có thể truy cập
  database production.
- Mật khẩu đã nằm trong **lịch sử commit**, nên xoá file ở commit mới là chưa đủ.

## 4. Cách xử lý hiện tại

- Không sửa (file thuộc `core-service`, ngoài phạm vi được giao).
- Ghi quy tắc vào `AGENT.MD` §1.3 và §3: cấm commit `.env`/secret; bí mật đặt ở `.env` hoặc
  `appsettings.Development.json` (đã git-ignore) hoặc user-secrets.

## 5. Đề xuất / cần lead chốt

1. **Đổi (rotate) mật khẩu database** ngay — coi như đã bị lộ.
2. Chuyển connection string sang một trong các cách:
   - `appsettings.Development.json` (đã git-ignore) hoặc biến môi trường `ConnectionStrings__Supabase`;
   - `dotnet user-secrets` cho môi trường dev.
3. Đưa `appsettings.json` về dạng mẫu (không có secret) và thêm `!**/appsettings.json`? — cần chốt
   chiến lược: hoặc ignore hoàn toàn, hoặc commit bản template không có giá trị thật.
4. Nếu repo đã từng public: dọn lịch sử bằng `git filter-repo`/BFG rồi force-push (cần lead quyết định
   vì ảnh hưởng toàn bộ thành viên).

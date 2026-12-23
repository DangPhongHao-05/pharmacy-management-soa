using Core_Service.DTOs;
using Core_Service.Interfaces.Repositories;
using Core_Service.Interfaces.Services;
using Core_Service.Models;

namespace Core_Service.Services;

public class MedicineService : IMedicineService
{
    private readonly IMedicineRepository _repository;

    public MedicineService(IMedicineRepository repository)
    {
        _repository = repository;
    }

    public Task<List<Medicine>> GetAllAsync(long? categoryId, string? status, string? name)
    {
        if (!string.IsNullOrWhiteSpace(status) &&
            !new[] { "ACTIVE", "INACTIVE" }.Contains(status.Trim(), StringComparer.OrdinalIgnoreCase))
        {
            throw new ArgumentException("Trạng thái thuốc phải là ACTIVE hoặc INACTIVE");
        }

        return _repository.GetAllAsync(categoryId, status, name);
    }

    public Task<Medicine?> GetByIdAsync(long id)
    {
        return _repository.GetByIdAsync(id);
    }

    public async Task<Medicine> CreateAsync(MedicineDTO dto)
    {
        await EnsureCategoryExistsAsync(dto.CategoryId);

        return await _repository.CreateAsync(new Medicine
        {
            CategoryId = dto.CategoryId,
            Name = dto.Name.Trim(),
            BaseUnit = dto.BaseUnit.Trim(),
            SalePrice = dto.SalePrice,
            ImageUrl = NormalizeImageUrl(dto.ImageUrl),
            Status = "ACTIVE"
        });
    }

    public async Task<Medicine?> UpdateAsync(long id, MedicineDTO dto)
    {
        if (await _repository.GetByIdAsync(id) == null)
        {
            return null;
        }

        await EnsureCategoryExistsAsync(dto.CategoryId);

        return await _repository.UpdateAsync(id, new Medicine
        {
            CategoryId = dto.CategoryId,
            Name = dto.Name.Trim(),
            BaseUnit = dto.BaseUnit.Trim(),
            SalePrice = dto.SalePrice,
            ImageUrl = NormalizeImageUrl(dto.ImageUrl)
        });
    }

    public Task<Medicine?> ToggleStatusAsync(long id)
    {
        return _repository.ToggleStatusAsync(id);
    }

    private async Task EnsureCategoryExistsAsync(long categoryId)
    {
        if (!await _repository.CategoryExistsAsync(categoryId))
        {
            throw new ArgumentException("Không tìm thấy danh mục thuốc");
        }
    }

    private static string? NormalizeImageUrl(string? raw)
    {
        if (string.IsNullOrWhiteSpace(raw))
        {
            return null;
        }

        var trimmed = raw.Trim();
        if (trimmed.Length > 600_000)
        {
            throw new ArgumentException("Ảnh quá lớn, vui lòng chọn ảnh nhỏ hơn.");
        }

        var isValid = trimmed.StartsWith("http://", StringComparison.OrdinalIgnoreCase)
            || trimmed.StartsWith("https://", StringComparison.OrdinalIgnoreCase)
            || trimmed.StartsWith("data:image/", StringComparison.OrdinalIgnoreCase);

        if (!isValid)
        {
            throw new ArgumentException("Đường dẫn ảnh không hợp lệ.");
        }

        return trimmed;
    }
}

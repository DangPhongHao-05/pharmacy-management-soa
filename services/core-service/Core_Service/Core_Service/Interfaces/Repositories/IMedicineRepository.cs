using Core_Service.Models;

namespace Core_Service.Interfaces.Repositories;

public interface IMedicineRepository
{
    Task<List<Medicine>> GetAllAsync(long? categoryId, string? status, string? name);

    Task<Medicine?> GetByIdAsync(long id);

    Task<bool> CategoryExistsAsync(long categoryId);

    Task<Medicine> CreateAsync(Medicine medicine);

    Task<Medicine?> UpdateAsync(long id, Medicine medicine);

    Task<Medicine?> ToggleStatusAsync(long id);
}

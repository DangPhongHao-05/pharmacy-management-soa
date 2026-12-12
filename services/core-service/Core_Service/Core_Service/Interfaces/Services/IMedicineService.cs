using Core_Service.DTOs;
using Core_Service.Models;

namespace Core_Service.Interfaces.Services;

public interface IMedicineService
{
    Task<List<Medicine>> GetAllAsync(long? categoryId, string? status, string? name);

    Task<Medicine?> GetByIdAsync(long id);

    Task<Medicine> CreateAsync(MedicineDTO dto);

    Task<Medicine?> UpdateAsync(long id, MedicineDTO dto);

    Task<Medicine?> ToggleStatusAsync(long id);
}

using Core_Service.DTOs;
using Core_Service.Models;

namespace Core_Service.Interfaces.Services;

public interface IMedicineCategoryService
{
    Task<List<MedicineCategory>> GetAllAsync();

    Task<MedicineCategory?> GetByIdAsync(long id);

    Task<MedicineCategory> CreateAsync(MedicineCategoryDTO dto);

    Task<MedicineCategory?> UpdateAsync(long id, MedicineCategoryDTO dto);

    Task<bool> DeleteAsync(long id);
}

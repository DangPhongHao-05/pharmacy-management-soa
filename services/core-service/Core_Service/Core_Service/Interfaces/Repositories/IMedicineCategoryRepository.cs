using Core_Service.Models;

namespace Core_Service.Interfaces.Repositories;

public interface IMedicineCategoryRepository
{
    Task<List<MedicineCategory>> GetAllAsync();

    Task<MedicineCategory?> GetByIdAsync(long id);

    Task<MedicineCategory> CreateAsync(MedicineCategory category);

    Task<MedicineCategory?> UpdateAsync(long id, MedicineCategory category);

    Task<bool> DeleteAsync(long id);
}

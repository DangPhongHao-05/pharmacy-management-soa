using Core_Service.DTOs;
using Core_Service.Interfaces.Repositories;
using Core_Service.Interfaces.Services;
using Core_Service.Models;

namespace Core_Service.Services;

public class MedicineCategoryService : IMedicineCategoryService
{
    private readonly IMedicineCategoryRepository _repository;

    public MedicineCategoryService(IMedicineCategoryRepository repository)
    {
        _repository = repository;
    }

    public Task<List<MedicineCategory>> GetAllAsync()
    {
        return _repository.GetAllAsync();
    }

    public Task<MedicineCategory?> GetByIdAsync(long id)
    {
        return _repository.GetByIdAsync(id);
    }

    public Task<MedicineCategory> CreateAsync(MedicineCategoryDTO dto)
    {
        return _repository.CreateAsync(new MedicineCategory
        {
            Name = dto.Name.Trim(),
            Slug = dto.Slug.Trim()
        });
    }

    public Task<MedicineCategory?> UpdateAsync(long id, MedicineCategoryDTO dto)
    {
        return _repository.UpdateAsync(id, new MedicineCategory
        {
            Name = dto.Name.Trim(),
            Slug = dto.Slug.Trim()
        });
    }

    public Task<bool> DeleteAsync(long id)
    {
        return _repository.DeleteAsync(id);
    }
}

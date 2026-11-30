using Core_Service.Data;
using Core_Service.Interfaces.Repositories;
using Core_Service.Models;
using Microsoft.EntityFrameworkCore;

namespace Core_Service.Repositories;

public class MedicineCategoryRepository : IMedicineCategoryRepository
{
    private readonly AppDbContext _context;

    public MedicineCategoryRepository(AppDbContext context)
    {
        _context = context;
    }

    public async Task<List<MedicineCategory>> GetAllAsync()
    {
        return await _context.MedicineCategories
            .AsNoTracking()
            .ToListAsync();
    }

    public async Task<MedicineCategory?> GetByIdAsync(long id)
    {
        return await _context.MedicineCategories
            .AsNoTracking()
            .FirstOrDefaultAsync(category => category.Id == id);
    }

    public async Task<MedicineCategory> CreateAsync(MedicineCategory category)
    {
        _context.MedicineCategories.Add(category);
        await _context.SaveChangesAsync();
        return category;
    }

    public async Task<MedicineCategory?> UpdateAsync(long id, MedicineCategory category)
    {
        var existingCategory = await _context.MedicineCategories
            .FirstOrDefaultAsync(item => item.Id == id);

        if (existingCategory == null)
        {
            return null;
        }

        existingCategory.Name = category.Name;
        existingCategory.Slug = category.Slug;

        await _context.SaveChangesAsync();
        return existingCategory;
    }

    public async Task<bool> DeleteAsync(long id)
    {
        var category = await _context.MedicineCategories
            .FirstOrDefaultAsync(item => item.Id == id);

        if (category == null)
        {
            return false;
        }

        _context.MedicineCategories.Remove(category);
        await _context.SaveChangesAsync();
        return true;
    }
}

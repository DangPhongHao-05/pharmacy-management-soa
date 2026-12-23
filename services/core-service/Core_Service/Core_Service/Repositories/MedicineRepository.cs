using Core_Service.Data;
using Core_Service.Interfaces.Repositories;
using Core_Service.Models;
using Microsoft.EntityFrameworkCore;

namespace Core_Service.Repositories;

public class MedicineRepository : IMedicineRepository
{
    private readonly AppDbContext _context;

    public MedicineRepository(AppDbContext context)
    {
        _context = context;
    }

    public async Task<List<Medicine>> GetAllAsync(long? categoryId, string? status, string? name)
    {
        var query = _context.Medicines.AsNoTracking();

        if (categoryId.HasValue)
        {
            query = query.Where(medicine => medicine.CategoryId == categoryId.Value);
        }

        if (!string.IsNullOrWhiteSpace(status))
        {
            var normalizedStatus = status.Trim().ToUpperInvariant();
            query = query.Where(medicine => medicine.Status.ToUpper() == normalizedStatus);
        }

        if (!string.IsNullOrWhiteSpace(name))
        {
            var searchTerm = $"%{name.Trim()}%";
            query = query.Where(medicine => EF.Functions.ILike(medicine.Name, searchTerm));
        }

        return await query
            .OrderBy(medicine => medicine.Id)
            .ToListAsync();
    }

    public async Task<Medicine?> GetByIdAsync(long id)
    {
        return await _context.Medicines
            .AsNoTracking()
            .FirstOrDefaultAsync(medicine => medicine.Id == id);
    }

    public Task<bool> CategoryExistsAsync(long categoryId)
    {
        return _context.MedicineCategories
            .AnyAsync(category => category.Id == categoryId);
    }

    public async Task<Medicine> CreateAsync(Medicine medicine)
    {
        _context.Medicines.Add(medicine);
        await _context.SaveChangesAsync();
        return medicine;
    }

    public async Task<Medicine?> UpdateAsync(long id, Medicine medicine)
    {
        var existingMedicine = await _context.Medicines
            .FirstOrDefaultAsync(item => item.Id == id);

        if (existingMedicine == null)
        {
            return null;
        }

        existingMedicine.CategoryId = medicine.CategoryId;
        existingMedicine.Name = medicine.Name;
        existingMedicine.BaseUnit = medicine.BaseUnit;
        existingMedicine.SalePrice = medicine.SalePrice;
        existingMedicine.ImageUrl = medicine.ImageUrl;

        await _context.SaveChangesAsync();
        return existingMedicine;
    }

    public async Task<Medicine?> ToggleStatusAsync(long id)
    {
        var medicine = await _context.Medicines
            .FirstOrDefaultAsync(item => item.Id == id);

        if (medicine == null)
        {
            return null;
        }

        medicine.Status = medicine.Status.ToUpperInvariant() switch
        {
            "ACTIVE" => "INACTIVE",
            "INACTIVE" => "ACTIVE",
            _ => throw new InvalidOperationException($"Trạng thái thuốc không hợp lệ: {medicine.Status}")
        };

        await _context.SaveChangesAsync();
        return medicine;
    }
}

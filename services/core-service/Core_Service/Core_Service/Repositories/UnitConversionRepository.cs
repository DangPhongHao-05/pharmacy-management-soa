
using Core_Service.Data;
using Core_Service.Interfaces.Repositories;
using Core_Service.Models;
using Microsoft.EntityFrameworkCore;

namespace Core_Service.Repositories;

public class UnitConversionRepository : IUnitConversionRepository
{
    private readonly AppDbContext _context;

    public UnitConversionRepository(AppDbContext context)
    {
        _context = context;
    }

    // Lấy danh sách đơn vị quy đổi của một thuốc
    public async Task<IEnumerable<UnitConversion>> GetByMedicineIdAsync(long medicineId)
    {
        return await _context.UnitConversions
            .AsNoTracking()
            .Where(x => x.MedicineId == medicineId)
            .ToListAsync();
    }

    // Lấy đơn vị quy đổi theo ID
    public async Task<UnitConversion?> GetByIdAsync(long id)
    {
        return await _context.UnitConversions
            .FirstOrDefaultAsync(x => x.Id == id);
    }

    // Kiểm tra thuốc có tồn tại không
    public async Task<bool> MedicineExistsAsync(long medicineId)
    {
        return await _context.Medicines
            .AnyAsync(x => x.Id == medicineId);
    }

    // Kiểm tra trùng đơn vị trong cùng một thuốc
    public async Task<bool> ExistsByMedicineAndUnitAsync(
        long medicineId,
        string unitName,
        long? excludeId = null)
    {
        var query = _context.UnitConversions
            .Where(x => x.MedicineId == medicineId
                     && x.UnitName.ToLower() == unitName.ToLower());

        if (excludeId.HasValue)
        {
            query = query.Where(x => x.Id != excludeId.Value);
        }

        return await query.AnyAsync();
    }

    // Thêm đơn vị quy đổi
    public async Task<UnitConversion> CreateAsync(UnitConversion entity)
    {
        _context.UnitConversions.Add(entity);
        await _context.SaveChangesAsync();

        return entity;
    }

    // Cập nhật đơn vị quy đổi
    public async Task<UnitConversion> UpdateAsync(UnitConversion entity)
    {
        _context.UnitConversions.Update(entity);
        await _context.SaveChangesAsync();

        return entity;
    }

    // Xóa đơn vị quy đổi
    public async Task DeleteAsync(UnitConversion entity)
    {
        _context.UnitConversions.Remove(entity);
        await _context.SaveChangesAsync();
    }

    // Lấy thông tin thuốc
    public async Task<Medicine?> GetMedicineAsync(long medicineId)
    {
        return await _context.Medicines
            .FirstOrDefaultAsync(x => x.Id == medicineId);
    }
}

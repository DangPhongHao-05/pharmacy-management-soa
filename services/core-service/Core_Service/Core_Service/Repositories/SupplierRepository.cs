//Đây là lớp trực tiếp làm việc với database thông qua AppDbContext
using Core_Service.Data;
using Core_Service.Interfaces.Repositories;
using Core_Service.Models;
using Microsoft.EntityFrameworkCore;

namespace Core_Service.Repositories;

public class SupplierRepository : ISupplierRepository
{
    private readonly AppDbContext _context;

    public SupplierRepository(AppDbContext context)
    {
        _context = context;
    }

    // Lấy danh sách nhà cung cấp
    public async Task<List<Supplier>> GetAllAsync()
    {
        return await _context.Suppliers
            .AsNoTracking()
            .ToListAsync();
    }

    // Lấy nhà cung cấp theo ID
    public async Task<Supplier?> GetByIdAsync(long id)
    {
        return await _context.Suppliers
            .AsNoTracking()
            .FirstOrDefaultAsync(s => s.Id == id);
    }

    // Thêm nhà cung cấp
    public async Task<Supplier> CreateAsync(Supplier supplier)
    {
        _context.Suppliers.Add(supplier);

        await _context.SaveChangesAsync();

        return supplier;
    }

    // Cập nhật nhà cung cấp
    public async Task<Supplier?> UpdateAsync(
        long id,
        Supplier supplier)
    {
        var existingSupplier = await _context.Suppliers
            .FirstOrDefaultAsync(s => s.Id == id);

        if (existingSupplier == null)
        {
            return null;
        }

        existingSupplier.Name = supplier.Name;
        existingSupplier.Phone = supplier.Phone;
        existingSupplier.Address = supplier.Address;

        await _context.SaveChangesAsync();

        return existingSupplier;
    }

    // Xóa nhà cung cấp
    public async Task<bool> DeleteAsync(long id)
    {
        var supplier = await _context.Suppliers
            .FirstOrDefaultAsync(s => s.Id == id);

        if (supplier == null)
        {
            return false;
        }

        _context.Suppliers.Remove(supplier);

        await _context.SaveChangesAsync();

        return true;
    }
}
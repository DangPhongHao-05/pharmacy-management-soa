using Core_Service.DTOs;
using Core_Service.Interfaces.Repositories;
using Core_Service.Interfaces.Services;
using Core_Service.Models;

namespace Core_Service.Services;

public class SupplierService : ISupplierService
{
    private readonly ISupplierRepository _repository;

    public SupplierService(ISupplierRepository repository)
    {
        _repository = repository;
    }

    // Lấy danh sách nhà cung cấp
    public async Task<List<Supplier>> GetAllAsync()
    {
        return await _repository.GetAllAsync();
    }

    // Lấy nhà cung cấp theo ID
    public async Task<Supplier?> GetByIdAsync(long id)
    {
        return await _repository.GetByIdAsync(id);
    }

    // Thêm nhà cung cấp
    public async Task<Supplier> CreateAsync(SupplierDTO dto)
    {
        var supplier = new Supplier
        {
            Name = dto.Name.Trim(),
            Phone = dto.Phone,
            Address = dto.Address
        };

        return await _repository.CreateAsync(supplier);
    }

    // Cập nhật nhà cung cấp
    public async Task<Supplier?> UpdateAsync(
        long id,
        SupplierDTO dto)
    {
        var supplier = new Supplier
        {
            Name = dto.Name.Trim(),
            Phone = dto.Phone,
            Address = dto.Address
        };

        return await _repository.UpdateAsync(id, supplier);
    }

    // Xóa nhà cung cấp
    public async Task<bool> DeleteAsync(long id)
    {
        return await _repository.DeleteAsync(id);
    }
}
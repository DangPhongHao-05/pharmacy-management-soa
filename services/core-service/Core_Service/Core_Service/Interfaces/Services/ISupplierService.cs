//Service nhận dữ liệu DTO từ Controller rồi chuyển thành Model để Repository xử lý.
using Core_Service.DTOs;
using Core_Service.Models;

namespace Core_Service.Interfaces.Services;

public interface ISupplierService
{
    Task<List<Supplier>> GetAllAsync();

    Task<Supplier?> GetByIdAsync(long id);

    Task<Supplier> CreateAsync(SupplierDTO dto);

    Task<Supplier?> UpdateAsync(long id, SupplierDTO dto);

    Task<bool> DeleteAsync(long id);
}
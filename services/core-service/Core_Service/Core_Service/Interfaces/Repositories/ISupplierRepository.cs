//khai báo các phương thức làm việc với database
using Core_Service.Models;

namespace Core_Service.Interfaces.Repositories;

public interface ISupplierRepository
{
    Task<List<Supplier>> GetAllAsync();

    Task<Supplier?> GetByIdAsync(long id);

    Task<Supplier> CreateAsync(Supplier supplier);

    Task<Supplier?> UpdateAsync(long id, Supplier supplier);

    Task<bool> DeleteAsync(long id);
}
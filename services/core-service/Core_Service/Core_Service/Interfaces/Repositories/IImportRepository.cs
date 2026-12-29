using Core_Service.Models;

namespace Core_Service.Interfaces.Repositories
{
    public interface IImportRepository
    {
        Task<IEnumerable<ImportReceipt>> GetAllAsync(long? supplierId, string? status);
        Task<ImportReceipt?> GetByIdWithDetailsAsync(long id);
        Task<ImportReceipt> CreateAsync(ImportReceipt receipt);
        Task UpdateAsync(ImportReceipt receipt);
        Task DeleteAsync(ImportReceipt receipt);

        Task<bool> SupplierExistsAsync(long supplierId);
        Task<List<Medicine>> GetMedicinesByIdsAsync(IEnumerable<long> medicineIds);

        // Hàm xử lý Transaction quan trọng nhất khi duyệt phiếu
        Task ConfirmImportTransactionAsync(long receiptId, long userId);
    }
}

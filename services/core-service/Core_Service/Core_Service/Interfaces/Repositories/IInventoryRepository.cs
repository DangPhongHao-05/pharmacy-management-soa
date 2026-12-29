using Core_Service.DTOs;

namespace Core_Service.Interfaces.Repositories
{
    public interface IInventoryRepository
    {
        Task<List<MedicineStockSummaryDto>> GetAllMedicineStocksAsync(string? keyword, long? categoryId);
        Task<List<BatchDetailDto>> GetBatchesByMedicineIdAsync(long medicineId, bool onlyInStock);
        Task<bool> MedicineExistsAsync(long medicineId);
        Task<List<ExpiryAlertBatchDto>> GetExpiryAlertsAsync(int daysThreshold);
        Task<List<LowStockAlertDto>> GetLowStockAlertsAsync(int minThreshold);
        Task<StockAdjustmentResponseDto> AdjustOrRecallBatchAsync(StockAdjustmentRequestDto request, long userId);
        Task<List<StockMovementDto>> GetStockMovementsAsync(
            long? medicineId,
            long? batchId,
            string? movementType,
            DateTime? fromDate,
            DateTime? toDate);
        Task<DeductStockResponseDto> DeductStockForSaleAsync(DeductStockRequestDto request);
        Task<RestoreStockResponseDto> RestoreStockForSaleAsync(RestoreStockRequestDto request);
    }
}

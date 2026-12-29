using Core_Service.DTOs;

namespace Core_Service.Interfaces.Services
{
    public interface IInventoryService
    {
        Task<List<MedicineStockSummaryDto>> GetMedicineStocksAsync(string? keyword, long? categoryId);
        Task<List<BatchDetailDto>> GetBatchesByMedicineAsync(long medicineId, bool onlyInStock = true);
        Task<List<ExpiryAlertBatchDto>> GetExpiryAlertsAsync(int days = 90);
        Task<List<LowStockAlertDto>> GetLowStockAlertsAsync(int threshold = 50);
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

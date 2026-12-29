// Services/InventoryService.cs
using Core_Service.DTOs;
using Core_Service.Interfaces.Repositories;
using Core_Service.Interfaces.Services;

namespace Core_Service.Services
{
    public class InventoryService : IInventoryService
    {
        private readonly IInventoryRepository _inventoryRepo;

        public InventoryService(IInventoryRepository inventoryRepo)
        {
            _inventoryRepo = inventoryRepo;
        }

        public async Task<List<MedicineStockSummaryDto>> GetMedicineStocksAsync(string? keyword, long? categoryId)
        {
            return await _inventoryRepo.GetAllMedicineStocksAsync(keyword, categoryId);
        }

        public async Task<List<BatchDetailDto>> GetBatchesByMedicineAsync(long medicineId, bool onlyInStock = true)
        {
            var exists = await _inventoryRepo.MedicineExistsAsync(medicineId);
            if (!exists)
            {
                throw new KeyNotFoundException($"Không tìm thấy thuốc với ID = {medicineId}.");
            }

            return await _inventoryRepo.GetBatchesByMedicineIdAsync(medicineId, onlyInStock);
        }

        public async Task<List<ExpiryAlertBatchDto>> GetExpiryAlertsAsync(int days = 90)
        {
            if (days < 0)
                throw new ArgumentException("Số ngày cảnh báo không được nhỏ hơn 0.");

            return await _inventoryRepo.GetExpiryAlertsAsync(days);
        }

        public async Task<List<LowStockAlertDto>> GetLowStockAlertsAsync(int threshold = 50)
        {
            if (threshold < 0)
                throw new ArgumentException("Ngưỡng tồn kho cảnh báo không được nhỏ hơn 0.");

            return await _inventoryRepo.GetLowStockAlertsAsync(threshold);
        }

        public async Task<StockAdjustmentResponseDto> AdjustOrRecallBatchAsync(StockAdjustmentRequestDto request, long userId)
        {
            if (request == null)
                throw new ArgumentException("Dữ liệu yêu cầu không hợp lệ.");

            var type = request.MovementType?.Trim().ToUpperInvariant();
            if (type != "ADJUST" && type != "RECALL")
                throw new ArgumentException("Loại giao dịch chỉ chấp nhận 'ADJUST' (kiểm kê) hoặc 'RECALL' (thu hồi/hủy).");

            if (request.QuantityChange == 0)
                throw new ArgumentException("Số lượng thay đổi phải khác 0.");

            if (type == "RECALL" && request.QuantityChange > 0)
                throw new ArgumentException("Nghiệp vụ thu hồi/hủy (RECALL) chỉ cho phép giảm tồn kho (quantityChange phải < 0).");

            request.MovementType = type;
            return await _inventoryRepo.AdjustOrRecallBatchAsync(request, userId);
        }

        public async Task<List<StockMovementDto>> GetStockMovementsAsync(
            long? medicineId,
            long? batchId,
            string? movementType,
            DateTime? fromDate,
            DateTime? toDate)
        {
            if (!string.IsNullOrWhiteSpace(movementType))
            {
                var validTypes = new[] { "IMPORT", "SALE", "RECALL", "ADJUST" };
                var normalized = movementType.Trim().ToUpperInvariant();
                if (!validTypes.Contains(normalized))
                {
                    throw new ArgumentException("Loại giao dịch không hợp lệ. Chỉ chấp nhận: IMPORT, SALE, RECALL, ADJUST.");
                }
            }

            if (fromDate.HasValue && toDate.HasValue && fromDate.Value.Date > toDate.Value.Date)
            {
                throw new ArgumentException("Ngày bắt đầu (fromDate) không được lớn hơn ngày kết thúc (toDate).");
            }

            return await _inventoryRepo.GetStockMovementsAsync(medicineId, batchId, movementType, fromDate, toDate);
        }

        public async Task<DeductStockResponseDto> DeductStockForSaleAsync(DeductStockRequestDto request)
        {
            if (request == null || request.Items == null || request.Items.Count == 0)
                throw new ArgumentException("Danh sách thuốc xuất kho không được để trống.");

            if (request.SaleId <= 0)
                throw new ArgumentException("SaleId không hợp lệ.");

            if (request.Items.Any(i => i.Quantity <= 0))
                throw new ArgumentException("Số lượng xuất bán của mỗi thuốc phải lớn hơn 0.");

            return await _inventoryRepo.DeductStockForSaleAsync(request);
        }

        public async Task<RestoreStockResponseDto> RestoreStockForSaleAsync(RestoreStockRequestDto request)
        {
            if (request == null || request.SaleId <= 0)
                throw new ArgumentException("SaleId không hợp lệ.");

            return await _inventoryRepo.RestoreStockForSaleAsync(request);
        }
    }
}

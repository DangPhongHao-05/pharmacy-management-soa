namespace Core_Service.DTOs
{
    public class MedicineStockSummaryDto
    {
        public long MedicineId { get; set; }
        public string MedicineName { get; set; } = string.Empty;
        public string BaseUnit { get; set; } = string.Empty;
        public string Status { get; set; } = string.Empty;
        public string? ImageUrl { get; set; }
        public int TotalQuantity { get; set; }
        public int AvailableQuantity { get; set; } // Tổng tồn các lô chưa hết hạn
        public int ExpiredQuantity { get; set; }   // Tổng tồn các lô đã hết hạn
        public decimal InventoryValue { get; set; }
        public decimal AvailableInventoryValue { get; set; }
        public decimal ExpiredInventoryValue { get; set; }
    }

    public class BatchDetailDto
    {
        public long BatchId { get; set; }
        public string BatchNumber { get; set; } = string.Empty;
        public DateOnly ExpiryDate { get; set; }
        public int Quantity { get; set; }
        public bool IsExpired { get; set; }
        public int DaysUntilExpiry { get; set; }
        public decimal UnitCost { get; set; }
    }

    public class ExpiryAlertBatchDto
    {
        public long BatchId { get; set; }
        public long MedicineId { get; set; }
        public string MedicineName { get; set; } = string.Empty;
        public string BaseUnit { get; set; } = string.Empty;
        public string BatchNumber { get; set; } = string.Empty;
        public DateOnly ExpiryDate { get; set; }
        public int Quantity { get; set; }
        public int DaysUntilExpiry { get; set; }
        public string AlertLevel { get; set; } = string.Empty; // "EXPIRED", "WITHIN_30_DAYS", "WITHIN_60_DAYS", "WITHIN_90_DAYS"
        public decimal UnitCost { get; set; }
        public decimal StockValue { get; set; }
    }

    public class LowStockAlertDto
    {
        public long MedicineId { get; set; }
        public string MedicineName { get; set; } = string.Empty;
        public string BaseUnit { get; set; } = string.Empty;
        public int AvailableQuantity { get; set; } // Tổng tồn các lô còn hạn
        public int Threshold { get; set; }         // Ngưỡng cảnh báo đang áp dụng
    }

    public class StockAdjustmentRequestDto
    {
        public long BatchId { get; set; }
        public string MovementType { get; set; } = string.Empty; // "ADJUST" hoặc "RECALL"
        public int QuantityChange { get; set; } // ADJUST: != 0 (âm hoặc dương); RECALL: bắt buộc < 0
        public string? Reason { get; set; } // Ghi chú lý do kiểm kê/thu hồi (nếu bảng stock_movements có cột note/reason)
    }

    public class StockAdjustmentResponseDto
    {
        public long BatchId { get; set; }
        public string BatchNumber { get; set; } = string.Empty;
        public string MovementType { get; set; } = string.Empty;
        public int PreviousQuantity { get; set; }
        public int QuantityChange { get; set; }
        public int NewQuantity { get; set; }
        public DateTime CreatedAt { get; set; }
    }

    public class StockMovementDto
    {
        public long Id { get; set; }
        public long MedicineId { get; set; }
        public string MedicineName { get; set; } = string.Empty;
        public string BaseUnit { get; set; } = string.Empty;
        public long BatchId { get; set; }
        public string BatchNumber { get; set; } = string.Empty;
        public string MovementType { get; set; } = string.Empty; // IMPORT, SALE, RECALL, ADJUST
        public int QuantityChange { get; set; }
        public long? ReferenceId { get; set; } // ID phiếu nhập hoặc ID hóa đơn bán (nếu có)
        public long CreatedBy { get; set; }
        public DateTime CreatedAt { get; set; }
        public decimal UnitCost { get; set; }
        public decimal TotalCostValue { get; set; }
    }

    public class DeductStockRequestDto
    {
        public long SaleId { get; set; }
        public long UserId { get; set; }
        public List<DeductStockItemDto> Items { get; set; } = new();
    }

    public class DeductStockItemDto
    {
        public long MedicineId { get; set; }
        public long? BatchId { get; set; } // Nếu có BatchId -> trừ đúng lô; nếu null -> tự động trừ FEFO
        public int Quantity { get; set; }  // Số lượng quy đổi theo base_unit (> 0)
    }

    public class DeductedBatchDetailDto
    {
        public long MedicineId { get; set; }
        public long BatchId { get; set; }
        public string BatchNumber { get; set; } = string.Empty;
        public int DeductedQuantity { get; set; }
        public int RemainingQuantity { get; set; }
    }

    public class DeductStockResponseDto
    {
        public long SaleId { get; set; }
        public bool Success { get; set; }
        public List<DeductedBatchDetailDto> DeductedBatches { get; set; } = new();
    }

    public class RestoreStockRequestDto
    {
        public long SaleId { get; set; }
        public long UserId { get; set; }
        public string? Reason { get; set; }
    }

    public class RestoredBatchDetailDto
    {
        public long MedicineId { get; set; }
        public long BatchId { get; set; }
        public string BatchNumber { get; set; } = string.Empty;
        public int RestoredQuantity { get; set; }
        public int CurrentQuantity { get; set; }
    }

    public class RestoreStockResponseDto
    {
        public long SaleId { get; set; }
        public bool Success { get; set; }
        public bool AlreadyRestored { get; set; }
        public List<RestoredBatchDetailDto> RestoredBatches { get; set; } = new();
    }
}

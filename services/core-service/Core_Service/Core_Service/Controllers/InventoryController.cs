using Core_Service.DTOs;
using Core_Service.Filters;
using Core_Service.Interfaces.Services;
using Microsoft.AspNetCore.Mvc;

namespace Core_Service.Controllers
{
    [ApiController]
    [Route("api/core/inventory")]
    public class InventoryController : ControllerBase
    {
        private readonly IInventoryService _inventoryService;

        public InventoryController(IInventoryService inventoryService)
        {
            _inventoryService = inventoryService;
        }

        // GET: api/inventory/stocks?keyword=para&categoryId=1
        [HttpGet("stocks")]
        public async Task<IActionResult> GetAllStocks([FromQuery] string? keyword, [FromQuery] long? categoryId)
        {
            var result = await _inventoryService.GetMedicineStocksAsync(keyword, categoryId);
            return Ok(result);
        }

        // GET: api/inventory/medicines/1/batches?onlyInStock=true
        [HttpGet("medicines/{medicineId:long}/batches")]
        public async Task<IActionResult> GetBatchesByMedicine(long medicineId, [FromQuery] bool onlyInStock = true)
        {
            var result = await _inventoryService.GetBatchesByMedicineAsync(medicineId, onlyInStock);
            return Ok(result);
        }

        // T3.2: Cảnh báo lô đã hết hạn hoặc sắp hết hạn trong X ngày (mặc định 90 ngày)
        // GET: api/inventory/alerts/expiring?days=90 (truyền days=0 nếu chỉ muốn xem lô đã hết hạn)
        [HttpGet("alerts/expiring")]
        public async Task<IActionResult> GetExpiringAlerts([FromQuery] int days = 90)
        {
            var result = await _inventoryService.GetExpiryAlertsAsync(days);
            return Ok(result);
        }

        // T3.3: Cảnh báo thuốc ACTIVE có tồn kho khả dụng dưới ngưỡng (mặc định < 50)
        // GET: api/inventory/alerts/low-stock?threshold=50
        [HttpGet("alerts/low-stock")]
        public async Task<IActionResult> GetLowStockAlerts([FromQuery] int threshold = 50)
        {
            var result = await _inventoryService.GetLowStockAlertsAsync(threshold);
            return Ok(result);
        }

        // T3.4: Kiểm kê điều chỉnh kho (ADJUST) hoặc Thu hồi/Hủy hàng (RECALL)
        // POST: api/inventory/adjustments
        [HttpPost("adjustments")]
        [RequireManager]
        public async Task<IActionResult> AdjustOrRecallStock([FromBody] StockAdjustmentRequestDto request)
        {
            var userIdClaim = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value
                ?? Request.Headers["X-User-Id"].FirstOrDefault();
            if (!long.TryParse(userIdClaim, out var userId) || userId <= 0)
            {
                return Unauthorized(new { code = "UNAUTHORIZED", message = "Thiếu danh tính người dùng (header X-User-Id)." });
            }

            var result = await _inventoryService.AdjustOrRecallBatchAsync(request, userId);
            return Ok(result);
        }

        // T3.5: Tra cứu lịch sử biến động kho (Thẻ kho / Audit Log)
        // GET: api/inventory/movements?medicineId=1&batchId=1&movementType=ADJUST&fromDate=2026-12-01&toDate=2026-12-31
        [HttpGet("movements")]
        public async Task<IActionResult> GetStockMovements(
            [FromQuery] long? medicineId,
            [FromQuery] long? batchId,
            [FromQuery] string? movementType,
            [FromQuery] DateTime? fromDate,
            [FromQuery] DateTime? toDate)
        {
            var result = await _inventoryService.GetStockMovementsAsync(medicineId, batchId, movementType, fromDate, toDate);
            return Ok(result);
        }
    }
}

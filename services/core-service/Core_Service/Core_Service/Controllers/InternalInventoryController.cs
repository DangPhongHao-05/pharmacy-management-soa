//using Core_Service.DTOs;
//using Core_Service.Interfaces.Services;
//using Microsoft.AspNetCore.Mvc;

//namespace Core_Service.Controllers
//{
//    [ApiController]
//    [Route("api/internal/inventory")]
//    public class InternalInventoryController : ControllerBase
//    {
//        private readonly IInventoryService _inventoryService;

//        public InternalInventoryController(IInventoryService inventoryService)
//        {
//            _inventoryService = inventoryService;
//        }

//        // T3.6: Internal API cho Sales Service gọi để trừ tồn kho khi chốt đơn
//        // POST: api/internal/inventory/deduct
//        [HttpPost("deduct")]
//        public async Task<IActionResult> DeductStockForSale([FromBody] DeductStockRequestDto request)
//        {
//            var result = await _inventoryService.DeductStockForSaleAsync(request);
//            return Ok(result);
//        }
//    }
//}
//Không cần dùng api này nữa vì đã gọi qua gRPC

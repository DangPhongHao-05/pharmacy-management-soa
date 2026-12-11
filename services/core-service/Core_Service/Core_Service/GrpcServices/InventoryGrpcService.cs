using Core_Service.DTOs;
using Core_Service.Interfaces.Services;
using Grpc.Core;
using Pharmacy.Grpc.Inventory;

namespace Core_Service.GrpcServices
{
    public class InventoryGrpcService : InventoryGrpc.InventoryGrpcBase
    {
        private readonly IInventoryService _inventoryService;

        public InventoryGrpcService(IInventoryService inventoryService)
        {
            _inventoryService = inventoryService;
        }

        public override async Task<DeductStockReply> DeductStockForSale(
            DeductStockRequest request, ServerCallContext context)
        {
            try
            {
                // 1. Chuyển dữ liệu từ gRPC sang DTO của T3.6
                var dto = new DeductStockRequestDto
                {
                    SaleId = request.SaleId,
                    UserId = request.UserId,
                    Items = request.Items.Select(i => new DeductStockItemDto
                    {
                        MedicineId = i.MedicineId,
                        BatchId = i.BatchId > 0 ? i.BatchId : null,
                        Quantity = i.Quantity
                    }).ToList()
                };

                // 2. Gọi lại hàm nghiệp vụ đã viết (khóa FOR UPDATE + FEFO)
                var result = await _inventoryService.DeductStockForSaleAsync(dto);

                // 3. Đóng gói kết quả trả về cho Sales Service
                var reply = new DeductStockReply
                {
                    SaleId = result.SaleId,
                    Success = result.Success
                };

                reply.DeductedBatches.AddRange(result.DeductedBatches.Select(b => new DeductedBatchInfo
                {
                    MedicineId = b.MedicineId,
                    BatchId = b.BatchId,
                    BatchNumber = b.BatchNumber,
                    DeductedQuantity = b.DeductedQuantity,
                    RemainingQuantity = b.RemainingQuantity
                }));

                return reply;
            }
            catch (Exception ex)
            {
                // Trả về lỗi nghiệp vụ (hết hàng, hết hạn...) để Express bắt được
                throw new RpcException(new Status(StatusCode.FailedPrecondition, ex.Message));
            }
        }
    }
}

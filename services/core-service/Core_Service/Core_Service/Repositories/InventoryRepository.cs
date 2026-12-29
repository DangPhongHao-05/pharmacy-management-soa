// Repositories/InventoryRepository.cs
using Core_Service.Data;
using Core_Service.DTOs;
using Core_Service.Interfaces.Repositories;
using Core_Service.Models;
using Core_Service.Utils;
using Microsoft.EntityFrameworkCore;

namespace Core_Service.Repositories
{
    public class InventoryRepository : IInventoryRepository
    {
        private readonly AppDbContext _context;

        public InventoryRepository(AppDbContext context)
        {
            _context = context;
        }

        public async Task<bool> MedicineExistsAsync(long medicineId)
        {
            return await _context.Medicines.AnyAsync(m => m.Id == medicineId);
        }

        public async Task<List<MedicineStockSummaryDto>> GetAllMedicineStocksAsync(string? keyword, long? categoryId)
        {
            var today = VietnamTime.Today();

            var query = _context.Medicines.AsNoTracking().AsQueryable();

            if (!string.IsNullOrWhiteSpace(keyword))
            {
                var lowerKeyword = keyword.Trim().ToLower();
                query = query.Where(m => m.Name.ToLower().Contains(lowerKeyword));
            }

            if (categoryId.HasValue)
            {
                query = query.Where(m => m.CategoryId == categoryId.Value);
            }

            return await query
                .Select(m => new MedicineStockSummaryDto
                {
                    MedicineId = m.Id,
                    MedicineName = m.Name,
                    BaseUnit = m.BaseUnit,
                    Status = m.Status,
                    ImageUrl = m.ImageUrl,
                    TotalQuantity = m.MedicineBatches.Sum(b => (int?)b.Quantity) ?? 0,
                    AvailableQuantity = m.MedicineBatches
                        .Where(b => b.ExpiryDate > today)
                        .Sum(b => (int?)b.Quantity) ?? 0,
                    ExpiredQuantity = m.MedicineBatches
                        .Where(b => b.ExpiryDate <= today)
                        .Sum(b => (int?)b.Quantity) ?? 0,
                    InventoryValue = m.MedicineBatches
                        .Sum(b => (decimal?)(b.Quantity * b.UnitCost)) ?? 0m,
                    AvailableInventoryValue = m.MedicineBatches
                        .Where(b => b.ExpiryDate > today)
                        .Sum(b => (decimal?)(b.Quantity * b.UnitCost)) ?? 0m,
                    ExpiredInventoryValue = m.MedicineBatches
                        .Where(b => b.ExpiryDate <= today)
                        .Sum(b => (decimal?)(b.Quantity * b.UnitCost)) ?? 0m
                })
                .OrderBy(x => x.MedicineName)
                .ToListAsync();
        }

        public async Task<List<BatchDetailDto>> GetBatchesByMedicineIdAsync(long medicineId, bool onlyInStock)
        {
            var today = VietnamTime.Today();

            var query = _context.MedicineBatches
                .AsNoTracking()
                .Where(b => b.MedicineId == medicineId);

            if (onlyInStock)
            {
                query = query.Where(b => b.Quantity > 0);
            }

            var batches = await query
                .OrderBy(b => b.ExpiryDate) // Sắp xếp sẵn theo FEFO (hạn gần nhất lên đầu)
                .ToListAsync();

            return batches.Select(b => new BatchDetailDto
            {
                BatchId = b.Id,
                BatchNumber = b.BatchNumber,
                ExpiryDate = b.ExpiryDate,
                Quantity = b.Quantity,
                IsExpired = b.ExpiryDate <= today,
                DaysUntilExpiry = b.ExpiryDate.DayNumber - today.DayNumber,
                UnitCost = b.UnitCost
            }).ToList();
        }

        public async Task<List<ExpiryAlertBatchDto>> GetExpiryAlertsAsync(int daysThreshold)
        {
            var today = VietnamTime.Today();
            var limitDate = today.AddDays(daysThreshold);

            var batches = await _context.MedicineBatches
                .AsNoTracking()
                .Include(b => b.Medicine)
                .Where(b => b.Quantity > 0 && b.ExpiryDate <= limitDate)
                .OrderBy(b => b.ExpiryDate)
                .ToListAsync();

            return batches.Select(b =>
            {
                var daysLeft = b.ExpiryDate.DayNumber - today.DayNumber;
                string alertLevel = daysLeft switch
                {
                    <= 0 => "EXPIRED",
                    <= 30 => "WITHIN_30_DAYS",
                    <= 60 => "WITHIN_60_DAYS",
                    _ => "WITHIN_90_DAYS"
                };

                return new ExpiryAlertBatchDto
                {
                    BatchId = b.Id,
                    MedicineId = b.MedicineId,
                    MedicineName = b.Medicine.Name,
                    BaseUnit = b.Medicine.BaseUnit,
                    BatchNumber = b.BatchNumber,
                    ExpiryDate = b.ExpiryDate,
                    Quantity = b.Quantity,
                    DaysUntilExpiry = daysLeft,
                    AlertLevel = alertLevel,
                    UnitCost = b.UnitCost,
                    StockValue = b.Quantity * b.UnitCost
                };
            }).ToList();
        }

        public async Task<List<LowStockAlertDto>> GetLowStockAlertsAsync(int minThreshold)
        {
            var today = VietnamTime.Today();

            return await _context.Medicines
                .AsNoTracking()
                .Where(m => m.Status == "ACTIVE")
                .Select(m => new
                {
                    Medicine = m,
                    // Chỉ tính tổng tồn của các lô CHƯA HẾT HẠN
                    AvailableQty = m.MedicineBatches
                        .Where(b => b.ExpiryDate > today)
                        .Sum(b => (int?)b.Quantity) ?? 0
                })
                .Where(x => x.AvailableQty < minThreshold)
                .OrderBy(x => x.AvailableQty)
                .Select(x => new LowStockAlertDto
                {
                    MedicineId = x.Medicine.Id,
                    MedicineName = x.Medicine.Name,
                    BaseUnit = x.Medicine.BaseUnit,
                    AvailableQuantity = x.AvailableQty,
                    Threshold = minThreshold
                })
                .ToListAsync();
        }

        public async Task<StockAdjustmentResponseDto> AdjustOrRecallBatchAsync(StockAdjustmentRequestDto request, long userId)
        {
            using var transaction = await _context.Database.BeginTransactionAsync();
            try
            {
                // Khóa dòng lô thuốc để tránh xung đột cập nhật đồng thời
                var batch = await _context.MedicineBatches
                    .FromSqlInterpolated($"SELECT * FROM medicine_batches WHERE id = {request.BatchId} FOR UPDATE")
                    .FirstOrDefaultAsync();

                if (batch == null)
                    throw new KeyNotFoundException($"Không tìm thấy lô thuốc với ID = {request.BatchId}.");

                int previousQty = batch.Quantity;
                int newQty = previousQty + request.QuantityChange;

                if (newQty < 0)
                {
                    throw new InvalidOperationException(
                        $"Số lượng tồn kho của lô '{batch.BatchNumber}' không đủ để thực hiện (Tồn hiện tại: {previousQty}, thay đổi: {request.QuantityChange}).");
                }

                // 1. Cập nhật số lượng lô
                batch.Quantity = newQty;

                // 2. Ghi lịch sử biến động vào stock_movements
                var movement = new StockMovement
                {
                    BatchId = batch.Id,
                    MovementType = request.MovementType,
                    QuantityChange = request.QuantityChange,
                    CreatedBy = userId,
                    CreatedAt = DateTime.UtcNow
                    // Note = request.Reason // Mở comment dòng này nếu bảng stock_movements của bạn có cột note/reason
                };

                _context.StockMovements.Add(movement);

                await _context.SaveChangesAsync();
                await transaction.CommitAsync();

                return new StockAdjustmentResponseDto
                {
                    BatchId = batch.Id,
                    BatchNumber = batch.BatchNumber,
                    MovementType = request.MovementType,
                    PreviousQuantity = previousQty,
                    QuantityChange = request.QuantityChange,
                    NewQuantity = newQty,
                    CreatedAt = movement.CreatedAt
                };
            }
            catch
            {
                await transaction.RollbackAsync();
                throw;
            }
        }

        public async Task<List<StockMovementDto>> GetStockMovementsAsync(
            long? medicineId,
            long? batchId,
            string? movementType,
            DateTime? fromDate,
            DateTime? toDate)
        {
            var query = _context.StockMovements
                .AsNoTracking()
                .Include(sm => sm.Batch)
                    .ThenInclude(b => b.Medicine)
                .AsQueryable();

            if (medicineId.HasValue)
            {
                query = query.Where(sm => sm.Batch.MedicineId == medicineId.Value);
            }

            if (batchId.HasValue)
            {
                query = query.Where(sm => sm.BatchId == batchId.Value);
            }

            if (!string.IsNullOrWhiteSpace(movementType))
            {
                var type = movementType.Trim().ToUpperInvariant();
                query = query.Where(sm => sm.MovementType == type);
            }

            if (fromDate.HasValue)
            {
                var utcFrom = DateTime.SpecifyKind(fromDate.Value.Date, DateTimeKind.Utc);
                query = query.Where(sm => sm.CreatedAt >= utcFrom);
            }

            if (toDate.HasValue)
            {
                // Lấy hết 23:59:59 của ngày kết thúc
                var utcTo = DateTime.SpecifyKind(toDate.Value.Date.AddDays(1), DateTimeKind.Utc);
                query = query.Where(sm => sm.CreatedAt < utcTo);
            }

            return await query
                .OrderByDescending(sm => sm.CreatedAt)
                .ThenByDescending(sm => sm.Id)
                .Select(sm => new StockMovementDto
                {
                    Id = sm.Id,
                    MedicineId = sm.Batch.MedicineId,
                    MedicineName = sm.Batch.Medicine.Name,
                    BaseUnit = sm.Batch.Medicine.BaseUnit,
                    BatchId = sm.BatchId,
                    BatchNumber = sm.Batch.BatchNumber,
                    MovementType = sm.MovementType,
                    QuantityChange = sm.QuantityChange,
                    ReferenceId = sm.ReferenceId,
                    CreatedBy = sm.CreatedBy,
                    CreatedAt = sm.CreatedAt,
                    UnitCost = sm.Batch.UnitCost,
                    TotalCostValue = Math.Abs(sm.QuantityChange) * sm.Batch.UnitCost
                })
                .ToListAsync();
        }

        public async Task<DeductStockResponseDto> DeductStockForSaleAsync(DeductStockRequestDto request)
        {
            var today = VietnamTime.Today();
            var deductedDetails = new List<DeductedBatchDetailDto>();

            using var transaction = await _context.Database.BeginTransactionAsync();
            try
            {
                // Khóa advisory theo SaleId trong transaction để chống trừ kho trùng khi retry đồng thời
                await _context.Database.ExecuteSqlInterpolatedAsync(
                    $"SELECT pg_advisory_xact_lock({request.SaleId})");

                // Chống trùng lặp (Idempotency): nếu SaleId này đã trừ kho rồi thì không trừ lại
                bool alreadyDeducted = await _context.StockMovements
                    .AnyAsync(sm => sm.MovementType == "SALE" && sm.ReferenceId == request.SaleId);

                if (alreadyDeducted)
                {
                    throw new InvalidOperationException($"Đơn hàng SaleId = {request.SaleId} đã được xuất kho trước đó.");
                }

                // Kiểm tra thuốc tồn tại và đang kinh doanh (ACTIVE)
                var medicineIds = request.Items.Select(i => i.MedicineId).Distinct().ToList();
                var medicines = await _context.Medicines
                    .AsNoTracking()
                    .Where(m => medicineIds.Contains(m.Id))
                    .ToDictionaryAsync(m => m.Id);

                foreach (var medId in medicineIds)
                {
                    if (!medicines.TryGetValue(medId, out var med))
                        throw new KeyNotFoundException($"Không tìm thấy thuốc ID = {medId}.");

                    if (!string.Equals(med.Status, "ACTIVE", StringComparison.OrdinalIgnoreCase))
                        throw new InvalidOperationException($"Thuốc '{med.Name}' đang ngừng kinh doanh (INACTIVE), không thể xuất bán.");
                }

                // Gom nhóm và sắp xếp cố định theo (MedicineId, BatchId) để tránh deadlock
                var groupedItems = request.Items
                    .GroupBy(i => new { i.MedicineId, i.BatchId })
                    .Select(g => new DeductStockItemDto
                    {
                        MedicineId = g.Key.MedicineId,
                        BatchId = g.Key.BatchId,
                        Quantity = g.Sum(x => x.Quantity)
                    })
                    .OrderBy(i => i.MedicineId)
                    .ThenBy(i => i.BatchId ?? 0)
                    .ToList();

                foreach (var item in groupedItems)
                {
                    if (item.BatchId.HasValue)
                    {
                        // TRƯỜNG HỢP 1: Trừ đích danh lô (khớp với cột batch_id của sales_db)
                        var batch = await _context.MedicineBatches
                            .FromSqlInterpolated($@"
                                SELECT * FROM medicine_batches 
                                WHERE id = {item.BatchId.Value} 
                                FOR UPDATE")
                            .FirstOrDefaultAsync();

                        if (batch == null)
                            throw new KeyNotFoundException($"Không tìm thấy lô thuốc ID = {item.BatchId.Value}.");

                        if (batch.MedicineId != item.MedicineId)
                            throw new InvalidOperationException($"Lô ID = {batch.Id} không thuộc thuốc ID = {item.MedicineId}.");

                        if (batch.ExpiryDate <= today)
                            throw new InvalidOperationException($"Lô '{batch.BatchNumber}' đã hết hạn sử dụng ({batch.ExpiryDate:yyyy-MM-dd}), không thể xuất bán.");

                        if (batch.Quantity < item.Quantity)
                            throw new InvalidOperationException($"Lô '{batch.BatchNumber}' không đủ tồn kho (Còn: {batch.Quantity}, Cần xuất: {item.Quantity}).");

                        batch.Quantity -= item.Quantity;

                        _context.StockMovements.Add(new StockMovement
                        {
                            BatchId = batch.Id,
                            MovementType = "SALE",
                            QuantityChange = -item.Quantity,
                            ReferenceId = request.SaleId,
                            CreatedBy = request.UserId,
                            CreatedAt = DateTime.UtcNow
                        });

                        deductedDetails.Add(new DeductedBatchDetailDto
                        {
                            MedicineId = batch.MedicineId,
                            BatchId = batch.Id,
                            BatchNumber = batch.BatchNumber,
                            DeductedQuantity = item.Quantity,
                            RemainingQuantity = batch.Quantity
                        });
                    }
                    else
                    {
                        // TRƯỜNG HỢP 2: Tự động trừ theo FEFO (ưu tiên lô cận date nhất còn hạn)
                        var batches = await _context.MedicineBatches
                            .FromSqlInterpolated($@"
                                SELECT * FROM medicine_batches 
                                WHERE medicine_id = {item.MedicineId} 
                                  AND quantity > 0 
                                  AND expiry_date > {today}
                                ORDER BY expiry_date ASC, id ASC
                                FOR UPDATE")
                            .ToListAsync();

                        int totalAvailable = batches.Sum(b => b.Quantity);
                        if (totalAvailable < item.Quantity)
                        {
                            throw new InvalidOperationException(
                                $"Thuốc ID = {item.MedicineId} không đủ tồn kho khả dụng (Còn: {totalAvailable}, Cần xuất: {item.Quantity}).");
                        }

                        int remainingToDeduct = item.Quantity;

                        foreach (var batch in batches)
                        {
                            if (remainingToDeduct <= 0) break;

                            int take = Math.Min(batch.Quantity, remainingToDeduct);
                            batch.Quantity -= take;
                            remainingToDeduct -= take;

                            _context.StockMovements.Add(new StockMovement
                            {
                                BatchId = batch.Id,
                                MovementType = "SALE",
                                QuantityChange = -take,
                                ReferenceId = request.SaleId,
                                CreatedBy = request.UserId,
                                CreatedAt = DateTime.UtcNow
                            });

                            deductedDetails.Add(new DeductedBatchDetailDto
                            {
                                MedicineId = batch.MedicineId,
                                BatchId = batch.Id,
                                BatchNumber = batch.BatchNumber,
                                DeductedQuantity = take,
                                RemainingQuantity = batch.Quantity
                            });
                        }
                    }
                }

                await _context.SaveChangesAsync();
                await transaction.CommitAsync();

                return new DeductStockResponseDto
                {
                    SaleId = request.SaleId,
                    Success = true,
                    DeductedBatches = deductedDetails
                };
            }
            catch
            {
                await transaction.RollbackAsync();
                throw;
            }
        }

        public async Task<RestoreStockResponseDto> RestoreStockForSaleAsync(RestoreStockRequestDto request)
        {
            var restoredDetails = new List<RestoredBatchDetailDto>();

            using var transaction = await _context.Database.BeginTransactionAsync();
            try
            {
                // Khóa advisory theo SaleId trong transaction để chống hoàn kho trùng đồng thời
                await _context.Database.ExecuteSqlInterpolatedAsync(
                    $"SELECT pg_advisory_xact_lock({request.SaleId})");

                // Dùng movement_type = 'ADJUST' (+ ReferenceId = SaleId, QuantityChange > 0)
                // để tương thích CHECK constraint của bảng stock_movements (IMPORT, SALE, RECALL, ADJUST).
                bool alreadyRestored = await _context.StockMovements
                    .AnyAsync(sm => sm.MovementType == "ADJUST"
                                 && sm.ReferenceId == request.SaleId
                                 && sm.QuantityChange > 0);

                if (alreadyRestored)
                {
                    await transaction.CommitAsync();
                    return new RestoreStockResponseDto
                    {
                        SaleId = request.SaleId,
                        Success = true,
                        AlreadyRestored = true,
                        RestoredBatches = restoredDetails
                    };
                }

                var saleMovements = await _context.StockMovements
                    .AsNoTracking()
                    .Where(sm => sm.MovementType == "SALE" && sm.ReferenceId == request.SaleId)
                    .ToListAsync();

                if (saleMovements.Count == 0)
                {
                    await transaction.CommitAsync();
                    return new RestoreStockResponseDto
                    {
                        SaleId = request.SaleId,
                        Success = true,
                        AlreadyRestored = false,
                        RestoredBatches = restoredDetails
                    };
                }

                var groupedByBatch = saleMovements
                    .GroupBy(sm => sm.BatchId)
                    .Select(g => new
                    {
                        BatchId = g.Key,
                        RestoreQty = g.Sum(x => -x.QuantityChange)
                    })
                    .Where(x => x.RestoreQty > 0)
                    .OrderBy(x => x.BatchId)
                    .ToList();

                foreach (var item in groupedByBatch)
                {
                    var batch = await _context.MedicineBatches
                        .FromSqlInterpolated($"SELECT * FROM medicine_batches WHERE id = {item.BatchId} FOR UPDATE")
                        .FirstOrDefaultAsync();

                    if (batch == null)
                        throw new KeyNotFoundException($"Không tìm thấy lô thuốc ID = {item.BatchId} để hoàn kho.");

                    batch.Quantity += item.RestoreQty;

                    _context.StockMovements.Add(new StockMovement
                    {
                        BatchId = batch.Id,
                        MovementType = "ADJUST",
                        QuantityChange = item.RestoreQty,
                        ReferenceId = request.SaleId,
                        CreatedBy = request.UserId,
                        CreatedAt = DateTime.UtcNow
                    });

                    restoredDetails.Add(new RestoredBatchDetailDto
                    {
                        MedicineId = batch.MedicineId,
                        BatchId = batch.Id,
                        BatchNumber = batch.BatchNumber,
                        RestoredQuantity = item.RestoreQty,
                        CurrentQuantity = batch.Quantity
                    });
                }

                await _context.SaveChangesAsync();
                await transaction.CommitAsync();

                return new RestoreStockResponseDto
                {
                    SaleId = request.SaleId,
                    Success = true,
                    AlreadyRestored = false,
                    RestoredBatches = restoredDetails
                };
            }
            catch
            {
                await transaction.RollbackAsync();
                throw;
            }
        }
    }
}

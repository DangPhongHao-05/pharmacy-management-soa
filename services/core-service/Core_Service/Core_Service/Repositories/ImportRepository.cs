// Repositories/ImportRepository.cs
using Core_Service.Data;
using Core_Service.Interfaces.Repositories;
using Core_Service.Models;
using Core_Service.Utils;
using Microsoft.EntityFrameworkCore;

namespace Core_Service.Repositories
{
    public class ImportRepository : IImportRepository
    {
        private readonly AppDbContext _context; // Thay bằng tên DbContext của bạn

        public ImportRepository(AppDbContext context)
        {
            _context = context;
        }

        public async Task<IEnumerable<ImportReceipt>> GetAllAsync(long? supplierId, string? status)
        {
            var query = _context.ImportReceipts
                .Include(r => r.Supplier)
                .Include(r => r.ImportDetails)
                .AsQueryable();

            if (supplierId.HasValue)
                query = query.Where(r => r.SupplierId == supplierId.Value);

            if (!string.IsNullOrEmpty(status))
                query = query.Where(r => r.Status == status.ToUpper());

            return await query.OrderByDescending(r => r.CreatedAt).ToListAsync();
        }

        public async Task<ImportReceipt?> GetByIdWithDetailsAsync(long id)
        {
            return await _context.ImportReceipts
                .Include(r => r.Supplier)
                .Include(r => r.ImportDetails)
                    .ThenInclude(d => d.Medicine)
                .FirstOrDefaultAsync(r => r.Id == id);
        }

        public async Task<ImportReceipt> CreateAsync(ImportReceipt receipt)
        {
            _context.ImportReceipts.Add(receipt);
            await _context.SaveChangesAsync();
            return receipt;
        }

        public async Task UpdateAsync(ImportReceipt receipt)
        {
            _context.ImportReceipts.Update(receipt);
            await _context.SaveChangesAsync();
        }

        public async Task DeleteAsync(ImportReceipt receipt)
        {
            _context.ImportReceipts.Remove(receipt);
            await _context.SaveChangesAsync();
        }

        public async Task<bool> SupplierExistsAsync(long supplierId)
        {
            return await _context.Suppliers.AsNoTracking().AnyAsync(s => s.Id == supplierId);
        }

        public async Task<List<Medicine>> GetMedicinesByIdsAsync(IEnumerable<long> medicineIds)
        {
            var ids = medicineIds.Distinct().ToList();
            return await _context.Medicines
                .AsNoTracking()
                .Where(m => ids.Contains(m.Id))
                .ToListAsync();
        }

        public async Task ConfirmImportTransactionAsync(long receiptId, long userId)
        {
            var today = VietnamTime.Today();

            // Bắt đầu Database Transaction
            using var transaction = await _context.Database.BeginTransactionAsync();
            try
            {
                // Khóa dòng phiếu nhập để chống xác nhận trùng (double-confirm) đồng thời
                var receipt = await _context.ImportReceipts
                    .FromSqlInterpolated($"SELECT * FROM import_receipts WHERE id = {receiptId} FOR UPDATE")
                    .FirstOrDefaultAsync();

                if (receipt == null)
                    throw new KeyNotFoundException($"Không tìm thấy phiếu nhập ID = {receiptId}");

                if (receipt.Status != "PENDING")
                    throw new InvalidOperationException("Phiếu nhập không ở trạng thái PENDING hoặc đã được xác nhận trước đó.");

                var details = await _context.ImportDetails
                    .Where(d => d.ImportId == receiptId)
                    .OrderBy(d => d.MedicineId)
                    .ThenBy(d => d.BatchNumber)
                    .ToListAsync();

                if (details.Count == 0)
                    throw new InvalidOperationException("Phiếu nhập rỗng, không thể xác nhận.");

                foreach (var detail in details)
                {
                    if (detail.ExpiryDate <= today)
                        throw new InvalidOperationException($"Lô '{detail.BatchNumber}' có hạn sử dụng ({detail.ExpiryDate:yyyy-MM-dd}) không hợp lệ (phải lớn hơn ngày hiện tại).");
                }

                // 1. Cập nhật trạng thái phiếu nhập
                receipt.Status = "CONFIRMED";
                _context.ImportReceipts.Update(receipt);

                // 2. Duyệt từng chi tiết để Upsert lô thuốc & Ghi thẻ kho
                foreach (var detail in details)
                {
                    // Khóa dòng lô thuốc theo (medicine_id, batch_number) để tránh lost-update
                    var batch = await _context.MedicineBatches
                        .FromSqlInterpolated($@"
                            SELECT * FROM medicine_batches
                            WHERE medicine_id = {detail.MedicineId}
                              AND batch_number = {detail.BatchNumber}
                            FOR UPDATE")
                        .FirstOrDefaultAsync();

                    if (batch == null)
                    {
                        // Chưa có -> Tạo lô mới
                        batch = new MedicineBatch
                        {
                            MedicineId = detail.MedicineId,
                            BatchNumber = detail.BatchNumber,
                            ExpiryDate = detail.ExpiryDate,
                            Quantity = detail.Quantity,
                            UnitCost = detail.ImportPrice
                        };
                        _context.MedicineBatches.Add(batch);
                        await _context.SaveChangesAsync(); // Lưu để lấy batch.Id
                    }
                    else
                    {
                        // Đã có -> Kiểm tra lệch hạn sử dụng, cập nhật giá vốn bình quân gia quyền và cộng dồn số lượng
                        if (batch.ExpiryDate != detail.ExpiryDate)
                            throw new InvalidOperationException($"Lô {detail.BatchNumber} đã tồn tại với hạn sử dụng khác ({batch.ExpiryDate}).");

                        var totalQty = batch.Quantity + detail.Quantity;
                        if (totalQty > 0)
                        {
                            batch.UnitCost = Math.Round(
                                ((batch.Quantity * batch.UnitCost) + (detail.Quantity * detail.ImportPrice)) / totalQty,
                                2,
                                MidpointRounding.AwayFromZero);
                        }
                        batch.Quantity = totalQty;
                        _context.MedicineBatches.Update(batch);
                    }

                    // 3. Ghi lịch sử biến động kho (stock_movements)
                    var movement = new StockMovement
                    {
                        BatchId = batch.Id,
                        MovementType = "IMPORT",
                        QuantityChange = detail.Quantity, // Số dương
                        ReferenceId = receipt.Id,
                        CreatedBy = userId,
                        CreatedAt = DateTime.UtcNow
                    };
                    _context.StockMovements.Add(movement);
                }

                await _context.SaveChangesAsync();
                await transaction.CommitAsync();
            }
            catch
            {
                await transaction.RollbackAsync();
                throw;
            }
        }
    }
}
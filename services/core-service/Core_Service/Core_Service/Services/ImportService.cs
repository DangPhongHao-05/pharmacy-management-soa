// Services/ImportService.cs
using Core_Service.DTOs.Imports;
using Core_Service.Interfaces.Repositories;
using Core_Service.Interfaces.Services;
using Core_Service.Models;
using Core_Service.Utils;

namespace Core_Service.Services
{
    public class ImportService : IImportService
    {
        private readonly IImportRepository _importRepo;

        public ImportService(IImportRepository importRepo)
        {
            _importRepo = importRepo;
        }

        public async Task<IEnumerable<ImportReceiptResponseDto>> GetAllAsync(long? supplierId, string? status)
        {
            var receipts = await _importRepo.GetAllAsync(supplierId, status);
            return receipts.Select(MapToDto);
        }

        public async Task<ImportReceiptResponseDto> GetByIdAsync(long id)
        {
            var receipt = await _importRepo.GetByIdWithDetailsAsync(id)
                ?? throw new KeyNotFoundException($"Không tìm thấy phiếu nhập ID = {id}");
            return MapToDto(receipt);
        }

        private async Task ValidateDraftAsync(CreateImportRequestDto dto)
        {
            if (dto.Details == null || dto.Details.Count == 0)
                throw new InvalidOperationException("Phiếu nhập phải có ít nhất một chi tiết thuốc.");

            var supplierExists = await _importRepo.SupplierExistsAsync(dto.SupplierId);
            if (!supplierExists)
                throw new KeyNotFoundException($"Không tìm thấy nhà cung cấp ID = {dto.SupplierId}.");

            var today = VietnamTime.Today();
            foreach (var d in dto.Details)
            {
                if (d.ExpiryDate <= today)
                    throw new InvalidOperationException(
                        $"Lô '{d.BatchNumber.Trim()}' có hạn sử dụng ({d.ExpiryDate:yyyy-MM-dd}) đã hết hạn hoặc không hợp lệ (phải lớn hơn ngày hiện tại).");
            }

            var medicineIds = dto.Details.Select(d => d.MedicineId).Distinct().ToList();
            var medicines = await _importRepo.GetMedicinesByIdsAsync(medicineIds);
            var medById = medicines.ToDictionary(m => m.Id);

            foreach (var medId in medicineIds)
            {
                if (!medById.TryGetValue(medId, out var med))
                    throw new KeyNotFoundException($"Không tìm thấy thuốc ID = {medId}.");

                if (!string.Equals(med.Status, "ACTIVE", StringComparison.OrdinalIgnoreCase))
                    throw new InvalidOperationException($"Thuốc '{med.Name}' đang ngừng kinh doanh (INACTIVE), không thể nhập kho.");
            }
        }

        public async Task<ImportReceiptResponseDto> CreateDraftAsync(CreateImportRequestDto dto, long userId)
        {
            await ValidateDraftAsync(dto);

            var receipt = new ImportReceipt
            {
                SupplierId = dto.SupplierId,
                CreatorUserId = userId,
                CreatedAt = DateTime.UtcNow,
                Status = "PENDING",
                ImportDetails = dto.Details.Select(d => new ImportDetail
                {
                    MedicineId = d.MedicineId,
                    BatchNumber = d.BatchNumber.Trim(),
                    ExpiryDate = d.ExpiryDate,
                    Quantity = d.Quantity,
                    ImportPrice = d.ImportPrice
                }).ToList()
            };

            var created = await _importRepo.CreateAsync(receipt);
            return await GetByIdAsync(created.Id);
        }

        public async Task<ImportReceiptResponseDto> UpdateDraftAsync(long id, CreateImportRequestDto dto)
        {
            await ValidateDraftAsync(dto);

            var receipt = await _importRepo.GetByIdWithDetailsAsync(id)
                ?? throw new KeyNotFoundException($"Không tìm thấy phiếu nhập ID = {id}");

            if (receipt.Status != "PENDING")
                throw new InvalidOperationException("Chỉ được phép chỉnh sửa phiếu nhập ở trạng thái PENDING.");

            receipt.SupplierId = dto.SupplierId;

            // Thay thế danh sách chi tiết cũ bằng danh sách mới
            receipt.ImportDetails.Clear();
            foreach (var d in dto.Details)
            {
                receipt.ImportDetails.Add(new ImportDetail
                {
                    MedicineId = d.MedicineId,
                    BatchNumber = d.BatchNumber.Trim(),
                    ExpiryDate = d.ExpiryDate,
                    Quantity = d.Quantity,
                    ImportPrice = d.ImportPrice
                });
            }

            await _importRepo.UpdateAsync(receipt);
            return await GetByIdAsync(id);
        }

        public async Task DeleteDraftAsync(long id)
        {
            var receipt = await _importRepo.GetByIdWithDetailsAsync(id)
                ?? throw new KeyNotFoundException($"Không tìm thấy phiếu nhập ID = {id}");

            if (receipt.Status != "PENDING")
                throw new InvalidOperationException("Không thể xóa phiếu nhập đã được xác nhận (CONFIRMED).");

            await _importRepo.DeleteAsync(receipt);
        }

        public async Task ConfirmImportAsync(long id, long userId)
        {
            await _importRepo.ConfirmImportTransactionAsync(id, userId);
        }

        private static ImportReceiptResponseDto MapToDto(ImportReceipt r) => new()
        {
            Id = r.Id,
            SupplierId = r.SupplierId,
            SupplierName = r.Supplier?.Name,
            CreatorUserId = r.CreatorUserId,
            CreatedAt = r.CreatedAt,
            Status = r.Status,
            TotalAmount = r.ImportDetails.Sum(d => d.Quantity * d.ImportPrice),
            Details = r.ImportDetails.Select(d => new ImportDetailResponseDto
            {
                Id = d.Id,
                MedicineId = d.MedicineId,
                MedicineName = d.Medicine?.Name,
                BatchNumber = d.BatchNumber,
                ExpiryDate = d.ExpiryDate,
                Quantity = d.Quantity,
                ImportPrice = d.ImportPrice
            }).ToList()
        };
    }
}
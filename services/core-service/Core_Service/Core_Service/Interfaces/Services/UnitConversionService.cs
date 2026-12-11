
using Core_Service.DTOs;
using Core_Service.Interfaces.Repositories;
using Core_Service.Interfaces.Services;
using Core_Service.Models;

namespace Core_Service.Services;

public class UnitConversionService : IUnitConversionService
{
    private readonly IUnitConversionRepository _repository;

    public UnitConversionService(IUnitConversionRepository repository)
    {
        _repository = repository;
    }

    // Lấy danh sách đơn vị quy đổi của thuốc
    public async Task<IEnumerable<UnitConversion>> GetByMedicineIdAsync(long medicineId)
    {
        if (!await _repository.MedicineExistsAsync(medicineId))
            throw new KeyNotFoundException("Không tìm thấy thuốc.");

        return await _repository.GetByMedicineIdAsync(medicineId);
    }

    // Thêm đơn vị quy đổi
    public async Task<UnitConversion> CreateAsync(UnitConversionDTO dto)
    {
        if (!await _repository.MedicineExistsAsync(dto.MedicineId))
            throw new KeyNotFoundException("Không tìm thấy thuốc.");

        string unitName = dto.UnitName.Trim();

        if (string.IsNullOrWhiteSpace(unitName))
            throw new ArgumentException("Tên đơn vị không được để trống.");

        if (dto.Factor <= 0)
            throw new ArgumentException("Factor phải lớn hơn 0.");

        if (await _repository.ExistsByMedicineAndUnitAsync(dto.MedicineId, unitName))
            throw new InvalidOperationException("Đơn vị quy đổi đã tồn tại cho thuốc này.");

        var entity = new UnitConversion
        {
            MedicineId = dto.MedicineId,
            UnitName = unitName,
            Factor = dto.Factor
        };

        return await _repository.CreateAsync(entity);
    }

    // Cập nhật đơn vị quy đổi
    public async Task<UnitConversion> UpdateAsync(long id, UnitConversionDTO dto)
    {
        var entity = await _repository.GetByIdAsync(id);

        if (entity == null)
            throw new KeyNotFoundException("Không tìm thấy đơn vị quy đổi.");

        if (!await _repository.MedicineExistsAsync(dto.MedicineId))
            throw new KeyNotFoundException("Không tìm thấy thuốc.");

        string unitName = dto.UnitName.Trim();

        if (string.IsNullOrWhiteSpace(unitName))
            throw new ArgumentException("Tên đơn vị không được để trống.");

        if (dto.Factor <= 0)
            throw new ArgumentException("Factor phải lớn hơn 0.");

        if (await _repository.ExistsByMedicineAndUnitAsync(
            dto.MedicineId, unitName, id))
        {
            throw new InvalidOperationException("Đơn vị quy đổi đã tồn tại cho thuốc này.");
        }

        entity.MedicineId = dto.MedicineId;
        entity.UnitName = unitName;
        entity.Factor = dto.Factor;

        return await _repository.UpdateAsync(entity);
    }

    // Xóa đơn vị quy đổi
    public async Task DeleteAsync(long id)
    {
        var entity = await _repository.GetByIdAsync(id);

        if (entity == null)
            throw new KeyNotFoundException("Không tìm thấy đơn vị quy đổi.");

        await _repository.DeleteAsync(entity);
    }

    // Tính số lượng theo đơn vị cơ bản
    public async Task<UnitConversionResultDTO> ConvertAsync(UnitConversionRequestDTO dto)
    {
        var medicine = await _repository.GetMedicineAsync(dto.MedicineId);

        if (medicine == null)
            throw new KeyNotFoundException("Không tìm thấy thuốc.");

        if (dto.Quantity <= 0)
            throw new ArgumentException("Quantity phải lớn hơn 0.");

        string unitName = dto.UnitName.Trim();

        if (string.IsNullOrWhiteSpace(unitName))
            throw new ArgumentException("Tên đơn vị không được để trống.");

        int factor;

        // Nếu đơn vị nhập vào chính là đơn vị cơ bản
        if (string.Equals(unitName, medicine.BaseUnit, StringComparison.OrdinalIgnoreCase))
        {
            factor = 1;
        }
        else
        {
            var conversion = await _repository.GetByMedicineIdAsync(dto.MedicineId);

            var matchedUnit = conversion.FirstOrDefault(x =>
                string.Equals(x.UnitName, unitName, StringComparison.OrdinalIgnoreCase));

            if (matchedUnit == null)
                throw new KeyNotFoundException("Không tìm thấy đơn vị quy đổi.");

            factor = matchedUnit.Factor;
        }

        return new UnitConversionResultDTO
        {
            MedicineId = medicine.Id,
            MedicineName = medicine.Name,
            UnitName = unitName,
            Quantity = dto.Quantity,
            Factor = factor,
            BaseUnit = medicine.BaseUnit,
            BaseQuantity = dto.Quantity * factor
        };
    }
}

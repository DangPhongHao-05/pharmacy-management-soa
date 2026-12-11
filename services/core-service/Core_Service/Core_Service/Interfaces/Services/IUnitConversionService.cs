
using Core_Service.DTOs;
using Core_Service.Models;

namespace Core_Service.Interfaces.Services;

public interface IUnitConversionService
{
    Task<IEnumerable<UnitConversion>> GetByMedicineIdAsync(long medicineId);

    Task<UnitConversion> CreateAsync(UnitConversionDTO dto);

    Task<UnitConversion> UpdateAsync(long id, UnitConversionDTO dto);

    Task DeleteAsync(long id);

    Task<UnitConversionResultDTO> ConvertAsync(UnitConversionRequestDTO dto);
}

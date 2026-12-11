
using Core_Service.Models;

namespace Core_Service.Interfaces.Repositories;

public interface IUnitConversionRepository
{
    Task<IEnumerable<UnitConversion>> GetByMedicineIdAsync(long medicineId);

    Task<UnitConversion?> GetByIdAsync(long id);

    Task<bool> MedicineExistsAsync(long medicineId);

    Task<bool> ExistsByMedicineAndUnitAsync(
        long medicineId,
        string unitName,
        long? excludeId = null);

    Task<UnitConversion> CreateAsync(UnitConversion entity);

    Task<UnitConversion> UpdateAsync(UnitConversion entity);

    Task DeleteAsync(UnitConversion entity);

    Task<Medicine?> GetMedicineAsync(long medicineId);
}

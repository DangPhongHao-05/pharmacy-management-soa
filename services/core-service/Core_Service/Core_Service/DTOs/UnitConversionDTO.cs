
using System.ComponentModel.DataAnnotations;

namespace Core_Service.DTOs;

public class UnitConversionDTO
{
    [Range(1, long.MaxValue, ErrorMessage = "MedicineId phải lớn hơn 0")]
    public long MedicineId { get; set; }

    [Required(ErrorMessage = "Tên đơn vị không được để trống")]
    public string UnitName { get; set; } = string.Empty;

    [Range(1, int.MaxValue, ErrorMessage = "Factor phải lớn hơn 0")]
    public int Factor { get; set; }
}

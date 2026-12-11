
using System.ComponentModel.DataAnnotations;

namespace Core_Service.DTOs;

public class UnitConversionRequestDTO
{
    [Range(1, long.MaxValue)]
    public long MedicineId { get; set; }

    [Required(ErrorMessage = "Tên đơn vị không được để trống")]
    public string UnitName { get; set; } = string.Empty;

    [Range(typeof(decimal), "0", "79228162514264337593543950335",
        ErrorMessage = "Quantity phải lớn hơn 0")]
    public decimal Quantity { get; set; }
}

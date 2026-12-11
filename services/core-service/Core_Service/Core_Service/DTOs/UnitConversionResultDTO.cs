
namespace Core_Service.DTOs;

public class UnitConversionResultDTO
{
    public long MedicineId { get; set; }

    public string MedicineName { get; set; } = string.Empty;

    public string UnitName { get; set; } = string.Empty;

    public decimal Quantity { get; set; }

    public int Factor { get; set; }

    public string BaseUnit { get; set; } = string.Empty;

    public decimal BaseQuantity { get; set; }
}

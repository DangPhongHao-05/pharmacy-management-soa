using System.ComponentModel.DataAnnotations;

namespace Core_Service.DTOs;

public class MedicineDTO
{
    [Range(1, long.MaxValue, ErrorMessage = "Danh mục thuốc không hợp lệ")]
    public long CategoryId { get; set; }

    [Required(ErrorMessage = "Tên thuốc không được để trống")]
    public string Name { get; set; } = string.Empty;

    [Required(ErrorMessage = "Đơn vị cơ bản không được để trống")]
    public string BaseUnit { get; set; } = string.Empty;

    [Range(0, long.MaxValue, ErrorMessage = "Giá bán không hợp lệ")]
    public long SalePrice { get; set; }

    public string? ImageUrl { get; set; }
}

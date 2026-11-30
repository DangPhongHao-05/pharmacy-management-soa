//nhận thông tin nhà cung cấp khi thêm hoặc cập nhật. Không đưa Id vào DTO vì database tự sinh ID
using System.ComponentModel.DataAnnotations;

namespace Core_Service.DTOs;

public class SupplierDTO
{
    [Required(ErrorMessage = "Tên nhà cung cấp không được để trống")]
    public string Name { get; set; } = string.Empty;

    public string? Phone { get; set; }

    public string? Address { get; set; }
}
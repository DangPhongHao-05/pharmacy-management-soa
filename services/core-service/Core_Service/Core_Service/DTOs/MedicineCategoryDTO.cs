using System.ComponentModel.DataAnnotations;

namespace Core_Service.DTOs;

public class MedicineCategoryDTO
{
    [Required(ErrorMessage = "Tên danh mục không được để trống")]
    public string Name { get; set; } = string.Empty;

    [Required(ErrorMessage = "Slug không được để trống")]
    public string Slug { get; set; } = string.Empty;
}

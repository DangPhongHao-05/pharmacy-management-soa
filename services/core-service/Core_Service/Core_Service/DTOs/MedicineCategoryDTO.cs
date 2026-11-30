using System.ComponentModel.DataAnnotations;

namespace Core_Service.DTOs;

public class MedicineCategoryDTO
{
    [Required(ErrorMessage = "Tên danh m?c không ???c ?? tr?ng")]
    public string Name { get; set; } = string.Empty;

    [Required(ErrorMessage = "Slug không ???c ?? tr?ng")]
    public string Slug { get; set; } = string.Empty;
}

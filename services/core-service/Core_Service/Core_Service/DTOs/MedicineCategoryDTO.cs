using System.ComponentModel.DataAnnotations;

namespace Core_Service.DTOs;

public class MedicineCategoryDTO
{
    [Required(ErrorMessage = "T�n danh m?c kh�ng ???c ?? tr?ng")]
    public string Name { get; set; } = string.Empty;

    [Required(ErrorMessage = "Slug kh�ng ???c ?? tr?ng")]
    public string Slug { get; set; } = string.Empty;
}

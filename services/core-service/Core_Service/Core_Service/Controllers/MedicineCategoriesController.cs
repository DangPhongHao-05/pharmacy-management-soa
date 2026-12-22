using Core_Service.DTOs;
using Core_Service.Filters;
using Core_Service.Interfaces.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace Core_Service.Controllers;

[ApiController]
[Route("api/core/[controller]")]
public class MedicineCategoriesController : ControllerBase
{
    private readonly IMedicineCategoryService _service;

    public MedicineCategoriesController(IMedicineCategoryService service)
    {
        _service = service;
    }

    [HttpGet]
    public async Task<IActionResult> GetAll()
    {
        return Ok(await _service.GetAllAsync());
    }

    [HttpGet("{id:long}")]
    public async Task<IActionResult> GetById(long id)
    {
        var category = await _service.GetByIdAsync(id);
        return category == null
            ? NotFound(new { message = "Không tìm thấy danh mục thuốc" })
            : Ok(category);
    }

    [HttpPost]
    [RequireManager]
    public async Task<IActionResult> Create([FromBody] MedicineCategoryDTO dto)
    {
        try
        {
            var category = await _service.CreateAsync(dto);
            return CreatedAtAction(nameof(GetById), new { id = category.Id }, category);
        }
        catch (DbUpdateException)
        {
            return Conflict(new { message = "Slug danh mục thuốc đã tồn tại" });
        }
    }

    [HttpPut("{id:long}")]
    [RequireManager]
    public async Task<IActionResult> Update(long id, [FromBody] MedicineCategoryDTO dto)
    {
        try
        {
            var category = await _service.UpdateAsync(id, dto);
            return category == null
                ? NotFound(new { message = "Không tìm thấy danh mục thuốc" })
                : Ok(category);
        }
        catch (DbUpdateException)
        {
            return Conflict(new { message = "Slug danh mục thuốc đã tồn tại" });
        }
    }

    [HttpDelete("{id:long}")]
    [RequireManager]
    public async Task<IActionResult> Delete(long id)
    {
        try
        {
            var deleted = await _service.DeleteAsync(id);
            return deleted
                ? Ok(new { message = "Xóa danh mục thuốc thành công" })
                : NotFound(new { message = "Không tìm thấy danh mục thuốc" });
        }
        catch (DbUpdateException)
        {
            return Conflict(new { message = "Không thể xóa danh mục vì đang có thuốc liên quan" });
        }
    }
}

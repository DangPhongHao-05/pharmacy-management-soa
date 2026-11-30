using Core_Service.DTOs;
using Core_Service.Interfaces.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace Core_Service.Controllers;

[ApiController]
[Route("api/[controller]")]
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
            ? NotFound(new { message = "Kh�ng t�m th?y danh m?c thu?c" })
            : Ok(category);
    }

    [HttpPost]
    public async Task<IActionResult> Create([FromBody] MedicineCategoryDTO dto)
    {
        try
        {
            var category = await _service.CreateAsync(dto);
            return CreatedAtAction(nameof(GetById), new { id = category.Id }, category);
        }
        catch (DbUpdateException)
        {
            return Conflict(new { message = "Slug danh m?c thu?c ?� t?n t?i" });
        }
    }

    [HttpPut("{id:long}")]
    public async Task<IActionResult> Update(long id, [FromBody] MedicineCategoryDTO dto)
    {
        try
        {
            var category = await _service.UpdateAsync(id, dto);
            return category == null
                ? NotFound(new { message = "Kh�ng t�m th?y danh m?c thu?c" })
                : Ok(category);
        }
        catch (DbUpdateException)
        {
            return Conflict(new { message = "Slug danh m?c thu?c ?� t?n t?i" });
        }
    }

    [HttpDelete("{id:long}")]
    public async Task<IActionResult> Delete(long id)
    {
        try
        {
            var deleted = await _service.DeleteAsync(id);
            return deleted
                ? Ok(new { message = "X�a danh m?c thu?c th�nh c�ng" })
                : NotFound(new { message = "Kh�ng t�m th?y danh m?c thu?c" });
        }
        catch (DbUpdateException)
        {
            return Conflict(new { message = "Kh�ng th? x�a danh m?c v� ?ang c� thu?c li�n quan" });
        }
    }
}

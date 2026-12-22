
using Core_Service.DTOs;
using Core_Service.Filters;
using Core_Service.Interfaces.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace Core_Service.Controllers;

[Route("api/core/[controller]")]
[ApiController]
public class UnitConversionController : ControllerBase
{
    private readonly IUnitConversionService _service;

    public UnitConversionController(IUnitConversionService service)
    {
        _service = service;
    }

    // GET: api/unitconversion/1
    // Lấy danh sách đơn vị quy đổi của một thuốc
    [HttpGet("{medicineId:long}")]
    public async Task<IActionResult> GetByMedicineId(long medicineId)
    {
        try
        {
            var result = await _service.GetByMedicineIdAsync(medicineId);
            return Ok(result);
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
    }

    // POST: api/unitconversion
    // Thêm đơn vị quy đổi
    [HttpPost]
    [RequireManager]
    public async Task<IActionResult> Create([FromBody] UnitConversionDTO dto)
    {
        try
        {
            var result = await _service.CreateAsync(dto);
            return Ok(result);
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
        catch (InvalidOperationException ex)
        {
            return Conflict(new { message = ex.Message });
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
        catch (DbUpdateException)
        {
            return Conflict(new { message = "Không thể thêm đơn vị quy đổi. Có thể dữ liệu bị trùng." });
        }
    }

    // PUT: api/unitconversion/1
    // Cập nhật đơn vị quy đổi
    [HttpPut("{id:long}")]
    [RequireManager]
    public async Task<IActionResult> Update(long id, [FromBody] UnitConversionDTO dto)
    {
        try
        {
            var result = await _service.UpdateAsync(id, dto);
            return Ok(result);
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
        catch (InvalidOperationException ex)
        {
            return Conflict(new { message = ex.Message });
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
        catch (DbUpdateException)
        {
            return Conflict(new { message = "Không thể cập nhật đơn vị quy đổi." });
        }
    }

    // DELETE: api/unitconversion/1
    // Xóa đơn vị quy đổi
    [HttpDelete("{id:long}")]
    [RequireManager]
    public async Task<IActionResult> Delete(long id)
    {
        try
        {
            await _service.DeleteAsync(id);
            return Ok(new { message = "Xóa đơn vị quy đổi thành công." });
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
        catch (DbUpdateException)
        {
            return Conflict(new { message = "Không thể xóa đơn vị quy đổi." });
        }
    }

    // POST: api/unitconversion/convert
    // Tính quy đổi nhanh
    [HttpPost("convert")]
    public async Task<IActionResult> Convert([FromBody] UnitConversionRequestDTO dto)
    {
        try
        {
            var result = await _service.ConvertAsync(dto);
            return Ok(result);
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
    }
}

//Đây là nơi tiếp nhận các request HTTP từ Postman hoặc frontend.
using Core_Service.DTOs;
using Core_Service.Filters;
using Core_Service.Interfaces.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace Core_Service.Controllers;

[ApiController]
[Route("api/core/[controller]")]
public class SupplierController : ControllerBase
{
    private readonly ISupplierService _service;

    public SupplierController(ISupplierService service)
    {
        _service = service;
    }

    // GET: api/supplier
    [HttpGet]
    public async Task<IActionResult> GetAll()
    {
        var suppliers = await _service.GetAllAsync();

        return Ok(suppliers);
    }

    // GET: api/supplier/1
    [HttpGet("{id:long}")]
    public async Task<IActionResult> GetById(long id)
    {
        var supplier = await _service.GetByIdAsync(id);

        if (supplier == null)
        {
            return NotFound(new
            {
                message = "Không tìm thấy nhà cung cấp"
            });
        }

        return Ok(supplier);
    }

    // POST: api/supplier
    [HttpPost]
    [RequireManager]
    public async Task<IActionResult> Create(
        [FromBody] SupplierDTO dto)
    {
        if (!ModelState.IsValid)
        {
            return BadRequest(ModelState);
        }

        var supplier = await _service.CreateAsync(dto);

        return CreatedAtAction(
            nameof(GetById),
            new { id = supplier.Id },
            supplier
        );
    }

    // PUT: api/supplier/1
    [HttpPut("{id:long}")]
    [RequireManager]
    public async Task<IActionResult> Update(
        long id,
        [FromBody] SupplierDTO dto)
    {
        if (!ModelState.IsValid)
        {
            return BadRequest(ModelState);
        }

        var supplier = await _service.UpdateAsync(id, dto);

        if (supplier == null)
        {
            return NotFound(new
            {
                message = "Không tìm thấy nhà cung cấp"
            });
        }

        return Ok(supplier);
    }

    // DELETE: api/supplier/1
    [HttpDelete("{id:long}")]
    [RequireManager]
    public async Task<IActionResult> Delete(long id)
    {
        try
        {
            var result = await _service.DeleteAsync(id);

            if (!result)
            {
                return NotFound(new
                {
                    message = "Không tìm thấy nhà cung cấp"
                });
            }

            return Ok(new
            {
                message = "Xóa nhà cung cấp thành công"
            });
        }
        catch (DbUpdateException)
        {
            return Conflict(new
            {
                message = "Không thể xóa nhà cung cấp vì đang có phiếu nhập liên quan"
            });
        }
    }
}
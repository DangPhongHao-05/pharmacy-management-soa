using Core_Service.DTOs;
using Core_Service.Filters;
using Core_Service.Interfaces.Services;
using Microsoft.AspNetCore.Mvc;

namespace Core_Service.Controllers;

[ApiController]
[Route("api/core/medicines")]
public class MedicinesController : ControllerBase
{
    private readonly IMedicineService _service;

    public MedicinesController(IMedicineService service)
    {
        _service = service;
    }

    [HttpGet]
    public async Task<IActionResult> GetAll(
        [FromQuery(Name = "category_id")] long? categoryId,
        [FromQuery] string? status,
        [FromQuery] string? name)
    {
        return Ok(await _service.GetAllAsync(categoryId, status, name));
    }

    [HttpGet("{id:long}")]
    public async Task<IActionResult> GetById(long id)
    {
        var medicine = await _service.GetByIdAsync(id);
        return medicine == null
            ? NotFound(new { message = "Không tìm thấy thuốc" })
            : Ok(medicine);
    }

    [HttpPost]
    [RequireManager]
    public async Task<IActionResult> Create([FromBody] MedicineDTO dto)
    {
        var medicine = await _service.CreateAsync(dto);
        return CreatedAtAction(nameof(GetById), new { id = medicine.Id }, medicine);
    }

    [HttpPut("{id:long}")]
    [RequireManager]
    public async Task<IActionResult> Update(long id, [FromBody] MedicineDTO dto)
    {
        var medicine = await _service.UpdateAsync(id, dto);
        return medicine == null
            ? NotFound(new { message = "Không tìm thấy thuốc" })
            : Ok(medicine);
    }

    [HttpPatch("{id:long}/toggle-status")]
    [RequireManager]
    public async Task<IActionResult> ToggleStatus(long id)
    {
        var medicine = await _service.ToggleStatusAsync(id);
        return medicine == null
            ? NotFound(new { message = "Không tìm thấy thuốc" })
            : Ok(medicine);
    }
}

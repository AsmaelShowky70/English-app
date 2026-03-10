using EnglishApp.Application.Interfaces;
using EnglishApp.Domain.Entities;
using EnglishApp.Infrastructure.Persistence;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System;
using System.Security.Claims;
using System.Threading.Tasks;

namespace EnglishApp.API.Controllers;

[Authorize]
[ApiController]
[Route("api/[controller]")]
public class PointsController : ControllerBase
{
    private readonly IPointsRepository _pointsRepository;

    public PointsController(IPointsRepository pointsRepository)
    {
        _pointsRepository = pointsRepository;
    }

    [HttpGet]
    public async Task<IActionResult> GetBalance()
    {
        try
        {
            var userIdStr = User.FindFirst(ClaimTypes.NameIdentifier)?.Value ?? User.FindFirst("sub")?.Value;
            if (userIdStr == null) return Unauthorized();
            var userId = Guid.Parse(userIdStr);

            var points = await _pointsRepository.GetByUserIdAsync(userId);
            return Ok(new { balance = points?.Balance ?? 0 });
        }
        catch (Exception ex)
        {
            return BadRequest(new { message = ex.Message });
        }
    }
}

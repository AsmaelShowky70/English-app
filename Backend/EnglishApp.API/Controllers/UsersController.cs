using EnglishApp.Application.Interfaces;
using EnglishApp.Domain.Entities;
using EnglishApp.Domain.Enums;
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
public class UsersController : ControllerBase
{
    private readonly IUserRepository _userRepository;
    private readonly IPasswordHasher _passwordHasher;

    public UsersController(IUserRepository userRepository, IPasswordHasher passwordHasher)
    {
        _userRepository = userRepository;
        _passwordHasher = passwordHasher;
    }

    [HttpGet("me")]
    public async Task<IActionResult> GetProfile()
    {
        var userIdStr = User.FindFirst(ClaimTypes.NameIdentifier)?.Value ?? User.FindFirst("sub")?.Value;
        if (userIdStr == null) return Unauthorized();
        var userId = Guid.Parse(userIdStr);

        var user = await _userRepository.GetByIdAsync(userId);
        if (user == null) return NotFound();

        return Ok(new { user.Name, user.Email, user.EnglishLevel, user.Interest });
    }

    [HttpPut("me")]
    public async Task<IActionResult> UpdateProfile([FromBody] UpdateProfileDto dto)
    {
        var userIdStr = User.FindFirst(ClaimTypes.NameIdentifier)?.Value ?? User.FindFirst("sub")?.Value;
        if (userIdStr == null) return Unauthorized();
        var userId = Guid.Parse(userIdStr);

        var user = await _userRepository.GetByIdAsync(userId);
        if (user == null) return NotFound();

        user.Name = dto.Name;
        // In a real app, handle email change with verification

        if (dto.EnglishLevel.HasValue)
        {
            user.EnglishLevel = dto.EnglishLevel.Value;
        }

        if (!string.IsNullOrEmpty(dto.NewPassword))
        {
            user.PasswordHash = _passwordHasher.Hash(dto.NewPassword);
        }

        await _userRepository.UpdateAsync(user);
        return Ok(new { message = "Profile updated" });
    }
}

public class UpdateProfileDto
{
    public string Name { get; set; } = string.Empty;
    public EnglishLevel? EnglishLevel { get; set; }
    public string? NewPassword { get; set; }
}

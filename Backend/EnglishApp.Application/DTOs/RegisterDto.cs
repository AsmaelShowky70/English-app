using EnglishApp.Domain.Enums;

namespace EnglishApp.Application.DTOs;

public class RegisterDto
{
    public string Name { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string Password { get; set; } = string.Empty;
    public EnglishLevel EnglishLevel { get; set; }
    public Interest Interest { get; set; }
}

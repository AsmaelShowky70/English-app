using EnglishApp.Application.DTOs;
using EnglishApp.Application.Interfaces;
using EnglishApp.Domain.Entities;
using EnglishApp.Domain.Enums;
using System;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace EnglishApp.Application.Services;

public class AuthService : IAuthService
{
    private readonly IUserRepository _userRepository;
    private readonly IJwtProvider _jwtProvider;
    private readonly IPasswordHasher _passwordHasher;

    public AuthService(IUserRepository userRepository, IJwtProvider jwtProvider, IPasswordHasher passwordHasher)
    {
        _userRepository = userRepository;
        _jwtProvider = jwtProvider;
        _passwordHasher = passwordHasher;
    }

    public async Task<string> LoginAsync(LoginDto dto)
    {
        var normalizedEmail = NormalizeEmail(dto.Email);

        var user = await _userRepository.GetByEmailAsync(normalizedEmail);
        if (user == null || !_passwordHasher.Verify(dto.Password, user.PasswordHash))
        {
            throw new Exception("Invalid credentials");
        }

        return _jwtProvider.Generate(user);
    }

    public async Task<string> RegisterAsync(RegisterDto dto)
    {
        var normalizedEmail = NormalizeEmail(dto.Email);

        var existingUser = await _userRepository.GetByEmailAsync(normalizedEmail);
        if (existingUser != null)
        {
            throw new Exception("User already exists");
        }

        var user = new User
        {
            Id = Guid.NewGuid(),
            Name = dto.Name.Trim(),
            Email = normalizedEmail,
            PasswordHash = _passwordHasher.Hash(dto.Password),
            EnglishLevel = dto.EnglishLevel,
            Interest = dto.Interest,
            CreatedAt = DateTime.UtcNow,
            Points = new Points { Id = Guid.NewGuid(), Balance = 50 }
        };

        var roomNames = GetRoomNames(dto.Interest);
        foreach (var name in roomNames)
        {
            user.Rooms.Add(new Room
            {
                Id = Guid.NewGuid(),
                Name = name,
                InterestType = dto.Interest
            });
        }

        await _userRepository.AddAsync(user);

        return _jwtProvider.Generate(user);
    }

    private static string NormalizeEmail(string email)
    {
        var normalized = email?.Trim().ToLowerInvariant();
        if (string.IsNullOrWhiteSpace(normalized))
        {
            throw new Exception("Email is required");
        }

        return normalized;
    }

    private List<string> GetRoomNames(Interest interest)
    {
        return interest switch
        {
            Interest.Programming => new List<string> { "Client", "HR", "Developer", "Public" },
            Interest.Medicine => new List<string> { "Doctor", "Patient", "Colleague", "Public" },
            Interest.Sports => new List<string> { "Coach", "Analyst", "Fan", "Public" },
            Interest.Study => new List<string> { "Teacher", "Student", "Classmate", "Public" },
            _ => new List<string> { "Public" }
        };
    }
}

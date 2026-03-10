using EnglishApp.Application.Interfaces;
using EnglishApp.Domain.Entities;
using EnglishApp.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using System;
using System.Threading.Tasks;

namespace EnglishApp.Infrastructure.Repositories;

public class UserRepository : IUserRepository
{
    private readonly EnglishDbContext _context;

    public UserRepository(EnglishDbContext context)
    {
        _context = context;
    }

    public async Task<User?> GetByIdAsync(Guid id)
    {
        return await _context.Users.Include(u => u.Points).FirstOrDefaultAsync(u => u.Id == id);
    }

    public async Task<User?> GetByEmailAsync(string email)
    {
        var normalizedEmail = email.Trim().ToLower();

        return await _context.Users
            .Include(u => u.Points)
            .FirstOrDefaultAsync(u => u.Email.Trim().ToLower() == normalizedEmail);
    }

    public async Task AddAsync(User user)
    {
        _context.Users.Add(user);
        await _context.SaveChangesAsync();
    }

    public async Task UpdateAsync(User user)
    {
        _context.Users.Update(user);
        await _context.SaveChangesAsync();
    }
}

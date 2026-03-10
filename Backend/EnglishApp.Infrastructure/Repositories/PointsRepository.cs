using EnglishApp.Application.Interfaces;
using EnglishApp.Domain.Entities;
using EnglishApp.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using System;
using System.Threading.Tasks;

namespace EnglishApp.Infrastructure.Repositories;

public class PointsRepository : IPointsRepository
{
    private readonly EnglishDbContext _context;

    public PointsRepository(EnglishDbContext context)
    {
        _context = context;
    }

    public async Task<Points?> GetByUserIdAsync(Guid userId)
    {
        return await _context.Points.FirstOrDefaultAsync(p => p.UserId == userId);
    }

    public async Task UpdateAsync(Points points)
    {
        _context.Points.Update(points);
        await _context.SaveChangesAsync();
    }
}

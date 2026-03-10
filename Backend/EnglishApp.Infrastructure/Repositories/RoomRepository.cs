using EnglishApp.Application.Interfaces;
using EnglishApp.Domain.Entities;
using EnglishApp.Domain.Enums;
using EnglishApp.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace EnglishApp.Infrastructure.Repositories;

public class RoomRepository : IRoomRepository
{
    private readonly EnglishDbContext _context;

    public RoomRepository(EnglishDbContext context)
    {
        _context = context;
    }

    public async Task<List<Room>> GetRoomsByUserIdAsync(Guid userId)
    {
        return await _context.Rooms.Where(r => r.UserId == userId).ToListAsync();
    }

    public async Task<Room?> GetByIdAsync(Guid id)
    {
        return await _context.Rooms.FindAsync(id);
    }

    public async Task AddAsync(Room room)
    {
        _context.Rooms.Add(room);
        await _context.SaveChangesAsync();
    }
}

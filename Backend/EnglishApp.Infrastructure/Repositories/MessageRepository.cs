using EnglishApp.Application.Interfaces;
using EnglishApp.Domain.Entities;
using EnglishApp.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace EnglishApp.Infrastructure.Repositories;

public class MessageRepository : IMessageRepository
{
    private readonly EnglishDbContext _context;

    public MessageRepository(EnglishDbContext context)
    {
        _context = context;
    }

    public async Task<List<Message>> GetByRoomIdAsync(Guid roomId)
    {
        return await _context.Messages
            .Where(m => m.RoomId == roomId)
            .OrderBy(m => m.CreatedAt)
            .ToListAsync();
    }

    public async Task AddAsync(Message message)
    {
        _context.Messages.Add(message);
        await _context.SaveChangesAsync();
    }

    public async Task DeleteByRoomIdAsync(Guid roomId)
    {
        var messages = await _context.Messages
            .Where(m => m.RoomId == roomId)
            .ToListAsync();

        if (messages.Count == 0)
        {
            return;
        }

        _context.Messages.RemoveRange(messages);
        await _context.SaveChangesAsync();
    }
}

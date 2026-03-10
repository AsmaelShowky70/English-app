using EnglishApp.Domain.Entities;
using EnglishApp.Domain.Enums;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace EnglishApp.Application.Interfaces;

public interface IRoomRepository
{
    Task<List<Room>> GetRoomsByUserIdAsync(Guid userId);
    Task<Room?> GetByIdAsync(Guid id);
    Task AddAsync(Room room);
}

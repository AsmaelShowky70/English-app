using EnglishApp.Domain.Entities;
using System;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace EnglishApp.Application.Interfaces;

public interface IMessageRepository
{
    Task<List<Message>> GetByRoomIdAsync(Guid roomId);
    Task AddAsync(Message message);
    Task DeleteByRoomIdAsync(Guid roomId);
}

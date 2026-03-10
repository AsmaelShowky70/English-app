using EnglishApp.Application.DTOs;
using System;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace EnglishApp.Application.Interfaces;

public interface IChatService
{
    Task<List<MessageDto>> SendMessageAsync(Guid userId, CreateMessageDto dto);
    Task<List<MessageDto>> GetMessagesAsync(Guid userId, Guid roomId);
    Task ClearRoomMessagesAsync(Guid userId, Guid roomId);
}

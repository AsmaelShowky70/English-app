using EnglishApp.Domain.Enums;
using Microsoft.AspNetCore.Http;
using System;

namespace EnglishApp.Application.DTOs;

public class CreateMessageDto
{
    public Guid RoomId { get; set; }
    public MessageType MessageType { get; set; }
    public string? Content { get; set; }
    public IFormFile? AudioFile { get; set; }
}

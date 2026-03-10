using EnglishApp.Domain.Enums;
using System;

namespace EnglishApp.Application.DTOs;

public class MessageDto
{
    public Guid Id { get; set; }
    public Guid? UserId { get; set; }
    public string UserName { get; set; } = string.Empty;
    public Guid RoomId { get; set; }
    public MessageType MessageType { get; set; }
    public string? Content { get; set; }
    public string? VoiceUrl { get; set; }
    public DateTime CreatedAt { get; set; }
    public bool IsAiResponse { get; set; }
}

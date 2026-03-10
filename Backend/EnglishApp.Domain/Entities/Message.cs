using EnglishApp.Domain.Enums;
using System;

namespace EnglishApp.Domain.Entities;

public class Message
{
    public Guid Id { get; set; }
    public Guid? UserId { get; set; } // Null if AI
    public Guid RoomId { get; set; }
    public MessageType MessageType { get; set; }
    public string? Content { get; set; }
    public string? VoiceUrl { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public User? User { get; set; }
    public Room? Room { get; set; }
}

using EnglishApp.Domain.Enums;
using System.Collections.Generic;
using System;

namespace EnglishApp.Domain.Entities;

public class Room
{
    public Guid Id { get; set; }
    public Guid UserId { get; set; }
    public string Name { get; set; } = string.Empty;
    public Interest InterestType { get; set; }

    public User? User { get; set; }
    public ICollection<Message> Messages { get; set; } = new List<Message>();
}

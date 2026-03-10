using EnglishApp.Domain.Enums;
using System.Collections.Generic;
using System;

namespace EnglishApp.Domain.Entities;

public class User
{
    public Guid Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string PasswordHash { get; set; } = string.Empty;
    public EnglishLevel EnglishLevel { get; set; }
    public Interest Interest { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    // Navigation properties
    public Points? Points { get; set; }
    public ICollection<Room> Rooms { get; set; } = new List<Room>();
    public ICollection<Message> Messages { get; set; } = new List<Message>();
    public ICollection<Payment> Payments { get; set; } = new List<Payment>();
    public ICollection<AdsReward> AdsRewards { get; set; } = new List<AdsReward>();
}

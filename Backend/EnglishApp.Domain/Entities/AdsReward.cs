using System;

namespace EnglishApp.Domain.Entities;

public class AdsReward
{
    public Guid Id { get; set; }
    public Guid UserId { get; set; }
    public int PointsReceived { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public User? User { get; set; }
}

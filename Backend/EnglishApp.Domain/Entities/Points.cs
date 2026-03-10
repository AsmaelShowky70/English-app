using System;

namespace EnglishApp.Domain.Entities;

public class Points
{
    public Guid Id { get; set; }
    public Guid UserId { get; set; }
    public int Balance { get; set; }

    public User? User { get; set; }
}

using EnglishApp.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace EnglishApp.Infrastructure.Persistence;

public class EnglishDbContext : DbContext
{
    public EnglishDbContext(DbContextOptions<EnglishDbContext> options) : base(options)
    {
    }

    public DbSet<User> Users { get; set; }
    public DbSet<Points> Points { get; set; }
    public DbSet<Room> Rooms { get; set; }
    public DbSet<Message> Messages { get; set; }
    public DbSet<Payment> Payments { get; set; }
    public DbSet<AdsReward> AdsRewards { get; set; }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        modelBuilder.Entity<User>()
            .HasOne(u => u.Points)
            .WithOne(p => p.User)
            .HasForeignKey<Points>(p => p.UserId);

        modelBuilder.Entity<Room>()
            .HasOne(r => r.User)
            .WithMany(u => u.Rooms)
            .HasForeignKey(r => r.UserId);

        modelBuilder.Entity<Message>()
            .HasOne(m => m.User)
            .WithMany(u => u.Messages)
            .HasForeignKey(m => m.UserId)
            .IsRequired(false); // Allow null for AI messages

        modelBuilder.Entity<Message>()
            .HasOne(m => m.Room)
            .WithMany(r => r.Messages)
            .HasForeignKey(m => m.RoomId);

        modelBuilder.Entity<Payment>()
            .HasOne(p => p.User)
            .WithMany(u => u.Payments)
            .HasForeignKey(p => p.UserId);

        modelBuilder.Entity<AdsReward>()
            .HasOne(a => a.User)
            .WithMany(u => u.AdsRewards)
            .HasForeignKey(a => a.UserId);
    }
}

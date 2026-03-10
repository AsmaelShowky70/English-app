using EnglishApp.Application.Interfaces;
using EnglishApp.Domain.Entities;
using EnglishApp.Infrastructure.Persistence;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System;
using System.Security.Claims;
using System.Threading.Tasks;

namespace EnglishApp.API.Controllers;

[Authorize]
[ApiController]
[Route("api/[controller]")]
public class AdsController : ControllerBase
{
    private const int CooldownSeconds = 45;
    private const int MaxRewardsPerDay = 40;

    private readonly IPointsRepository _pointsRepository;
    private readonly EnglishDbContext _context;
    private readonly Random _random = new Random();

    public AdsController(IPointsRepository pointsRepository, EnglishDbContext context)
    {
        _pointsRepository = pointsRepository;
        _context = context;
    }

    [HttpPost("reward")]
    public async Task<IActionResult> RewardAd()
    {
        try
        {
            var userIdStr = User.FindFirst(ClaimTypes.NameIdentifier)?.Value ?? User.FindFirst("sub")?.Value;
            if (userIdStr == null) return Unauthorized();
            var userId = Guid.Parse(userIdStr);

            var now = DateTime.UtcNow;
            var todayStart = now.Date;

            var rewardsToday = await _context.AdsRewards
                .CountAsync(a => a.UserId == userId && a.CreatedAt >= todayStart);

            if (rewardsToday >= MaxRewardsPerDay)
            {
                return StatusCode(429, new
                {
                    message = "Daily rewarded ads limit reached.",
                    maxRewardsPerDay = MaxRewardsPerDay
                });
            }

            var lastReward = await _context.AdsRewards
                .Where(a => a.UserId == userId)
                .OrderByDescending(a => a.CreatedAt)
                .FirstOrDefaultAsync();

            if (lastReward != null)
            {
                var secondsSinceLastReward = (int)(now - lastReward.CreatedAt).TotalSeconds;
                if (secondsSinceLastReward < CooldownSeconds)
                {
                    return StatusCode(429, new
                    {
                        message = "Please wait before claiming another rewarded ad.",
                        retryAfterSeconds = CooldownSeconds - secondsSinceLastReward
                    });
                }
            }

            int pointsAwarded = _random.Next(5, 11); // 5 to 10 points

            var points = await _pointsRepository.GetByUserIdAsync(userId);
            if (points != null)
            {
                points.Balance += pointsAwarded;
                await _pointsRepository.UpdateAsync(points);
            }

            var newBalance = points?.Balance ?? 0;

            var reward = new AdsReward
            {
                Id = Guid.NewGuid(),
                UserId = userId,
                PointsReceived = pointsAwarded,
                CreatedAt = DateTime.UtcNow
            };

            _context.AdsRewards.Add(reward);
            await _context.SaveChangesAsync();

            return Ok(new { pointsAwarded, newBalance, rewardsToday = rewardsToday + 1, maxRewardsPerDay = MaxRewardsPerDay });
        }
        catch (Exception ex)
        {
            return BadRequest(new { message = ex.Message });
        }
    }
}

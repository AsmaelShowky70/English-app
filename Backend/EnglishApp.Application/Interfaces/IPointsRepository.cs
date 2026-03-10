using EnglishApp.Domain.Entities;
using System;
using System.Threading.Tasks;

namespace EnglishApp.Application.Interfaces;

public interface IPointsRepository
{
    Task<Points?> GetByUserIdAsync(Guid userId);
    Task UpdateAsync(Points points);
}

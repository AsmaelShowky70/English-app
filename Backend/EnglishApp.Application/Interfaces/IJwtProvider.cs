using EnglishApp.Domain.Entities;

namespace EnglishApp.Application.Interfaces;

public interface IJwtProvider
{
    string Generate(User user);
}

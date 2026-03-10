using EnglishApp.Application.DTOs;
using System.Threading.Tasks;

namespace EnglishApp.Application.Interfaces;

public interface IAuthService
{
    Task<string> RegisterAsync(RegisterDto dto);
    Task<string> LoginAsync(LoginDto dto);
}

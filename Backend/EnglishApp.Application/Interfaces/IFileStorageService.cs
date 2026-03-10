using Microsoft.AspNetCore.Http;
using System.Threading.Tasks;

namespace EnglishApp.Application.Interfaces;

public interface IFileStorageService
{
    Task<string> UploadFileAsync(IFormFile file, string folderName);
    Task<string> UploadStreamAsync(System.IO.Stream stream, string fileName, string folderName);
}

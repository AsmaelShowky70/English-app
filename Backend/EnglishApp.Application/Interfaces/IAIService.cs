using System.IO;
using System.Threading.Tasks;

namespace EnglishApp.Application.Interfaces;

public interface IAIService
{
    Task<string> TranscribeAudioAsync(Stream audioStream, string fileName);
    Task<string> GetChatResponseAsync(string userMessage, string systemPrompt);
    Task<Stream> TextToSpeechAsync(string text, double speed = 1.0);
}

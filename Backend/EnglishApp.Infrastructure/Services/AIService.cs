using EnglishApp.Application.Interfaces;
using Microsoft.Extensions.Configuration;
using System;
using System.IO;
using System.Net.Http;
using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using System.Threading.Tasks;

namespace EnglishApp.Infrastructure.Services;

public class AIService : IAIService
{
    private readonly HttpClient _httpClient;
    private readonly IConfiguration _configuration;

    public AIService(HttpClient httpClient, IConfiguration configuration)
    {
        _httpClient = httpClient;
        _configuration = configuration;
    }

    public async Task<string> GetChatResponseAsync(string userMessage, string systemPrompt)
    {
        var apiKey = _configuration["OpenAI:ApiKey"];
        var request = new
        {
            model = "gpt-4o-mini",
            messages = new[]
            {
                new { role = "system", content = systemPrompt },
                new { role = "user", content = userMessage }
            }
        };

        var content = new StringContent(JsonSerializer.Serialize(request), Encoding.UTF8, "application/json");
        _httpClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", apiKey);

        var response = await _httpClient.PostAsync("https://api.openai.com/v1/chat/completions", content);
        response.EnsureSuccessStatusCode();

        var json = await response.Content.ReadAsStringAsync();
        using var doc = JsonDocument.Parse(json);
        return doc.RootElement.GetProperty("choices")[0].GetProperty("message").GetProperty("content").GetString() ?? "";
    }

    public async Task<string> TranscribeAudioAsync(Stream audioStream, string fileName)
    {
        var apiKey = _configuration["OpenAI:ApiKey"];
        if (string.IsNullOrWhiteSpace(apiKey))
        {
            throw new Exception("OpenAI API key is missing.");
        }

        using var content = new MultipartFormDataContent();
        using var streamContent = new StreamContent(audioStream);
        streamContent.Headers.ContentType = GetAudioContentType(fileName);
        content.Add(streamContent, "file", fileName);
        content.Add(new StringContent("whisper-1"), "model");

        _httpClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", apiKey);

        var response = await _httpClient.PostAsync("https://api.openai.com/v1/audio/transcriptions", content);
        if (!response.IsSuccessStatusCode)
        {
            var errorBody = await response.Content.ReadAsStringAsync();
            throw new Exception($"Audio transcription failed ({(int)response.StatusCode}): {errorBody}");
        }

        var json = await response.Content.ReadAsStringAsync();
        using var doc = JsonDocument.Parse(json);
        return doc.RootElement.GetProperty("text").GetString() ?? "";
    }

    private static MediaTypeHeaderValue GetAudioContentType(string fileName)
    {
        var extension = Path.GetExtension(fileName).ToLowerInvariant();

        return extension switch
        {
            ".m4a" => new MediaTypeHeaderValue("audio/mp4"),
            ".mp3" => new MediaTypeHeaderValue("audio/mpeg"),
            ".wav" => new MediaTypeHeaderValue("audio/wav"),
            ".webm" => new MediaTypeHeaderValue("audio/webm"),
            ".ogg" => new MediaTypeHeaderValue("audio/ogg"),
            _ => new MediaTypeHeaderValue("application/octet-stream")
        };
    }

    public async Task<Stream> TextToSpeechAsync(string text, double speed = 1.0)
    {
        var apiKey = _configuration["ElevenLabs:ApiKey"];
        if (string.IsNullOrWhiteSpace(apiKey))
        {
            throw new Exception("ElevenLabs API key is missing.");
        }

        var voiceId = _configuration["ElevenLabs:VoiceId"] ?? "21m00Tcm4TlvDq8ikWAM";
        var modelId = _configuration["ElevenLabs:ModelId"] ?? "eleven_multilingual_v2";

        var request = new
        {
            text = text,
            model_id = modelId,
            output_format = "mp3_44100_128",
            voice_settings = new
            {
                stability = 0.5,
                similarity_boost = 0.75,
                style = 0.15,
                use_speaker_boost = true,
                speed = speed
            }
        };

        var content = new StringContent(JsonSerializer.Serialize(request), Encoding.UTF8, "application/json");
        _httpClient.DefaultRequestHeaders.Clear();
        _httpClient.DefaultRequestHeaders.Add("xi-api-key", apiKey);
        _httpClient.DefaultRequestHeaders.Accept.Add(new MediaTypeWithQualityHeaderValue("audio/mpeg"));

        var response = await _httpClient.PostAsync($"https://api.elevenlabs.io/v1/text-to-speech/{voiceId}", content);
        if (!response.IsSuccessStatusCode)
        {
            var errorBody = await response.Content.ReadAsStringAsync();
            throw new Exception($"Text to speech failed ({(int)response.StatusCode}): {errorBody}");
        }

        // Copy to MemoryStream to avoid issues with disposed network stream
        var ms = new MemoryStream();
        await response.Content.CopyToAsync(ms);
        ms.Position = 0;
        return ms;
    }
}

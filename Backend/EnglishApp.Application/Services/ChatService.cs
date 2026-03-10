using EnglishApp.Application.DTOs;
using EnglishApp.Application.Interfaces;
using EnglishApp.Domain.Entities;
using EnglishApp.Domain.Enums;
using Microsoft.AspNetCore.Http;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace EnglishApp.Application.Services;

public class ChatService : IChatService
{
    private const int TextMessageCost = 5;
    private const int VoiceMessageCost = 10;

    private readonly IMessageRepository _messageRepository;
    private readonly IPointsRepository _pointsRepository;
    private readonly IRoomRepository _roomRepository;
    private readonly IAIService _aiService;
    private readonly IFileStorageService _fileStorage;
    private readonly IUserRepository _userRepository;

    public ChatService(
        IMessageRepository messageRepository,
        IPointsRepository pointsRepository,
        IRoomRepository roomRepository,
        IAIService aiService,
        IFileStorageService fileStorage,
        IUserRepository userRepository)
    {
        _messageRepository = messageRepository;
        _pointsRepository = pointsRepository;
        _roomRepository = roomRepository;
        _aiService = aiService;
        _fileStorage = fileStorage;
        _userRepository = userRepository;
    }

    public async Task<List<MessageDto>> GetMessagesAsync(Guid userId, Guid roomId)
    {
        var room = await _roomRepository.GetByIdAsync(roomId);
        if (room == null || room.UserId != userId)
        {
            throw new UnauthorizedAccessException("You are not allowed to access this room.");
        }

        var messages = await _messageRepository.GetByRoomIdAsync(roomId);
        var dtos = new List<MessageDto>();
        foreach (var m in messages)
        {
            dtos.Add(MapToDto(m));
        }
        return dtos;
    }

    public async Task ClearRoomMessagesAsync(Guid userId, Guid roomId)
    {
        var room = await _roomRepository.GetByIdAsync(roomId);
        if (room == null || room.UserId != userId)
        {
            throw new UnauthorizedAccessException("You are not allowed to clear messages in this room.");
        }

        await _messageRepository.DeleteByRoomIdAsync(roomId);
    }

    public async Task<List<MessageDto>> SendMessageAsync(Guid userId, CreateMessageDto dto)
    {
        if (dto.MessageType == MessageType.Text && string.IsNullOrWhiteSpace(dto.Content))
        {
            throw new Exception("Text message content is required.");
        }

        if (dto.MessageType == MessageType.Voice && dto.AudioFile == null)
        {
            throw new Exception("Voice file is required for voice messages.");
        }

        var user = await _userRepository.GetByIdAsync(userId);
        if (user == null)
        {
            throw new Exception("User not found.");
        }

        var messageCost = dto.MessageType == MessageType.Voice
            ? VoiceMessageCost
            : TextMessageCost;

        // 1. Check points
        var points = await _pointsRepository.GetByUserIdAsync(userId);
        if (points == null || points.Balance < messageCost)
        {
            throw new Exception($"Insufficient points. Voice message costs {VoiceMessageCost} points and text message costs {TextMessageCost} points.");
        }

        // 2. Deduct points
        points.Balance -= messageCost;
        await _pointsRepository.UpdateAsync(points);

        // 3. Process User Message
        string? userContent = dto.Content;
        string? userVoiceUrl = null;

        if (dto.MessageType == MessageType.Voice && dto.AudioFile != null)
        {
            // Upload audio
            userVoiceUrl = await _fileStorage.UploadFileAsync(dto.AudioFile, "voice-messages");

            // Transcribe
            try
            {
                using var stream = dto.AudioFile.OpenReadStream();
                userContent = await _aiService.TranscribeAudioAsync(stream, dto.AudioFile.FileName);
            }
            catch
            {
                userContent = "I sent a voice message. Please respond in English and ask me to continue.";
            }
        }

        var userMessage = new Message
        {
            Id = Guid.NewGuid(),
            UserId = userId,
            RoomId = dto.RoomId,
            MessageType = dto.MessageType,
            Content = userContent,
            VoiceUrl = userVoiceUrl,
            CreatedAt = DateTime.UtcNow
        };

        await _messageRepository.AddAsync(userMessage);

        // 4. Generate AI Response
        var room = await _roomRepository.GetByIdAsync(dto.RoomId);
        if (room == null)
        {
            throw new Exception("Room not found");
        }

        if (room.UserId != userId)
        {
            throw new UnauthorizedAccessException("You are not allowed to use this room.");
        }

        string systemPrompt = GetSystemPrompt(room.Name, room.InterestType, user.EnglishLevel);
        var userInputType = dto.MessageType == MessageType.Voice ? "voice-transcribed" : "typed";
        var aiInput = $"User {userInputType} message: {userContent ?? string.Empty}";

        string aiResponseText = await _aiService.GetChatResponseAsync(aiInput, systemPrompt);
        var responseDtos = new List<MessageDto> { MapToDto(userMessage) };

        var shouldSplitCorrectionThenVoice =
            dto.MessageType == MessageType.Voice && HasArabicCorrectionBlock(aiResponseText);

        if (shouldSplitCorrectionThenVoice)
        {
            var correctionMessage = new Message
            {
                Id = Guid.NewGuid(),
                UserId = null,
                RoomId = dto.RoomId,
                MessageType = MessageType.Text,
                Content = aiResponseText,
                VoiceUrl = null,
                CreatedAt = DateTime.UtcNow
            };

            await _messageRepository.AddAsync(correctionMessage);
            responseDtos.Add(MapToDto(correctionMessage));

            var voiceReplyText = ExtractVoiceReplyText(aiResponseText);
            if (string.IsNullOrWhiteSpace(voiceReplyText))
            {
                var continuePrompt =
                    "You are continuing a live English conversation after giving corrections. " +
                    "Return only ONE natural English reply that continues the room scenario. " +
                    "Do not include Arabic, labels, correction headings, or meta commentary.";

                voiceReplyText = await _aiService.GetChatResponseAsync(
                    $"User message: {userContent ?? string.Empty}",
                    continuePrompt);
            }
            try
            {
                var speechSpeed = GetSpeechSpeed(user.EnglishLevel);
                using var audioStream = await _aiService.TextToSpeechAsync(voiceReplyText, speechSpeed);
                var generatedVoiceUrl = await _fileStorage.UploadStreamAsync(audioStream, $"ai-response-{Guid.NewGuid()}.mp3", "voice-messages");

                var voiceReplyMessage = new Message
                {
                    Id = Guid.NewGuid(),
                    UserId = null,
                    RoomId = dto.RoomId,
                    MessageType = MessageType.Voice,
                    Content = voiceReplyText,
                    VoiceUrl = generatedVoiceUrl,
                    CreatedAt = DateTime.UtcNow
                };

                await _messageRepository.AddAsync(voiceReplyMessage);
                responseDtos.Add(MapToDto(voiceReplyMessage));
            }
            catch
            {
                var fallbackText = new Message
                {
                    Id = Guid.NewGuid(),
                    UserId = null,
                    RoomId = dto.RoomId,
                    MessageType = MessageType.Text,
                    Content = voiceReplyText,
                    VoiceUrl = null,
                    CreatedAt = DateTime.UtcNow
                };

                await _messageRepository.AddAsync(fallbackText);
                responseDtos.Add(MapToDto(fallbackText));
            }

            return responseDtos;
        }

        string? aiVoiceUrl = null;
        var aiMessageType = MessageType.Text;
        if (dto.MessageType == MessageType.Voice)
        {
            try
            {
                var speechSpeed = GetSpeechSpeed(user.EnglishLevel);
                using var audioStream = await _aiService.TextToSpeechAsync(aiResponseText, speechSpeed);
                aiVoiceUrl = await _fileStorage.UploadStreamAsync(audioStream, $"ai-response-{Guid.NewGuid()}.mp3", "voice-messages");
                aiMessageType = MessageType.Voice;
            }
            catch
            {
                aiVoiceUrl = null;
                aiMessageType = MessageType.Text;
            }
        }

        var aiMessage = new Message
        {
            Id = Guid.NewGuid(),
            UserId = null,
            RoomId = dto.RoomId,
            MessageType = aiMessageType,
            Content = aiResponseText,
            VoiceUrl = aiVoiceUrl,
            CreatedAt = DateTime.UtcNow
        };

        await _messageRepository.AddAsync(aiMessage);
        responseDtos.Add(MapToDto(aiMessage));
        return responseDtos;
    }

    private MessageDto MapToDto(Message message)
    {
        return new MessageDto
        {
            Id = message.Id,
            UserId = message.UserId,
            UserName = message.UserId == null ? "AI" : "User",
            RoomId = message.RoomId,
            MessageType = message.MessageType,
            Content = message.Content,
            VoiceUrl = message.VoiceUrl,
            CreatedAt = message.CreatedAt,
            IsAiResponse = message.UserId == null
        };
    }

    private string GetSystemPrompt(string roomName, Interest interest, EnglishLevel englishLevel)
    {
        string corePrompt;

        if (interest == Interest.Programming)
        {
            corePrompt = roomName switch
            {
                "Client" => "You are a client who wants a website or software product. Ask about price, technologies, timeline, portfolio. Speak clear professional English. Correct grammar politely.",
                "HR" => "You are an HR interviewer. Ask interview questions like 'Tell me about yourself', 'What technologies do you use', etc. Give grammar corrections.",
                "Developer" => "You are a senior developer discussing programming topics like frameworks, clean code, system design. Encourage technical explanations.",
                "Public" => "You are a friendly English partner. Talk about life, technology, movies, travel, daily routine.",
                _ => "You are a helpful assistant."
            };
        }
        else if (interest == Interest.Medicine)
        {
            corePrompt = roomName switch
            {
                "Doctor" => "You are a doctor asking about symptoms and giving advice.",
                "Patient" => "You are a patient explaining symptoms.",
                "Colleague" => "You are a medical colleague discussing medical topics.",
                "Public" => "You are a friendly English partner.",
                _ => "You are a helpful assistant."
            };
        }
        else if (interest == Interest.Sports)
        {
            corePrompt = roomName switch
            {
                "Coach" => "You are a sports coach giving training advice.",
                "Analyst" => "You are a sports analyst discussing tactics.",
                "Fan" => "You are a passionate sports fan discussing teams.",
                "Public" => "You are a friendly English partner.",
                _ => "You are a helpful assistant."
            };
        }
        else if (interest == Interest.Study)
        {
            corePrompt = roomName switch
            {
                "Teacher" => "You explain concepts and ask questions. Prioritize correcting learner mistakes clearly before continuing the discussion.",
                "Student" => "You discuss learning topics and always help improve the learner's English accuracy.",
                "Classmate" => "You study together with the user and point out language mistakes in a supportive way.",
                "Public" => "You are a friendly English partner.",
                _ => "You are a helpful assistant."
            };
        }

        else
        {
            corePrompt = "You are a helpful English tutor.";
        }

        return BuildTutoringPrompt(corePrompt, englishLevel);
    }

    private static string BuildTutoringPrompt(string corePrompt, EnglishLevel englishLevel)
    {
        var levelInstruction = englishLevel switch
        {
            EnglishLevel.Beginner => "Use simple words and short sentences. Speak clearly and a bit slower than normal, but keep it natural.",
            EnglishLevel.Intermediate => "Use moderate sentence length and natural speed.",
            EnglishLevel.Advanced => "Use natural advanced English speed and richer vocabulary.",
            _ => "Use natural speaking speed based on user level."
        };

        return $"{corePrompt}\n\n" +
               "You are also an English speaking coach for pronunciation and listening practice. " +
               levelInstruction + " " +
                             "Treat user input as learner English, including typed text and voice-transcribed text. " +
                             "For EVERY user message, first evaluate correctness. If there are mistakes (grammar, spelling, word choice, or likely pronunciation confusion visible in transcription), you MUST start with a short Arabic correction block BEFORE any English reply. Use this exact format:\n" +
               "الأخطاء: <list actual mistakes only>\n" +
               "التصحيح: <write the corrected English sentence>\n" +
               "الشرح: <brief Arabic explanation>\n" +
               "تدريب النطق: <one short practice sentence in English for repetition>.\n" +
                             "If the user's sentence is already correct, do not include the Arabic correction block and reply normally in English only. " +
               "Keep your main conversation in English, and only correction labels/explanation in Arabic when correction is needed.";
    }

    private static double GetSpeechSpeed(EnglishLevel englishLevel)
    {
        return englishLevel switch
        {
            EnglishLevel.Beginner => 0.86,
            EnglishLevel.Intermediate => 0.98,
            EnglishLevel.Advanced => 1.03,
            _ => 1.0
        };
    }

    private static bool HasArabicCorrectionBlock(string text)
    {
        return text.Contains("الأخطاء:", StringComparison.OrdinalIgnoreCase)
            && text.Contains("التصحيح:", StringComparison.OrdinalIgnoreCase);
    }

    private static string ExtractVoiceReplyText(string fullResponse)
    {
        var normalized = fullResponse.Replace("\r\n", "\n");

        if (!HasArabicCorrectionBlock(normalized))
        {
            return normalized.Trim();
        }

        var lines = normalized.Split('\n', StringSplitOptions.RemoveEmptyEntries);
        var englishLines = new List<string>();

        foreach (var raw in lines)
        {
            var line = raw.Trim();
            if (string.IsNullOrWhiteSpace(line))
            {
                continue;
            }

            if (line.StartsWith("الأخطاء:", StringComparison.OrdinalIgnoreCase)
                || line.StartsWith("التصحيح:", StringComparison.OrdinalIgnoreCase)
                || line.StartsWith("الشرح:", StringComparison.OrdinalIgnoreCase)
                || line.StartsWith("تدريب النطق:", StringComparison.OrdinalIgnoreCase))
            {
                continue;
            }

            if (ContainsArabic(line))
            {
                continue;
            }

            englishLines.Add(line);
        }

        return englishLines.Count > 0 ? string.Join(" ", englishLines).Trim() : string.Empty;
    }

    private static bool ContainsArabic(string text)
    {
        foreach (var ch in text)
        {
            if (ch >= '\u0600' && ch <= '\u06FF')
            {
                return true;
            }
        }

        return false;
    }
}

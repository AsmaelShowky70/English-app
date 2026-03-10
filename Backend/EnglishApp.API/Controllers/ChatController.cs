using EnglishApp.Application.DTOs;
using EnglishApp.Application.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System;
using System.Security.Claims;
using System.Threading.Tasks;

namespace EnglishApp.API.Controllers;

[Authorize]
[ApiController]
[Route("api/[controller]")]
public class ChatController : ControllerBase
{
    private readonly IChatService _chatService;
    private readonly IRoomRepository _roomRepository;

    public ChatController(IChatService chatService, IRoomRepository roomRepository)
    {
        _chatService = chatService;
        _roomRepository = roomRepository;
    }

    [HttpGet("rooms")]
    public async Task<IActionResult> GetRooms()
    {
        var userIdStr = User.FindFirst(ClaimTypes.NameIdentifier)?.Value ?? User.FindFirst("sub")?.Value;
        if (userIdStr == null) return Unauthorized();

        var userId = Guid.Parse(userIdStr);
        var rooms = await _roomRepository.GetRoomsByUserIdAsync(userId);
        return Ok(rooms);
    }

    [HttpGet("rooms/{roomId}/messages")]
    public async Task<IActionResult> GetMessages(Guid roomId)
    {
        var userIdStr = User.FindFirst(ClaimTypes.NameIdentifier)?.Value ?? User.FindFirst("sub")?.Value;
        if (userIdStr == null) return Unauthorized();

        var userId = Guid.Parse(userIdStr);

        try
        {
            var messages = await _chatService.GetMessagesAsync(userId, roomId);
            return Ok(messages);
        }
        catch (UnauthorizedAccessException ex)
        {
            return StatusCode(403, new { message = ex.Message });
        }
    }

    [HttpPost("messages")]
    public async Task<IActionResult> SendMessage([FromForm] CreateMessageDto dto)
    {
        try
        {
            var userIdStr = User.FindFirst(ClaimTypes.NameIdentifier)?.Value ?? User.FindFirst("sub")?.Value;
            if (userIdStr == null) return Unauthorized();

            var userId = Guid.Parse(userIdStr);
            var messages = await _chatService.SendMessageAsync(userId, dto);
            return Ok(messages);
        }
        catch (Exception ex)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    [HttpDelete("rooms/{roomId}/messages")]
    public async Task<IActionResult> ClearMessages(Guid roomId)
    {
        try
        {
            var userIdStr = User.FindFirst(ClaimTypes.NameIdentifier)?.Value ?? User.FindFirst("sub")?.Value;
            if (userIdStr == null) return Unauthorized();

            var userId = Guid.Parse(userIdStr);
            await _chatService.ClearRoomMessagesAsync(userId, roomId);
            return Ok(new { message = "Room messages cleared successfully." });
        }
        catch (UnauthorizedAccessException ex)
        {
            return StatusCode(403, new { message = ex.Message });
        }
        catch (Exception ex)
        {
            return BadRequest(new { message = ex.Message });
        }
    }
}

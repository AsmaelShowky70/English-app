# English Practice AI

AI-powered mobile application for practicing English through realistic role-play conversations (text and voice), with a points economy and rewarded ads.

## Live Deployment

- Production API Base URL: `https://englishpractice.runasp.net/api`

## Key Features

- JWT Authentication
  - Register, login, persistent session, logout

- Smart AI Conversation
  - Interest-based rooms (Programming, Medicine, Sports, Study)
  - AI role simulation (HR, Client, Doctor, Coach, etc.)
  - Text and voice messaging support

- Voice Pipeline
  - User voice upload to backend
  - Speech-to-text (Whisper)
  - AI response generation
  - Text-to-speech audio response
  - In-chat playback controls with progress state

- Learning-Focused Corrections
  - If the learner message has mistakes, AI returns Arabic correction block before continuing
  - If the learner message is correct, AI continues normally

- Points System
  - Text message cost: 5 points
  - Voice message cost: 10 points
  - Points can be recharged via rewarded ads

- Conversation Reset
  - Floating action button in chat to clear room messages and start a new AI conversation

## Tech Stack

- Frontend: Flutter
- Backend: ASP.NET Core Web API (.NET 10)
- Architecture: Clean Architecture
- Database: Microsoft SQL Server (Entity Framework Core, Code First)
- Authentication: JWT Bearer
- AI Services: OpenAI (chat + transcription), ElevenLabs (TTS)
- Ads: Google AdMob Rewarded Ads

## Project Structure

```text
EnglishApp/
  Backend/
    EnglishApp.API/             # Controllers, Program.cs, appsettings
    EnglishApp.Application/     # DTOs, interfaces, application services
    EnglishApp.Domain/          # Entities and enums
    EnglishApp.Infrastructure/  # EF Core, repositories, external services, migrations

  Frontend/
    english_app/
      lib/
        core/                   # constants/theme/utils
        data/                   # remote data sources
        presentation/screens/   # login/register/rooms/chat/profile/store
```

## Local Development

### Prerequisites

- .NET SDK 10.x
- Flutter SDK
- SQL Server (LocalDB or full SQL Server)
- Android emulator/device or iOS simulator/device

### 1) Backend Setup

Go to backend folder:

```bash
cd Backend
```

Update configuration in `Backend/EnglishApp.API/appsettings.json`:

- `ConnectionStrings:DefaultConnection`
- `Jwt` settings
- `OpenAI:ApiKey`
- `ElevenLabs:ApiKey`

Apply migrations:

```bash
dotnet ef database update --project EnglishApp.Infrastructure --startup-project EnglishApp.API
```

Run API:

```bash
cd EnglishApp.API
dotnet run
```

### 2) Frontend Setup

Go to Flutter app folder:

```bash
cd Frontend/english_app
flutter pub get
```

Run app (uses production API by default from `ApiConstants`):

```bash
flutter run
```

Override API base URL for local backend (optional):

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.6:5247/api
```

## Deployment Notes (MonsterASP / runasp.net)

1. Publish and deploy backend to IIS hosting.
2. Configure production connection string in host settings or appsettings.
3. Run EF migration against production SQL Server.
4. Build frontend with production API base URL.

Recommended security practice:

- Do not commit secrets (API keys, passwords, tokens) to GitHub.
- Store secrets in hosting environment variables or secure configuration.

## API Highlights

- Auth
  - `POST /api/auth/register`
  - `POST /api/auth/login`

- Chat
  - `GET /api/chat/rooms`
  - `GET /api/chat/rooms/{roomId}/messages`
  - `POST /api/chat/messages`
  - `DELETE /api/chat/rooms/{roomId}/messages` (reset conversation)

- Points / Ads
  - `GET /api/points`
  - `POST /api/ads/reward`

## Quality Checks

Frontend:

```bash
flutter analyze
```

Backend:

```bash
dotnet build Backend/EnglishApp.slnx
```

## Roadmap Ideas

- Refresh token flow and token-expiry auto handling
- Rich chat history filters and export
- Room-level analytics for learning progress
- Admin dashboard for moderation and metrics

## License

This project is currently private/internal. Add a license file before public open-source distribution.

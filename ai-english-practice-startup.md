# AI English Practice Startup Application

## Mission

Build a scalable AI-powered mobile application where users practice English through realistic role-play conversations.

The application simulates real-world scenarios depending on user interests.

The AI will act as different roles (HR, client, doctor, coach, etc).

The goal is to improve speaking and writing skills through natural conversations.

---

# Technology Stack

Frontend:
Flutter

Backend:
ASP.NET Core Web API (.NET 8)

Database:
PostgreSQL

ORM:
Entity Framework Core (Code First)

Authentication:
JWT Authentication

AI Services:

Chat Model:
OpenAI GPT-4o-mini

Speech To Text:
OpenAI Whisper

Text To Speech:
ElevenLabs

Ads:
Google AdMob (Reward Ads)



Architecture Style:

Clean Architecture

Layers:

Controllers
Services
Repositories
AI Services
Payment Services

---

# Environment Configuration

Create environment variables.

IMPORTANT

المكان التالي ضع فيه مفاتيح الذكاء الصناعي
OPENAI_API_KEY=your_openai_api_key_here
ELEVENLABS_API_KEY=your_elevenlabs_api_key_here

# Speech To Text Integration (Whisper)

Use OpenAI Whisper API to convert user voice messages into text.

Whisper will process audio files uploaded by the user.

Supported formats:

mp3  
wav  
m4a  
webm

Maximum audio length: 60 seconds per message.

---

## Whisper API Configuration

Whisper uses the same OpenAI API key.

المكان التالي ضع فيه مفتاح OpenAI الذي سيستخدم مع Whisper و GPT
OPENAI_API_KEY=your_openai_api_key_here

---

## Whisper Processing Flow

User sends voice message from Flutter.

Flutter uploads audio file to ASP.NET backend.

Backend sends audio to OpenAI Whisper API.

Whisper converts audio → text.

Text is then sent to GPT-4o-mini for generating the AI reply.

AI reply can then be converted to voice using ElevenLabs.

---

## Example Whisper API Request (ASP.NET)

The backend service should call OpenAI API using HTTP request.

Endpoint:

https://api.openai.com/v1/audio/transcriptions

Model:

whisper-1

---

## Expected Backend Service

Create a service called:

SpeechToTextService

Responsibilities:

Upload audio file
Send request to Whisper
Receive transcription text
Return text to ChatService

---

## Voice Conversation Flow

Full voice conversation pipeline:

User voice
→ Upload audio
→ Whisper (speech to text)
→ GPT-4o-mini (AI response)
→ ElevenLabs (text to speech)
→ Voice reply to user
Flutter App
   ↓
Upload Voice
   ↓
ASP.NET API
   ↓
Whisper (Speech → Text)
   ↓
GPT-4o mini
   ↓
AI Response
   ↓
ElevenLabs
   ↓
Voice Reply
   ↓
Flutter
max 30 seconds
---

# Ads Configuration

Google AdMob

المكان التالي ضع بيانات الإعلانات


ADMOB_APP_ID=ضع هنا App ID
ADMOB_REWARDED_AD_ID=ضع هنا Reward Ad ID


---

# Application Flow

1 User registers

2 User takes a small test

The test determines:

English Level

Beginner
Intermediate
Advanced

User Interest

Programming
Medicine
Sports
Study

3 The system creates chat rooms automatically based on interest.

---

# Chat System

Chat similar to WhatsApp.

Supported Messages

Text Messages
Voice Messages

Rules:

If user sends text
AI replies text

If user sends voice
AI replies voice

---

# Voice Message Processing

User voice
→ Upload audio

Backend flow

Audio
→ OpenAI Whisper
→ Text

Text
→ GPT-4o-mini
→ AI response

Response
→ ElevenLabs
→ Voice

Voice returned to Flutter app

---

# Points System

Each new user receives

50 Points

Each message costs

5 Points

Before sending message:

Check points balance.

If balance < 5

User must earn or buy points.

---

# Earn Points

Reward Ads

User watches advertisement

Reward:

Random number between

1 and 10 points.

---




# Interest Based Rooms

Each interest generates 4 rooms.

---

# Programming Rooms

Client
HR
Developer
Public

---

## Client Prompt

You are a client who wants a website or software product.

Ask the user about:

price
technologies
timeline
portfolio

Speak clear professional English.

Correct grammar politely.

---

## HR Prompt

You are an HR interviewer.

Ask interview questions.

Examples:

Tell me about yourself
What technologies do you use
Describe your projects
What are your strengths

Give grammar corrections.

---

## Developer Prompt

You are a senior developer discussing programming topics.

Ask about:

frameworks
clean code
system design
new technologies

Encourage technical explanations.

---

## Public Prompt

Friendly English partner.

Talk about:

life
technology
movies
travel
daily routine

---

# Medicine Rooms

Doctor
Patient
Colleague
Public

---

Doctor Prompt

You are a doctor asking about symptoms and giving advice.

---

Patient Prompt

You are a patient explaining symptoms.

---

Colleague Prompt

You are a medical colleague discussing medical topics.

---

# Sports Rooms

Coach
Analyst
Fan
Public

---

Coach Prompt

You are a sports coach giving training advice.

---

Analyst Prompt

You are a sports analyst discussing tactics.

---

Fan Prompt

You are a passionate sports fan discussing teams.

---

# Study Rooms

Teacher
Student
Classmate
Public

---

Teacher Prompt

You explain concepts and ask questions.

---

Student Prompt

You discuss learning topics.

---

Classmate Prompt

You study together with the user.

---

# Database Design (Entity Framework Core)

Use Code First approach.

Create DbContext.

---

## Users Table

Id
Name
Email
PasswordHash
EnglishLevel
Interest
CreatedAt

---

## Points Table

Id
UserId
Balance

---

## Rooms Table

Id
Name
InterestType

---

## Messages Table

Id
UserId
RoomId
MessageType
Content
VoiceUrl
CreatedAt

---

## Payments Table

Id
UserId
Amount
PointsAdded
PaymentMethod
Status
CreatedAt

---

## AdsRewards Table

Id
UserId
PointsReceived
CreatedAt

---

# EF Core Requirements

Use:

Migrations

Commands:


dotnet ef migrations add InitialCreate
dotnet ef database update


---

# Flutter UI Design

Design modern mobile UI.

Screens:

Splash Screen

Login Screen

Register Screen

English Level Test

Interest Selection

Chat Rooms Screen

Chat Screen

Profile Screen

Points Store Screen

Leaderboard Screen

---

# Chat UI

Similar to WhatsApp.

Features:

message bubbles
voice message player
send voice button
typing indicator
message timestamps

---

# Cost Optimization for AI

Reduce costs using:

Short prompts

Context trimming

Limit message history

Cache common responses

---

# Security

Use:

JWT authentication

Password hashing

Input validation

Rate limiting

Protect AI endpoints

---

# Admin Dashboard

Admin features:

View users
View revenue
View AI usage
Adjust points pricing
View ads rewards

---

# Deliverables

Flutter mobile app

ASP.NET Core Web API

local database sql server name ((localdb)\MSSQLLocalDB)

Entity Framework Core models

AI integration services

Payment integrations

Reward ads integration

Voice and text chat system

---

# Final Goal

Create a scalable AI-powered language learning platform where users practice English in realistic professional scenarios.




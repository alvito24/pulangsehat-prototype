# PulangSehat – Your Recovery Buddy

A Flutter mobile health (mHealth) application for post-hospitalization care, helping patients manage their medication schedules and enabling caregivers to monitor their loved ones remotely.

![Flutter](https://img.shields.io/badge/Flutter-3.9+-02569B?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-3.0+-0175C2?logo=dart)
![License](https://img.shields.io/badge/License-MIT-green)

## 📱 Features

### Patient Mode
- **Scan Prescription**: AI-powered OCR to extract medication details from prescriptions
- **Medication Schedule**: Automated medication reminders with time windows
- **Medication Adherence**: Log medications as taken/skipped with caregiver notifications
- **AI Chatbot**: RAG-powered health consultation with medication interaction awareness
- **Health Articles**: AI-generated personalized health articles

### Caregiver Mode
- **Patient Monitoring**: Real-time dashboard showing patient medication status
- **Activity Timeline**: Live medication events and health activities
- **Manual Reminders**: Send custom reminders to patients via WebSocket
- **Health Reports**: Monthly adherence statistics with PDF export
- **Patient Linking**: QR/pairing code to connect with patients

### Shared Features
- **Monthly Reports**: Adherence charts, streak tracking, PDF export & sharing
- **Push Notifications**: Local notifications for medication reminders
- **Real-time Updates**: WebSocket-based live data synchronization
- **Profile Management**: Profile editing with image upload
- **Health Articles**: Browse, read, and share curated health content

## 🎨 Design System

| Element | Value |
|---------|-------|
| Primary Color | `#7E0B48` |
| Secondary | `#F4D6E4` |
| Accent | `#4A0629` |
| Font | Plus Jakarta Sans |
| Corner Radius | 12-16px |

> Designed with elderly-friendly principles: large buttons, high contrast, and clear typography.

## 🚀 Getting Started

### Prerequisites
- Flutter SDK 3.9+
- Dart 3.0+
- Android Studio / VS Code
- Android SDK (emulator or physical device)
- **Backend API running** (see `pulangsehat-api/README.md`)

### Installation

```bash
# Navigate to project directory
cd pulangsehatprototype

# Install dependencies
flutter pub get

# Configure environment
cp .env.example .env
# Edit .env with your API URL

# Run the app
flutter run
```

### Environment Configuration

For **Android emulator** connecting to local backend:
```
API_BASE_URL=http://10.0.2.2:8001
SOCKET_URL=ws://10.0.2.2:8001
```

For **physical device** on same network:
```
API_BASE_URL=http://<your-ip>:8001
SOCKET_URL=ws://<your-ip>:8001
```

## 📂 Project Structure

```
lib/
├── main.dart                 # App entry point
├── core/
│   ├── theme.dart            # Design system (AppColors, AppTheme)
│   └── config/
│       └── env_config.dart   # Environment variable access
├── models/                   # Data models (17 models)
│   ├── user.dart
│   ├── medication_model.dart
│   ├── dashboard_model.dart
│   ├── article_model.dart
│   └── ...
├── providers/                # State management (Provider)
│   ├── auth_provider.dart    # Authentication state
│   ├── consultation_provider.dart  # AI chat via WebSocket
│   └── article_provider.dart # Health articles
├── services/
│   ├── api/
│   │   ├── api_client.dart       # HTTP client with auth
│   │   ├── auth_service.dart     # Login/register API
│   │   └── api_exceptions.dart   # Error handling
│   ├── notification_service.dart # WebSocket + local notifications
│   ├── medication_service.dart   # Medication API
│   ├── user_service.dart         # User/profile API
│   └── pdf_service.dart          # PDF generation & sharing
├── screens/
│   ├── onboarding/           # Splash, Login, Register
│   ├── patient/              # Patient dashboard, scan, medication
│   ├── caregiver/            # Caregiver dashboard, patient status
│   ├── chat/                 # AI Consultation
│   ├── articles/             # Health articles
│   ├── report/               # Medical reports
│   └── profile/              # User profile
├── widgets/                  # 27 reusable components
└── utils/                    # Auth utilities
```

## 🛠️ Tech Stack

- **Framework**: Flutter 3.9+
- **State Management**: Provider (4 providers)
- **HTTP**: `http` package with custom `ApiClient`
- **WebSocket**: `socket_io_client`
- **Notifications**: `flutter_local_notifications`
- **Secure Storage**: `flutter_secure_storage`
- **Charts**: `fl_chart`
- **PDF**: `pdf` + `share_plus`
- **Fonts**: Google Fonts (Plus Jakarta Sans)
- **Design**: Material Design 3

## 📋 User Flows

1. **Authentication**: Splash → Login/Register → Home
2. **Scan to Plan**: Camera → AI OCR Processing → Validation → Save Medication
3. **Medication Adherence**: Dashboard → Schedule → Log Status → Caregiver Notified
4. **Caregiver Monitoring**: Dashboard → Patient Status → Health Reports
5. **AI Consultation**: Chat → RAG-powered Response with Safety Warnings
6. **Reports**: Monthly Report → Chart View → PDF Export → Share

## ⚠️ Backend Required

This app connects to the **PulangSehat API** backend. Features require a running backend:
- ✅ Real API authentication (JWT)
- ✅ Real AI consultation (Gemini/OpenRouter via RAG)
- ✅ Real OCR prescription scanning
- ✅ Real-time WebSocket notifications
- ✅ PDF report generation

See `pulangsehat-api/README.md` for backend setup instructions.

## 📄 License

This project is licensed under the MIT License.

---

<p align="center">
  Made with ❤️ for the Sandwich Generation
</p>

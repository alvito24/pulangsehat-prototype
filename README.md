# PulangSehat – Your Recovery Buddy

A Flutter mobile health (mHealth) prototype application for post-hospitalization care, helping patients manage their medication schedules and enabling caregivers to monitor their loved ones remotely.

![Flutter](https://img.shields.io/badge/Flutter-3.9+-02569B?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-3.0+-0175C2?logo=dart)
![License](https://img.shields.io/badge/License-MIT-green)

## 📱 Features

### Patient Mode
- **Scan Prescription**: Simulate scanning prescriptions with AI-powered OCR
- **Medication Schedule**: Track daily medication times and dosages
- **Medication Adherence**: Mark medications as taken with visual feedback
- **AI Chatbot**: Get personalized health advice based on medical history

### Caregiver Mode
- **Patient Monitoring**: Real-time dashboard showing patient status
- **Activity Timeline**: Track medication events and health activities
- **Escalation Alerts**: Receive alerts when medications are missed
- **Quick Contact**: One-tap calling for emergency situations

### Shared Features
- **Monthly Reports**: View adherence statistics and download PDF reports
- **Share Reports**: Send reports via WhatsApp or Email
- **Profile Management**: Manage account settings and preferences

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
- Android SDK or iOS Simulator

### Installation

```bash
# Clone the repository
git clone https://github.com/yourusername/pulangsehatprototype.git

# Navigate to project directory
cd pulangsehatprototype

# Install dependencies
flutter pub get

# Run the app
flutter run
```

## 📂 Project Structure

```
lib/
├── main.dart                 # App entry point
├── core/
│   └── theme.dart            # Theme configuration
├── models/                   # Data models
├── providers/
│   └── app_state.dart        # State management (Provider)
├── screens/
│   ├── onboarding/           # Splash, Login, Role Selection
│   ├── patient/              # Patient-specific screens
│   ├── caregiver/            # Caregiver-specific screens
│   ├── chat/                 # AI Chatbot
│   ├── report/               # Medical reports
│   └── profile/              # User profile
└── widgets/                  # Reusable components
```

## 📋 User Flows

1. **Onboarding**: Splash → Login (OTP) → Role Selection
2. **Scan to Plan**: Camera → AI Processing → Validation
3. **Medication Adherence**: Dashboard → Task Detail → Confirmation
4. **Caregiver Monitoring**: Dashboard → Alerts → Activity Log
5. **AI Chatbot**: Chat interface with contextual responses
6. **Reports**: Monthly report → PDF Preview → Share

## 🛠️ Tech Stack

- **Framework**: Flutter
- **State Management**: Provider
- **Fonts**: Google Fonts (Plus Jakarta Sans)
- **Design**: Material Design 3

## ⚠️ Note

This is a **prototype application** for demonstration purposes. All data is simulated:
- No real backend or API connections
- No actual AI/OCR processing
- No push notifications
- No PDF generation

## 📄 License

This project is licensed under the MIT License.

---

<p align="center">
  Made with ❤️ for the Sandwich Generation
</p>

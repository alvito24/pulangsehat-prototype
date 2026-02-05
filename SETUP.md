# Running the App

## Prerequisites
- Flutter SDK installed ([flutter.dev](https://flutter.dev))
- Xcode (for iOS, macOS only)
- Android Studio (for Android)

## Setup

```bash
# Install dependencies
flutter pub get

# Check if everything is set up
flutter doctor
```

## Run on Android Emulator

```bash
# List available Android emulators
flutter emulators

# Launch an emulator (replace with your emulator name)
flutter emulators --launch <emulator_id>

# Or open Android Studio > Device Manager > Start emulator

# Run the app
flutter run
```

## Run on iOS Simulator (macOS only)

```bash
# List available iOS simulators
xcrun simctl list devices

# Open iOS Simulator
open -a Simulator

# Run the app
flutter run
```

## Quick Commands

```bash
# Run on specific device
flutter run -d <device_id>

# Run in release mode
flutter run --release

# Hot reload: Press 'r' in terminal
# Hot restart: Press 'R' in terminal
# Quit: Press 'q' in terminal
```

## Troubleshooting

If you get errors, run:
```bash
flutter clean
flutter pub get
flutter doctor -v
```

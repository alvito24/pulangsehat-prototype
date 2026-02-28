# CI/CD Workflows

This directory contains GitHub Actions workflows for building and deploying the PulangSehat mobile app.

## Workflows

### 1. Android Deploy (`android-deploy.yml`)
Builds and deploys Android app to Firebase App Distribution.

**Triggers:**
- Push to `main` or `production` branches
- Manual workflow dispatch

**What it does:**
- Builds APK and App Bundle
- Runs tests
- Uploads to Firebase App Distribution
- Saves build artifacts

### 2. iOS Deploy (`ios-firebase-deploy.yml`)
Builds and deploys iOS app to Firebase App Distribution.

**Triggers:**
- Push to `main` or `production` branches
- Manual workflow dispatch

**What it does:**
- Builds IPA with code signing
- Runs tests
- Uploads to Firebase App Distribution
- Saves build artifacts

**Note:** Requires Apple Developer account and device UDIDs registered

### 3. iOS Build (`ios-build.yml`)
Builds iOS app without code signing (for testing build process).

**Triggers:**
- Push to `main` or `production` branches
- Manual workflow dispatch

**What it does:**
- Builds iOS app without codesigning
- Runs tests
- Saves build artifacts

## Required GitHub Secrets

### For Android Deployment:
- `API_BASE_URL` - Your API base URL
- `WS_BASE_URL` - Your WebSocket base URL
- `FIREBASE_APP_ID_ANDROID` - Firebase App ID for Android
- `FIREBASE_SERVICE_CREDENTIALS` - Firebase service account JSON (entire content)
- `GOOGLE_SERVICES_JSON` - Content of google-services.json file (entire JSON)

### For iOS Deployment (Firebase):
- `API_BASE_URL` - Your API base URL
- `WS_BASE_URL` - Your WebSocket base URL
- `GOOGLE_SERVICE_INFO_PLIST` - Content of GoogleService-Info.plist file (entire XML)
- `IOS_BUILD_CERTIFICATE_BASE64` - Base64 encoded .p12 certificate
- `IOS_P12_PASSWORD` - Password for .p12 certificate
- `IOS_PROVISIONING_PROFILE_BASE64` - Base64 encoded ad-hoc provisioning profile
- `IOS_KEYCHAIN_PASSWORD` - Temporary keychain password (any secure string)
- `FIREBASE_APP_ID_IOS` - Firebase App ID for iOS
- `FIREBASE_SERVICE_CREDENTIALS` - Firebase service account JSON (same as Android)

## Setup Instructions

### 1. Firebase App Distribution Setup

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project
3. Go to App Distribution
4. Register your Android/iOS apps
5. Get the App IDs from app settings

### 2. Create Firebase Service Account

1. Go to Project Settings > Service Accounts
2. Click "Generate New Private Key"
3. Save the JSON file
4. Copy the entire JSON content to `FIREBASE_SERVICE_CREDENTIALS` secret

### 3. Add GitHub Secrets

1. Go to your GitHub repository
2. Settings > Secrets and variables > Actions
3. Click "New repository secret"
4. Add each secret listed above

### 4. For iOS Code Signing (Optional)

To enable iOS deployment with code signing:

1. Export your certificate as .p12:
   ```bash
   # In Keychain Access, export certificate as .p12
   # Then convert to base64
   base64 -i certificate.p12 | pbcopy
   ```

2. Convert provisioning profile to base64:
   ```bash
   base64 -i profile.mobileprovision | pbcopy
   ```

3. Uncomment the `build-and-deploy-ios` job in `ios-build.yml`

4. Create `ExportOptions.plist` in `ios/` directory:
   ```xml
   <?xml version="1.0" encoding="UTF-8"?>
   <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
   <plist version="1.0">
   <dict>
       <key>method</key>
       <string>app-store</string>
       <key>teamID</key>
       <string>YOUR_TEAM_ID</string>
   </dict>
   </plist>
   ```

## Testing Workflows Locally

You can test the build process locally:

### Android:
```bash
cd pulangsehat-prototype
flutter pub get
flutter test
flutter build apk --release
flutter build appbundle --release
```

### iOS:
```bash
cd pulangsehat-prototype
flutter pub get
flutter test
cd ios && pod install && cd ..
flutter build ios --release --no-codesign
```

## Troubleshooting

### Android build fails
- Check Java version (should be 17)
- Verify Gradle configuration
- Check signing configuration in `android/app/build.gradle.kts`

### iOS build fails
- Verify CocoaPods installation
- Check Xcode version compatibility
- Verify provisioning profiles and certificates

### Firebase upload fails
- Verify Firebase App ID is correct
- Check service account has proper permissions
- Ensure testers group exists in Firebase

## Manual Deployment

To manually trigger a deployment:

1. Go to Actions tab in GitHub
2. Select the workflow (Android or iOS)
3. Click "Run workflow"
4. Select branch and click "Run workflow"

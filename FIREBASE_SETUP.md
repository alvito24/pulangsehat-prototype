# Firebase Setup Guide

## Prerequisites
- Firebase project created at [Firebase Console](https://console.firebase.google.com/)
- Android app registered in Firebase with package name: `com.example.pulangsehatprototype`

## Setup Steps

### 1. Download google-services.json

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project
3. Click on the gear icon ⚙️ > Project settings
4. Scroll down to "Your apps" section
5. Click on your Android app (or add one if not exists)
6. Download `google-services.json`
7. Place it in: `pulangsehat-prototype/android/app/google-services.json`

### 2. Verify Configuration

The following files have been configured with Firebase:

- ✅ `android/settings.gradle.kts` - Google services plugin added
- ✅ `android/app/build.gradle.kts` - Firebase dependencies added
- ✅ `android/.gitignore` - google-services.json excluded from git

### 3. Firebase Dependencies Added

```kotlin
// Firebase BoM (Bill of Materials)
implementation(platform("com.google.firebase:firebase-bom:34.9.0"))

// Firebase Analytics
implementation("com.google.firebase:firebase-analytics")

// Firebase App Distribution (for CI/CD)
implementation("com.google.firebase:firebase-appdistribution")
```

### 4. Test the Setup

```bash
cd pulangsehat-prototype
flutter clean
flutter pub get
cd android
./gradlew app:dependencies
```

Look for Firebase dependencies in the output.

### 5. Build the App

```bash
flutter build apk --release
```

If successful, Firebase is properly configured!

## For CI/CD (GitHub Actions)

### Required GitHub Secrets:

1. **FIREBASE_APP_ID_ANDROID**
   - Found in Firebase Console > Project Settings > Your apps
   - Format: `1:123456789:android:abcdef123456`

2. **FIREBASE_SERVICE_CREDENTIALS**
   - Go to Firebase Console > Project Settings > Service Accounts
   - Click "Generate New Private Key"
   - Copy the entire JSON content
   - Paste as GitHub secret (entire JSON, not base64)

3. **API_BASE_URL** and **WS_BASE_URL**
   - Your backend API URLs

### Add Secrets to GitHub:

1. Go to your repository on GitHub
2. Settings > Secrets and variables > Actions
3. Click "New repository secret"
4. Add each secret above

## Firebase App Distribution Setup

### 1. Enable App Distribution

1. Go to Firebase Console
2. Click "App Distribution" in the left menu
3. Click "Get started"

### 2. Create Tester Group

1. In App Distribution, go to "Testers & Groups"
2. Click "Add group"
3. Name it "testers" (must match workflow file)
4. Add tester emails

### 3. Test Manual Upload

```bash
# Install Firebase CLI
npm install -g firebase-tools

# Login
firebase login

# Upload APK
firebase appdistribution:distribute \
  build/app/outputs/flutter-apk/app-release.apk \
  --app YOUR_FIREBASE_APP_ID \
  --groups testers
```

## Troubleshooting

### Build fails with "google-services.json not found"
- Ensure the file is in `android/app/google-services.json`
- Check the package name matches: `com.example.pulangsehatprototype`

### CI/CD fails to upload to Firebase
- Verify `FIREBASE_APP_ID_ANDROID` is correct
- Check service account has "Firebase App Distribution Admin" role
- Ensure "testers" group exists in Firebase

### Gradle sync fails
- Run `flutter clean`
- Delete `android/.gradle` folder
- Run `flutter pub get`
- Try building again

## Additional Firebase Services

To add more Firebase services, update `android/app/build.gradle.kts`:

```kotlin
dependencies {
    // ... existing dependencies
    
    // Cloud Messaging (Push Notifications)
    implementation("com.google.firebase:firebase-messaging")
    
    // Cloud Firestore
    implementation("com.google.firebase:firebase-firestore")
    
    // Authentication
    implementation("com.google.firebase:firebase-auth")
    
    // Cloud Storage
    implementation("com.google.firebase:firebase-storage")
    
    // Crashlytics
    implementation("com.google.firebase:firebase-crashlytics")
}
```

Don't forget to add corresponding Flutter packages in `pubspec.yaml`!

## Security Notes

- ⚠️ **NEVER commit `google-services.json` to git** (already in .gitignore)
- ⚠️ Keep Firebase service account JSON secure
- ⚠️ Restrict API keys in Firebase Console for production
- ⚠️ Use different Firebase projects for dev/staging/production

## Next Steps

1. Download and place `google-services.json`
2. Test local build: `flutter build apk`
3. Set up GitHub secrets
4. Push to trigger CI/CD workflow
5. Check Firebase App Distribution for the build

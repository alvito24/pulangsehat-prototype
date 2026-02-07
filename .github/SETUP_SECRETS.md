# GitHub Secrets Setup Guide

This guide will help you set up all required GitHub secrets for CI/CD.

## Required Secrets

### 1. API_BASE_URL
Your backend API base URL.

**Example:** `https://api.pulangsehat.com`

### 2. WS_BASE_URL
Your WebSocket base URL.

**Example:** `wss://api.pulangsehat.com`

### 3. GOOGLE_SERVICES_JSON
The content of your `google-services.json` file from Firebase.

**How to get it:**
1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project
3. Click gear icon ⚙️ > Project Settings
4. Scroll to "Your apps" section
5. Click on your Android app (package: `com.example.pulangsehatprototype`)
6. Click "Download google-services.json"
7. Open the file and copy ALL content (entire JSON)

**Example format:**
```json
{
  "project_info": {
    "project_number": "123456789",
    "project_id": "your-project-id",
    "storage_bucket": "your-project-id.appspot.com"
  },
  "client": [
    {
      "client_info": {
        "mobilesdk_app_id": "1:123456789:android:abcdef",
        "android_client_info": {
          "package_name": "com.example.pulangsehatprototype"
        }
      },
      ...
    }
  ]
}
```

### 4. FIREBASE_APP_ID_ANDROID
Your Firebase Android App ID (used for App Distribution).

**How to get it:**
1. Go to Firebase Console > Project Settings
2. Scroll to "Your apps"
3. Find your Android app
4. Copy the "App ID" (format: `1:123456789:android:abcdef123456`)

**Example:** `1:123456789:android:abcdef123456`

### 5. FIREBASE_SERVICE_CREDENTIALS
Firebase service account JSON for uploading to App Distribution.

**How to get it:**
1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click gear icon ⚙️ > Project Settings
3. Go to "Service Accounts" tab
4. Click "Generate New Private Key"
5. Click "Generate Key" (downloads a JSON file)
6. Open the downloaded JSON file
7. Copy ALL content (entire JSON)

**Important:** This is DIFFERENT from `google-services.json`!

**Example format:**
```json
{
  "type": "service_account",
  "project_id": "your-project-id",
  "private_key_id": "abc123...",
  "private_key": "-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----\n",
  "client_email": "firebase-adminsdk-xxxxx@your-project-id.iam.gserviceaccount.com",
  "client_id": "123456789",
  "auth_uri": "https://accounts.google.com/o/oauth2/auth",
  "token_uri": "https://oauth2.googleapis.com/token",
  ...
}
```

## How to Add Secrets to GitHub

1. Go to your GitHub repository
2. Click **Settings** (top menu)
3. In left sidebar, click **Secrets and variables** > **Actions**
4. Click **New repository secret** button
5. Enter the secret name (exactly as shown above)
6. Paste the value
7. Click **Add secret**
8. Repeat for all 5 secrets

## Verification Checklist

Before pushing to trigger CI/CD, verify:

- [ ] All 5 secrets are added to GitHub
- [ ] `GOOGLE_SERVICES_JSON` contains valid JSON (starts with `{`, ends with `}`)
- [ ] `FIREBASE_SERVICE_CREDENTIALS` contains valid service account JSON
- [ ] `FIREBASE_APP_ID_ANDROID` matches your Firebase Android app
- [ ] Firebase App Distribution is enabled in Firebase Console
- [ ] "pulangsehat-test" tester group exists in Firebase App Distribution

## Testing

After adding all secrets:

1. Go to **Actions** tab in GitHub
2. Select **Android - Deploy to Firebase** workflow
3. Click **Run workflow** button
4. Select branch (e.g., `main`)
5. Click **Run workflow**
6. Watch the build progress

If successful, the APK will be uploaded to Firebase App Distribution!

## Troubleshooting

### "File google-services.json is missing"
- Check that `GOOGLE_SERVICES_JSON` secret exists
- Verify it contains valid JSON
- Make sure there are no extra spaces or characters

### "Failed to authenticate"
- Check that `FIREBASE_SERVICE_CREDENTIALS` secret exists
- Verify it's the service account JSON (not google-services.json)
- Ensure the service account has "Firebase App Distribution Admin" role

### "App not found"
- Verify `FIREBASE_APP_ID_ANDROID` is correct
- Check that the Android app is registered in Firebase Console
- Ensure package name matches: `com.example.pulangsehatprototype`

### "Group not found"
- Go to Firebase Console > App Distribution > Testers & Groups
- Create a group named "pulangsehat-test"
- Add at least one tester email

## Security Notes

⚠️ **IMPORTANT:**
- Never commit these secrets to your repository
- Never share service account credentials publicly
- Rotate service account keys periodically
- Use different Firebase projects for dev/staging/production
- Restrict API keys in Firebase Console for production apps

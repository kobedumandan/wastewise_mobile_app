# Google Sign-In Configuration Guide for Firebase

## Prerequisites
- Firebase project: `wastewise-71bc2`
- Package name: `com.example.wastewise`

## Step 1: Enable Google Sign-In in Firebase Console

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project: **wastewise-71bc2**
3. Navigate to **Authentication** in the left sidebar
4. Click on the **Sign-in method** tab
5. Find **Google** in the list of providers
6. Click on **Google** to open the configuration
7. Toggle **Enable** to ON
8. Enter a **Project support email** (your email address)
9. Click **Save**

## Step 2: Get Your SHA-1 Fingerprint (Android)

You need to add your app's SHA-1 fingerprint to Firebase for Google Sign-In to work.

### Your SHA-1 Fingerprint (Already Retrieved)

**Debug SHA-1:** `D2:CC:ED:09:D1:D4:A4:D2:42:27:6A:6E:5D:02:EE:B7:59:43:8B:E2`

**Note:** This is your debug keystore fingerprint. For production, you'll need to generate a release keystore and get its SHA-1.

### How to Get SHA-1 (For Reference)

#### Option A: Using Gradle (Recommended)

1. Open a terminal in your project root
2. Run:
   ```bash
   cd android
   ./gradlew signingReport
   ```
   
   On Windows:
   ```bash
   cd android
   gradlew.bat signingReport
   ```

3. Look for the SHA-1 fingerprint under `Variant: debug` → `Config: debug`
4. Copy the SHA-1 value (it looks like: `AA:BB:CC:DD:EE:FF:...`)

### Option B: Using Keytool

For debug keystore:
```bash
keytool -list -v -keystore "%USERPROFILE%\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
```

For release keystore (if you have one):
```bash
keytool -list -v -keystore "path\to\your\release.keystore" -alias your-key-alias
```

## Step 3: Add SHA-1 to Firebase

1. In Firebase Console, go to **Project Settings** (gear icon next to Project Overview)
2. Scroll down to **Your apps** section
3. Find your Android app (`com.example.wastewise`)
4. Click **Add fingerprint**
5. Paste your SHA-1 fingerprint: `D2:CC:ED:09:D1:D4:A4:D2:42:27:6A:6E:5D:02:EE:B7:59:43:8B:E2`
6. Click **Save**

**Important:** 
- You need to add BOTH debug and release SHA-1 fingerprints if you plan to release the app
- After adding the SHA-1, wait a few minutes for Firebase to update the configuration

## Step 4: Download Updated google-services.json

1. In Firebase Console → Project Settings → Your apps
2. Find your Android app
3. Click the **Download google-services.json** button
4. Replace the existing file at: `android/app/google-services.json`

## Step 5: Verify Configuration

After completing the above steps, your `google-services.json` should have an `oauth_client` entry. It should look something like:

```json
{
  "client": [
    {
      "client_info": {
        "mobilesdk_app_id": "1:387636614954:android:bb280a36c318c9b18bf053",
        "android_client_info": {
          "package_name": "com.example.wastewise"
        }
      },
      "oauth_client": [
        {
          "client_id": "YOUR_CLIENT_ID.apps.googleusercontent.com",
          "client_type": 1,
          "android_info": {
            "package_name": "com.example.wastewise",
            "certificate_hash": "YOUR_SHA1_FINGERPRINT"
          }
        }
      ]
    }
  ]
}
```

## Step 6: Test Google Sign-In

1. Run your Flutter app:
   ```bash
   flutter run
   ```

2. Navigate to the sign-up page
3. Tap the Google icon button
4. You should see the Google Sign-In dialog

## Troubleshooting

### Error: "DEVELOPER_ERROR" or "10:"
- **Solution:** Make sure you've added the SHA-1 fingerprint to Firebase and downloaded the updated `google-services.json`

### Error: "12500:" or "Sign in failed"
- **Solution:** 
  - Verify Google Sign-In is enabled in Firebase Console
  - Check that the package name matches exactly: `com.example.wastewise`
  - Ensure you're using the correct SHA-1 fingerprint

### Error: "12501:" (Sign-in cancelled)
- **Solution:** This is normal if the user cancels. No action needed.

### App crashes on Google Sign-In
- **Solution:** 
  - Run `flutter clean`
  - Run `flutter pub get`
  - Rebuild the app: `flutter run`

## Additional Notes

- **Debug vs Release:** You'll need different SHA-1 fingerprints for debug and release builds
- **Multiple Environments:** If you have dev/staging/production, add SHA-1 for each
- **iOS Configuration:** If you plan to support iOS, you'll need to configure Google Sign-In separately in the iOS section of Firebase Console

## Quick Command Reference

Get SHA-1 (Windows):
```bash
cd android
gradlew signingReport
```

Get SHA-1 (Mac/Linux):
```bash
cd android
./gradlew signingReport
```

Clean and rebuild:
```bash
flutter clean
flutter pub get
flutter run
```


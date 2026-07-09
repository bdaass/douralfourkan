# iOS first App Store release — Codemagic checklist
# Bundle ID: com.douralfourkan.firstapp
# Version: 3.0.0 (build number from Codemagic BUILD_NUMBER)

## Before you build on Codemagic

1. **Apple Developer**
   - Register App ID `com.douralfourkan.firstapp`
   - Enable Push Notifications capability
   - Create App Store distribution certificate + provisioning profile (or let Codemagic manage signing)

2. **App Store Connect**
   - Create a new app with bundle ID `com.douralfourkan.firstapp`
   - Display name: دور الفرقان للحفظ و التلاوة
   - Add privacy policy URL
   - Complete App Privacy questionnaire
   - Export compliance: app uses only standard HTTPS (ITSAppUsesNonExemptEncryption = false)

3. **Firebase**
   - In Firebase Console → Project settings → Add iOS app with bundle ID `com.douralfourkan.firstapp`
   - Download `GoogleService-Info.plist` into `ios/Runner/`
   - Or run: `flutterfire configure` and commit updated `lib/firebase_options.dart`
   - Upload APNs Auth Key (.p8) to Firebase → Cloud Messaging for push

4. **Codemagic**
   - Connect this repo
   - Add App Store Connect API key integration named `codemagic` (matches `codemagic.yaml`)
   - Create env group `ios_credentials` (optional email etc.)
   - Set `APP_STORE_APPLE_ID` if publishing automatically
   - Run workflow **iOS App Store (first release)**

5. **Backend (shared with Android — do before either store release)**
   ```bash
   firebase deploy --only firestore:indexes
   firebase deploy --only functions
   ```

## Already prepared in this repo

- Bundle ID set to `com.douralfourkan.firstapp` (matches Android)
- iOS deployment target 13.0
- Privacy usage strings (camera / photo library)
- Push entitlements (`Runner.entitlements`)
- Background modes for remote notifications
- Display name aligned with Android
- `codemagic.yaml` iOS + Android workflows
- Version `3.0.0+3` in `pubspec.yaml`

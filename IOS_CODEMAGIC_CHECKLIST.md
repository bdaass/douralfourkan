# Play Store update + first iOS release (Codemagic)

**Repo:** https://github.com/bdaass/douralfourkan.git  
**Android package / iOS Bundle ID:** `com.douralfourkan.firstapp`  
**Current version:** `3.0.1` (versionCode / build `4`)

---

## A) Google Play update (Android AAB)

### 1. Upload the bundle
1. Open [Google Play Console](https://play.google.com/console)
2. Select **دور الفرقان**
3. **Production** (or Internal testing first) → **Create new release**
4. Upload:
   ```
   release/flutterdour-3.0.1+4-playstore.aab
   ```
5. Add release notes (Arabic), e.g.:
   - تحسينات الأداء وتسجيل الدخول
   - نقل الطالب بين الحلقات للمشرف
6. Review → **Start rollout to Production**

### 2. Confirm versionCode
- This build is **versionCode 4**
- Play Console must show the previous live build as **less than 4**
- If upload is rejected for versionCode, bump `pubspec.yaml` and rebuild

---

## B) First iOS release with Codemagic — step by step

### Step 1 — Apple Developer (developer.apple.com)
1. Sign in with your Apple Developer account
2. **Certificates, Identifiers & Profiles** → **Identifiers** → **+**
3. Create App ID:
   - Description: `Dour Al Fourkan`
   - Bundle ID: `com.douralfourkan.firstapp` (Explicit)
4. Enable capabilities:
   - **Push Notifications**
   - (optional) Associated Domains if needed later
5. Save

### Step 2 — App Store Connect (appstoreconnect.apple.com)
1. **My Apps** → **+** → **New App**
2. Platform: iOS
3. Name: `دور الفرقان للحفظ و التلاوة` (or shorter if taken)
4. Primary language: Arabic
5. Bundle ID: `com.douralfourkan.firstapp`
6. SKU: `douralfourkan001` (any unique string)
7. Create the app
8. Fill later (before submit):
   - Screenshots (iPhone 6.7" + 6.1" minimum)
   - Description, keywords, support URL
   - **Privacy Policy URL** (required)
   - App Privacy questionnaire
   - Age rating
   - Export compliance: uses only HTTPS → already set in Info.plist

### Step 3 — App Store Connect API key (for Codemagic)
1. App Store Connect → **Users and Access** → **Integrations** → **App Store Connect API**
2. Generate a key with **App Manager** (or Admin) access
3. Download the `.p8` file **once**
4. Note: **Issuer ID**, **Key ID**, and keep the `.p8`

### Step 4 — Firebase iOS app
1. [Firebase Console](https://console.firebase.google.com/project/flutterdour) → Project settings
2. Add iOS app with Bundle ID: `com.douralfourkan.firstapp`
3. Download **GoogleService-Info.plist**
4. Put it in the repo at:
   ```
   ios/Runner/GoogleService-Info.plist
   ```
5. Commit and push that file
6. For push notifications:
   - Apple Developer → Keys → create **APNs Auth Key** (.p8)
   - Firebase → Project settings → Cloud Messaging → upload APNs key

### Step 5 — Connect GitHub to Codemagic
1. Go to [codemagic.io](https://codemagic.io) → sign in with GitHub
2. **Add application** → select `bdaass/douralfourkan`
3. Project type: **Flutter**
4. Codemagic will detect `codemagic.yaml` in the repo root

### Step 6 — Codemagic Apple / signing setup
1. In Codemagic app settings → **Teams** / **Integrations**
2. Add **App Store Connect** integration:
   - Name it exactly: `codemagic` (matches `codemagic.yaml`)
   - Upload Issuer ID, Key ID, and `.p8`
3. **Code signing identities**:
   - Let Codemagic manage certificates & profiles for `com.douralfourkan.firstapp`
   - Distribution type: **App Store**
4. Optional env group `ios_credentials`:
   - `CM_BUILD_EMAIL` = your email for build notifications

### Step 7 — Run the iOS build
1. In Codemagic → select workflow **iOS App Store (first release)**
2. Start build from branch **main**
3. When finished, download the `.ipa` artifact
4. Publishing to TestFlight is configured via App Store Connect integration
   - Uncomment in `codemagic.yaml` if you want auto-upload:
     ```yaml
     submit_to_testflight: true
     ```

### Step 8 — TestFlight → App Store
1. App Store Connect → your app → **TestFlight**
2. Wait for processing, then add internal/external testers
3. When ready: **App Store** tab → select build → Submit for Review

---

## Already prepared in this repo

| Item | Status |
|------|--------|
| Bundle ID `com.douralfourkan.firstapp` | Done |
| iOS deployment target 13.0 | Done |
| Privacy strings (camera / photos) | Done |
| Push entitlements | Done |
| Arabic display name | Done |
| `codemagic.yaml` (Android + iOS) | Done |
| Version `3.0.1+4` | Done |
| GitHub remote | https://github.com/bdaass/douralfourkan.git |

## Still needed from you (manual)

1. Upload AAB to Play Console
2. Create Apple App ID + App Store Connect app
3. Add Firebase iOS app + `GoogleService-Info.plist` + APNs key
4. Connect Codemagic to GitHub + App Store Connect API key
5. Run Codemagic iOS workflow

## Useful commands (local)

```bash
# Rebuild Play Store AAB
flutter build appbundle --release

# Push to GitHub
git push -u origin main
```

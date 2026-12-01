# Play Store Release, Billing & Google Sign-In Troubleshooting

A quick reference covering Vidha's Play Store release setup, Google Play Billing donations, and the exact fixes for Google Sign-In issues encountered during Internal Testing.

---

## 1. Release Signing & Building `.aab`

* **Keystore & Config:**
  * Upload keystore: `android/app/upload-keystore.jks` (gitignored via `android/.gitignore`).
  * Local credentials: `android/key.properties` (gitignored via `android/.gitignore`; never bundled into the APK/AAB).
  * Gradle signing config: `android/app/build.gradle.kts` loads `key.properties` for `buildTypes.release`.
* **Building a release bundle:**
  1. Bump the build number in `pubspec.yaml` (e.g., `1.0.0+12` → `1.0.0+13`)—Play Console rejects duplicate `versionCode` uploads.
  2. Run:
     ```powershell
     flutter build appbundle --release
     ```
  3. Upload `build/app/outputs/bundle/release/app-release.aab` to **Play Console → Testing → Internal testing**.

---

## 2. Google Play Billing (Donations)

* **Policy Notes:**
  * **One-time consumable donations** (`buyConsumable`) are allowed on Play Store without unlocking features, provided descriptions clearly state they are optional developer tips.
  * **External donation links** (PayPal, Buy Me a Coffee, UPI, etc.) are **not** allowed inside Play Store builds.
  * **Future subscriptions** (if added later) must unlock or maintain ongoing value/features to pass Play Review.
* **Play Console Product Setup (`Monetize → Products → In-app products`):**
  * `donate_basic` — **Basic** (Purchase option ID: `default`, type: `Buy`)
  * `donate_premium` — **Premium** (Purchase option ID: `default`, type: `Buy`)
  * `donate_vip` — **VIP** (Purchase option ID: `default`, type: `Buy`)
  * **Important:** Products must be **Activated** (not Draft), and **Payments profile** must be linked.
* **Free Test Purchases:**
  * Go to **Play Console → All apps (account home) → Settings → License testing**, add tester Gmail(s), and set response to `RESPOND_NORMALLY`.

---

## 3. Internal Testing Installation Gotchas

* Internal testing builds **do not appear in Play Store search**—testers must open the **Internal testing opt-in link** (`Testers` tab → `Copy link`).
* **Uninstall any local debug build** of `com.vidha` before installing from Play Store (different signing keys cause Android to block the install).
* Ensure the **Google Play Store app** on the phone is switched to the **same Gmail** that accepted the opt-in invite.

---

## 4. Google Sign-In Troubleshooting (`[16] Account reauth failed.`)

### Symptom
Tapping **Sign in with Google** opens the account picker, you select an account, the popup closes, and no user is signed in. `adb logcat` shows:
```text
GoogleSignInException(code GoogleSignInExceptionCode.canceled, [16] Account reauth failed., null)
Auth.Api.Credentials: cyzs: [16] Account reauth failed.
```

### Root Causes & Fixes

#### A. Missing Play App Signing v3 Rotated SHA-1 (Debug works, Play Store build fails)
Play Console's **App signing** page displays the **Classical** and **Post-quantum** keys, but on Android 15/16 devices with **Quantum-ready (beta)** (APK Signature Scheme v3 key rotation), the installed `base.apk` may be signed by a rotated key whose SHA-1 is not shown directly in the main Classical/Post-quantum cards.

* **How to check the exact SHA-1 on the installed Play Store APK:**
  ```powershell
  $apkPath = (& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" shell pm path com.vidha | Select-String "base\.apk" | ForEach-Object { $_.ToString().Replace("package:", "").Trim() })
  & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" pull $apkPath base.apk
  & "$env:LOCALAPPDATA\Android\Sdk\build-tools\36.0.0\apksigner.bat" verify --print-certs base.apk
  ```
* **Fix:** Copy `Signer #1 certificate SHA-1 digest` (for `com.vidha`: `AE:54:AB:BB:B7:7B:8F:F7:35:07:1E:E0:D7:CA:60:C1:A7:40:F2:C8`) and add it in **Firebase Console → Project Settings → Your Android app (`com.vidha`) → Add fingerprint**. This is a one-time setup.
* Keep `android/app/google-services.json` synced by re-downloading it from Firebase Console whenever fingerprints change.

#### B. Deleted / Restored Web OAuth Client (`client_type: 3`)
If the Web OAuth Client (`392990192143-sm1jn93dcf5ul4t2hutqs66ptb4la69l.apps.googleusercontent.com`) is deleted and restored in Google Cloud Console, existing user grants become stale and trigger `[16] Account reauth failed.` even in debug builds.

* **Fix:**
  1. Open [myaccount.google.com/permissions](https://myaccount.google.com/permissions) → find **Vidha** → **Delete all connections you have with Vidha**.
  2. On the phone: **Settings → Apps → Google Play services → Storage & cache → Clear cache**.
  3. Confirm the Web Client ID and Secret are saved in **Firebase Console → Authentication → Sign-in method → Google → Web SDK configuration**, and that `client_type: 3` is present in `android/app/google-services.json`.

#### C. Double-Popup on `canceled` (Fixed in Code)
`lib/services/auth/auth_service.dart` previously caught all errors from `_googleSignIn.authenticate(scopeHint: driveScopes)` and retried `_googleSignIn.authenticate()`, causing the account picker to open twice on failure/cancel. It now rethrows `GoogleSignInExceptionCode.canceled` immediately.

---

## 5. Useful `adb` Commands (Windows PowerShell)

When `adb` is not on your system `PATH`:

```powershell
# Check connected devices
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" devices

# Clear log buffer and stream Flutter logs
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" logcat -c
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" logcat -s flutter:V

# Check installed versionCode & signatures
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" shell dumpsys package com.vidha | Select-String -Pattern "(versionCode|versionName|signatures)"
```

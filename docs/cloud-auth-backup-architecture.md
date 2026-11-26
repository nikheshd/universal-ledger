# Google Sign-In & Background Auto-Backup Architecture

This document provides the complete technical and operational architecture for **zero-popup Google Sign-In** on app launch and **scheduled background Google Drive backups** (including when the app is completely closed) in Vidha.

---

## 1. Design Goals & Principles

1. **Zero Launch Friction:** Opening Vidha must never trigger a Google Sign-In or Credential Manager account-chooser popup once the user has already signed in.
2. **Closed-App Reliability:** Scheduled auto-backups must run on schedule even if the user has not opened the app for days or weeks (as long as the device has internet connectivity and OS background execution is permitted).
3. **Zero Server-Side Data Storage:** User ledger databases (`vidha.sqlite`) and OAuth refresh/access tokens are **never** stored on developer servers or Firestore. Backup snapshots travel directly from the device to the user's private Google Drive `appDataFolder`.
4. **Secret Protection:** Google's OAuth Web `client_secret` never ships in the Flutter APK; it lives exclusively in Google Cloud Secret Manager and is accessed only by two stateless Firebase Cloud Functions.

---

## 2. Where Data & Credentials Live

| Artifact | Storage Location | Lifecycle & Security |
| :--- | :--- | :--- |
| **Ledger Data & Settings** | Local SQLite (`vidha.sqlite`) | Offline-first Drift database; checkpointed & snapshotted before upload. |
| **User Profile (`AuthUser`)** | `SharedPreferences` (`auth_persisted_user_v1`) | Non-sensitive display metadata (`id`, `email`, `displayName`, `photoUrl`) for instant offline startup UI. Cleared on sign-out. |
| **Backup Preferences & Last Sync** | `SharedPreferences` (`pref_auto_backup_*`, `pref_last_auto_backup_time`) | Controls enabled flag, frequency (days), retention count, and next-due calculation. |
| **Firebase Session** | Firebase Auth SDK internal storage | Persists Firebase user + Firebase ID token refresh capability across app restarts and background isolates. |
| **Google OAuth `refresh_token`** | `FlutterSecureStorage` (`drive_oauth_refresh_token_v1`) | Encrypted via Android Keystore (AES-GCM / RSA-OAEP). Long-lived; cleared on sign-out or `invalid_grant`. |
| **Google OAuth `access_token`** | `FlutterSecureStorage` (`drive_oauth_access_token_v1` + UTC expiry) | Short-lived (~1 hour). Reused locally until 2 minutes before expiry. |
| **Google OAuth `client_secret`** | Google Cloud Secret Manager (`GOOGLE_OAUTH_CLIENT_SECRET`) | Server-only secret injected at runtime into Cloud Functions; never sent to clients. |
| **Cloud Snapshots** | Google Drive `appDataFolder` | Hidden app-scoped Drive folder (`vidha_backup_YYYYMMDD_HHmmss.sqlite`), invisible in normal Drive UI. |

---

## 3. High-Level System Architecture

```mermaid
flowchart LR
    subgraph Device["Android / Mobile Device"]
        UI["Flutter UI & Blocs (AuthBloc, CloudBackupBloc)"]
        Prefs["SharedPreferences (Profile, Schedule, Last Backup Time)"]
        SecStore["FlutterSecureStorage / Android Keystore (refresh_token, access_token)"]
        DB["SQLite / Drift (vidha.sqlite)"]
        WM["Android WorkManager (autoBackupCallbackDispatcher)"]
        GSI["google_sign_in (One-Time Interactive Auth)"]
    end

    subgraph Firebase["Firebase Project (vidha-bc947)"]
        FBAuth["Firebase Auth (ID Token Verification)"]
        CF_Exchange["Cloud Function: exchangeDriveAuthCode"]
        CF_Refresh["Cloud Function: refreshDriveAccessToken"]
        Secret["Cloud Secret Manager (GOOGLE_OAUTH_CLIENT_SECRET)"]
    end

    subgraph Google["Google Cloud & Drive"]
        OAuth["Google OAuth 2.0 (oauth2.googleapis.com/token)"]
        Drive["Google Drive API v3 (appDataFolder)"]
    end

    UI -->|"1. Sign in tap"| GSI
    GSI -->|"serverAuthCode + idToken"| UI
    UI -->|"Verify user"| FBAuth
    UI -->|"2. Exchange code"| CF_Exchange
    CF_Exchange --> Secret
    CF_Exchange --> OAuth
    OAuth -->|"refresh_token + access_token"| CF_Exchange
    CF_Exchange --> SecStore

    UI -->|"App launch (zero popup)"| Prefs
    WM -->|"Wake every 12h (network connected)"| Prefs
    WM -->|"Read refresh_token"| SecStore
    WM -->|"3. Mint fresh access_token"| CF_Refresh
    CF_Refresh --> Secret
    CF_Refresh --> OAuth
    WM -->|"Read-only WAL snapshot"| DB
    WM -->|"4. Upload & prune .sqlite"| Drive
    UI -->|"Manual backup / restore"| Drive
```

---

## 4. Detailed Runtime Flows

### 4.1 One-Time Interactive Sign-In Flow

Triggered **only** when the user explicitly taps **Sign in with Google** (or taps a manual Drive action while unauthenticated/revoked):

```mermaid
sequenceDiagram
    actor User
    participant App as Flutter App (GoogleAuthService)
    participant GSI as GoogleSignIn SDK
    participant FB as Firebase Auth
    participant CF as Cloud Function (exchangeDriveAuthCode)
    participant Google as Google OAuth2
    participant Store as FlutterSecureStorage

    User->>App: Taps "Sign in with Google"
    App->>GSI: authenticate(scopeHint: driveAppdataScope)
    GSI-->>App: GoogleSignInAccount (idToken)
    App->>FB: signInWithCredential(idToken)
    FB-->>App: Firebase User + Firebase ID Token
    App->>GSI: authorizationClient.authorizeServer(driveScopes)
    GSI-->>App: one-time serverAuthCode
    App->>CF: POST /exchangeDriveAuthCode (Bearer firebaseIdToken, serverAuthCode)
    CF->>CF: admin.auth().verifyIdToken()
    CF->>Google: POST /token (code, client_id, client_secret)
    Google-->>CF: accessToken + refreshToken + expiresIn
    CF-->>App: { accessToken, refreshToken, expiresIn }
    App->>Store: Save refreshToken, accessToken, expiryUtc
    App->>App: Schedule WorkManager periodic task
```

**Fallback behavior during development/offline:** If `exchangeDriveAuthCode` is unreachable, `_obtainAndExchangeServerAuthCode` falls back to `authorizationClient.authorizeScopes(driveScopes)` so immediate foreground manual backup still works, though closed-app background refresh requires a stored `refresh_token`.

---

### 4.2 Normal App Launch Flow (Zero Popups)

```mermaid
flowchart TD
    Start["App Launch (main.dart)"] --> InitWM["AutoBackupScheduler.initialize()"]
    Start --> AuthCheck["AuthBloc dispatches AuthCheckRequested"]
    AuthCheck --> CheckUser["GoogleAuthService.checkCurrentUser()"]
    CheckUser -->|"Found in SharedPreferences or FirebaseAuth"| EmitAuth["Emit Authenticated (No GoogleSignIn popup)"]
    CheckUser -->|"Not signed in"| EmitUnauth["Emit Unauthenticated (No GoogleSignIn popup)"]
    EmitAuth --> SyncWM["AutoBackupScheduler.syncSchedule(true)"]
    EmitAuth --> CloudCheck["CloudBackupBloc: CheckAutoRestoreAfterLoginRequested (allowInteractive: false)"]
    CloudCheck -->|"Has valid/refreshed token"| CheckEmpty{"Local DB empty?"}
    CheckEmpty -->|"Yes + cloud backup exists"| AutoRestore["Auto-restore latest backup"]
    CheckEmpty -->|"No"| DueCheck{"Auto backup overdue?"}
    DueCheck -->|"Yes"| ForegroundBackup["Silent foreground catch-up backup"]
    DueCheck -->|"No"| Done["Ready"]
    CloudCheck -->|"Token missing or revoked"| MarkReauth["Set needsDriveReauth = true (Banner in Cloud Settings only)"]
```

**Why the old launch popup is gone:**
* `GoogleAuthService.checkCurrentUser()` never calls `_googleSignIn.attemptLightweightAuthentication()` (which invokes Android Credential Manager's UI bottom sheet).
* Startup sync (`CheckAutoRestoreAfterLoginRequested` and `CheckAutoBackupRequested`) always passes `allowInteractive: false`, so missing/expired tokens never open an OAuth popup on launch.

---

### 4.3 Closed-App Background Auto-Backup Flow (`WorkManager`)

```mermaid
sequenceDiagram
    participant OS as Android WorkManager
    participant BG as autoBackupCallbackDispatcher
    participant Prefs as SharedPreferences
    participant Token as DriveTokenService
    participant CF as Cloud Function (refreshDriveAccessToken)
    participant DB as AppDatabase (SQLite)
    participant Drive as Google Drive appDataFolder

    OS->>BG: Trigger vidhaAutoBackupTask (network connected)
    BG->>BG: Firebase.initializeApp()
    BG->>Prefs: Check autoBackupEnabled, frequencyDays, lastAutoBackupTime
    alt Disabled or Not Signed In or Not Due Yet
        BG-->>OS: Return true (skip quietly)
    else Backup Is Due
        BG->>Token: getOrRefreshAccessToken()
        alt Cached accessToken still valid
            Token-->>BG: Cached accessToken
        else Access token expired
            Token->>CF: POST /refreshDriveAccessToken (Bearer firebaseIdToken, refreshToken)
            CF->>CF: verifyIdToken() + swap refreshToken with client_secret
            CF-->>Token: Fresh accessToken (1 hour)
            Token-->>BG: Fresh accessToken
        end
        BG->>DB: PRAGMA wal_checkpoint(FULL) + sqlite3.backup snapshot
        BG->>Drive: Upload vidha_backup_YYYYMMDD_HHmmss.sqlite
        BG->>Drive: Prune backups beyond maxCloudBackups
        BG->>Prefs: Update lastAutoBackupTime = now
        BG-->>OS: Return true
    end
```

---

### 4.4 Token Expiry, Revocation & Error Recovery

```mermaid
stateDiagram-v2
    [*] --> CachedAccessValid: "accessToken not expired (>2m left)"
    CachedAccessValid --> DriveReady: "Use local token (0 network calls)"
    CachedAccessValid --> RefreshViaCloudFn: "Expired or missing accessToken"

    RefreshViaCloudFn --> DriveReady: "HTTP 200: cache new 1h accessToken"
    RefreshViaCloudFn --> RetryLater: "Network / 5xx error (keep refreshToken)"
    RefreshViaCloudFn --> NeedsReauth: "HTTP 401 invalid_grant (clear tokens)"

    RetryLater --> RefreshViaCloudFn: "WorkManager exponential backoff (15m+)"
    NeedsReauth --> BannerInSettings: "needsDriveReauth = true (no Home error toast)"
    BannerInSettings --> CachedAccessValid: "User signs in or taps Backup Now"
```

* **Revoked or expired `refresh_token` (`invalid_grant`):** `DriveTokenService` clears the stale tokens from `FlutterSecureStorage`, `autoBackupCallbackDispatcher` returns `true` (so Android doesn't waste battery retrying a permanently invalid grant), and `CloudSyncSettingsScreen` shows an inline **"Background Drive Sync Needs Reconnection"** card.
* **Transient network / 5xx errors:** `autoBackupCallbackDispatcher` returns `false`, instructing `WorkManager` to retry using exponential backoff (starting at 15 minutes) once connectivity stabilizes.

---

## 5. Cloud Function Endpoints & Contracts

Hosted on Firebase Cloud Functions Gen 2 (`us-central1`, Node.js 22 runtime, `maxInstances: 10`) in [functions/src/index.ts](../functions/src/index.ts):

### 5.1 `POST /exchangeDriveAuthCode`
* **Headers:** `Authorization: Bearer <Firebase ID Token>`, `Content-Type: application/json`
* **Request Body:** `{ "serverAuthCode": "<one-time code>" }`
* **Success (`200`):** `{ "accessToken": "...", "refreshToken": "...", "expiresIn": 3600, "scope": "...", "tokenType": "Bearer" }`
* **Errors:** `401` (invalid/missing Firebase token), `400` (missing code or invalid Google grant), `405` (non-POST), `502` (upstream Google OAuth failure).

### 5.2 `POST /refreshDriveAccessToken`
* **Headers:** `Authorization: Bearer <Firebase ID Token>`, `Content-Type: application/json`
* **Request Body:** `{ "refreshToken": "<stored refresh token>" }`
* **Success (`200`):** `{ "accessToken": "...", "expiresIn": 3600, "scope": "...", "tokenType": "Bearer" }`
* **Errors:** `401` (`invalid_grant` or invalid Firebase token), `400` (missing refresh token), `502` (upstream Google OAuth failure).

---

## 6. SQLite Snapshot & WorkManager Scheduling Details

1. **Safe Snapshot Pipeline (`GoogleDriveBackupService.uploadBackup`):**
   * Exports current preferences/layouts/category order into the DB (`LocalBackupService.exportSettingsToDatabase`).
   * Executes `PRAGMA wal_checkpoint(FULL);` to flush Write-Ahead Log pages into `vidha.sqlite`.
   * Opens `vidha.sqlite` read-only and copies via `sqlite3.backup(...)` to a temporary file in `temp_cloud/`.
   * Validates snapshot integrity and counts (`LocalBackupService.inspectBackupFile`) before uploading.
   * Deletes the temporary snapshot in a `finally` block regardless of upload outcome.
2. **Schedule Timing (`AutoBackupScheduler`):**
   * Registers a single unique periodic worker (`vidha_auto_backup_periodic`) every **12 hours** with `NetworkType.connected` and `ExistingPeriodicWorkPolicy.update`.
   * Inside the worker (and foreground `CheckAutoBackupRequested`), `AutoBackupScheduler.isBackupDue` checks `now.difference(lastBackupTime) >= Duration(days: frequencyDays) - Duration(hours: 1)`.
   * Why 12-hour polling + `isBackupDue`? Android Doze batches periodic jobs; polling every 12 hours ensures a daily (`1` day) backup doesn't slip to ~47 hours, while still skipping uploads when `frequencyDays` is `3`, `7`, `14`, or `30`.
   * If `autoBackupEnabled` is toggled off or the user signs out, `Workmanager().cancelByUniqueName(kAutoBackupUniqueName)` immediately cancels pending background runs.

---

## 7. Key Source Files

| Layer | File | Responsibility |
| :--- | :--- | :--- |
| **Cloud Functions** | [functions/src/index.ts](../functions/src/index.ts) | Stateless `exchangeDriveAuthCode` & `refreshDriveAccessToken` endpoints secured with Firebase ID token verification and Secret Manager. |
| **Firebase Config** | [firebase.json](../firebase.json), [.firebaserc](../.firebaserc) | Points Firebase CLI to project `vidha-bc947` and TypeScript Cloud Functions build. |
| **Token Management** | [lib/services/auth/drive_token_service.dart](../lib/services/auth/drive_token_service.dart) | Calls Cloud Functions and stores `refresh_token` / `access_token` in `FlutterSecureStorage`. |
| **Auth Service** | [lib/services/auth/auth_service.dart](../lib/services/auth/auth_service.dart) | Zero-popup `checkCurrentUser()`, interactive `signInWithGoogle()` with `authorizeServer`, and silent/interactive `getDriveAuthClient()`. |
| **Background Worker** | [lib/services/backup/auto_backup_scheduler.dart](../lib/services/backup/auto_backup_scheduler.dart) | Registers periodic `Workmanager` task and runs `autoBackupCallbackDispatcher` in a headless isolate. |
| **Drive Service** | [lib/services/backup/google_drive_backup_service.dart](../lib/services/backup/google_drive_backup_service.dart) | Creates SQLite WAL snapshots and uploads/restores/prunes in Drive `appDataFolder`. |
| **State & UI** | [lib/blocs/auth/auth_bloc.dart](../lib/blocs/auth/auth_bloc.dart), [lib/blocs/cloud_backup/cloud_backup_bloc.dart](../lib/blocs/cloud_backup/cloud_backup_bloc.dart), [lib/screens/settings/cloud_sync_settings_screen.dart](../lib/screens/settings/cloud_sync_settings_screen.dart) | Syncs `WorkManager` schedule, handles non-interactive startup vs. interactive actions, and surfaces reconnection notice when needed. |
| **Unit & Widget Tests** | [test/google_auth_and_drive_backup_test.dart](../test/google_auth_and_drive_backup_test.dart) | Covers `DriveTokenService`, zero-popup `checkCurrentUser()`, `AutoBackupScheduler.isBackupDue`, and `CloudBackupBloc` re-auth state. |

---

## 8. Deployment & Production Checklist

1. **Enable Blaze Plan & Budget Alert:** Upgrade Firebase project `vidha-bc947` to Blaze and configure a billing alert (e.g., \$1 / \$5).
2. **Install Node.js (v22+) & Firebase CLI:**
   ```bash
   npm install -g firebase-tools
   firebase login
   ```
3. **Install function dependencies & set secret:**
   ```bash
   cd functions && npm install && cd ..
   firebase functions:secrets:set GOOGLE_OAUTH_CLIENT_SECRET
   ```
4. **Deploy functions:**
   ```bash
   firebase deploy --only functions
   ```
5. **Artifact Registry Cleanup Policy:** Keep container image retention low (e.g., `1` day) in `us-central1` so image storage stays under the 0.5 GB Always Free tier.
6. **Before Play Store Release:**
   * Move the Google Cloud OAuth Consent Screen from **Testing → Production** (in Testing mode, Google expires `refresh_token`s every **7 days**).
   * Add your **Google Play App Signing SHA-1** to Firebase Project Settings → Android App so `google_sign_in` works on Play Store builds.

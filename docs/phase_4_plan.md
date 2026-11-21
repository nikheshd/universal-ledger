# Phase 4 Plan: Settings, Google Sync & Interactive Home Hub

## 1. Executive Summary & Vision

Phase 4 elevates **Vidha** from a functional local ledger into an intelligent, personalized, and cloud-resilient personal operating system.

This phase is divided into two active focus areas and a parked backlog:
- **4.1 Settings & Data Governance**:
  - 100% offline-first local database backup & restore.
  - Seamless Google Sign-In with full user profile details in Settings.
  - Google Drive snapshot backup & restore (isolated `appDataFolder`).
  - Deep customization: Material You dynamic theming alongside custom accent presets (Amethyst, Emerald, Ocean, etc.), theme modes (Dark/Light/System), and regional formats (first day of the week, date/time formats).
- **4.2 Home Page (The Daily Hub)**:
  - Brand identity ("Vidha" header and wordmark).
  - Contextual, randomized greeting system based on time-of-day and holidays (simply `"[Greeting]!"`).
  - Category-filtered dashboard summary cards.
  - Interactive GitHub-style monthly calendar activity heatmap with drill-down capabilities.
- **Parked for Later (4.3, 4.4, 4.5)**:
  - 4.3 Goal creation in category view.
  - 4.4 User-configurable dashboard studio.
  - 4.5 Future roadmap (AI insights prompt cards, Android Glance widgets, multi-peer sync).

---

## 2. System Architecture & Information Flow

```mermaid
graph TD
    subgraph "Navigation Shell (MainNavigationScreen)"
        TabHome["Home Hub (4.2)<br/>Vidha Greeting<br/>Heatmap & Dashboard Cards"]
        TabTemplates["Templates Library"]
        TabLogs["Ledger Logs Feed"]
        TabSettings["Settings & Sync (4.1)<br/>Profile & Google Sign-In<br/>Drive Backup, Local Export & Customization"]
    end

    subgraph "Settings & Cloud Services (4.1)"
        AuthService["AuthService / GoogleSignIn<br/>(Firebase Auth + GoogleSignIn)"]
        DriveService["GoogleDriveBackupService<br/>(googleapis Drive v3 AppData)"]
        LocalBackupService["LocalBackupService<br/>(SQLite snapshot & file_picker)"]
        PreferencesBloc["PreferencesBloc<br/>(Theme, Dynamic Color, Formats)"]
    end

    subgraph "Home Engine (4.2)"
        GreetingEngine["GreetingEngine<br/>(Time of Day + Holiday)"]
        HeatmapCalculator["HeatmapCalculator<br/>(Drift Aggregations & Month Matrix)"]
        HomeDashboardBloc["HomeDashboardBloc<br/>(Category Filter & Metrics)"]
    end

    subgraph "Database & Storage Layer"
        DriftDB[("Vidha SQLite Database<br/>(vidha.sqlite)")]
        GoogleDriveCloud[("Google Drive Cloud<br/>(appDataFolder)")]
        LocalStorage[("Device File Storage / Downloads")]
    end

    TabSettings --> AuthService
    TabSettings --> DriveService
    TabSettings --> LocalBackupService
    TabSettings --> PreferencesBloc

    TabHome --> GreetingEngine
    TabHome --> HeatmapCalculator
    TabHome --> HomeDashboardBloc

    LocalBackupService <--> DriftDB
    LocalBackupService <--> LocalStorage
    DriveService <--> DriftDB
    DriveService <--> GoogleDriveCloud
    HomeDashboardBloc --> DriftDB
    HeatmapCalculator --> DriftDB
```

---

## 3. Section 4.1: Settings Page & Data Management

### 3.1 Local Backup & Restore
*Goal: Provide a bulletproof, 100% offline data backup mechanism so users never lose their data.*

- **Export Local Backup**:
  - Checkpoints the SQLite database (`PRAGMA wal_checkpoint(FULL)`).
  - Copies `vidha.sqlite` to a timestamped file: `vidha_backup_YYYYMMDD_HHmmss.sqlite`.
  - Integrates with `file_picker` (or system share sheet) allowing users to save the backup to any local directory, SD card, or external app.
  - Emits user feedback with backup file size, total templates, and total logs exported.
- **Import / Restore Local Backup**:
  - File picker restricted to `.sqlite` and `.db` files.
  - **Pre-restore Safety Validation**: Inspects database integrity and queries schema versions to preview contents (*"Found backup with 6 categories and 142 logs"*).
  - **Safety Net**: Automatically generates a rollback backup (`SAFE_BACKUP_pre_restore.sqlite`) before overwriting.
  - Hot-reloads the active database connection and dispatches refresh events to all Blocs (`TemplatesBloc`, `LogsBloc`, `TagsBloc`, `RepetitiveLogsBloc`).
- **Database Statistics Tile**:
  - Displays local database size on disk, total categories count, total logs count, and last vacuum date.

### 3.2 Google Sign-In & Profile Details (Settings Only)
*Goal: Authenticate the user cleanly in Settings to enable Google Drive sync and manage cloud account status.*

- **Auth Engine (`AuthService` / `AuthBloc`)**:
  - Utilizes existing `google_sign_in: ^7.2.0` and `firebase_auth: ^7.1.0` configured for package `com.vidha`.
  - Request scopes: `email`, `profile`, and `drive.appdata` (or `drive.file`).
- **User Profile UI in Settings**:
  - **Signed In State**:
    - High-resolution Google Avatar with fallback initials.
    - User display name and Google email address.
    - Cloud Sync status indicator badge (🟢 Synced / 🟡 Out of sync / 🔴 Error).
    - "Switch Account" and "Sign Out" actions with clean confirmation dialog.
  - **Signed Out State**:
    - Informative card: *"Sign in with Google to enable automatic cloud backups to your personal Google Drive and cross-device safety."*
    - Official Google Sign-In button adhering to Google Brand Guidelines.

### 3.3 Google Drive Backup & Cloud Restore
*Goal: Frictionless cloud backup stored in the user's personal Google Drive without maintaining a proprietary backend.*

- **Storage Target (`appDataFolder`)**:
  - Uploads to Google Drive's hidden `appDataFolder` (`spaces: ['appDataFolder']`).
  - **Why AppData?**: Isolates backups from user file clutter, prevents accidental deletion from Drive UI, and restricts file visibility strictly to Vidha.
- **Drive Operations**:
  - **"Backup to Drive Now"**: Uploads a sanitized, compressed SQLite database snapshot with custom metadata (`app_version`, `log_count`, `timestamp`).
  - **"Restore from Drive"**: Fetches available backups from Drive, displaying a selection dialog ordered chronologically with timestamp, size, and entry count.
  - **Auto-Backup Strategy**: Optional toggle to backup automatically (e.g. daily on app launch or on significant data changes).
  - **Timestamp Indicator**: Displays *"Last backed up to Google Drive: Yesterday, 9:42 PM"*.

### 3.4 Customization & Regional Preferences
*Goal: Give users full control over the visual identity, theming, and date/time formatting.*

- **Theme Mode**:
  - `Dark Mode` (Default, optimized for OLED).
  - `Light Mode` (Clean, high-contrast Material 3).
  - `System Default` (Follows OS light/dark schedule).
- **Accent Palette Options (Material You & Custom Presets)**:
  - **Material You**: Dynamic system color scheme powered by the official `dynamic_color` package (`DynamicColorBuilder`), seamlessly matching Google apps on Pixel and modern Android devices.
  - **Custom Presets**:
    - 🟣 *Amethyst Purple* (Default: `0xFFB39DDB`)
    - 🟢 *Emerald Jade* (`0xFF81C784`)
    - 🔵 *Ocean Cerulean* (`0xFF64B5F6`)
    - 🟠 *Warm Sunset* (`0xFFFFB74D`)
    - 🔴 *Rose Coral* (`0xFFE57373`)
    - ⚪ *Slate Titanium* (`0xFF90A4AE`)
  - The palette selector allows choosing **Material You** or any of the **Custom Presets**. On desktop or environments where dynamic colors are unavailable, custom presets serve as active options.
- **Regional & Format Settings**:
  - **First Day of the Week**: Monday (ISO default) vs Sunday (US default) — controls both calendar pickers and the Home heatmap.
  - **Date Format**: `YYYY-MM-DD`, `DD/MM/YYYY`, `MM/DD/YYYY`.
  - **Time Format**: 12-Hour (AM/PM) vs 24-Hour.
  *(Note: Currency / Units are already customized per numeric field within each category template and do not require redundant global defaults).*
- **Persistence**:
  - Stored in a lightweight `AppPreferences` repository, keeping preferences reactive across app restarts.

---

## 4. Section 4.2: Home Page (The Daily Hub)

### 4.1 Header, Branding & Dynamic Greetings
*Goal: Provide a welcoming, clean, and delightful front door every time the app opens.*

- **Vidha Branding**:
  - Prominent "Vidha" brand title with custom typography and subtle app glyph in the top app bar.
- **Contextual Dynamic Greeting Generator (`GreetingHelper`)**:
  - Format: Crisp, standalone `"[Greeting]!"` (clean and punchy, no user name suffixes).
  - **Time-of-Day Detection**:
    - *Morning (05:00 - 11:59)*: "Good morning!", "Rise and shine!", "Ready for a great day!", "Start strong!".
    - *Afternoon (12:00 - 16:59)*: "Good afternoon!", "Hope your day is going well!", "Keep the momentum going!".
    - *Evening (17:00 - 21:59)*: "Good evening!", "Winding down!", "Review today's achievements!".
    - *Night (22:00 - 04:59)*: "Good night!", "Burning the midnight oil?", "Rest up and recharge!".
  - **Special Days of the Year & Milestone Overrides**:
    - Jan 1: "Happy New Year! 🎉"
    - Dec 25: "Merry Christmas! 🎄"
    - Dec 31: "Farewell to another great year! 🎆"
    - Friday evenings: "Happy Friday!"
    - Sunday mornings: "Happy Sunday!"
- **Clean Interface (No Account Banners)**:
  - The Home screen remains clean, uncluttered, and focused solely on your ledger. All account management and Google profile information are housed in the **Settings** screen.

### 4.2 Categories Filter Bar
*Goal: Instant scoping of metrics and heatmaps without leaving the Home screen.*

- Horizontal scrollable pill row anchored below the greeting:
  - `[All Categories]` (active by default).
  - Dynamic chips for each user template with its icon (e.g. `[🍔 Food]`, `[💪 Workout]`, `[💸 Expenses]`, `[🚗 Fuel]`).
- Tapping a category chip dynamically filters both the **Dashboards Section** and the **Monthly Activity Heatmap**.

### 4.3 Dashboards Section (Key Metrics Summary)
*Goal: Provide high-level situational awareness and actionable totals.*

- **Overview Cards (Responsive Carousel / Grid)**:
  - **Activity Overview**: Total logs recorded this month, active logging streak in days, and total active days this month.
  - **Category-Specific Metrics** (when a category chip is selected):
    - Sum of primary numeric (`numeric1`, e.g. Total Spent ₹12,450 or Total Weight 3,400 kg).
    - Most frequent tags in this category (e.g. *"Top tags: Coffee (14), Groceries (6)"*).
    - Quick Action: **"+ Quick Log [Category]"** button directly on the dashboard card for fast logging.
  - **Quick Entry Prompt**: Last recorded activity timestamp with a 1-tap repeat/continue action.

### 4.4 Logs Activity Heatmap (GitHub-Style Monthly Matrix)
*Goal: Visualize habits, consistency, and volume with an iconic contribution heatmap.*

- **Visual Design & Grid Layout**:
  - Organized by month (e.g. *"November 2026"*).
  - Navigation controls: `<` (Previous Month), `>` (Next Month), and `Today` quick-jump button.
  - 7 columns representing days of the week (`M`, `T`, `W`, `T`, `F`, `S`, `S` — respects the user's First Day of Week setting).
  - 4 to 6 rows representing calendar weeks.
  - Rounded square day cells with subtle day numbers.
- **Dynamic Heat Intensity Levels**:
  - `Level 0 (0 logs)`: Subtle dark background (`surfaceContainerLow`).
  - `Level 1 (1–2 logs)`: 25% accent tint (harmonized with active theme accent).
  - `Level 2 (3–5 logs)`: 55% accent tint.
  - `Level 3 (6–9 logs)`: 80% accent tint.
  - `Level 4 (10+ logs)`: 100% full vibrant accent color.
  - *Today's date* highlighted with an outer accent border ring.
- **Interactivity & Day Inspection**:
  - Tapping any calendar day cell displays an interactive popover card or bottom sheet:
    - Formatted date header (e.g. *"Wednesday, Nov 18, 2026"*).
    - Total activity: *"5 logs recorded across 2 categories"*.
    - Mini log entry list with category icons, names, and primary values.
    - Button: *"Open Full Day in History"* — deep-links into `LogsScreen` filtered for that date.
- **Filter Reactivity**:
  - When a category filter is active, the heatmap recalculates frequencies solely for the selected category (e.g. visualizing only gym workout days or fasting days).

---

## 5. Parked Items (Roadmap Backlog)

These items are architected for clean integration later:

### 4.3 Goal Creation in Category View (Parked)
- **Concept**: Allow users to set quantitative targets inside `TemplateDetailScreen`.
- **Target Types**:
  - Target Frequency (e.g. *"Log at least 4 times per week"*).
  - Target Numeric Ceiling (e.g. *"Keep monthly expenses under target"*).
  - Target Numeric Floor (e.g. *"Drink at least 3,000 ml water daily"*).
- **UI Components**: Circular progress indicators and milestone badges.

### 4.4 Dashboard Creation (Parked)
- **Concept**: A custom dashboard builder allowing users to design multi-widget dashboards.
- **Capabilities**:
  - Drag-and-drop widget layout.
  - Chart types using `fl_chart`: Pie charts (tag breakdown), Time-series line graphs, Bar charts (day-of-week distribution).
  - Custom aggregation formulas across multiple categories.

### 4.5 Future Horizons (Parked)
- **4.5.1 BYOK AI Insights & Analytics**: Context-locked prompt cards querying SQLite summaries directly with user Gemini/OpenAI API keys.
- **4.5.2 Android Home Screen Glance Widgets**: Home screen widgets for live balances, habit streaks, and 1-tap quick log deep links.
- **4.5.3 Multi-Device Peer Sharing**: P2P export/sync and shared category ledgers.

---

## 6. Implementation Chunks & Milestones

### Chunk 1: Settings Foundation & Local Backup
- **Tasks**:
  1. Create `SettingsScreen` replacing the WIP placeholder in `MainNavigationScreen`.
  2. Implement `LocalBackupService` for checkpointing SQLite, exporting backup files via `file_picker`, and safe database restoration with automatic safety backups.
  3. Build Settings UI sections for Data & Storage.
- **Deliverables**: Functional local backup and restore flow with validation dialogs.

### Chunk 2: Google Sign-In & Google Drive Cloud Backup (Settings)
- **Tasks**:
  1. Build `AuthService` and `AuthBloc` handling Google Sign-In, profile state, and sign-out.
  2. Build `GoogleDriveBackupService` utilizing `googleapis` Drive API v3 to upload/download snapshots to the Drive `appDataFolder`.
  3. Integrate Google Sign-In button, profile card, and Drive backup/restore UI in `SettingsScreen`.
- **Deliverables**: Google Sign-In and Google Drive cloud backup/restore in Settings.

### Chunk 3: Customization, Material You & Preferences Engine
- **Tasks**:
  1. Add `dynamic_color` dependency and configure `DynamicColorBuilder` in `AppTheme` / `main.dart` to support Material You theming.
  2. Create `PreferencesBloc` managing ThemeMode, Material You vs. custom accent presets, first-day-of-week, and date/time format preferences.
  3. Build customization selectors in `SettingsScreen`.
- **Deliverables**: Material You dynamic theming, custom accent presets, and regional format controls.

### Chunk 4: Home Page Brand & Standalone Greeting Engine (Completed)
- **Tasks**:
  1. Created `HomeScreen` replacing the WIP placeholder in `MainNavigationScreen`.
  2. Implemented `GreetingHelper` generating clean `"[Greeting]!"` greetings based on time of day and special holidays.
  3. Built Home header with "Vidha" brand title and dynamic greeting (clean interface with no account banners).
- **Deliverables**: Welcoming Home header with intelligent dynamic greetings.

### Chunk 5: Categories Filter & Dashboard Metric Cards
- **Tasks**:
  1. Build horizontal category filter bar on Home.
  2. Implement `HomeDashboardBloc` to aggregate monthly totals, streaks, and category-specific stats.
  3. Render summary cards with quick-action shortcuts.
- **Deliverables**: Reactive category filtering and real-time ledger metrics.

### Chunk 6: GitHub-Style Monthly Calendar Heatmap
- **Tasks**:
  1. Implement `HeatmapCalculator` to query daily log frequency distributions for any month and category.
  2. Build custom `MonthlyHeatmapWidget` with color intensity grading (0 to 4 levels) adhering to the active dynamic color palette.
  3. Add month navigation (`< Prev`, `Next >`, `Today`) and first-day-of-week alignment.
  4. Create day inspection bottom sheet with deep-link navigation to `LogsScreen`.
- **Deliverables**: Interactive GitHub-style monthly activity heatmap.

### Chunk 7: Testing & Verification
- **Tasks**:
  1. Unit tests for `GreetingHelper`, `LocalBackupService`, and `HeatmapCalculator`.
  2. Widget tests for `SettingsScreen`, `HomeScreen`, and `MonthlyHeatmapWidget`.
  3. Integration verification for local backup export/import and Google Sign-In flows.
- **Deliverables**: Full test suite verifying Phase 4 features.

---

## 7. Verification & Quality Checklist

| Component | Test Case | Success Criteria |
| :--- | :--- | :--- |
| **Local Backup** | Export database snapshot | Valid `.sqlite` file generated and saved via file picker. |
| **Local Restore** | Pick and restore backup | Database replaced safely, existing data backed up, Blocs reloaded. |
| **Google Auth** | Sign in with Google (Settings) | User profile and email display correctly in Settings; avatar loads. |
| **Google Drive** | Backup to AppData | Snapshot uploaded to Drive `appDataFolder`; timestamp updated. |
| **Drive Restore**| Restore from Drive | Available backups listed; selected backup downloaded and restored. |
| **Theme Palette** | Material You / Custom Presets | App seamlessly applies Material You dynamic palette or selected custom preset. |
| **Greeting** | Change time of day / holiday | Displays punchy `"[Greeting]!"` reflecting morning, afternoon, evening, night, or holiday. |
| **Heatmap** | Monthly log activity | Heatmap squares render correct color intensity based on log volume. |
| **Heatmap Tap** | Tap specific day square | Bottom sheet displays exact day's logs with navigation link to `LogsScreen`. |
| **Category Filter**| Select category chip | Heatmap and metric cards update to show only that category's data. |

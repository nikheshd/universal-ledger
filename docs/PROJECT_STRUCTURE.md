# Flutter Project Structure: Universal Ledger

A Flutter project might look overwhelming at first because it contains files for many different operating systems. However, as a Flutter developer, **you will spend 99% of your time in just two places: the `lib/` folder and `pubspec.yaml`.**

## The Core Files (Where you do your work)

* **`lib/`**: This is the heart of your application. All of the Dart code you write goes in here.
  * **`lib/main.dart`**: This is the entry point of your app. When the app launches, this is the very first file that runs.
  * **`lib/database/`**: Contains the local database configuration.
    * `database.dart`: The custom schema rules you write.
    * `database.g.dart`: The generated SQL mapping code (never edit this manually).
  * **`lib/blocs/`**: Contains the `flutter_bloc` state management code that separates business logic from UI.
    * `templates/`: Manages the library of templates.
    * `logs/`: Manages the chronological history of ledger entries.
    * `goals/`: Manages category goals, targets, versioning history, and evaluations.
    * `preferences/`: Manages user theming, streak flame animations, and visual preferences.
    * `repetitive_logs/`: Manages scheduled and repetitive recurring log configurations.
    * `cloud_backup/`: Manages Google Drive backups, auto-backup cadence, and restore.
    * `donation/`: Manages optional Google Play Billing donation tiers and purchase lifecycle.
    * `notifications/`: Manages local notification scheduling, Android channel sync, and notification history.
    * `settings/`: Manages data imports, local backup files, and database cleanup.
  * **`lib/services/`**: Core platform and business services.
    * `auth/`: `auth_service.dart` (zero-popup Google/Firebase session management) and `drive_token_service.dart` (Cloud Function OAuth exchange/refresh + `FlutterSecureStorage`).
    * `backup/`: `google_drive_backup_service.dart` (`appDataFolder` sync), `local_backup_service.dart` (SQLite snapshot/restore), and `auto_backup_scheduler.dart` (`WorkManager` periodic background backup).
    * `donation/`: `donation_service.dart` (Google Play Billing wrapper for consumable donation tiers).
    * `notifications/`: `notification_service.dart` (local notification scheduling & Android channel sync), `due_logs_notification_scheduler.dart` (`WorkManager` start-of-day due logs summary check), `fcm_service.dart` (Firebase Cloud Messaging topic sync, foreground display & background handler), and `notification_history_service.dart` (local history storage).
    * `home_widget_service.dart`: Android home screen widget synchronization for Activity Calendar (`HeatmapWidgetProvider`), Goal Summary cards (`GoalWidgetProvider`, `GoalCompactWidgetProvider`), Custom Summary cards (`CustomSummaryWidgetProvider`), and 1x1 action shortcuts (`QuickLogWidgetProvider`, `ImportWidgetProvider`) via `home_widget`.
* **`functions/`**: TypeScript Firebase Cloud Functions (`exchangeDriveAuthCode`, `refreshDriveAccessToken`) for stateless Google Drive OAuth token exchange/refresh.
  * **`lib/models/`**: Domain models and cross-cutting enums.
    * `overview_period.dart`: Time periods for overview metrics and streak calculations (`daily`, `weekly`, `monthly`, `yearly`).
    * `app_preferences.dart`: User preference models and enums.
    * `default_templates.dart`: Pixel 11 starter categories, preset goals (All expenses, Macros, Thread the needle), and preset automations (Fuel).
    * `goal_models.dart`: Goal types, conditions, frequencies, and period/milestone evaluation structures.
    * `goal_dashboard_models.dart`: Goal dashboard variants, aggregation/average/smoothing enums, persisted `GoalDashboardConfig`, and shape-based eligibility.
    * `custom_dashboard_models.dart`: Goal-free custom dashboard variants (`tagPie`, `upcomingLogs`, `kpiSummary`, `historicSeries`), `TagMultiMode`, and `CustomDashboardConfig`.
    * `notification_models.dart`: Notification channel registry and notification history item/filter models.
    * `automation_rule.dart`: Model for automated child-log generation across categories with dynamic formulas.
  * **`lib/utils/`**: Utilities and calculators.
    * `app_haptics.dart`: Centralized tactile feedback vocabulary (`selection`, `tap`, `confirm`, `heavy`) for tabs, toggles, creations, and deletions.
    * `duration_utils.dart`: Duration (`hr:min`) formatting and parsing utilities for duration numeric fields.
    * `heatmap_calculator.dart`: Computes calendar distributions, intensity levels, and daily, weekly, monthly, and yearly streaks.
    * `goal_period_calculator.dart`: Calculates frequency period boundaries and labels with global defaults and per-goal overrides.
    * `goal_evaluator.dart`: Evaluates metric formulas, smart parent/child anti-double-counting, and tag filters.
    * `goal_dashboard_calculator.dart`: Computes Pacing/Burn-Up, Historic Series (with target version markers & `Per Day`/`Per Log` rollups), and Milestone Trajectory series.
    * `custom_dashboard_calculator.dart`: Computes Tag Pie slices (`primaryOnly` vs `eachTag`, period stepping), Upcoming/Overdue/Scheduled totals, KPI Summary, and goal-free History series.
  * **`lib/widgets/`**: Reusable standalone presentation components.
    * `app_notification.dart`: Custom floating toast overlay positioned below screen center with semantic leading icons (including the Vidha checkmark), scale/fade/slide transition, and instant dismiss on interaction.
    * `streak_fire_widget.dart`: Lottie-animated flame indicating active user streaks with Low, Medium, and High heat tiers.
    * `bootup_animations.dart`: Viewport-aware 900ms bootup animation coordinator, odometer count-up counter, and heatmap grid shuffler for Home dashboard cards.
    * `paced_progress_bar.dart`: Reusable progress bar with semantic limit overrides, customizable height, and period elapsed pace marker.
    * `category_filter_bar.dart`: Reusable horizontal category filter bar styled with category icons and accent color seeds.
    * `category_picker_modal.dart`: Unified category picker sheet modal used across Add Log, Goals, and Automations.
    * `donation_sheet.dart`: Reusable donate action icon (`DonateIconButton`) and themed optional donation bottom sheet.
    * `dotted_add_card.dart`: Full-width dotted-border action card used at the bottom of Home and Categories lists.
    * `duration_timer_card.dart`: Live `hh:mm:ss` wall-clock timer card (`Start`, `Pause`, `Resume`, `Reset`) used in full-screen duration log mode.
    * `goal_charts/`: Native `CustomPaint` Goal Dashboard widgets (`segmented_count_progress.dart`, `pacing_burnup_chart.dart`, `historic_series_chart.dart`, `milestone_trajectory_chart.dart`, `goal_dashboard_card.dart`, `goal_chart_shared.dart`).
    * `custom_charts/`: Custom Dashboard widgets (`tag_pie_chart.dart`, `stacked_bar_chart.dart`, `upcoming_logs_card.dart`, `custom_dashboard_card.dart`, `custom_dashboard_drill_down_sheet.dart`).
  * **`lib/screens/`**: Contains the UI layout and visual components.
    * `main_navigation_screen.dart`: The global bottom navigation shell.
    * `home/`: The Daily Hub including contextual greetings, activity hub, customizable section layout (`home_layout_service.dart`), pinned goal progress cards (`home_goal_card.dart`), calendar cards, day inspection sheet with category summaries and interactable log cards, and heatmap visualizations.
    * `templates/`: Contains the templates library, category view, goal creation (`create_goal_screen.dart`), goal performance and target versions (`goal_detail_screen.dart`), AI-ready goal data export modal (`export_goal_modal.dart`), goal period history drill-down modal (`goal_period_drill_down_sheet.dart`), and formula builder (`goal_formula_editor_bottom_sheet.dart`).
    * `logs/`: Contains the chronological ledger screens.
    * `notifications/`: Full-screen notification history (`notification_history_screen.dart`) with All/Unread/Read filters and Clear All.
    * `settings/`: Settings screens for Data & Storage, Cloud Sync, Customization & Theming, Notifications (`notification_settings_screen.dart`), Privacy (`privacy_settings_screen.dart`), Goals (`goals_settings_screen.dart`), Dashboards (`dashboards_settings_screen.dart` + `create_custom_dashboard_sheet.dart`), Automations (`automations_settings_screen.dart`), Log History (`log_history_settings_screen.dart`), Help & Guides (`help_settings_screen.dart` with category filters, step-by-step guides, tips, and clarifications), and About Vidha (with key capabilities and comprehensive release notes).
* **`pubspec.yaml`**: This is the configuration file for your project. You use this to add external packages (like `drift` for your database or `uuid` for generating IDs), manage your app's version number, and declare assets like custom fonts or images.
* **`assets/`**: Contains static assets bundled with the app.
  * `animations/`: Lottie vector JSON animations (`Calm Flame.json`, `Fire.json`, `Soguk Seri Atesi.json`).
  * `logo/`: Application logos, branding icons, and the Vidha toast checkmark (`vidha_tick.png`).
* **`AGENTS.md`**: This is a custom file specific to your project containing the architectural guidelines and boundaries for this ledger app (e.g., reminding us not to use Riverpod and to stick to `flutter_bloc`).

## The Supporting Folders (The platforms and tools)

* **`android/`, `windows/`, `macos/`, `ios/`, `linux/`, `web/`**: These folders contain the platform-specific boilerplate code required to turn your Dart code into actual apps for their respective platforms. You rarely need to touch these unless you are changing app icons, modifying permissions, or adding custom native SDKs.
* **`test/`**: This is where you write automated tests to verify your Dart code works correctly. 
* **`.dart_tool/` & `build/`**: These are hidden/temporary folders where Flutter stores generated files (like our `database.g.dart` build cache) and the final compiled applications. You can completely ignore these; they are automatically managed by the system.
* **`.gitignore`**: A standard file that tells Git (version control) which files and folders to ignore when saving your code (like the `build/` folder).

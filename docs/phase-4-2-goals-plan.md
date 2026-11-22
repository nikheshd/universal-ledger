# Phase 4.2 Plan: Goals & Goal History Engine

## 1. Overview & Vision
Phase 4.2 introduces **Goals** into Vidha. Goals enable users to define, track, and evaluate targets against their ledger entries inside any Category (Template).

A Goal can be either:
1. **Recurring Goal**: Evaluated over a repeating frequency (`Daily`, `Weekly`, `Monthly`, `Yearly`) against an aggregated metric formula (e.g., `SUM(Calories) ≤ 2200 kcal`, `SUM(Protein) ≥ 140 g`, `SUM(Expenses) ≤ $500/week`).
2. **Milestone Goal**: Reaching a target numeric value by a specific deadline from a baseline (e.g., reaching `68.0 kg` from `62.7 kg` by `Mar 1, 2027`).

Goals support **Target Versioning** via the unique **"Update Goal"** mechanism: past periods preserve the target that was active at that time, and dashboard cards evaluate historical progress accurately without retroactively skewing past performance.

---

## 2. Contextual Review & App Alignments (Flagged Items)

| Proposed Item | Codebase Context & Alignment | Resolution / Decision |
|---|---|---|
| **Database Tables** | `AGENTS.md` wide table rule states all user logs live in `Logs`. Auxiliary tables (`Tags`, `LogRelations`, `RepetitiveLogs`, `ScheduledLogs`) exist in Drift. | Add two dedicated Drift tables: `Goals` and `GoalVersions` (Drift schema version upgrade from 8 to 9). `Logs` remains the sole wide table for ledger events. |
| **Parent-Child Double Counting** | Dinner meal (parent) + food ingredients (child) both hold calories in the same category. Counting both doubles the calories. | Implement the smart anti-double-counting filter: if a child log has `parentLogId != null` and its parent has the **same category** (`templateId`), it is automatically excluded from goal aggregations. If the parent is of a *different* category, the child log is included. |
| **Tag Filtering (Include vs Exclude)** | Logs support `tag1..10`. User requirement: users can either include tags or exclude tags, never both at once. | 3-state segmented filter: `All Tags` \| `Include Only` (match any selected tag) \| `Exclude` (reject logs with any selected tag). |
| **Period Boundary Defaults** | Goal frequencies should inherit user preferences by default and allow per-goal overrides. | Inherit defaults from `PreferencesService` (`keyStartOfDayTime`, `keyFirstDayOfWeek`, `keyStartOfMonthDay`). Store optional overrides on `Goals` (`customStartOfDay`, `customStartOfWeek`, `customStartOfMonth`, `customStartOfYear`). |
| **Update Goal vs Edit Goal** | When a target changes, past dashboard and history should reflect previous targets. | **Update Goal**: Atomically closes the active version (`effectiveTo = yesterday`) and creates a new active version starting `today`. (If active version already started today, updates in-place to avoid 0-day slices).<br/>**Edit Goal**: Edits title, notes, or styling. Core query formula, category, and goal type are locked.<br/>**Edit Version**: Allows correcting typos in past or current version target values or dates. |
| **Formula & Metric Builder** | Token-based expression builder for `SUM`, `AVG`, `COUNT`, `MIN`, `MAX`, `LATEST` and arithmetic expressions. | Adapt existing `FormulaEditorBottomSheet` (`lib/screens/templates/widgets/formula_editor_bottom_sheet.dart`) into `GoalFormulaEditorBottomSheet` supporting Simple Mode (single metric) and Formula Mode (keypad with metric tokens, operators `+`, `-`, `*`, `/`, `(`, `)`, and constants). |
| **Theme Adherence** | `AGENTS.md` strict theme rule: no hardcoded colors. | All UI cards, progress bars, status pills, and formula chips must read colors and styles exclusively from `Theme.of(context)` / `colorScheme` / `AppStyles`. |

---

## 3. Database Schema Specification

### 3.1 Table: `Goals`
```dart
@TableIndex(name: 'idx_goals_template', columns: {#templateId})
@TableIndex(name: 'idx_goals_status', columns: {#status})
class Goals extends Table {
  TextColumn get id => text().clientDefault(() => uuid.v4())();
  TextColumn get templateId => text().references(Templates, #id)();

  TextColumn get title => text()();
  TextColumn get notes => text().nullable()();

  /// 'active' | 'paused' | 'archived'
  TextColumn get status => text().withDefault(const Constant('active'))();

  /// 'recurring' | 'milestone'
  TextColumn get goalType => text().withDefault(const Constant('recurring'))();

  /// 'atLeast' (≥) | 'atMost' (≤) | 'between' (Range)
  TextColumn get targetCondition => text().withDefault(const Constant('atLeast'))();

  /// 'daily' | 'weekly' | 'monthly' | 'yearly' (nullable for milestone)
  TextColumn get frequency => text().nullable()();

  /// Metric query formula string, e.g. "SUM(numeric1)" or "(SUM(numeric1) / COUNT)"
  TextColumn get formula => text()();

  /// Optional unit label displayed with evaluated target, e.g. "kcal", "kg", "$"
  TextColumn get unitLabel => text().nullable()();

  /// 'none' | 'include' | 'exclude'
  TextColumn get tagFilterMode => text().withDefault(const Constant('none'))();

  /// JSON list of tag names or IDs to filter: ["Breakfast", "Lunch"]
  TextColumn get tagFiltersJson => text().nullable()();

  /// Optional per-goal boundary overrides (null = inherit global settings)
  TextColumn get customStartOfDay => text().nullable()(); // 'HH:mm' e.g. '04:00'
  IntColumn get customStartOfWeek => integer().nullable()(); // 1-7
  IntColumn get customStartOfMonth => integer().nullable()(); // 1-31
  IntColumn get customStartOfYear => integer().nullable()(); // 1-12

  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  DateTimeColumn get createdAt => dateTime().clientDefault(() => DateTime.now())();
  DateTimeColumn get updatedAt => dateTime().clientDefault(() => DateTime.now())();

  @override
  Set<Column> get primaryKey => {id};
}
```

### 3.2 Table: `GoalVersions`
```dart
@TableIndex(name: 'idx_goal_versions_goal', columns: {#goalId})
@TableIndex(name: 'idx_goal_versions_dates', columns: {#effectiveFrom, #effectiveTo})
class GoalVersions extends Table {
  TextColumn get id => text().clientDefault(() => uuid.v4())();
  TextColumn get goalId => text().references(Goals, #id)();

  /// Start date of this target version window
  DateTimeColumn get effectiveFrom => dateTime()();

  /// End date of this target version window (null indicates currently active version)
  DateTimeColumn get effectiveTo => dateTime().nullable()();

  /// Single target value for 'atLeast' or 'atMost'
  RealColumn get targetValue => real().nullable()();

  /// Range targets for 'between'
  RealColumn get minTarget => real().nullable()();
  RealColumn get maxTarget => real().nullable()();

  /// Milestone attributes (null for recurring goals)
  RealColumn get startValue => real().nullable()();
  DateTimeColumn get targetDate => dateTime().nullable()();

  DateTimeColumn get createdAt => dateTime().clientDefault(() => DateTime.now())();
  DateTimeColumn get updatedAt => dateTime().clientDefault(() => DateTime.now())();

  @override
  Set<Column> get primaryKey => {id};
}
```

---

## 4. Evaluation Engine & Business Logic

### 4.1 Boundary Calculation (`GoalPeriodCalculator`)
Given a frequency (`daily`, `weekly`, `monthly`, `yearly`), a date, and resolved boundary settings:
- **Daily**: Computes `[startOfDay, endOfDay]` taking `startOfDayTime` into account (e.g. 04:00 AM to 03:59:59 AM next day).
- **Weekly**: Computes `[startOfWeek, endOfWeek]` taking `firstDayOfWeek` and `startOfDayTime` into account.
- **Monthly**: Computes `[startOfMonth, endOfMonth]` taking `startOfMonthDay` into account.
- **Yearly**: Computes `[startOfYear, endOfYear]` taking `startOfYear` month into account.

### 4.2 Query & Anti-Double-Counting Filter
For a given goal and date window:
1. Query `Logs` where `templateId == goal.templateId` and `logTime >= windowStart` and `logTime <= windowEnd`.
2. **Exclude same-category child logs**: If `log.parentLogId != null`, query parent log. If `parent.templateId == goal.templateId`, exclude the child log.
3. **Apply Tag Filter**:
   - If `tagFilterMode == 'include'`: Keep only logs containing at least one tag in `tagFiltersJson`.
   - If `tagFilterMode == 'exclude'`: Keep only logs containing none of the tags in `tagFiltersJson`.

### 4.3 Aggregation & Formula Evaluation (`GoalEvaluator`)
1. Extract distinct metric tokens referenced in the formula:
   - `SUM(numX)`, `AVG(numX)`, `MIN(numX)`, `MAX(numX)`, `LATEST(numX)`, `COUNT`.
2. Compute the value of each metric from the filtered logs.
3. Replace metric tokens in the arithmetic formula with evaluated numeric values.
4. Safely compute the arithmetic expression via `FormulaEvaluator`.
5. Guard against division by zero (returns `null` / indicates no logs).
6. Compare evaluated value against the active version's target:
   - `atLeast`: `val >= targetValue`
   - `atMost`: `val <= targetValue`
   - `between`: `val >= minTarget && val <= maxTarget`
7. Compute status:
   - Past periods: `Met` (green) or `Missed` (red/amber).
   - Current active period: `In Progress` with progress percentage and remaining delta.

---

## 5. UI/UX Specifications

### 5.1 Category View Integration (`TemplateDetailScreen`)
- Add a **Goals** section in `TemplateDetailScreen`.
- If no goals exist: A clean empty-state card with "+ Set a Goal" button explaining recurring and milestone goals.
- If goals exist: Cards showing active goals with live progress for the current period, status badge, and target value.
- Tapping a goal navigates to `GoalDetailScreen`.

### 5.2 Goal Creation / Edit Screen (`CreateGoalScreen`)
- **Category Header**: Displays current category icon and name.
- **Section 1: Goal Identity**: Title, notes/description.
- **Section 2: Metric Query Builder**:
  - Segmented toggle: `Simple Mode` vs `Formula Mode`.
  - Simple Mode: One-tap selector for Aggregation (`SUM`, `AVG`, `MIN`, `MAX`, `LATEST`) + Numeric Field (or `COUNT`).
  - Formula Mode: Interactive expression bar with chips + keypad for adding aggregations, operators (`+`, `-`, `*`, `/`, `(`, `)`), and constants.
  - Live preview test value.
- **Section 3: Tag Filtering**:
  - Segmented control: `All Logs` | `Include Tags` | `Exclude Tags`.
  - Multi-select tag chips from category's available tags.
- **Section 4: Goal Type & Frequency**:
  - Segmented toggle: `Recurring` vs `Milestone`.
  - *If Recurring*: Frequency selector (`Daily`, `Weekly`, `Monthly`, `Yearly`) + collapsible Custom Period Start overrides.
  - *If Milestone*: `Start Value` (auto-filled from latest category log, editable) + `Target Date` picker.
- **Section 5: Target Condition & Values**:
  - Condition pills: `At least (≥)` | `At most (≤)` | `Between (Range)`.
  - Dynamic numeric inputs with unit label (single input for at least/at most, min & max inputs for between).
- **Live Preview Banner**: Plain-English live summary sentence (e.g. *"Keep SUM(Calories) at most 2,200 kcal every Day"*).

### 5.3 Goal Detail Screen (`GoalDetailScreen`)
- **Header**: Goal title, category pill, condition, current active target, status badge (`Active` / `Paused`), and overflow menu (`Edit Goal`, `Pause/Resume`, `Archive`, `Delete`).
- **Tab 1: Status History (Recurring Goals)**:
  - Reverse-chronological list of frequency periods since goal creation.
  - Each period card shows: Date label, evaluated value vs active target, progress bar, and status pill (`Met`, `Missed`, `In Progress`, `Paused`).
  - Tapping a period card opens **Period Logs Drill-Down Sheet**:
    - Header: Evaluated formula breakdown (e.g. `SUM(Calories) = 2,100`, `COUNT = 4`).
    - Body: Exact logs that contributed to the period.
- **Tab 2: Target Versions**:
  - Primary **+ Update Target** button at the top (creates new version starting today, preserving past targets).
  - Reverse-chronological list of versions showing date range (`Effective From` – `Effective To`), target values, and active badge.
  - In-place edit button per version to fix typos without splitting history.

---

## 6. Implementation Chunks

### Chunk 1: Database Schema & Migration
- [x] Define `Goals` and `GoalVersions` tables in `lib/database/database.dart`.
- [x] Update `AppDatabase` schema version to `9` with migration logic in `migration.onUpgrade`.
- [x] Add CRUD queries and DAO methods in `AppDatabase` for Goals and GoalVersions.
- [x] Run `dart run build_runner build --delete-conflicting-outputs`.
- [x] Write unit tests verifying database operations, version cascading, and queries.

### Chunk 2: Goal Models, Evaluation Engine & Period Calculator
- [x] Create domain models: `GoalType`, `GoalCondition`, `GoalFrequency`, `GoalStatus`, `TagFilterMode`, `PeriodEvaluationStatus`, `GoalPeriodWindow`, `GoalPeriodEvaluation`, `MilestoneEvaluation` in `lib/models/goal_models.dart`.
- [x] Implement `GoalPeriodCalculator` handling start-of-day/week/month/year resolution with global defaults and per-goal overrides.
- [x] Implement `GoalEvaluator` for calculating metric queries (`SUM`, `AVG`, `MIN`, `MAX`, `LATEST`, `COUNT`) with anti-double-counting filter and tag include/exclude filters.
- [x] Write thorough unit tests for formula evaluation, period window calculation, and parent/child anti-double-counting.

### Chunk 3: Goals BLoC State Management
- [x] Create `GoalsEvent`, `GoalsState`, and `GoalsBloc` in `lib/blocs/goals/`.
- [x] Implement event handlers:
  - `LoadGoalsForTemplate` / `LoadAllGoals`
  - `CreateGoal` (creates Goal + initial GoalVersion atomically)
  - `UpdateGoalTarget` (creates new GoalVersion, closes previous)
  - `EditGoalMetadata` (updates title, notes, etc.)
  - `EditGoalVersion` (in-place fix)
  - `TogglePauseGoal`, `ArchiveGoal`, `DeleteGoal`
- [x] Register `GoalsBloc` in `main.dart` / routing shell.
- [x] Write BLoC tests using `bloc_test`.

### Chunk 4: Goal Creation & Formula Builder UI
- [x] Create `GoalFormulaEditorBottomSheet` with Simple Mode and Formula Mode.
- [x] Implement `CreateGoalScreen` with dark card styling, condition pickers, dynamic numeric inputs, tag filter chips, and live plain-English preview banner.
- [x] Integrate auto-fill baseline for Milestone goals.
- [x] Ensure strict adherence to `Theme.of(context)` without hardcoded colors.

### Chunk 5: Category View Integration & Goal Detail Screen
- [x] Add Goals section into `TemplateDetailScreen` with active goal cards and "+ Add Goal" trigger.
- [x] Build `GoalDetailScreen` with:
  - Segmented tabs: `Status History` | `Target Versions` (Recurring) or Progress Header | `Target Versions` (Milestone).
  - Status History cards with progress bars and status pills.
  - Period drill-down sheet showing contributing logs and formula breakdown.
  - Target Versions timeline with "+ Update Target" modal and in-place edit actions.
  - Overflow menu actions: Pause/Resume, Edit, Archive, Delete.

### Chunk 6: Verification, Widget Tests & Documentation
- [x] Write widget tests for Goal creation, formula builder, and goal detail tabs.
- [x] Verify anti-double-counting with grouped/child logs.
- [x] Update `docs/PROJECT_STRUCTURE.md` and `README.md`.
- [x] Verify full static analysis (`dart analyze`) passes cleanly.

### Chunk 7: Multi-Metric Extension & UI/UX Polish (Completed)
- [x] **Multi-Metric Schema & Database Migration (v10)**:
  - Added `metricsJson` column to `Goals` table to serialize list of `GoalMetricDefinition`s (`id`, `name`, `formula`, `unitLabel`, `targetCondition`).
  - Added `metricsTargetsJson` column to `GoalVersions` table to serialize target thresholds map (`targetValue`, `minTarget`, `maxTarget`, `startValue`) keyed by metric ID.
  - Safe migration logic with SQLite `PRAGMA table_info` runtime verification.
- [x] **App Settings Start of Year Selection**:
  - Added `keyStartOfYearMonth` (1..12, default January = 1) in `PreferencesService`.
  - Added `UpdateStartOfYearMonthRequested` in `PreferencesBloc` & state.
  - Added Start of Year month picker bottom sheet in `AppearanceSettingsScreen`.
- [x] **Strict Clean UI & Removal of Extraneous Pretext**:
  - Removed all title suggestions, prefill pretext, and clutter from goal creation.
  - Removed all AI/sparkle icons across goals interface.
  - Added `PopScope` with discard changes confirmation dialog when popping `CreateGoalScreen` with unsaved inputs.
- [x] **Multi-Metric Goal Creation Flow**:
  - Clean Goal Title input + DateTime card for Goal Version 1 `effectiveFrom`.
  - Collapsible description input ("Add description").
  - Uniform 3-mode Tag Filter toggle (`None`, `Include`, `Exclude`) with category tag boxes.
  - Tiered frequency boundary overrides (Daily: Day; Weekly: Day+Week; Monthly: Day+Week+Month; Yearly: Day+Week+Month+Year) with Reset Defaults button.
  - Gated "+ Add Metric" button opening bottom sheet with baseline auto-evaluation from latest matching log for milestones.
  - Staged metrics cards with edit/delete actions and live multi-metric summary.
- [x] **Category View Integration**:
  - Updated `_buildGoalSummaryCard` in `TemplateDetailScreen` to display multi-metric goal name, type chip, status badge, and individual progress bars for each configured metric.
  - Tapping card navigates to `GoalDetailScreen` (Goal View).
- [x] **Goal View (`GoalDetailScreen`) Redesign**:
  - Redesigned like Category View with:
    - Hero Card (Icon, Title, Status badge, Category pill, expandable notes).
    - Tag Filters Card (Active mode, tag chips, anti-double-counting guarantee).
    - Period & Schedule Settings Card (Boundaries display with Custom/Default badges, or Milestone deadline).
    - Configured Metrics Card (Cards for each metric showing `#1 Name`, units, query formula, target conditions, and milestone baseline).
    - Segmented Tabs: `Status History` | `Target Versions`.
    - `Status History`: period cards with multi-metric progress indicators and drill-down modal sheet with formula breakdown and contributing logs.
    - `Target Versions`: timeline of versions with "+ Update Target" modal (supporting targets for all metrics) and in-place edit modal.
- [x] **Test Suite & Static Analysis**:
  - All 30 unit, BLoC, and widget tests passing.
  - `dart analyze` passes with 0 errors/warnings.

### Chunk 8: User Feedback Refinements & Dedicated Settings Hubs (Completed)
- [x] **AI Icon Removal**: Replaced `Icons.auto_awesome` in `GoalFormulaEditorBottomSheet` with `Icons.tune`. Verified 0 AI/sparkle icons exist in the goals flow.
- [x] **Goal & Version Target Synchronization**:
  - Editing the main goal in `CreateGoalScreen` propagates target changes to the active `GoalVersion` via `EditGoalVersionRequested`.
  - Updating a target version updates the parent goal's `updatedAt` to notify all BLoC subscribers.
- [x] **First Goal Version Start Day Modification**:
  - Allowed modifying `effectiveFrom` date for Version 1 in `CreateGoalScreen` and in `GoalDetailScreen` in-place edit modal.
- [x] **Start of Week Display Logic**:
  - `Start of Week` override only shown for `Weekly` frequency (Daily, Monthly, and Yearly do not care about week start).
- [x] **Tag Filter Mode Switch Reset**:
  - Switching between `Include` and `Exclude` automatically clears selected tags.
- [x] **Period Drill-Down All Logs Toggle**:
  - Added a "Show all logs" / "Contributing only" toggle next to "Contributing Logs" in the period drill-down sheet, showing all category logs for the window with filtered/excluded indicators.
- [x] **Separate Settings Screens for Goals & Automations**:
  - Created `GoalsSettingsScreen` (`lib/screens/settings/goals_settings_screen.dart`) with top category filter bar matching the home tab, status chips, multi-metric goal cards, "+ Add Goal", and full edit/view/pause/archive/delete capabilities.
  - Created `AutomationsSettingsScreen` (`lib/screens/settings/automations_settings_screen.dart`) with top category filter bar, source -> target flow cards, enable/disable switches, edit, delete, and "+ Add Automation".
  - Created reusable `CategoryFilterBar` widget (`lib/widgets/category_filter_bar.dart`).
  - Added `goals` and `automations` cards to `SettingsScreen` and `kDefaultSettingsCardOrder` in `PreferencesService`.
- [x] **Cohesive 7x4 Calendar Grid for Start of Month**:
  - Converted `Start of Month` picker in `CreateGoalScreen` and `AppearanceSettingsScreen` from separate outline boxes to an aesthetic, borderless 7x4 calendar grid.
- [x] **Comprehensive Test Coverage**:
  - Created `test/goals_and_automations_settings_test.dart`.
  - Full test suite passes (526 tests passing, 0 failures).
  - Static analysis (`dart analyze`) passes with 0 issues.

### Chunk 9: UI/UX Aesthetic Consistency & Target History Precision (Completed)
- [x] **Latest Goal Version Targets Displayed on Goal View**:
  - `GoalDetailScreen` Configured Metrics card actively parses `metricsTargetsJson` of the active `GoalVersion` and displays current live target thresholds alongside metric definitions.
- [x] **Update Target Auto-fill & Unchanged Error Guard**:
  - "+ Update Target" modal auto-populates input fields with values from the current active version.
  - If user attempts to save without modifying any target values, an upfront error notification is shown ("No target changes made. An update must change at least one target value.") and save is prevented.
- [x] **Distinct Version Creation**:
  - Removed same-day in-place overwrite in `updateGoalTargetVersion`. Every update cleanly closes the prior version and produces a new version record.
- [x] **Collapsible Description Card in Category Create/Edit**:
  - Replaced inline description row in `CreateTemplateScreen` with the collapsible card pattern from `CreateGoalScreen` ("+ Add description" button, card with clear/close action and multi-line field).
- [x] **Settings Cards Compactness & Typography Polish**:
  - Removed descriptive subtitle text under 'Automations' and 'Goals' titles in settings screens.
  - Reduced outer margins and padding for goal and automation cards.
  - Metrics rows in `GoalsSettingsScreen` and `TemplateDetailScreen` feature compact `#1`, `#2` index badges matching numerics styling in Category View.
- [x] **Empty Initial State for Metric Unit & Query Formula**:
  - In `CreateGoalScreen`, unit and formula fields start unpopulated without category defaults or auto-fills; users explicitly select formulas via `GoalFormulaEditorBottomSheet`.
- [x] **Goal Card First Row Alignment**:
  - Vertically centered category pill, frequency badge, status pill, and actions menu with `CrossAxisAlignment.center`.
- [x] **Universal Category Redirection**:
  - Tapping category badges anywhere (Goal cards, Automations cards, Goal View hero) immediately navigates to `TemplateDetailScreen`.
- [x] **Show All Logs Redirect to Central Ledger**:
  - Replaced inline category logs modal toggle with "Show All Logs" action in period drill-down sheet that redirects to `LogsScreen` filtered to the category, period date range, and included tags.

### Chunk 10: Period Navigation, Compact History Metrics & System Tag Cleanliness (Completed)
- [x] **Period History Drill-Down `<` and `>` Navigation**:
  - In `GoalDetailScreen` drill-down sheet, added `<` (previous/earlier period) and `>` (next/newer period) navigation buttons in the header row.
  - Users can cycle smoothly through evaluation history periods directly without dismissing the sheet.
  - Buttons automatically disable when reaching the boundaries (oldest evaluation or current period).
- [x] **Compact Metric History UI**:
  - Both on the status history period cards and inside the drill-down sheet, metrics data is formatted with compact `#1`, `#2` index badges matching the numerics styling in Category View (`TemplateDetailScreen`).
  - Includes progress bar and clear value/target display in a slim single row.
- [x] **Contributing Logs Preapplied Filters on Central Ledger**:
  - Tapping "Show All Logs" in the period drill-down sheet preapplies category ID, the period window's `DateTimeRange`, and any tag filters to `LogsScreen`.
  - `LogsScreen.initState` preserves `_sessionFilterCriteria` (date range and tags) when triggered externally rather than wiping them with defaults.
- [x] **Effective From & To Store Time and Time is Editable**:
  - Replaced date-only pickers with combined date + time picker `_pickDateTime` in `_showUpdateTargetModal` and `_showInPlaceEditModal`.
  - Formatted version timelines with 12-hour AM/PM timestamps (`Jan 15, 2026 09:30 AM – Present`).
- [x] **Only Active Goal Version Can Be Edited**:
  - In `GoalDetailScreen` -> "Target Versions" tab, the edit button is only rendered for the currently active goal version (`v.effectiveTo == null`). Historical closed versions cannot be edited.
- [x] **Category Pill Redirection Without Chevron**:
  - Removed `>` (`Icons.chevron_right_rounded`) symbol from category badge in `GoalDetailScreen` hero banner while keeping the pill tappable for category navigation.
- [x] **Settings Category Filter Respects Custom Tab Ordering**:
  - Loaded custom category order via `CategoryOrderService.loadOrder()` and sorted templates in `GoalsSettingsScreen` and `AutomationsSettingsScreen`.
- [x] **System Tags Excluded from Log Copy and Suggestions**:
  - System tags (`Imported`, `Repetitive`, `No Tag`, `⤓`, `🔁`, etc.) are stripped when copying a log or applying title suggestions in `QuickLogBottomSheet`.
  - Neither copied parent logs nor cloned child logs inherit system tags.
- [x] **Comprehensive Testing & Zero Regressions**:
  - Added dedicated tests for active-only version editing and `<`/`>` period drill-down navigation in `test/goal_detail_screen_test.dart`.
  - All 528 tests in the full test suite pass with 0 errors.
  - `dart analyze` reports 0 issues.

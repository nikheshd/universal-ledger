# Goal Dashboards Implementation Plan

## Overview
This document outlines the architecture and phased implementation plan for **category-agnostic Goal Dashboards** in Universal Ledger.

The core principle is **shape-driven visualization**: instead of hardcoding dashboards per category, the app inspects each Goal's shape (**Type**, **Frequency**, and **Formula**) to surface only the dashboard variants and controls that make sense, while keeping **one primary visual per card**.

---

## Core Design Decisions

1. **Scope, Creation & Management:**
   - Users can create and configure **multiple dashboards for the same goal**.
   - **`GoalDetailScreen`** surfaces all configured dashboards for that goal, allows adding/configuring new ones, and lets the user **pin/unpin** any dashboard independently to the Home tab.
   - **Home Tab Add Card (`HomeCustomizeModal`):** Users can also pick and add existing goal dashboards directly from the Home tab's Add Card flow.
   - **Settings → Dashboards:** Add a dedicated **Dashboards** section in Settings (alongside Goals and Automations) to view, manage, and pin/unpin dashboards across all goals.
   - By default, goals use the compact **Current Progress** card on Home.
2. **Conditions:**
   - Only `atLeast` (`≥`) and `atMost` (`≤`) are supported (`GoalCondition.between` has been removed).
3. **Multi-Metric Goals:**
   - Multi-metric goals render on a **single chart** with a compact selector pill to view **All** metrics together or isolate a **single metric**.
4. **Solving the Two "Average" Modes:**
   - **Per-Log Average** (`SUM / count(logs)`): Best for point-in-time or per-event logs (e.g., Weight, average spend per transaction).
   - **Per-Day Average** (`SUM / days in period`): Best for additive daily totals (e.g., Nutrition, average daily spend over a month).
   - Exposed cleanly in chart display settings as: **`Average by: Per Day · Per Log`**.
   - Smart default: `Per Log` when the goal's formula uses `LATEST` or `AVG`; `Per Day` when it uses `SUM` (user-flippable anytime).
5. **Rendering, Zoom & Period Selection:**
   - Built with **native Flutter `CustomPaint` + gesture detectors** (zero new third-party packages), 100% **`Theme.of(context)`** color adherence, and wired into **`BootupAnimatedCard`** (`lib/widgets/bootup_animations.dart`) for smooth 1-second bootup animations.
   - **Period selection and zooming in/out** apply across all chart dashboard variants (Pacing/Burn-Up, Historic Series, Milestone Trajectory).
   - Keep `Per Day` / `Per Log` aggregation simple initially (don't over-restrict `COUNT` formulas) and iterate based on real usage.

---

## The 4 Goal Dashboard Variants

| Variant | Eligibility (Goal Shape) | Visual Design & Controls |
| :--- | :--- | :--- |
| **1. Current Progress** *(Default)* | Any Goal | Existing compact `PacedProgressBar` card. For `COUNT` goals with **target `≤ 7`**, renders **segmented blocks** (plus an `M T W Th F Sa Su` dot strip for **Weekly** goals, respecting `firstDayOfWeek`). |
| **2. Pacing / Burn-Up** | Recurring `Weekly` / `Monthly` / `Yearly` (`SUM` or `COUNT`) | Cumulative curve from period start to period end against the target line, with **pinch-to-zoom / pan** and touch-scrub inspection. |
| **3. Historic Series** | Any Recurring Goal (`Daily`, `Weekly`, `Monthly`, `Yearly`) | Period-by-period **Line** or **Bar** chart against the target line. Target version changes step the dashed target line up/down with a **subtle glowing dot** (no `"v2"` text label); scrubbing/tapping reveals old vs. new target values. Includes `Per Day` / `Per Log` toggle for rollups. |
| **4. Milestone Trajectory** | Milestone Goals | `Baseline → Target` linear slope from start date to target deadline against actual trend, with an optional **`None / Weekly / Monthly` Avg** smoothing toggle. |

---

## Phased Implementation Checklist

### Phase 0: Prerequisite Cleanup
- [x] Remove `GoalCondition.between` across models, evaluator, UI, import/export, and tests.

### Phase 1: Dashboard Models, Eligibility & Storage
- [x] Create `lib/models/goal_dashboard_models.dart`:
  - `GoalDashboardVariant` (`currentProgress`, `pacingBurnUp`, `historicSeries`, `milestoneTrajectory`)
  - `AverageMode` (`perDay`, `perLog`)
  - `HistoricChartStyle` (`line`, `bar`)
  - `MilestoneSmoothing` (`none`, `weekly`, `monthly`)
  - `GoalDashboardConfig` (JSON-serializable, `Equatable`)
  - Shape-based eligibility resolver & smart default helpers (inspecting `GoalType`, `GoalFrequency`, and `GoalEvaluator.metricTokenRegex` formula tokens).
- [x] Create `lib/services/goal_dashboard_service.dart`:
  - Persist per-goal `List<GoalDashboardConfig>` in `SharedPreferences`.
  - Guarantee every goal has a default `currentProgress` dashboard.
  - Use `AppLogger` for lifecycle & error logging (no user data logged).
- [x] Extend `lib/services/home_layout_service.dart`:
  - Support pinning individual dashboards via `goal_dash_<goalId>::<dashboardId>` (while keeping legacy `goal_<goalId>` entries working seamlessly as default `Current Progress` cards).
  - Support appropriate default sizing / height for chart dashboard cards vs. compact progress cards.

### Phase 2: Dashboard Data Calculator
- [x] Create `lib/utils/goal_dashboard_calculator.dart`:
  - **Pacing / Burn-Up:** Compute cumulative time-series points within the active `GoalPeriodWindow` (supporting single and multi-metric series) and target reference line.
  - **Historic Series:** Compute period-by-period series using `GoalPeriodCalculator`, resolving the active `GoalTargetVersion` per period, detecting version step-change indices (`oldTarget`, `newTarget`, `effectiveFrom`), and applying `Per Day` vs. `Per Log` rollup averages.
  - **Milestone Trajectory:** Compute `Baseline → Target` linear reference line from goal start to deadline, actual log series, and optional `Weekly` / `Monthly` moving-average smoothing.

### Phase 3: Custom Chart Widgets & Bootup Animations
- [x] Create `lib/widgets/goal_charts/` components using `CustomPaint` + `Theme.of(context)` + `BootupAnimatedCard`:
  - [x] `segmented_count_progress.dart`: Segmented blocks (`target ≤ 7`) with sequential bootup fill + `M T W Th F Sa Su` dot strip for Weekly `COUNT` goals.
  - [x] `pacing_burnup_chart.dart`: Cumulative curve(s) vs. target line, left-to-right bootup draw, pinch-to-zoom/pan, and scrub tooltip.
  - [x] `historic_series_chart.dart`: Line & Bar modes, stepped dashed target line with subtle glowing version-change dots, scrub tooltip showing period value & version change details.
  - [x] `milestone_trajectory_chart.dart`: `Baseline → Target` reference slope, actual/smoothed series, and scrub tooltip.
  - [x] Shared compact chart controls: Multi-metric filter pills (`All` / individual metric), `GoalChartInteractiveViewport` (zoom/pan/scrub), and `GoalChartPeriodPillRow`.

### Phase 4: Integration, Tests & Documentation
- [x] **`GoalDetailScreen`, `HomeCustomizeModal` & Settings Integration:**
  - `GoalDetailScreen`: Dashboards tab showing all dashboards for the goal, `+ Add Dashboard` picker (filtered by goal shape), per-dashboard settings, and **Pin / Unpin** to Home.
  - `HomeScreen` Add Card (`_showSelectGoalToAddSheet`): Allow picking/adding any goal dashboard directly from the Home tab's Add Card flow.
  - Settings: Added **Dashboards** settings screen (`lib/screens/settings/dashboards_settings_screen.dart`) alongside Goals & Automations.
- [x] **`HomeGoalCard` & `HomeScreen` Integration:**
  - Render `goal_dash_<goalId>::<dashboardId>` cards with `GoalDashboardChartCard` and `BootupAnimatedCard` integration.
  - Keep existing `goal_<goalId>` cards rendering `Current Progress` (upgrading to `SegmentedCountProgress` automatically when `COUNT` target `≤ 7`).
- [x] **Testing & Verification:**
  - Unit tests for `GoalDashboardModels` eligibility/defaults, `GoalDashboardService`, and `GoalDashboardCalculator` (including `Per Day` vs `Per Log`, version step-changes, and milestone smoothing).
  - Widget tests for segmented `COUNT` progress, chart rendering, multi-metric filtering, and Home pinning.
- [x] **Documentation:**
  - Updated `docs/PROJECT_STRUCTURE.md` with all new models, services, utils, screens, and chart widgets.

---

## Finer Details to Refine as We Go
- **Home Card Sizing & Grid Behavior:** Default `colSpan` / `rowSpan` / `customHeight` for chart cards vs. compact cards, and how they behave in Home Edit Mode.
- **Multi-Metric Color Palette:** Deriving distinct, accessible series colors from `Theme.of(context).colorScheme` + category `colorSeed` without hardcoded colors.
- **Scrubbing & Zoom Ergonomics:** Ensuring horizontal pinch/drag on charts doesn't fight vertical `HomeScreen` scrolling.
- **Empty & Sparse Data States:** Clean visual treatment when a goal has 0 logs, 1 log, or is paused/archived.
- **Quick-Flip Interaction:** Whether Home chart cards should include a subtle header icon to toggle settings or flip back to Current Progress in-place.

---

## Phase 5: Performance & Polish (Once Designs Settle)
- [x] **Pre-filter `allLogs` once per goal** in `GoalDashboardCalculator.computeHistoricSeries` (and build `parentTemplateLookup` once) before looping over period buckets to eliminate repeated $N \times \text{periods}$ scans.
- [x] **Incremental accumulation** in `GoalDashboardCalculator.computePacingBurnUp` for `SUM` / `COUNT` formulas instead of re-evaluating growing prefix lists.
- [x] **Memoization & lazy rendering:** Cache computed chart series keyed on `(goal, config, logs signature, versions)` in `GoalDashboardChartCard` & `CustomDashboardCard` and use `CustomScrollView` + `SliverList.builder` virtualization on `HomeScreen`.


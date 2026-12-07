# Custom Dashboards Implementation Plan

## Overview
Goal-free **Custom Dashboards** allow users to build category-specific or cross-category Home/Category cards without defining a target or goal version. They reuse `GoalEvaluator` formulas (`SUM`, `COUNT`, `AVG`, `LATEST`), `GoalPeriodCalculator` boundaries, `ScheduledLog` upcoming items, `BootupAnimatedCard`, and `HomeLayoutService` pinning/half-width support.

## Custom Dashboard Variants
1. **Tag Pie (`tagPie`)**
   - Donut chart showing tag contribution (`SUM(field)` or `COUNT`) for one period at a time.
   - Heatmap-style `< Period >` stepper to browse past periods (defaults to current period of selected frequency).
   - Multi-tag handling option: `primaryOnly` (each log counted once on its first tag so slices sum to period total) or `eachTag` (counted in every attached tag).
   - `Untagged` grouping and automatic `Other` rollup beyond top 5 tags.
2. **Upcoming Logs (`upcomingLogs`)**
   - Aggregates `ScheduledLog` entries across **All Categories** or a **Specific Category** for the selected period (`Daily`, `Weekly`, `Monthly`, `Yearly`).
   - Shows total scheduled/due amount or count at the top, status pills (**Overdue**, **Due Today**, **Scheduled**), and top upcoming items.
3. **KPI Summary (`kpiSummary`)**
   - Goal-free single-metric number card (supports 2-per-row half-width layout on Home).
4. **History (`historicSeries`)**
   - Goal-free period-by-period bar/line chart using `HistoricSeriesChart` without target lines.

## Checklist
- [x] Plan documented (`docs/custom_dashboards_plan.md`)
- [x] Part 1: `CustomDashboardModels`, `CustomDashboardService`, `HomeLayoutService` `custom_dash_` prefix, backup reload
- [x] Part 2: `CustomDashboardCalculator` & `TagPieChart`
- [x] Part 3: `UpcomingLogsCard` & `CustomDashboardCard`
- [x] Part 4: `CreateCustomDashboardSheet`, `DashboardsSettingsScreen` filters, `HomeScreen` & `TemplateDetailScreen` wiring
- [x] Part 5: `docs/PROJECT_STRUCTURE.md` update, `flutter analyze`, unit & widget tests

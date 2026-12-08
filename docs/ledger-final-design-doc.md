# Universal Event Ledger & Financial OS — Design Doc

*Last updated: December 8, 2026*

## Context

- Personal/self project — building for own use first; may share with others later if it turns out well.
- Built by a Java Spring Boot developer, using AI to write the Flutter code end-to-end.
- Part-time effort (~10 hrs/week).

## System Architecture

- **Frontend:** Flutter (Mobile, Desktop, Web WASM)
- **Local Storage:** 100% offline-first SQLite via `drift`. OPFS/IndexedDB fallback for web is deferred.
- **State Management:** Bloc — verbose but stable API is more reliable for end-to-end AI generation than Riverpod, whose API has changed significantly across versions.
- **Widgets:** `home_widget` for Android Glance (iOS deferred — needs native Swift)
- **Sync:** Google Drive AppData snapshot sync (deferred — see "Later Bucket")
- **AI Engine:** BYOK (bring-your-own-key) direct client calls to OpenAI/Anthropic/Gemini/Ollama

## Core Design Principles

1. **Generic "Wide Table" Ledger.** A sparse, generic SQLite schema (`numeric1`–`numeric4`, `string1`–`string3`) combined with a user-defined `Templates` table holds any event type — Expenses, Fuel, Workouts, Meals, etc. SQLite's efficient `NULL` handling prevents database bloat.
2. **Schema discipline early, polish later.** The data model is expensive to fix after the fact. UI, charts, and AI features can be rough and iterated on.
3. **Dogfood-first.** Build and use one event type end-to-end before building all of them in parallel.
4. **Strict Theme Adherence.** All colors, text styles, and decorations read from `Theme.of(context)` — no hardcoded colors anywhere in UI code. This makes user-customizable themes a first-class feature.
5. **Defer anything cross-device or native-platform-heavy** until the core app is solid.

## Architecture Decision: The "Wide Table" Pivot

The database is split into two primary tables, with a Tags table for optional categorization:

- **Templates Table (The Rulebook):** Stores the configuration for each user-created category — its name, description, icon, color, field labels, units, display format, and formula config.
- **Logs Table (The Ledger):** A flat, wide table storing the actual entries using nullable generic columns (`numeric1`–`numeric4`, `unit1`–`unit4`, `string1`–`string3`). The nullable `parentLogId` column handles hierarchical grouping.
- **Tags Table:** User-created tags scoped to specific templates, stored flat on `Logs` rows as `tag1`–`tag3`.

## Template Types

The app supports two user-facing template types:

### Standard Category
The default and most common type. A single log entry per tap. Supports:
- Up to 4 numeric fields with user-defined labels and units.
- Up to 3 string fields.
- **Intra-numeric formulas**: A numeric field can be derived from other numerics of the same log using standard math operators (`+`, `-`, `*`, `/`, `^`). Example: `numeric3 = numeric1 * numeric2`.
- **Self-Grouping Mode** (optional): When enabled, the category can be logged as a session containing multiple child entries of the same template. The parent's numerics are aggregations (SUM, AVG, etc.) of the children. Example: "Running Interval" grouping multiple interval sets.

### Grouped Category
A container session that groups child entries of a single designated Standard category. The grouped category's numerics are defined as aggregations/operations over the child log data. Example: "Meal" grouping "Food Item" entries, where the Meal's Calories = SUM of each Food Item's Calories.

Key properties:
- Child Standard categories can still be logged independently (standalone).
- The same Standard category can be a child of multiple Grouped categories.
- Aggregation formulas support compound expressions: e.g., `SUM(num1) - SUM(num2)`, `AVG(num1) / 1000`.

## Formula System

Aggregation and intra-numeric formulas are stored as a JSON **Expression Tree (AST)** in `fieldsConfigJson`, making them arbitrarily composable and future-proof:

| Node | Purpose |
|---|---|
| `FieldRefNode` | References this log's own numeric (Standard intra-formula) |
| `AggNode` | Aggregates a field across all child logs: `SUM`, `AVG`, `MIN`, `MAX`, `COUNT` |
| `OpNode` | Binary math on two sub-nodes: `+`, `-`, `*`, `/`, `^` |
| `LiteralNode` | A hardcoded constant (e.g., a calorie budget) |

Formulas are evaluated in Dart on-read — never stored back — so historical data self-corrects if child logs are edited.

## Phase Plan (v1 track)

| Phase | Scope | Status | Notes |
|---|---|---|---|
| **Phase 1: Core Engine & Data Architecture** | Wide Table schema, all template types, Drift SQLite migrations, basic CRUD, formulas AST & aggregations. | **COMPLETED** | Solid schema and database foundation with comprehensive test coverage. |
| **Phase 2: Cool & Usable UI** | Category Library, Create/Edit Category, Create/Edit Log (on-demand numpad), Logs History & Detail screens, Parent-Child grouped logs, Subscriptions & Repetitive schedules, Progressive date paging & virtualized lists. | **COMPLETED** | Complete logging workflow with dynamic mutual exclusivity and smooth 60–120fps virtualized lists. |
| **Phase 3: Data Import Engine** | AI-assisted category prompt generator, single-tab paste & AI prompt workflow, Cashew SQLite DB direct import, staged editable preview with `LogCard` parity, batch atomic Drift transactions, automatic `Imported` tag (`Icons.file_download_outlined`). | **COMPLETED** | Full historical data seeding from external AI or direct Cashew backups. |
| **Phase 4: Home, Dashboards & Settings** ⭐ | Home screen (summary + quick-add + pinned categories), reactive dashboards (native `CustomPaint` charts, category pie, trends, habit heatmaps via `drift.watch()`), and user settings / app preferences. | **COMPLETED** | **Milestone: transforms the ledger from a logging tool into an all-in-one Financial OS.** |
| **Phase 5: Android Widgets** | Native Android widgets (Heatmap, Goal, Goal Compact, Custom Summary) + `home_widget` sync and deep-link quick-actions. | **COMPLETED** | Widget lifecycle and background refresh for Android. |
| **Phase 6: BYOK AI Insights** | Key manager (`flutter_secure_storage`), direct client calls to OpenAI / Anthropic / Gemini / Ollama, snap-to-log generation, context-locked prompt cards, streaming response sheet. | **UPCOMING (Next)** | Private, client-side AI analysis & log generation over personal ledger data. |
| **Phase 7: Shared Categories (Splitwise-style)** | Group sharing, CRDT event merging, greedy debt-minimization, and UPI settlement deep-links (with manual fallback). | **UPCOMING** | Collaborative expense & event sharing across users. |

### Later Bucket
- **Web/WASM port** — `sqlite3.wasm` + OPFS; note `google_sign_in` popup flows can conflict with COOP/COEP headers.
- **iOS widgets** — needs native Swift + AppGroup shared storage.

## Theming and Styling Engine
- **Dynamic Material 3 Palettes**: `ColorScheme.fromSeed` generates accessible palettes from a single color. Per-template colors use a `colorSeed` integer stored on the Template row.
- **User Customizable Themes**: Because all UI code reads strictly from `Theme.of(context)`, swapping the theme at runtime automatically recolors the entire app. A user theme engine is a natural future addition.

## Dashboard and Customization Strategy
- **Pinned Templates Dashboard**: A simple `isPinnedToDashboard` boolean on the Template row controls which categories appear on the home screen.
- **Glanceable Design**: Dashboard cards focus on a single primary metric with an immediate quick-add button, deferring complex charts to secondary screens.

## Data Import Design
Hardcode import templates for your own specific sources first (e.g., your actual bank statement format), then build the generic dynamic column-mapping UI only after that.

## Practical Notes for This Build Approach
- Pin package versions in `pubspec.yaml` early — version drift is the most common source of compile errors in AI-built apps.
- Use Bloc consistently across all AI-generated files — mixing state management patterns is the most common mess.
- End each week with something tappable, even if ugly — momentum matters more at 10 hrs/week than architectural completeness.
- Run `dart analyze` after every file change. Zero errors before moving to the next task.
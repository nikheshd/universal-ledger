# Universal Event Ledger & Financial OS — Design Doc[cite: 2]

*Last updated: September 23, 2026*[cite: 2]

## Context

- Personal/self project — building for own use first; may share with others later if it turns out well.[cite: 2]
- Built by a Java Spring Boot developer, using AI to write the Flutter code end-to-end.[cite: 2]
- Part-time effort (~10 hrs/week).[cite: 2]

## System Architecture

- **Frontend:** Flutter (Mobile, Desktop, Web WASM)[cite: 2]
- **Local Storage:** 100% offline-first SQLite via `drift`. OPFS/IndexedDB fallback for web is deferred.
- **State Management:** Bloc recommended over Riverpod for this build — Riverpod's API has changed significantly across versions, and AI code generation frequently mixes syntax from different versions; Bloc's verbose but stable API is more reliable for end-to-end AI generation.[cite: 2] Whichever is chosen, use it consistently across all AI-generated code.[cite: 2]
- **Widgets:** `home_widget` for Android Glance (iOS deferred — needs native Swift)[cite: 2]
- **Sync:** Google Drive AppData snapshot sync (deferred — see "Later Bucket")[cite: 2]
- **AI Engine:** BYOK (bring-your-own-key) direct client calls to OpenAI/Anthropic/Gemini/Ollama[cite: 2]

## Core Design Principles

1. **Generic "Wide Table" Ledger.** Instead of a JSON-parsing engine, a sparse, generic SQLite schema (`numeric1`, `numeric2`, `string1`) combined with a user-defined `Templates` table holds Expenses, Fuel, Workouts, etc. SQLite's efficient handling of `NULL` values prevents database bloat.
2. **Schema discipline early, polish later.** The data model is the one thing that's expensive to fix after the fact — worth the extra time in Phase 1.[cite: 2] UI, charts, and AI features can be rough and iterated on.[cite: 2]
3. **Dogfood-first.** Since this is a personal project, build and use one event type end-to-end before building all of them in parallel.[cite: 2]
4. **Defer anything cross-device or native-platform-heavy** until the core app is solid — see "Later Bucket."[cite: 2]

## Architecture Decision: The "Wide Table" Pivot
To prevent JSON extraction bottlenecks during charting and to ensure the AI can predictably build dynamic forms, the database structure is split into two primary tables:

- **Templates Table (The Rulebook):** Defines category, template name, and assigns labels to generic columns (e.g., `numeric1_label: "Weight"`, `numeric2_label: "Reps"`). 
- **Logs Table (The Ledger):** A flat table storing the actual entries using nullable generic columns (`numeric1`, `numeric2`, `string1`). 
  - Utilizes a nullable `parent_log_id` for hierarchical grouping (e.g., bundling multiple workout sets into a single Gym Session).
  - The `metadata_json` column is strictly reserved as an escape hatch for unindexed, complex future data (like multi-user Splitwise debt arrays or CRDT markers).

## Phase Plan (v1 track)

| Phase | Scope | Notes |
|---|---|---|
| **1. Core Engine** | `drift` Wide Table + Templates schema, basic CRUD, hardcode one logging form (Expense) to validate schema. | Get the schema right — don't rush this even at 10 hrs/week.[cite: 2] `flutter_secure_storage` and WASM DB init explicitly deferred to unblock Phase 1. |
| **1.5 Data Import** | Import events from other sources via a simple universal file format.[cite: 2] | Placed immediately after Core Engine since it only depends on the schema; lets you seed the app with real historical data before UI polish.[cite: 2] |
| **2. Cool & Usable UI** ⭐ | Cashew-inspired bottom-sheet nav, spring animations, haptics, polished logging forms, home screen (summary + quick-add + recent entries).[cite: 2] | **Milestone: this is where the app stops feeling like a prototype**[cite: 2] |
| **3. Dashboards** | `fl_chart`: category pie, mileage trend, habit heatmap, reactive via `drift.watch()`; generated/indexed columns for hot fields (amount, category, date) so charts stay fast.[cite: 2] | Generic `numeric` columns guarantee high-speed charting without JSON parsing overhead. |
| **4. Android Widgets** | `home_widget` + Glance widget for live balance/streak, deep-link quick-actions (`ledger://quick-log?type=fuel`).[cite: 2] | Widget lifecycle/background refresh is fiddly — budget extra time.[cite: 2] |
| **5. BYOK AI Insights** | Key manager, context-locked prompt cards (fixed prompts mapped to auto-built SQL context — avoids giving the AI open DB access), streaming response sheet.[cite: 2] | Introduce `flutter_secure_storage` here. Web build will hit CORS issues calling OpenAI directly from browser — cross that bridge only if/when Web is built.[cite: 2] |

### Later Bucket (picked up only if/when the project grows beyond personal use)[cite: 2]
- **Google Drive sync** — decide snapshot-only vs. real CRDT merge *before* building; retrofitting is expensive.[cite: 2]
- **Group sharing** (Splitwise-style) — CRDT event merging + greedy debt-minimization algorithm + UPI settlement deep-links (India-specific; needs a manual fallback for other regions).[cite: 2]
- **Web/WASM port** — `sqlite3.wasm` + OPFS; note `google_sign_in` popup flows can conflict with the COOP/COEP headers OPFS requires.[cite: 2]
- **iOS widgets** — needs native Swift + AppGroup shared storage; Dart can't run directly in an iOS widget extension.[cite: 2]

## Data Import Design

**Build order within this phase:** hardcode import templates for your own specific sources (e.g., your actual bank statement format) first, and get those working end-to-end.[cite: 2] Build the generic dynamic column-mapping UI only after that — asking AI to write general-purpose dynamic type-casting logic for arbitrary CSVs up front tends to burn through the phase's time budget with a fragile, hard-to-debug result.[cite: 2]

## Timeline (part-time, ~10 hrs/week)[cite: 2]

| Weeks | Phase |
|---|---|
| 1–3 | Core Engine |
| 4–5 | Data Import |
| 6–9 | Cool & Usable UI **(milestone: end of week 9)** |
| 10–11 | Dashboards |
| 12–13 | Android Widgets |
| 14–15 | BYOK AI Insights |

**~15 weeks (roughly 3.5 months) to v1.**[cite: 2]

### Risks flagged during planning
- Cross-device sync (Drive) and group sharing depend on the same underlying merge strategy — if both are ever built, design the CRDT event log once, not twice.[cite: 2]
- WASM/web build has real friction points (OPFS cross-origin isolation vs. Google Sign-In popups, browser storage eviction under pressure).[cite: 2]
- BYOK + Web = CORS problems calling LLM APIs directly from the browser; may need a thin proxy if the web build and AI insights are both pursued.[cite: 2]
- iOS widgets require native Swift work regardless of how much of the rest of the app is AI-generated Flutter.[cite: 2]

## Additional Findings
- **State management:** Bloc's rigidity is safer than Riverpod for AI-generated code precisely because it's harder for the AI to write inconsistent versions of it.[cite: 2]
- **CSV import:** hardcode your own real source formats before building generic dynamic mapping.[cite: 2]
- **BYOK context window exhaustion:** never hand the LLM raw ledger rows or broad SQL dumps for the Phase 5 prompt cards.[cite: 2] Build a local SQLite aggregation step first (sums, averages, top categories, trend deltas) and send the *summary* as context, not the underlying transactions.[cite: 2]
- **WASM + BYOK conflict:** if the Web/WASM build and BYOK AI insights are ever both pursued, direct browser calls to LLM APIs will hit CORS.[cite: 2] The only fix is a small backend proxy, which breaks the "pure local app, no server" architecture — a real trade-off to accept consciously, not something to solve for now given both are lower priority.[cite: 2]

## Practical Notes for This Build Approach
- Pin package versions in `pubspec.yaml` early — don't let AI freely upgrade packages mid-project; version drift is the most common source of "why won't this compile" confusion.[cite: 2]
- Pick one state management pattern (Riverpod *or* Bloc) and enforce it consistently across all AI-generated files — mixing patterns is the most common mess in AI-built Flutter apps.[cite: 2]
- End each week with something tappable, even if ugly — momentum matters more at 10 hrs/week than architectural completeness.[cite: 2]
- If Phase 1 schema decisions aren't settled by week 3, ship what you have and iterate rather than perfecting it upfront.[cite: 2]
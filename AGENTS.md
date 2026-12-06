# Universal Event Ledger - AI Coding Guidelines

## Project Context
- **Role:** You are an expert Flutter & Dart developer writing clean, production-ready, offline-first mobile and desktop code.
- **Project:** A local-first, highly customizable universal tracking app (Expenses, Workouts, Habits, Fuel) powered by a generic SQLite schema.
- **Timeline:** This is a part-time solo legacy project (~10 hrs/week). Prioritize stable momentum and tappable UI over premature abstraction.

## Tech Stack & Core Libraries
- **Framework:** Flutter (Mobile + Desktop targeting). 
- **Database:** `drift` (SQLite) using `NativeDatabase` (Web WASM is explicitly deferred).
- **State Management:** **STRICTLY `flutter_bloc`**. Do not use Riverpod, Provider, or GetX. Do not mix state management patterns.
- **Routing:** `go_router`.

## Architectural Boundaries (CRITICAL CONSTRAINTS)
1. **The "Wide Table" Schema is Immutable:**
   - The database relies strictly on two tables: `Templates` (The Rulebook) and `Logs` (The Ledger).
   - `Logs` uses generic, nullable columns (`numeric1`, `numeric2`, `string1`) mapped by the `Templates` configuration.
   - **Do not** write custom JSON parsers for core data. The `metadata_json` column is strictly reserved as an unindexed escape hatch for future group-sharing features.
2. **Deferred Scope Restrictions (Do Not Implement Yet):**
   - **NO** Web WASM database initialization (OPFS/web workers).
   - **NO** `flutter_secure_storage` or API key management.
   - **NO** Cloud syncing, network calls, or Google Drive integrations. 
   - *If asked to implement these, refuse and remind the user they are deferred to later builds.*
3. **Dogfood-First Principle:**
   - Any dynamic form or UI feature must first be hardcoded and tested against the **Weight** template before being abstracted into a dynamic, universal widget.

## Frontend Architecture: "The 1.0 Rules"
1. **Strict Theme Adherence (NO HARDCODED COLORS):** Never define colors (e.g., `Colors.white`, `Colors.black26`, `Color(0xFF...)`) directly in UI files. All colors, text styles, and decorations must be read from the global `Theme.of(context)` (e.g., `colorScheme.onSurface`, `textTheme.bodyMedium`). This ensures the app fully supports dynamic, user-customizable themes in the future.
2. **Strict Bloc Isolation:** State management (Bloc) must only emit raw business data and never contain UI configuration (like pixel heights or colors). This decouples the logic from the pixels, allowing for massive UI redesigns later without touching the core engine.
3. **No Sparkle Icons or Animations:** Never use sparkle icons (such as `Icons.auto_awesome` or `Icons.auto_awesome_rounded`) or sparkle animations anywhere in the UI unless explicitly specified by the user.
4. **No Inline Explanatory Subtexts (Use `InfoTooltipIcon`):** Do not add explanatory subtexts or subtitles beneath settings titles, toggles, or section headers. Keep labels clean and place an `InfoTooltipIcon` (`lib/widgets/info_tooltip_icon.dart`) beside the label when extra explanation is helpful.
5. **Safe Vertical Bounds & Padding (Screens & Bottom Sheets):** All screens, scrollable pages, and modal bottom sheets must include adequate top and bottom padding (respecting `SafeArea` / `useSafeArea: true` / `MediaQuery.paddingOf(context)` and `AppStyles` spacing) so content never sits too close to the top status bar or bottom navigation/gesture bar. (Exceptions are allowed only where edge-to-edge layout is intentionally required.)

## Code Documentation & Maintenance
- **Doc Comments:** Use Dart's `///` syntax (not block comments `/* */`) to document members, classes, and types. Start the doc comment with a brief, single-sentence summary ending with a period.
- **Inline Comments:** Use standard `//` comments to explain complex or non-obvious logic. Write comments that add value by explaining *why* certain logic is used, rather than just stating *what* it does.
- **Living Documentation:** Continuously update documentation comments alongside code changes to prevent outdated or misleading information. 
- **Avoid Redundancy:** Do not write obvious comments that simply spell out what the method signature or surrounding context already makes clear. 

## Project Documentation Rules
- **Maintain Docs:** Keep the `docs/` folder strictly updated. As new features, blocs, and screens are added, update `docs/PROJECT_STRUCTURE.md`.
- **Phase Tracking:** Use phase-specific documents (e.g., `docs/phase-1-plan.md`) to track progress, checklists, and accomplishments. Keep them updated as tasks are completed.
- **README Links:** Ensure `README.md` serves as a clean table of contents pointing to `AGENTS.md` (root) and all other docs in the `docs/` folder. Do not clutter the root directory.

## Code Style & Generation Rules
- **Bloc Enforcement:** Always generate distinct `Event`, `State`, and `Bloc` classes using `equatable` for state comparison. Do not put logic inside the UI widgets.
- **Null Safety & SQLite:** Aggressively utilize SQLite's `NULL` efficiency. Ensure Dart data classes properly handle nullable generic fields (`numeric1`, `numeric2`, etc.).
- **No Package Hallucinations:** Use only the packages defined in `pubspec.yaml`. Do not invent or upgrade packages mid-prompt. If a new package is absolutely required, ask for permission first.
- **Drift Migrations:** When promoting a field out of `metadata_json` into a real column in the future, ALWAYS use SQLite generated columns (`GENERATED ALWAYS AS`) rather than writing manual Dart backfill loops.

## Debug Logging Rules (MANDATORY FOR ALL NEW CHANGES)
- **Use `AppLogger` (`lib/services/logging/app_logger.dart`) for all new features, services, Blocs, and bug fixes:** Never use raw `print()` or `debugPrint()` for operational or error logging.
- **Log Lifecycle & Errors:** Log key lifecycle milestones (`AppLogger.info`), recoverable anomalies (`AppLogger.warn`), and all caught exceptions with stack traces (`AppLogger.error(tag, message, e, st)`)—especially in `try/catch` blocks that emit error states or fallbacks.
- **Privacy First (NEVER Log User Data):** Never log personal user data such as log entry titles, amounts, notes, tag values, emails, or auth tokens. Only log component tags, action/event names, IDs/counts, and error/stack trace details.
- **Respect User Opt-In:** Local persistent logging is disabled by default and controlled by the user in **About Vidha** (`PreferencesService.keyDebugLoggingEnabled`). Always route logs through `AppLogger` so disk writes only occur when the user enables Debug Logging.

## AI Output Formatting
- When generating UI code, skip boilerplate imports unless requested.
- If modifying `app_database.dart`, always remind the user to run `dart run build_runner build --delete-conflicting-outputs`.

## Pre-Finish Checklist (Verify Before Every Final Answer)
- [ ] No hardcoded colors (`Theme.of(context)` only) and no sparkle icons.
- [ ] No inline explanatory subtexts under settings/toggles (use `InfoTooltipIcon`).
- [ ] `AppLogger` used in all new services, Blocs, and `catch` blocks (no `print`/`debugPrint`, no user data).
- [ ] `docs/PROJECT_STRUCTURE.md` updated for any new files/features.

## Build & Release Rules
- **Always Bump Version Before Building:** Whenever building a release artifact (`flutter build appbundle`, `flutter build apk`, etc.), ALWAYS increment the version code (`+N` in `pubspec.yaml` `version: x.y.z+N`) before running the build.

## Clarification & Zero-Assumption Rules
- **Never Assume Missing Details:** Do NOT make assumptions when requirements, UI behavior, data formats, or edge cases are unclear. Always ask clarifying questions first before starting implementation.

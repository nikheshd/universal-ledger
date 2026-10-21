# Phase 2 Plan: Cool & Usable UI

## Overview
Phase 2 focuses on building a highly usable, frictionless experience for creating templates and logging data. By the end of this phase, the application will feature a complete Template management hub, a chronological Logs history, and intuitive flows for data entry.

The work for Phase 2 is broken down into the following ordered chunks:

---

## Chunk 1: Create standard template flow [✅ IMPLEMENTED]
- **Goal**: Allow users to create standard tracking categories (e.g., Weight, Steps, Mood).
- **Features**:
  - Top-level choice for Standard template.
  - Set Name, Icon, Color, Description, and Tags.
  - Dynamic addition of up to 4 numeric fields with user-defined labels and units.
  - Definition of intra-numeric formulas (e.g., `num3 = num1 + num2`).
  - Set custom display format.
- **Status**: Form UI and database insertion logic are complete.

## Chunk 2: View templates [✅ IMPLEMENTED]
- **Goal**: A primary hub for browsing and managing tracking templates.
- **Features**:
  - Vertical list of chunky, highly-rounded cards.
  - Displays template icon, name, description, and template type badge.
  - Quick action "+" button on each card to initiate logging.
- **Status**: Implemented with dynamic Material 3 theming.

## Chunk 3: Edit or delete templates [✅ IMPLEMENTED]
- **Goal**: Full lifecycle management for created templates.
- **Features**:
  - Ability to tap a template card to view its details.
  - Edit form (pre-populating `CreateTemplateScreen` with existing data).
  - Delete functionality with a confirmation dialog.
  - Clone category functionality.
  - Unique category name validation.
  - 3-dot overflow menu (Logs, Clone, Delete).

## Chunk 4: Add log flow [✅ IMPLEMENTED]
- **Goal**: Frictionless, high-speed data entry for Standard templates.
- **Features**:
  - Initiated via the quick-add (+) button on a template card.
  - A smooth bottom sheet overlay (`QuickLogBottomSheet`).
  - Supports optional Log Name input field.
  - Features a large centered display value with live decimal formatting.
  - A custom 3x4 numeric keypad (avoiding the native OS keyboard) for ultra-fast entry.
  - Prominent "Confirm" button.
  - Saves a single log entry with decimal precision and log name.

## Chunk 5: View logs [✅ IMPLEMENTED]
- **Goal**: A chronological, searchable ledger of all user activity.
- **Features**:
  - Dedicated "Logs" tab in the bottom navigation.
  - Timeline layout grouped by day (e.g., Today, Yesterday, Mon, Oct 14).
  - Minimalist horizontal cards showing template icon, timestamp, and formatted primary data points based on template `displayFormat` or auto-formatted numerics.
  - Category filter chips (All + dynamic category chips) to filter timeline by template.
  - Pull-to-refresh and empty state indicator.

## Chunk 6: Edit or delete logs [✅ IMPLEMENTED]
- **Goal**: Allow users to correct mistakes in their historical data.
- **Features**:
  - Tapping a log card opens a modal/sheet with full entry details (`EditLogBottomSheet`).
  - Pre-populates category info, log name, timestamp, numerics, and notes.
  - Interactive Date and Time picker to backdate or adjust entry timestamps.
  - Live card preview updating in real-time as values are modified.
  - Safe delete flow with confirmation alert dialog before deleting.
  - Full BLoC integration (`UpdateLogRequested`, `DeleteLogRequested`) and Drift database persistence.

## Chunk 7: Standard - self grouped templates and logs [⏳ PENDING]
- **Goal**: Support session-based logging for Standard templates.
- **Features**:
  - **Template Creation**: Expose the `allowsSelfGrouping` toggle when creating a Standard template. Enforce mandatory aggregation formulas if enabled.
  - **Logging**: Tapping the "+" button offers a choice: "Quick Log" (Chunk 4) or "Start Session".
  - **Session UI**: A full-screen or large sheet displaying an active timer, a list of child logs for this session, and a numpad to quickly add more entries of the same template type.

## Chunk 8: Grouped templates and logs [⏳ PENDING]
- **Goal**: Support creating container templates that aggregate data from a specific child template type.
- **Features**:
  - **Template Creation**: UI for the "Grouped" template path. Allow selecting a single Standard template as the child. Build UI to define aggregation AST formulas for the Grouped template's numerics.
  - **Logging**: Tapping a Grouped template card immediately creates the parent log and opens the Session UI.
  - **Session UI**: Displays active timer, child logs, and a tray of the permitted child template type to quickly add entries.


7 and 8 designs have been slightly modified (simplified)

What is left is grouped categories, now again there are types here

self grouping, user should specify how this is calculated. like the aggregation, if not, default is SUM
mix groups, user can add other category types as child, then, aggregation doesn't work, parent type stays independantly
For all grouped logs, the parent log will have an additional param - count representing the number of child logs under it

So, only for self grouping, we will let user edit the aggregation, default is sum

Lets also add numeric5 and numeric6 for category and log schemas and corresponding labels, units.. params to account for any additional loggings

User can set upto 5 numerics now, the remaining one is dedicated to count for group log

While creating a log, user will have an option to add child logs,
Now user can select to create new log or pick from existing logs
if user selects the same category, the rules of self grouping will follow, additional count will also be added, if user selects a different category, only count gets updated... 

Makes sense or do you have a better design?

The log chip view should now show the grouped icon (layered one) with count next to it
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

## Chunk 3: Edit or delete templates [⏳ PENDING]
- **Goal**: Full lifecycle management for created templates.
- **Features**:
  - Ability to tap a template card to view its details.
  - Edit form (pre-populating `CreateTemplateScreen` with existing data).
  - Delete functionality with a confirmation dialog.
  - *Consideration*: Handling what happens to existing logs when a template is modified or deleted.

## Chunk 4: Add log flow [⏳ PENDING]
- **Goal**: Frictionless, high-speed data entry for Standard templates.
- **Features**:
  - Initiated via the quick-add (+) button on a template card.
  - A smooth bottom sheet overlay (taking ~60% of the screen).
  - Features a large centered display value.
  - A custom 3x4 numeric keypad (avoiding the native OS keyboard) for ultra-fast entry.
  - Bright, prominent "Confirm" pill button.
  - Saves a single log entry with `parentLogId` set to `null`.

## Chunk 5: View logs [⏳ PENDING]
- **Goal**: A chronological, searchable ledger of all user activity.
- **Features**:
  - Dedicated "Logs" tab in the bottom navigation.
  - Timeline layout grouped by day (e.g., Today, Yesterday).
  - Minimalist horizontal cards showing the template icon, timestamp, and formatted primary data points based on the template's `displayFormat`.

## Chunk 6: Edit or delete logs [⏳ PENDING]
- **Goal**: Allow users to correct mistakes in their historical data.
- **Features**:
  - Tapping a log card opens a modal/sheet with full entry details.
  - Edit form to modify numerics, strings, and timestamp.
  - Delete functionality.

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

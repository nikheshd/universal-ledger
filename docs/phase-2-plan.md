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

## Chunk 7: Standard - self grouped templates and logs [✅ IMPLEMENTED]
- **Goal**: Support session-based and self-grouped logging for Standard templates.
- **Features**:
  - Expose `allowsSelfGrouping` toggle when creating a Standard template.
  - Aggregation calculation customization in Advanced Options (default SUM).
  - Child log counts and multi-log attachment.

## Chunk 8: Grouped templates and logs [✅ IMPLEMENTED]
- **Goal**: Support parent-child relations and mixed-group logging.
- **Features**:
  - `numeric6` dedicated for child log count.
  - Ability to attach existing logs via multi-selection picker or add new logs directly.
  - Group badge (`Icons.layers_rounded` with count) rendered uniformly on `LogCard`.

## Chunk 9: Search, Multi-Filter & Polish [✅ IMPLEMENTED]
- **Goal**: Fast search and multi-dimensional filtering across logs history.
- **Features**:
  - High-performance title-only search.
  - Multi-category, dynamic tags (with "No Tag" option), and date range filtering.
  - Separated horizontal scrollable active filter rows with individual delete actions.
  - Global tag uniqueness prevention and "Your Tags" library reuse.
- **Status**: 100% complete with 109 automated unit and widget tests passing.

---

## Phase 2 Completion Summary
- **Status**: ✅ **PHASE 2 OFFICIALLY COMPLETED**
- **Date**: October 22, 2026
- **Next Up**: Phase 3 (AI-Assisted Category Log Import)

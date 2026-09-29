# Phase 2 Plan: Cool & Usable UI

## Overview

Phase 2 focuses on building a highly usable, frictionless experience for creating templates and logging data. By the end of this phase, the application will feature a functional bottom navigation bar, a complete Template management hub, a chronological Logs history, and intuitive flows for both template creation and data entry.

Note: The Home (Dashboards) and Settings pages are structurally present in the navigation but remain inactive placeholders during this phase.

## 1. Global Navigation (Bottom Bar) [✅ IN PROGRESS]

The bottom navigation anchors the app and provides access to the core modules.

*   **Home (Dashboard):** Placeholder state for Phase 2 (e.g., displaying "Dashboards coming in Phase 3").
*   **Templates:** [ACTIVE] The primary hub for browsing and managing tracking templates.
*   **Logs:** [ACTIVE] The chronological history and feed of all logged entries.
*   **Settings:** Placeholder state for Phase 2.

## 2. Templates Page (The Library) [✅ IMPLEMENTED]

This is the primary operational screen in Phase 2. Users can browse, organize, and quickly initiate logging from here.

*   **Top Navigation:**
    *   Sticky search bar to find templates by name.
    *   Filter/Sort icon.
*   **Category Navigation:**
    *   Horizontal, scrollable row of pill-shaped chips (e.g., All, Health, Work, Finance, Custom).
    *   Tapping a chip dynamically filters the template grid below.
*   **Main Content Area (Template Cards):**
    *   Displayed in a 2-column grid or comfortable single-column list.
    *   Card UI: Prominent Icon/Emoji, Template Name, "Last used" date, and a dedicated "+" (Log Now) quick-action button for frictionless entry.
*   **Primary Action:** A Floating Action Button (FAB) locked to the bottom right to trigger the Create Template Flow.

## 3. Create Template Flow

A step-by-step, intuitive builder for structuring data forms.

### Step 1: Core Identity
*   **Header:** "New Template" with "Cancel" and "Next" actions.
*   **Visuals:** A tappable avatar area to select an Emoji or Icon.
*   **Inputs:** Large text field for Template Name and a dropdown/selector for Category.

### Step 2: Field Builder
*   **Current Fields:** Vertical list of added fields.
*   **Add Field Action:** Sliding bottom sheet presenting available data types:
    *   Text (Short line or Paragraph)
    *   Number (Standard, Decimals, Steppers)
    *   Date & Time (Timestamps, Durations)
    *   Select (Single-choice, Multi-choice tags)
    *   Toggle (Yes/No switches)
*   **Configuration:** Name the field and toggle "Required Field" status.
*   **Reordering:** Drag-and-drop handles on field cards to arrange the layout.

### Step 3: Preview & Save
*   **Live, read-only preview** of the final input form.
*   **Edge-to-edge "Save Template" button** anchored at the bottom.

## 4. Logs Page (History)

A chronological, searchable ledger of all user activity.

*   **Top Navigation:** "History" title with a calendar icon to jump to specific dates.
*   **Filtering:** A dropdown pill defaulting to "All Templates," allowing users to isolate logs for a specific template.
*   **Timeline Layout:**
    *   **Grouping:** Sticky headers group entries by day (e.g., Today, Yesterday, Sept 26).
    *   **Log Card UI:** Minimalist horizontal card showing the Template Icon, timestamp, and a bold summary of the primary data points.
*   **Interaction:** Tapping a card opens a modal showing full entry details, with options to Edit or Delete.

## 5. Create Log Flow

Designed for speed—data entry should take less than five seconds.

*   **Trigger:** Initiated via the quick-add (+) button on a Template Card in the Templates page.
*   **Format:** A smooth bottom sheet sliding up over the current screen to maintain context.
*   **Header:** Displays the selected Template's Icon and Name.
*   **Dynamic Form:**
    *   Inputs stacked in the order defined during Template Creation.
    *   Smart Defaults: Date/Time fields default to the current time.
    *   Optimized Inputs: Large +/- steppers for numbers, tappable chips for selects.
*   **Validation:** Highlights missing required fields with a soft color and inline helper text.
*   **Completion:** "Save Log" button. The sheet dismisses downward with subtle haptic feedback and a "Log saved" success toast.

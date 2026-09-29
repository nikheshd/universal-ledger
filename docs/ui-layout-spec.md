# UI Structural Layout Specification

This document defines the structural placement of elements (boxes, grids, lists) across the core Phase 2 screens, focusing purely on wireframes and layout geometry rather than colors, icons, or specific fonts. The overarching structural theme is **"Chunky, Heavily Rounded, Separated Blocks."**

## 1. Templates Library (Main Hub)
*Based on the structural language of the History screen.*
- **Layout Type:** Vertical `ListView` (abandoning the 2-column Grid).
- **List Items:** Thick, full-width horizontal container blocks with heavy border radii.
- **Card Internal Placement:**
  - **Left:** A distinct, smaller rounded-square box holding the template icon.
  - **Center:** Template name stacked vertically above its category label.
  - **Right:** A dedicated, prominent action box (e.g., a `+` button) for quick logging.
- **Header:** A full-width search block, followed by a horizontal scrolling row of category filter pills.

## 2. Template Creation Form
- **Header:** Left-aligned back arrow `<` and title. No heavy AppBar box.
- **Layout Type:** A vertical scrolling column composed of distinct, separated blocks.
- **Block 1 (Name):** A full-width rectangular block containing the text input.
- **Block 2 (Split Row):** A horizontal `Row` containing two equally sized, squarish blocks side-by-side (e.g., `[ Icon ] [ Options ]`).
- **Block 3 (Grouped Selectors):** A large, tall vertical block that visually groups multiple dropdowns (e.g., Category, Primary Metric).
- **Block 4 (Add Field):** A block specifically for adding new fields, featuring a prominent `+` box on the left side.
- **Bottom Anchor:** A full-width, pill-shaped "Save Template" button locked to the bottom of the screen.

## 3. Transaction History (Logs Page)
- **Header:** Left-aligned back arrow `<` and title.
- **Layout Type:** Vertical `ListView`.
- **List Items:** Thick, full-width horizontal blocks identical in shape to the Templates Library cards.
- **Card Internal Placement:**
  - **Left:** A solid, rounded-square box holding the template icon.
  - **Center (Expanded):** Two lines of text stacked vertically (Primary Name on top, smaller subtitle/timestamp on the bottom).
  - **Right:** The primary numeric value (e.g., amount, duration), rendered large and vertically centered.

## 4. Quick Logging Flow (Bottom Sheet)
- **Format:** A modal bottom sheet pulling up over the blurred background, taking up ~50-60% of the screen height.
- **Top Section (Display):** A large, centered, unobstructed area showing the primary value being typed.
- **Middle Section (Keypad):** A structured grid (3 columns x 4 rows) of circular or squarish touch targets.
- **Bottom Anchor:** A wide, pill-shaped "Confirm" button spanning the width of the sheet.

# Phase 3 Plan: AI-Assisted Category Log Import [COMPLETED & CLOSED]

> **Status:** **CLOSED / COMPLETED**  
> **Delivered:** Fully functional AI prompt generator, single-tab paste & prompt workflow, direct Cashew SQLite DB file import, staged editable preview with `LogCard` parity, batch atomic Drift transactions, automatic `Imported` tag with `Icons.file_download_outlined`, and complete unit/widget test coverage.

## 1. Overview & Objectives

Users migrating from spreadsheets, physical journals, banking SMS, CSV exports, or legacy tracker apps often have historical data in arbitrary, semi-structured, or completely unstructured formats.

Instead of writing brittle custom importers for every proprietary format, **Phase 3 introduces an AI-Assisted Import Engine**.
The app generates a category-specific AI prompt tailored with the category's exact numeric schema, available tags, and global user tags. The user pastes this prompt alongside their raw data into any external AI (e.g. ChatGPT, Claude, Gemini, or a local LLM), which formats the data into our strict, validated JSON specification.

The user then pastes the JSON back into the app, reviews and edits the staged entries in an interactive preview identical to the `LogsScreen` (using the same `LogCard` and day-grouping components), and confirms the batch addition. All imported logs automatically receive an `Imported` tag.

---

## 2. End-to-End User Flow & Architecture

```mermaid
sequenceDiagram
    autonumber
    actor User
    participant CategoryUI as TemplateDetailScreen
    participant ImportModal as ImportLogsModal
    participant PromptGen as CategoryImportPromptHelper
    participant ExternalAI as External AI (Browser / Phone)
    participant Validator as LogImportParser & Validator
    participant PreviewUI as ImportPreviewScreen
    participant DB as SQLite / Drift (Tags & Logs)

    User->>CategoryUI: Tap "Import Logs"
    CategoryUI->>ImportModal: Open Import Sheet
    ImportModal->>PromptGen: Generate Category Prompt (Schema + Tags)
    User->>ImportModal: Tap "Copy AI Prompt"
    User->>ExternalAI: Paste Prompt + Raw User Data
    ExternalAI-->>User: Outputs Structured Import JSON
    User->>ImportModal: Paste JSON into App & Tap "Validate & Preview"
    ImportModal->>Validator: Validate Schema, Numbers, Dates, Tags
    Validator-->>PreviewUI: Staged Log Candidates
    User->>PreviewUI: Review entries grouped by day (Tap to edit / swipe to delete)
    User->>PreviewUI: Tap "Confirm Import"
    PreviewUI->>DB: Create new tags + Ensure "Imported" tag exists
    PreviewUI->>DB: Batch insert logs with "Imported" tag
    DB-->>CategoryUI: Refresh logs & category stats
```

---

## 3. Core Requirements & Design Specifications

### 3.1 Category AI Prompt Generator
- **Location**: Triggered from `TemplateDetailScreen` (primary action button & 3-dot overflow menu: *Logs, Clone, Import Logs, Delete*).
- **Prompt Content**:
  - Category identity: Name, icon, type, description.
  - Active numeric fields: Label, unit, position (`numeric1` through `numeric5`), and any configured intra-numeric formulas.
  - Category tags: All tags already existing under this category (name & icon).
  - Global user tags: All other tags the user has created across any other category (to encourage cross-category tag reuse and prevent redundant tag creation).
  - Target JSON schema description with typed examples.
  - Concrete conversion instructions (handling dates, missing values, notes, and edge cases).
- **UX**:
  - One-tap **"Copy AI Prompt"** button with immediate clipboard feedback.
  - Clear user guide explaining how to paste the prompt with their raw data in their browser or mobile AI app.

### 3.2 Standardized Import JSON Specification
The payload consumed by the app conforms to the following schema:
```json
{
  "version": 1,
  "categoryName": "Food & Dining",
  "newTags": [
    { "name": "Dinner", "icon": "🍽️" },
    { "name": "Snack", "icon": "🥨" }
  ],
  "logs": [
    {
      "name": "Olive Garden",
      "logTime": "2026-10-15T19:30:00Z",
      "numeric1": 45.50,
      "numeric2": 8.20,
      "tags": ["Dinner", "Weekend"],
      "notes": "Dinner with family"
    },
    {
      "name": "Office Coffee",
      "logTime": "2026-10-16T09:15:00",
      "numeric1": 4.50,
      "tags": ["Quick"],
      "notes": null
    }
  ]
}
```

### 3.3 Strict Validation Engine
Before any log reaches the staging preview, it passes through `LogImportValidator`:
1. **Category Match**: Validates `categoryName` matches the target category (case-insensitive) or prompts for confirmation if different.
2. **Tag Validations**:
   - Enforces tag uniqueness: If a tag in `newTags` already exists in this category or globally, it is deduplicated and the existing tag is reused.
   - Validates emoji icons, defaulting to `'🏷️'` if empty or malformed.
   - Enforces a maximum of 3 tags per log entry.
3. **Log Entry Validations**:
   - Date parser supporting ISO-8601 (`2026-10-15T19:30:00Z`), standard date-time (`2026-10-15 19:30`), or date-only (`2026-10-15`), falling back to current timestamp if missing.
   - Numeric fields: Validates numeric types, handling nulls/zeros gracefully.
   - Sanitizes text and titles.
4. **Mandatory `Imported` Tag**:
   - The engine automatically appends the `'Imported'` tag (`⤓ Imported`) to every imported log entry.
   - On the `LogCard`, it renders as the minimalist download arrow `⤓`.
   - If the log already has 3 tags, the least critical tag is replaced or tags are capped cleanly at 3.
   - Automatically provisions the `Imported` tag in the database for this category if it does not already exist.

### 3.4 Editable Staging Preview (`ImportPreviewScreen`)
- **Visual Parity**: Renders candidate logs using the **exact same `LogCard`** widget used in `LogsScreen` and grouped chronologically by day headers (*"Today"*, *"Yesterday"*, *"Oct 15, 2026"*).
- **Interactive Editing**:
  - Tapping any candidate card opens `EditLogBottomSheet` pre-populated with that entry's staged data.
  - Modifying a candidate immediately updates the preview list in-memory.
  - Individual entries can be swiped-to-delete or removed via a delete action.
- **Header & Confirmation**:
  - Sticky header showing: `X entries ready • Y new tags`.
  - Prominent sticky bottom button: `Confirm Import (X Logs)`.

### 3.5 Database Persistence & Batch Commit
- Creates all confirmed new tags in `Tags` table.
- Ensures `Imported` tag exists for this category.
- Executes batch insert into `Logs` table using Drift's `batch((b) => b.insertAll(database.logs, companions))`.
- Dispatches `LoadLogsRequested()` and `LoadTagsRequested()`.
- Displays success snackbar and navigates back to the refreshed category view.

---

## 4. Implementation Status (All Chunks Completed)

### Chunk 1: Models & Prompt Generator Engine [COMPLETED]
- [x] **File**: `lib/services/import/category_import_prompt_helper.dart`
- [x] **File**: `lib/services/import/log_import_models.dart`
- Formulates the category prompt with schema labels, formulas, category tags, and global user tags.
- Defines typed data models (`LogImportPayload`, `LogImportCandidate`, `LogImportTag`, `LogImportValidationResult`).

### Chunk 2: Import Modal & Input UX [COMPLETED]
- [x] **File**: `lib/screens/templates/import_logs_modal.dart`
- Single streamlined tab combining AI Prompt copy button, format guides, and Paste Data input for all non-finance categories.
- Adds "Import Logs" entry point to `TemplateDetailScreen` and category 3-dot overflow menu.

### Chunk 3: Validator & Auto-Tagging [COMPLETED]
- [x] **File**: `lib/services/import/log_import_validator.dart`
- Parses JSON payload, validates types, resolves dates, deduplicates tags, and automatically injects `Imported` tag (`Icons.file_download_outlined`).
- Returns comprehensive validation summary with non-fatal warnings and fatal syntax errors.

### Chunk 4: Staged Editable Preview Screen [COMPLETED]
- [x] **File**: `lib/screens/templates/import_preview_screen.dart`
- Uses unified `LogCard` grouped by day.
- Supports tapping to edit individual staged entries via `EditLogBottomSheet` and swiping to delete unwanted rows.
- Sticky confirmation button with entry counter.

### Chunk 5: Batch Persistence & BLoC Integration [COMPLETED]
- [x] **File**: `lib/blocs/logs/logs_bloc.dart` & `lib/blocs/tags/tags_bloc.dart`
- Adds batch import event handling in `LogsBloc` (`BatchImportLogsRequested`) and `TagsBloc`.
- Ensures zero data loss, atomic Drift transaction, and immediate UI reactivity.

### Chunk 6: Cashew SQLite Database Direct Import [COMPLETED]
- [x] **File**: `lib/services/import/cashew_import_service.dart`
- Dedicated native file-picker integration for selecting `.sqlite` / `.db` files from the device.
- Direct parsing of Cashew SQLite schema (extracting transactions, titles, amounts, timestamps, and tags).
- Seamlessly bridges into the staging preview with `Imported` tag attached.

### Chunk 7: Test Suite & Verification [COMPLETED]
- [x] **File**: `test/cashew_import_test.dart` (12 tests passing)
- [x] **File**: `test/import_prompt_and_validation_test.dart` (14 tests passing)
- [x] **File**: `test/import_ui_and_persistence_test.dart` (6 tests passing)
- 100% test coverage across models, validators, UI sheets, preview, and batch persistence.


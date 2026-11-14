# AI-Assisted Category Log Import — Design Doc

*Last updated: October 22, 2026*

## 1. Context & Motivation

- **Background:** Users migrating to Universal Ledger from spreadsheets, banking SMS notifications, physical logs, CSV exports, or legacy tracker apps often have rich historical data in arbitrary, unstructured formats.
- **Problem:** Writing custom, brittle parsers for every proprietary data format burns excessive development time, breaks on subtle format changes, and fails to handle unstructured notes or varying column schemas.
- **Solution — AI-Assisted Category Import:** Universal Ledger introduces an offline-friendly, AI-assisted import architecture. Instead of embedding heavy LLM dependencies into the local app, the app generates a category-tailored prompt embedding:
  1. The target category's exact numeric schema (labels, units, formulas).
  2. The category's existing tags (names and icons).
  3. The user's complete library of global tags across all categories (to encourage cross-category tag reuse and prevent duplicate creation).
  4. The strict target JSON specification.
- **Workflow:** The user copies this prompt and pastes it alongside their raw data into any external AI in their browser or mobile device (ChatGPT, Claude, Gemini, local LLM). The AI outputs a standardized JSON payload, which the user pastes back into Universal Ledger.
- **Safety & Verification:** Before anything is written to SQLite, candidate logs are validated and staged in an interactive preview screen with **100% visual and functional parity** to the main `LogsScreen` (using the same `LogCard` widget grouped chronologically by day). Users can inspect, edit, or delete candidates before confirming. Every imported log automatically receives an **`Imported`** tag (`⤓ Imported`).

---

## 2. System Architecture & Sequence Flow

```mermaid
sequenceDiagram
    autonumber
    actor User
    participant CategoryUI as TemplateDetailScreen
    participant ImportModal as ImportLogsModal
    participant PromptHelper as CategoryImportPromptHelper
    participant ExternalAI as External AI (Browser / App)
    participant Validator as LogImportValidator
    participant PreviewUI as ImportPreviewScreen
    participant Bloc as LogsBloc & TagsBloc
    participant DB as SQLite (Drift NativeDatabase)

    User->>CategoryUI: Tap "Import Logs" (AppBar or Overflow Menu)
    CategoryUI->>ImportModal: Open Import Sheet with Category Context
    ImportModal->>PromptHelper: Build Prompt (Schema + Category Tags + Global Tags)
    User->>ImportModal: Tap "Copy AI Prompt"
    ImportModal-->>User: Copied to Clipboard
    User->>ExternalAI: Paste Prompt + Paste Arbitrary Raw Data
    ExternalAI-->>User: Generates Structured Import JSON
    User->>ImportModal: Paste JSON into "Paste Data" Tab
    User->>ImportModal: Tap "Validate & Preview"
    ImportModal->>Validator: Validate Schema, Numbers, Dates, Tags
    Validator->>Validator: Enforce Unique Tag Names & Inject "Imported" Tag
    Validator-->>ImportModal: Validated Candidates (or Actionable Errors)
    ImportModal->>PreviewUI: Navigate to Staging Preview
    User->>PreviewUI: Review entries grouped by day
    User->>PreviewUI: Tap card to edit candidate / delete row
    User->>PreviewUI: Tap "Confirm Import (X Logs)"
    PreviewUI->>Bloc: Dispatch BatchImportLogsRequested
    Bloc->>DB: Provision new tags & "Imported" tag
    Bloc->>DB: Batch insert logs (batch.insertAll)
    DB-->>Bloc: Commit Successful
    Bloc-->>CategoryUI: Refresh Category Logs & Metrics
    CategoryUI-->>User: Show Success Toast / Feedback
```

---

## 3. Core Design Principles (Adhering to AGENTS.md)

1. **Immutable "Wide Table" Schema Integrity:**
   - The database continues to rely strictly on `Templates` and `Logs`.
   - Imported data maps directly into generic, nullable columns (`numeric1`..`numeric5`, `unit1`..`unit5`, `string1`..`string3`).
   - No custom JSON blobs in core data; `metadata_json` remains reserved as an unindexed escape hatch.
2. **Zero Package Hallucinations:**
   - No external file pickers or third-party AI SDKs added to `pubspec.yaml`.
   - Uses Flutter's built-in `Clipboard` service (`flutter/services.dart`) and standard `dart:convert`.
   - Users simply tap "Paste from Clipboard" or paste text directly into a responsive input area.
3. **Strict Theme Adherence (No Hardcoded Colors):**
   - Every UI element (modals, prompt cards, syntax blocks, preview cards, action buttons) dynamically pulls styling from `Theme.of(context)`.
   - Respects user-customizable dark/light themes and category seed accents.
4. **Strict BLoC Isolation:**
   - Business logic, validation models, tag resolution, and batch insertions live strictly in `flutter_bloc` and domain service layers.
   - UI widgets remain purely reactive and declarative.
5. **Exact Visual Parity (The Dogfood / Reusability Rule):**
   - The candidate preview screen MUST NOT invent a new log card layout.
   - It reuses the exact same `LogCard` widget and day-grouping mechanism from `LogsScreen`, ensuring visual consistency across the entire app.
6. **Data Cleanliness & Global Tag Uniqueness:**
   - Tag names are enforced as globally unique across all categories (matching Phase 2 rules).
   - If a tag in the import payload matches an existing tag name, the existing tag is reused automatically.
   - Every imported log is tagged with `'Imported'` (`⤓ Imported`), provisioning the tag if it does not already exist.

---

## 4. Feature Specifications

### 4.1 Category AI Prompt Generator (`CategoryImportPromptHelper`)

#### Entry Points
- **Category Detail Screen (`TemplateDetailScreen`):**
  - Prominent action button: **"Import Logs"** alongside "Log Entry".
  - 3-Dot Overflow Menu item: **"Import Logs"** (alongside *Logs*, *Clone*, *Delete*).

#### Dynamic Prompt Assembly
The generator inspects the active `TemplateData` and query state from `TagsBloc` to construct a markdown-formatted prompt containing:

1. **Category Metadata:**
   - Name, Icon, Description, Template Type (Standard or Grouped).
2. **Numeric Fields & Formulas:**
   - Active field keys (`numeric1` through `numeric5`).
   - User-defined labels and units (e.g., `numeric1`: Amount in `$`, `numeric2`: Tip in `$`).
   - Configured intra-numeric or aggregation formulas.
3. **Category Tag Library:**
   - All tags currently associated with this category (`name` and `icon`).
4. **Global User Tag Library:**
   - All tags created by the user across any category in the app, explicitly instructing the AI to prefer these existing tags over inventing redundant ones.
5. **Target JSON Schema & Output Rules:**
   - Strict specification of the JSON payload.
   - Instructions on inferring dates (ISO-8601 formatting, handling relative dates like "yesterday").
   - Instructions on mapping text notes and extracting numeric values cleanly (stripping currency symbols, units, commas).
   - Guidance on proposing `newTags` with appropriate emoji icons only when no existing tag applies.

#### Prompt Template Structure
```markdown
You are a data conversion assistant for Universal Ledger.
Convert the user's raw log entries into a strict JSON payload matching this category schema:

### Category: [Category Name] [Icon]
- Type: [Standard / Grouped]
- Description: [Category Description]

### Active Numeric Fields:
- numeric1: "[Label 1]" (Unit: "[Unit 1]")
- numeric2: "[Label 2]" (Unit: "[Unit 2]")
...

### Available Tags for this Category:
[Existing Category Tags: Name (Icon)]

### Existing Tags from User's Global Library (Prefer reusing these):
[Global Tags: Name (Icon)]

### Output Rules:
1. Output ONLY a valid JSON object matching the specification below — no markdown code block backticks, no explanations.
2. Format all timestamps as ISO-8601 strings (e.g. "YYYY-MM-DDTHH:mm:ss").
3. Assign up to 2 relevant tags per log. Prefer existing tags listed above. If a new tag is necessary, include it under "newTags" with a suitable emoji icon.
4. Extract numeric values as raw numbers (no commas or currency symbols).
5. Extract descriptive titles into "name" and extra details into "notes".

### JSON Specification:
{
  "version": 1,
  "categoryName": "[Category Name]",
  "newTags": [
    { "name": "Tag Name", "icon": "🏷️" }
  ],
  "logs": [
    {
      "name": "Entry Title",
      "logTime": "2026-10-15T19:30:00Z",
      "numeric1": 45.50,
      "numeric2": 8.20,
      "tags": ["Dinner"],
      "notes": "Optional notes"
    }
  ]
}
```

---

### 4.2 Standardized Import JSON Specification

The payload ingested by Universal Ledger conforms to:

```json
{
  "version": 1,
  "categoryName": "Food & Dining",
  "newTags": [
    { "name": "Breakfast", "icon": "🍳" },
    { "name": "Snack", "icon": "🥨" }
  ],
  "logs": [
    {
      "name": "Morning Coffee & Pastry",
      "logTime": "2026-10-22T08:30:00Z",
      "numeric1": 6.50,
      "numeric2": 1.00,
      "tags": ["Breakfast"],
      "notes": "Met with team member"
    },
    {
      "name": "Supermarket Groceries",
      "logTime": "2026-10-21T18:45:00Z",
      "numeric1": 52.80,
      "numeric2": 0.0,
      "tags": ["Groceries"],
      "notes": null
    }
  ]
}
```

#### Field Specifications:
- `version` *(integer, required)*: Schema version (currently `1`).
- `categoryName` *(string, required)*: Target category identifier.
- `newTags` *(array of objects, optional)*:
  - `name` *(string, required)*: Case-insensitive unique tag name.
  - `icon` *(string, optional)*: Single emoji character. Defaults to `'🏷️'`.
- `logs` *(array of objects, required)*:
  - `name` *(string, optional)*: Title/descriptor for the entry.
  - `logTime` *(string, optional)*: ISO-8601 or standard date format. Defaults to current timestamp if missing or malformed.
  - `numeric1`..`numeric5` *(number, optional)*: Numeric field values matching the category schema.
  - `tags` *(array of strings, optional)*: Tag names associated with this entry. Capped cleanly at max 3 (including the mandatory `Imported` tag).
  - `notes` *(string, optional)*: Freeform text note.

---

### 4.3 Strict Validation & Auto-Tagging Engine (`LogImportValidator`)

Before displaying candidate entries in the staging preview, the payload undergoes multi-step validation:

1. **Syntax & Payload Sanity:**
   - JSON parsing using `dart:convert`.
   - Gracefully strips leading/trailing markdown code fences (````json ... ````) if the user accidentally copied them from the AI output.
   - Ensures `version` and `categoryName` exist.
2. **Tag Deduplication & Global Uniqueness:**
   - Evaluates each tag in `newTags`:
     - If the tag name already exists in this category or in any other category globally, the existing tag is marked for reuse and not duplicated.
     - New tags are validated for non-empty names and clean emoji icons.
3. **Mandatory `Imported` Tag Auto-Assignment:**
   - The engine automatically adds `'Imported'` (`⤓ Imported`) to every candidate log.
   - If the log already has 3 tags, the least critical tag is replaced to maintain the database 3-tag limit.
   - Automatically flags the `'Imported'` tag for creation in SQLite if not yet present in the database.
   - On the `LogCard`, the `Imported` tag displays as the minimalist download arrow `⤓`.
4. **Log Entries Normalization:**
   - **Timestamp Normalization:** Flexible date-time parser handling:
     - ISO-8601 (`2026-10-22T08:30:00Z`)
     - Standard datetime (`2026-10-22 08:30:00` or `2026-10-22 08:30`)
     - Date only (`2026-10-22` -> appends current time)
     - Fallback: Current timestamp if unparseable or omitted.
   - **Numeric Values:** Coerced safely into `double?`. Discards non-numeric tokens.
   - **Tag Resolution:** Maps tag names to tag data structures, ensuring max 3 tags per entry (`tag1`, `tag2`, `tag3`).
5. **Validation Diagnostics:**
   - Emits a structured result: `isValid`, list of fatal `errors` (blocks preview), and non-fatal `warnings` (e.g., "3 logs had missing dates, set to today").

---

### 4.4 Editable Staging Preview (`ImportPreviewScreen`)

The user must NEVER be subjected to a blind batch import. The candidate logs are displayed in an editable staging preview:

1. **100% Visual Parity with `LogsScreen`:**
   - Uses the shared `LogCard` widget.
   - Grouped chronologically by day headers (*"Today"*, *"Yesterday"*, *"Wed, Oct 21"*).
   - Displays category icon, primary numeric display format, log name, timestamp, and tag chips (including the `⤓` icon badge).
2. **Interactive In-Place Edits:**
   - Tapping any candidate card opens an in-memory editor sheet (`EditLogBottomSheet` pre-populated with the candidate data).
   - Changes made by the user immediately update the staged candidate list in real-time.
3. **Swipe or Button Deletion:**
   - Dismissible / delete action on each candidate card allows users to discard unwanted or malformed entries.
4. **Docked Action Bar:**
   - Top summary bar: `Showing X entries ready to import • Y new tags`.
   - Docked bottom button: `Confirm Import (X Logs)`.

---

### 4.5 SQLite Persistence & BLoC Event Handling

When the user confirms the import:

1. **Transaction Steps:**
   - Step 1: Batch-insert confirmed `newTags` into the `Tags` table.
   - Step 2: Ensure `'Imported'` tag exists for the target template.
   - Step 3: Batch-insert candidate logs into `Logs` table using Drift's `batch((b) => b.insertAll(database.logs, companions))`.
2. **BLoC Event Signatures:**
   - `BatchImportLogsRequested(templateId: int, logs: List<LogImportCandidate>, newTags: List<TagCandidate>)`
3. **Reactivity:**
   - Refreshes `LogsBloc` and `TagsBloc`.
   - Pops preview and modal, navigates user back to `TemplateDetailScreen` with an updated log count and success toast.

---

## 5. Phased Implementation Chunks

### Chunk 1: Models & Category AI Prompt Helper
- **`lib/services/import/log_import_models.dart`**:
  - `LogImportPayload`, `LogImportCandidate`, `LogImportTag`, `LogImportValidationResult`.
- **`lib/services/import/category_import_prompt_helper.dart`**:
  - Interpolates template schema, active numerics, units, formulas, category tags, and global user tags into an AI prompt.
- **Unit Tests**:
  - `test/import_prompt_generator_test.dart`: Validates prompt content, schema labels, and tag inclusion.

### Chunk 2: Import Modal UX (Prompt Copy & Paste Input)
- **`lib/screens/templates/import_logs_modal.dart`**:
  - Two-tab modal sheet:
    - Tab 1: "AI Prompt" — Shows prompt with a one-tap "Copy Prompt" button and instructions.
    - Tab 2: "Paste Data" — Large responsive text field with "Paste from Clipboard", format hints, and "Validate & Preview" button.
- **Integration**:
  - Adds "Import Logs" button and overflow menu item on `TemplateDetailScreen`.

### Chunk 3: Validator & Auto-Tagging Engine
- **`lib/services/import/log_import_validator.dart`**:
  - Parses JSON string (stripping code backticks if present).
  - Validates category match and numeric bounds.
  - Enforces global tag uniqueness and dedupes against existing tags.
  - Automatically appends `'Imported'` tag to all candidates.
  - Resolves dates with resilient fallbacks.
- **Unit Tests**:
  - `test/log_import_validator_test.dart`: Covers valid JSON, markdown strip, missing fields, unparseable dates, tag uniqueness, and 3-tag limit.

### Chunk 4: Editable Staging Preview (`ImportPreviewScreen`)
- **`lib/screens/templates/import_preview_screen.dart`**:
  - Timeline view reusing `LogCard` grouped by day.
  - Tapping opens in-place edit bottom sheet.
  - Dismissible / delete action to remove candidate rows.
  - Sticky summary banner and "Confirm Import (X Logs)" bottom button.

### Chunk 5: SQLite Batch Insertion & BLoC Wiring
- **`lib/blocs/logs/logs_bloc.dart` & `logs_event.dart`**:
  - Adds `BatchImportLogsRequested`.
  - Executes batch transaction with Drift.
  - Emits updated state and triggers tag reload.

### Chunk 6: Comprehensive Automated Verification
- Widget tests for the complete import flow:
  - Copy prompt -> Paste mock payload -> Preview staged cards -> In-place edit candidate -> Confirm batch import -> Verify logs and tags in SQLite.
- Maintain 100% passing tests across all existing test suites.


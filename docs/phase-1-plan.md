# Universal Ledger — Phase 1: Schema & Foundation

## Overview
Phase 1 establishes the entire local-first database schema that all future phases build upon. The schema is intentionally wide and flexible so it never needs breaking changes as new template types and use cases are added.

---

## Database Tables

### 1. `Templates` — The Rulebook

Every loggable "Category" the user creates is stored here. It defines the *shape* of a log entry: which fields exist, what they're called, how they're formatted, and how they behave.

| Column | Type | Default | Purpose |
|---|---|---|---|
| `id` | text (UUID) | auto | Primary key |
| `name` | text | required | User-facing category name, e.g. "Weight" |
| `description` | text? | null | Optional description shown in category detail |
| `templateType` | text | `"standard"` | `"standard"` or `"grouped"` (see below) |
| `allowsSelfGrouping` | bool | false | Enables self-grouped sessions for Standard templates |
| `icon` | text? | null | Emoji or icon code chosen by user |
| `colorSeed` | int? | null | Material 3 color seed (e.g. `0xFF4CAF50`) |
| `isPinnedToDashboard` | bool | false | Whether this category appears on the home dashboard |
| `numeric1Label` | text? | null | User-defined name for the first numeric field (e.g. "Weight") |
| `numeric2Label` | text? | null | User-defined name for the second numeric field |
| `numeric3Label` | text? | null | User-defined name for the third numeric field |
| `numeric4Label` | text? | null | User-defined name for the fourth numeric field |
| `unit1Label` | text? | null | Unit paired with numeric1 (e.g. "kg") |
| `unit2Label` | text? | null | Unit paired with numeric2 |
| `unit3Label` | text? | null | Unit paired with numeric3 |
| `unit4Label` | text? | null | Unit paired with numeric4 |
| `string1Label` | text? | null | User-defined name for the first text field (e.g. "Notes") |
| `string2Label` | text? | null | User-defined name for the second text field |
| `string3Label` | text? | null | User-defined name for the third text field |
| `fieldsConfigJson` | text? | null | JSON blob: intra-numeric formulas (Standard) OR aggregation AST + child template ID (Grouped) |
| `displayFormat` | text? | null | User-defined display string, e.g. `"[numeric1] [unit1Label]"` |

---

### 2. `Logs` — The Ledger

Every individual log entry lives here. The schema is intentionally wide and generic — the `Templates` row defines which columns are meaningful for any given log.

| Column | Type | Default | Purpose |
|---|---|---|---|
| `id` | text (UUID) | auto | Primary key |
| `templateId` | text (FK) | required | References `Templates.id` — the category this log belongs to |
| `parentLogId` | text? | null | References another `Logs.id` — links this entry to a parent session (grouped or self-grouped) |
| `logTime` | datetime | required | When the event *actually* occurred (user-editable) |
| `createdAt` | datetime | now | When the row was first written to the DB |
| `updatedAt` | datetime | now | When the row was last modified |
| `name` | text? | null | Optional note or title for this specific log entry |
| `tag1` | text? | null | Tag ID from the `Tags` table |
| `tag2` | text? | null | Tag ID from the `Tags` table |
| `tag3` | text? | null | Tag ID from the `Tags` table |
| `numeric1` | real? | null | Primary numeric value (e.g. `85.0`) |
| `unit1` | text? | null | Unit stored at log-time (snapshot of `Templates.unit1Label`) |
| `numeric2` | real? | null | Second numeric value |
| `unit2` | text? | null | Unit for numeric2 |
| `numeric3` | real? | null | Third numeric value |
| `unit3` | text? | null | Unit for numeric3 |
| `numeric4` | real? | null | Fourth numeric value |
| `unit4` | text? | null | Unit for numeric4 |
| `string1` | text? | null | First text field value |
| `string2` | text? | null | Second text field value |
| `string3` | text? | null | Third text field value |
| `metadataJson` | text? | null | Unindexed escape hatch for future extensibility |

> [!NOTE]
> Units are stored per-log (not just per-template) so that if the user ever changes a template's default unit, historical logs preserve their original unit.

---

### 3. `Tags` — Selectable Tag Library

User-created tags scoped to a specific template. Selected tags are stored directly on a `Log` row as `tag1`, `tag2`, `tag3`.

| Column | Type | Purpose |
|---|---|---|
| `id` | text (UUID) | Primary key |
| `templateId` | text (FK) | Which template this tag belongs to |
| `name` | text | Display name of the tag |
| `icon` | text? | Emoji or icon |
| `colorSeed` | int? | Color for the tag chip |

---

## Template Types & Use Cases

### Type 1: Standard Template (default)
A regular single-entry tracking category. Most categories will be this.

**Example:** Weight, Steps, Mood, Expense, Sleep

**Logging behavior:** Tapping the category opens the quick Numpad bottom sheet. One entry is saved per tap.

**Intra-numeric formulas:** A numeric field can be derived from other numeric fields of the same log. Stored in `fieldsConfigJson`:
```json
{
  "numeric3Formula": "numeric1 + numeric2",
  "numeric4Formula": "(numeric1 * numeric2) / 100"
}
```
Supported operators: `+`, `-`, `*`, `/`, `^`, `(`, `)`

---

### Type 1b: Standard Template with Self-Grouping (`allowsSelfGrouping = true`)
A Standard template that can optionally be logged as a **session** containing multiple child entries — all of the same template type.

**Example:** "Running Interval" — log one interval directly, OR start a session that groups multiple intervals. The parent entry's `numeric1` = `SUM` of all child `numeric1`.

**Logging behavior:** Tapping the category offers a choice: *Quick Log* (single entry) or *Start Session* (opens Session Screen). In the Session Screen, each added entry is a child log with `parentLogId` set to the parent.

**Aggregation formulas** are mandatory when enabling self-grouping. Stored in `fieldsConfigJson` using the **Expression Tree (AST)** format:
```json
{
  "numeric1Formula": { "type": "agg", "fn": "SUM", "field": "numeric1" },
  "numeric2Formula": { "type": "agg", "fn": "AVG", "field": "numeric2" }
}
```

---

### Type 2: Grouped Template (`templateType = "grouped"`)
A container session category whose numeric values are derived by aggregating the logs of a **single, designated child Standard template**.

**Example:** "Meal" groups child entries of "Food Item". "Gym Workout" groups child entries of "Exercise Set".

**Key rules:**
- A child Standard template can be logged **standalone** at any time.
- The same Standard template can serve as a child for **multiple** different Grouped templates.
- The child template ID and all aggregation formulas are stored in `fieldsConfigJson`:

```json
{
  "childTemplateId": "uuid-of-food-item-template",
  "numeric1Formula": {
    "type": "op", "op": "-",
    "left":  { "type": "agg", "fn": "SUM", "field": "numeric1" },
    "right": { "type": "agg", "fn": "SUM", "field": "numeric2" }
  }
}
```

**Logging behavior:** Tapping the category immediately creates a parent `Log` row and opens the **Session Screen**. The bottom tray shows available child template entries. Tapping a child opens the Numpad. Saved child entries get `parentLogId` set to the parent session's ID.

---

## Formula Expression Tree (AST)

Used for both intra-numeric formulas (Standard) and aggregation formulas (Grouped / Self-Grouped). Implemented as a Dart sealed class hierarchy in `lib/models/formula.dart`.

### Node Types

| Node | JSON | Description |
|---|---|---|
| `FieldRefNode` | `{ "type": "fieldref", "field": "numeric1" }` | References this log's own numeric field (Standard) |
| `AggNode` | `{ "type": "agg", "fn": "SUM\|AVG\|MIN\|MAX\|COUNT", "field": "numeric1" }` | Aggregates a field across all child logs (Grouped) |
| `OpNode` | `{ "type": "op", "op": "+\|-\|*\|/\|^", "left": <Node>, "right": <Node> }` | Binary math operation on two sub-nodes |
| `LiteralNode` | `{ "type": "literal", "value": 2000 }` | A hardcoded constant |

### Evaluation
- For Standard intra-formulas: `node.evaluate(selfLog: currentLog)`
- For Grouped/Self-Grouped aggregations: `node.evaluate(childLogs: allChildLogs)`
- Computed **on read** — never stored back into the DB. If child logs change, the computed value auto-corrects.

---

## `parentLogId` — The Hierarchy Column

The single most important column for grouping. Used by all three template types:

| Scenario | `parentLogId` |
|---|---|
| Standard, single quick log | `null` |
| Self-grouped child entry | ID of the parent `Log` row (same `templateId`) |
| Grouped child entry | ID of the parent `Log` row (different `templateId`) |

---

## Completed Tasks
- [x] Project setup (packages, `drift`, `flutter_bloc`, `go_router`, `uuid`)
- [x] `Templates` table with all columns above
- [x] `Logs` table with all columns above (including `unit1`–`unit4`, `parentLogId`)
- [x] `Tags` table
- [x] `build_runner` codegen (`database.g.dart`)
- [x] `onCreate` migration with seeded "Weight" template
- [x] Git repo initialised and synced with GitHub
- [x] `TemplatesBloc` and `LogsBloc` wired into `main.dart`
- [x] `MainNavigationScreen` (bottom nav scaffold)
- [x] `AppTheme.darkTheme` in `lib/theme/app_theme.dart`
- [x] `TemplatesScreen` (category library list view)
- [x] `CreateTemplateScreen` (standard category creation form)

## Pending Tasks
- [ ] `lib/models/formula.dart` — sealed class AST for formula evaluation
- [ ] Wire real save logic into `CreateTemplateScreen` (currently UI-only)
- [ ] `CreateGroupedTemplateScreen` (Phase 2 continuation)
- [ ] Chunk 3: Create Log Flow (Numpad bottom sheet)
- [ ] Chunk 4: Logs History Screen

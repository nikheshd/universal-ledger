import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import '../services/logging/app_logger.dart';
import '../utils/formula_evaluator.dart';
import '../utils/repetition_calculator.dart';

part 'database.g.dart';

const uuid = Uuid();

/// Defines the rulebook for how logs are structured.
///
/// `templateType` is either `"standard"` (regular category, default) or
/// `"grouped"` (a container session whose numerics are aggregations of child logs).
/// Grouped template config — including the child template ID and aggregation formulas —
/// is stored as a JSON expression tree in `fieldsConfigJson`.
@TableIndex(name: 'idx_templates_name', columns: {#name})
class Templates extends Table {
  TextColumn get id => text().clientDefault(() => uuid.v4())();

  /// The user-facing name of this category, e.g. "Weight" or "Gym Workout".
  TextColumn get name => text()();

  /// Optional description shown to the user in the category detail view.
  TextColumn get description => text().nullable()();

  /// "standard" | "grouped" — determines the logging UX and formula evaluation.
  TextColumn get templateType => text().withDefault(const Constant('standard'))();

  /// When true, a Standard template can be logged as a self-grouped session
  /// where all child logs share this same template. The aggregation formulas
  /// for each numeric become mandatory when this is enabled.
  /// Only applies when templateType == "standard".
  BoolColumn get allowsSelfGrouping => boolean().withDefault(const Constant(false))();

  /// User-chosen emoji or icon code for this category.
  TextColumn get icon => text().nullable()();

  /// Color seed for Material 3 colour generation, stored as an int (e.g. 0xFF4CAF50).
  IntColumn get colorSeed => integer().nullable()();

  /// Whether this category is pinned to the home dashboard.
  BoolColumn get isPinnedToDashboard => boolean().withDefault(const Constant(false))();

  // --- Numeric field labels (user-defined names, e.g. "Weight", "Reps") ---
  TextColumn get numeric1Label => text().nullable()();
  TextColumn get numeric2Label => text().nullable()();
  TextColumn get numeric3Label => text().nullable()();
  TextColumn get numeric4Label => text().nullable()();
  TextColumn get numeric5Label => text().nullable()();
  TextColumn get numeric6Label => text().nullable()();
  TextColumn get numeric7Label => text().nullable()();
  TextColumn get numeric8Label => text().nullable()();
  TextColumn get numeric9Label => text().nullable()();
  TextColumn get numeric10Label => text().nullable()();

  // --- Unit labels paired with each numeric (e.g. "kg", "reps") ---
  TextColumn get unit1Label => text().nullable()();
  TextColumn get unit2Label => text().nullable()();
  TextColumn get unit3Label => text().nullable()();
  TextColumn get unit4Label => text().nullable()();
  TextColumn get unit5Label => text().nullable()();
  TextColumn get unit6Label => text().nullable()();
  TextColumn get unit7Label => text().nullable()();
  TextColumn get unit8Label => text().nullable()();
  TextColumn get unit9Label => text().nullable()();
  TextColumn get unit10Label => text().nullable()();

  // --- String field labels (user-defined names, e.g. "Notes", "Mood") ---
  TextColumn get string1Label => text().nullable()();
  TextColumn get string2Label => text().nullable()();
  TextColumn get string3Label => text().nullable()();

  /// Stores intra-numeric formula expressions for Standard templates
  /// (e.g. numeric3 = numeric1 + numeric2) and aggregation AST + child
  /// template reference for Grouped templates. Serialised as JSON.
  TextColumn get fieldsConfigJson => text().nullable()();

  /// User-defined log display format string, e.g. "[numeric1] [unit1Label]".
  TextColumn get displayFormat => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// The central ledger storing all events based on their parent template rules.
@TableIndex(name: 'idx_logs_template_id', columns: {#templateId})
@TableIndex(name: 'idx_logs_time', columns: {#logTime})
class Logs extends Table {
  TextColumn get id => text().clientDefault(() => uuid.v4())();
  
  TextColumn get templateId => text().references(Templates, #id)();
  
  /// Links this log to a parent session log for hierarchical (grouped) tracking.
  TextColumn get parentLogId => text().nullable()(); 

  /// Links this log to a repetitive schedule rule if it originated from a repetition.
  TextColumn get repetitiveLogId => text().nullable()();

  /// Installment number if this log is an installment of a repetitive schedule.
  IntColumn get installmentIndex => integer().nullable()();
  
  /// Records when the event actually occurred from the user's perspective.
  DateTimeColumn get logTime => dateTime()();
  
  DateTimeColumn get createdAt => dateTime().clientDefault(() => DateTime.now())();
  DateTimeColumn get updatedAt => dateTime().clientDefault(() => DateTime.now())();
  
  TextColumn get tag1 => text().nullable()();
  TextColumn get tag2 => text().nullable()();
  TextColumn get tag3 => text().nullable()();
  TextColumn get tag4 => text().nullable()();
  TextColumn get tag5 => text().nullable()();
  TextColumn get tag6 => text().nullable()();
  TextColumn get tag7 => text().nullable()();
  TextColumn get tag8 => text().nullable()();
  TextColumn get tag9 => text().nullable()();
  TextColumn get tag10 => text().nullable()();
  
  /// Provides an optional specific note or title for the individual log.
  TextColumn get name => text().nullable()();
  
  RealColumn get numeric1 => real().nullable()();
  TextColumn get unit1 => text().nullable()();
  RealColumn get numeric2 => real().nullable()();
  TextColumn get unit2 => text().nullable()();
  RealColumn get numeric3 => real().nullable()();
  TextColumn get unit3 => text().nullable()();
  RealColumn get numeric4 => real().nullable()();
  TextColumn get unit4 => text().nullable()();
  RealColumn get numeric5 => real().nullable()();
  TextColumn get unit5 => text().nullable()();
  /// Holds custom 6th numeric.
  RealColumn get numeric6 => real().nullable()();
  TextColumn get unit6 => text().nullable()();
  RealColumn get numeric7 => real().nullable()();
  TextColumn get unit7 => text().nullable()();
  RealColumn get numeric8 => real().nullable()();
  TextColumn get unit8 => text().nullable()();
  RealColumn get numeric9 => real().nullable()();
  TextColumn get unit9 => text().nullable()();
  RealColumn get numeric10 => real().nullable()();
  TextColumn get unit10 => text().nullable()();

  /// Cached count of child sub-logs attached to this parent entry.
  IntColumn get childCount => integer().nullable()();

  TextColumn get string1 => text().nullable()();
  TextColumn get string2 => text().nullable()();
  TextColumn get string3 => text().nullable()();
  
  /// Unindexed escape hatch for future extensibility (e.g. complex grouped metadata).
  TextColumn get metadataJson => text().nullable()(); 

  @override
  Set<Column> get primaryKey => {id};
}

/// Represents logs that have been deleted/trashed, preserving full audit history and enabling restoration.
@TableIndex(name: 'idx_deleted_logs_template', columns: {#templateId})
@TableIndex(name: 'idx_deleted_logs_deleted_at', columns: {#deletedAt})
class DeletedLogs extends Table {
  TextColumn get id => text()();
  TextColumn get templateId => text().references(Templates, #id)();
  TextColumn get parentLogId => text().nullable()();
  TextColumn get repetitiveLogId => text().nullable()();
  IntColumn get installmentIndex => integer().nullable()();
  DateTimeColumn get logTime => dateTime()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().clientDefault(() => DateTime.now())();

  TextColumn get tag1 => text().nullable()();
  TextColumn get tag2 => text().nullable()();
  TextColumn get tag3 => text().nullable()();
  TextColumn get tag4 => text().nullable()();
  TextColumn get tag5 => text().nullable()();
  TextColumn get tag6 => text().nullable()();
  TextColumn get tag7 => text().nullable()();
  TextColumn get tag8 => text().nullable()();
  TextColumn get tag9 => text().nullable()();
  TextColumn get tag10 => text().nullable()();

  TextColumn get name => text().nullable()();

  RealColumn get numeric1 => real().nullable()();
  TextColumn get unit1 => text().nullable()();
  RealColumn get numeric2 => real().nullable()();
  TextColumn get unit2 => text().nullable()();
  RealColumn get numeric3 => real().nullable()();
  TextColumn get unit3 => text().nullable()();
  RealColumn get numeric4 => real().nullable()();
  TextColumn get unit4 => text().nullable()();
  RealColumn get numeric5 => real().nullable()();
  TextColumn get unit5 => text().nullable()();
  RealColumn get numeric6 => real().nullable()();
  TextColumn get unit6 => text().nullable()();
  RealColumn get numeric7 => real().nullable()();
  TextColumn get unit7 => text().nullable()();
  RealColumn get numeric8 => real().nullable()();
  TextColumn get unit8 => text().nullable()();
  RealColumn get numeric9 => real().nullable()();
  TextColumn get unit9 => text().nullable()();
  RealColumn get numeric10 => real().nullable()();
  TextColumn get unit10 => text().nullable()();

  IntColumn get childCount => integer().nullable()();

  TextColumn get string1 => text().nullable()();
  TextColumn get string2 => text().nullable()();
  TextColumn get string3 => text().nullable()();
  TextColumn get metadataJson => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Represents selectable tags mapping to specific templates.
class Tags extends Table {
  TextColumn get id => text().clientDefault(() => uuid.v4())();
  TextColumn get templateId => text().references(Templates, #id)();
  TextColumn get name => text()();
  TextColumn get icon => text().nullable()();
  IntColumn get colorSeed => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Links parent logs to child logs for grouped tracking (supports both self-grouping and mix-groups).
@TableIndex(name: 'idx_log_relations_parent', columns: {#parentLogId})
@TableIndex(name: 'idx_log_relations_child', columns: {#childLogId})
class LogRelations extends Table {
  TextColumn get id => text().clientDefault(() => uuid.v4())();
  @ReferenceName('childRelations')
  TextColumn get parentLogId => text().references(Logs, #id)();
  @ReferenceName('parentRelations')
  TextColumn get childLogId => text().references(Logs, #id)();
  DateTimeColumn get createdAt => dateTime().clientDefault(() => DateTime.now())();

  @override
  Set<Column> get primaryKey => {id};
}

/// Defines repetitive rules and installment schedules for logs.
@TableIndex(name: 'idx_repetitive_logs_template', columns: {#templateId})
@TableIndex(name: 'idx_repetitive_logs_due', columns: {#nextDueDate})
class RepetitiveLogs extends Table {
  TextColumn get id => text().clientDefault(() => uuid.v4())();
  TextColumn get templateId => text().references(Templates, #id)();
  TextColumn get name => text().nullable()();
  TextColumn get frequency => text()(); // 'daily', 'weekly', 'monthly', 'yearly'
  IntColumn get dayOfWeek => integer().nullable()(); // 1-7
  IntColumn get dayOfMonth => integer().nullable()(); // 1-31
  IntColumn get monthOfYear => integer().nullable()(); // 1-12
  TextColumn get scheduledTime => text().nullable()(); // 'HH:mm'
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime().nullable()();
  IntColumn get totalCount => integer().nullable()();
  IntColumn get completedCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextDueDate => dateTime()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  RealColumn get numeric1 => real().nullable()();
  RealColumn get numeric2 => real().nullable()();
  RealColumn get numeric3 => real().nullable()();
  RealColumn get numeric4 => real().nullable()();
  RealColumn get numeric5 => real().nullable()();
  RealColumn get numeric6 => real().nullable()();
  RealColumn get numeric7 => real().nullable()();
  RealColumn get numeric8 => real().nullable()();
  RealColumn get numeric9 => real().nullable()();
  RealColumn get numeric10 => real().nullable()();
  TextColumn get string1 => text().nullable()();
  TextColumn get string2 => text().nullable()();
  TextColumn get string3 => text().nullable()();
  TextColumn get tag1 => text().nullable()();
  TextColumn get tag2 => text().nullable()();
  TextColumn get tag3 => text().nullable()();
  TextColumn get tag4 => text().nullable()();
  TextColumn get tag5 => text().nullable()();
  TextColumn get tag6 => text().nullable()();
  TextColumn get tag7 => text().nullable()();
  TextColumn get tag8 => text().nullable()();
  TextColumn get tag9 => text().nullable()();
  TextColumn get tag10 => text().nullable()();

  DateTimeColumn get createdAt => dateTime().clientDefault(() => DateTime.now())();
  DateTimeColumn get updatedAt => dateTime().clientDefault(() => DateTime.now())();

  @override
  Set<Column> get primaryKey => {id};
}

/// Represents pending and due scheduled logs, including installments spawned
/// from repetitive logs and one-off planned entries.
@TableIndex(name: 'idx_scheduled_logs_template', columns: {#templateId})
@TableIndex(name: 'idx_scheduled_logs_date', columns: {#scheduledDate})
@TableIndex(name: 'idx_scheduled_logs_repetitive', columns: {#repetitiveLogId})
class ScheduledLogs extends Table {
  TextColumn get id => text().clientDefault(() => uuid.v4())();
  TextColumn get templateId => text().references(Templates, #id)();
  TextColumn get repetitiveLogId => text().nullable()();
  TextColumn get parentLogId => text().nullable()();
  IntColumn get installmentIndex => integer().nullable()();
  DateTimeColumn get scheduledDate => dateTime()();

  TextColumn get name => text().nullable()();

  RealColumn get numeric1 => real().nullable()();
  TextColumn get unit1 => text().nullable()();
  RealColumn get numeric2 => real().nullable()();
  TextColumn get unit2 => text().nullable()();
  RealColumn get numeric3 => real().nullable()();
  TextColumn get unit3 => text().nullable()();
  RealColumn get numeric4 => real().nullable()();
  TextColumn get unit4 => text().nullable()();
  RealColumn get numeric5 => real().nullable()();
  TextColumn get unit5 => text().nullable()();
  RealColumn get numeric6 => real().nullable()();
  TextColumn get unit6 => text().nullable()();
  RealColumn get numeric7 => real().nullable()();
  TextColumn get unit7 => text().nullable()();
  RealColumn get numeric8 => real().nullable()();
  TextColumn get unit8 => text().nullable()();
  RealColumn get numeric9 => real().nullable()();
  TextColumn get unit9 => text().nullable()();
  RealColumn get numeric10 => real().nullable()();
  TextColumn get unit10 => text().nullable()();

  /// Cached count of child sub-logs attached to this scheduled parent entry.
  IntColumn get childCount => integer().nullable()();

  TextColumn get string1 => text().nullable()();
  TextColumn get string2 => text().nullable()();
  TextColumn get string3 => text().nullable()();

  TextColumn get tag1 => text().nullable()();
  TextColumn get tag2 => text().nullable()();
  TextColumn get tag3 => text().nullable()();
  TextColumn get tag4 => text().nullable()();
  TextColumn get tag5 => text().nullable()();
  TextColumn get tag6 => text().nullable()();
  TextColumn get tag7 => text().nullable()();
  TextColumn get tag8 => text().nullable()();
  TextColumn get tag9 => text().nullable()();
  TextColumn get tag10 => text().nullable()();

  TextColumn get metadataJson => text().nullable()();

  DateTimeColumn get createdAt => dateTime().clientDefault(() => DateTime.now())();
  DateTimeColumn get updatedAt => dateTime().clientDefault(() => DateTime.now())();

  @override
  Set<Column> get primaryKey => {id};
}

/// Represents tracked goals tied to a specific category template.
@TableIndex(name: 'idx_goals_template', columns: {#templateId})
@TableIndex(name: 'idx_goals_status', columns: {#status})
class Goals extends Table {
  TextColumn get id => text().clientDefault(() => uuid.v4())();
  TextColumn get templateId => text().references(Templates, #id)();

  /// User-defined title for this goal, e.g. "Daily Calories", "Target Weight".
  TextColumn get title => text()();

  /// Optional user notes or motivation for the goal.
  TextColumn get notes => text().nullable()();

  /// Status of the goal: "active" | "paused" | "archived".
  TextColumn get status => text().withDefault(const Constant('active'))();

  /// "recurring" (period-based, e.g. daily/weekly) or "milestone" (deadline-based).
  TextColumn get goalType => text().withDefault(const Constant('recurring'))();

  /// Target evaluation condition: "atLeast" (>=), "atMost" (<=), or "between" (range).
  TextColumn get targetCondition => text().withDefault(const Constant('atLeast'))();

  /// Frequency for recurring goals: "daily", "weekly", "monthly", "yearly".
  TextColumn get frequency => text().nullable()();

  /// Metric query formula, e.g. "SUM(numeric1)" or "(SUM(numeric1) / COUNT)".
  TextColumn get formula => text()();

  /// Display unit label for the evaluated target, e.g. "kcal", "kg", "$".
  TextColumn get unitLabel => text().nullable()();

  /// Serialized JSON array of multiple metric definitions under this goal.
  /// Each item: { "id": "...", "name": "...", "formula": "...", "unitLabel": "...", "targetCondition": "..." }
  TextColumn get metricsJson => text().nullable()();

  /// Tag filtering strategy: "none" (all logs), "include", or "exclude".
  TextColumn get tagFilterMode => text().withDefault(const Constant('none'))();

  /// Serialized JSON array of tag names to filter: e.g. '["Breakfast","Lunch"]'.
  TextColumn get tagFiltersJson => text().nullable()();

  /// Optional custom start-of-day time override (e.g. "04:00"). If null, inherits app settings.
  TextColumn get customStartOfDay => text().nullable()();

  /// Optional custom start-of-week override (1 = Monday, 7 = Sunday). If null, inherits app settings.
  IntColumn get customStartOfWeek => integer().nullable()();

  /// Optional custom start-of-month override (1..31). If null, inherits app settings.
  IntColumn get customStartOfMonth => integer().nullable()();

  /// Optional custom start-of-year override (1..12). If null, defaults to January (1).
  IntColumn get customStartOfYear => integer().nullable()();

  /// Sort display order.
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  DateTimeColumn get createdAt => dateTime().clientDefault(() => DateTime.now())();
  DateTimeColumn get updatedAt => dateTime().clientDefault(() => DateTime.now())();

  @override
  Set<Column> get primaryKey => {id};
}

/// Represents target history windows for a goal.
@TableIndex(name: 'idx_goal_versions_goal', columns: {#goalId})
@TableIndex(name: 'idx_goal_versions_dates', columns: {#effectiveFrom, #effectiveTo})
class GoalVersions extends Table {
  TextColumn get id => text().clientDefault(() => uuid.v4())();
  TextColumn get goalId => text().references(Goals, #id)();

  /// Start timestamp of this target version window.
  DateTimeColumn get effectiveFrom => dateTime()();

  /// End timestamp of this target version window (null when currently active).
  DateTimeColumn get effectiveTo => dateTime().nullable()();

  /// Single target value when condition is "atLeast" or "atMost".
  RealColumn get targetValue => real().nullable()();

  /// Range minimum target when condition is "between".
  RealColumn get minTarget => real().nullable()();

  /// Range maximum target when condition is "between".
  RealColumn get maxTarget => real().nullable()();

  /// Milestone initial baseline value. Null for recurring goals.
  RealColumn get startValue => real().nullable()();

  /// Milestone target deadline date. Null for recurring goals.
  DateTimeColumn get targetDate => dateTime().nullable()();

  /// Serialized JSON map of target values for each metric:
  /// `{ "<metricId>": { "targetValue": ..., "minTarget": ..., "maxTarget": ..., "startValue": ... } }`
  TextColumn get metricsTargetsJson => text().nullable()();

  DateTimeColumn get createdAt => dateTime().clientDefault(() => DateTime.now())();
  DateTimeColumn get updatedAt => dateTime().clientDefault(() => DateTime.now())();

  @override
  Set<Column> get primaryKey => {id};
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'vidha.sqlite'));
    final oldFile = File(p.join(dbFolder.path, 'universal_ledger.sqlite'));

    // Seamless migration: If legacy database exists and new one does not, migrate to vidha.sqlite
    if (!await file.exists() && await oldFile.exists()) {
      try {
        await oldFile.rename(file.path);
        final oldWal = File('${oldFile.path}-wal');
        final newWal = File('${file.path}-wal');
        if (await oldWal.exists()) await oldWal.rename(newWal.path);
        final oldShm = File('${oldFile.path}-shm');
        final newShm = File('${file.path}-shm');
        if (await oldShm.exists()) await oldShm.rename(newShm.path);
      } catch (_) {
        try {
          await oldFile.copy(file.path);
        } catch (_) {}
      }
    }

    return NativeDatabase(file);
  });
}

@DriftDatabase(tables: [Templates, Logs, DeletedLogs, Tags, LogRelations, RepetitiveLogs, ScheduledLogs, Goals, GoalVersions])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e]) : super(e ?? _openConnection());

  @override
  int get schemaVersion => 11;

  /// Executes only when the app is installed for the very first time.
  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        AppLogger.info('Database', 'Creating database schema v$schemaVersion');
        await m.createAll();
        await _seedInitialData();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        AppLogger.info('Database', 'Upgrading database schema from v$from to v$to');
        Future<void> addColumnSafely(TableInfo<Table, dynamic> table, GeneratedColumn column) async {
          try {
            await m.addColumn(table, column);
          } catch (_) {}
        }

        if (from < 2) {
          try {
            await m.createTable(tags);
          } catch (_) {}
        }
        if (from < 3) {
          await addColumnSafely(templates, templates.numeric5Label);
          await addColumnSafely(templates, templates.numeric6Label);
          await addColumnSafely(templates, templates.unit5Label);
          await addColumnSafely(templates, templates.unit6Label);

          await addColumnSafely(logs, logs.numeric5);
          await addColumnSafely(logs, logs.numeric6);
          await addColumnSafely(logs, logs.unit5);
          await addColumnSafely(logs, logs.unit6);

          try {
            await m.createTable(logRelations);
          } catch (_) {}
        }
        if (from < 4) {
          try {
            await m.createTable(repetitiveLogs);
          } catch (_) {}
        }
        if (from < 5) {
          try {
            await addColumnSafely(repetitiveLogs, repetitiveLogs.monthOfYear);
          } catch (_) {}
        }
        if (from < 6) {
          await addColumnSafely(logs, logs.tag4);
          await addColumnSafely(logs, logs.tag5);
          await addColumnSafely(repetitiveLogs, repetitiveLogs.tag4);
          await addColumnSafely(repetitiveLogs, repetitiveLogs.tag5);
        }
        if (from < 7) {
          await addColumnSafely(templates, templates.numeric7Label);
          await addColumnSafely(templates, templates.numeric8Label);
          await addColumnSafely(templates, templates.numeric9Label);
          await addColumnSafely(templates, templates.numeric10Label);
          await addColumnSafely(templates, templates.unit7Label);
          await addColumnSafely(templates, templates.unit8Label);
          await addColumnSafely(templates, templates.unit9Label);
          await addColumnSafely(templates, templates.unit10Label);

          await addColumnSafely(logs, logs.repetitiveLogId);
          await addColumnSafely(logs, logs.installmentIndex);
          await addColumnSafely(logs, logs.numeric7);
          await addColumnSafely(logs, logs.numeric8);
          await addColumnSafely(logs, logs.numeric9);
          await addColumnSafely(logs, logs.numeric10);
          await addColumnSafely(logs, logs.unit7);
          await addColumnSafely(logs, logs.unit8);
          await addColumnSafely(logs, logs.unit9);
          await addColumnSafely(logs, logs.unit10);
          await addColumnSafely(logs, logs.tag6);
          await addColumnSafely(logs, logs.tag7);
          await addColumnSafely(logs, logs.tag8);
          await addColumnSafely(logs, logs.tag9);
          await addColumnSafely(logs, logs.tag10);

          await addColumnSafely(repetitiveLogs, repetitiveLogs.numeric7);
          await addColumnSafely(repetitiveLogs, repetitiveLogs.numeric8);
          await addColumnSafely(repetitiveLogs, repetitiveLogs.numeric9);
          await addColumnSafely(repetitiveLogs, repetitiveLogs.numeric10);
          await addColumnSafely(repetitiveLogs, repetitiveLogs.tag6);
          await addColumnSafely(repetitiveLogs, repetitiveLogs.tag7);
          await addColumnSafely(repetitiveLogs, repetitiveLogs.tag8);
          await addColumnSafely(repetitiveLogs, repetitiveLogs.tag9);
          await addColumnSafely(repetitiveLogs, repetitiveLogs.tag10);

          try {
            await m.createTable(scheduledLogs);
          } catch (_) {}

          try {
            await customStatement("UPDATE templates SET display_format = REPLACE(display_format, ' . ', ' • ') WHERE id = 'nutrition' OR display_format LIKE '% . %';");
          } catch (_) {}
        }
        if (from < 8) {
          await addColumnSafely(logs, logs.childCount);
          await addColumnSafely(scheduledLogs, scheduledLogs.childCount);

          // 1. Precise sync: set child_count for parent logs with existing relations
          try {
            await customStatement('''
              UPDATE logs
              SET child_count = (
                SELECT COUNT(*) FROM log_relations WHERE log_relations.parent_log_id = logs.id
              )
              WHERE id IN (SELECT parent_log_id FROM log_relations);
            ''');
          } catch (_) {}

          // 2. Clear child_count for logs NOT in log_relations
          try {
            await customStatement('''
              UPDATE logs
              SET child_count = NULL
              WHERE child_count > 0 AND id NOT IN (SELECT parent_log_id FROM log_relations);
            ''');
          } catch (_) {}

          // 3. Clear existing numeric6 values where it was only holding child_count
          try {
            await customStatement('''
              UPDATE logs
              SET numeric6 = NULL
              WHERE template_id IN (
                SELECT id FROM templates WHERE numeric6_label IS NULL OR TRIM(numeric6_label) = ''
              ) AND numeric6 IS NOT NULL;
            ''');
            await customStatement('''
              UPDATE logs
              SET numeric6 = NULL
              WHERE id IN (SELECT parent_log_id FROM log_relations)
                AND (
                  template_id IN (
                    SELECT id FROM templates WHERE numeric6_label IS NULL OR TRIM(numeric6_label) = ''
                  )
                  OR numeric6 = child_count
                );
            ''');
          } catch (_) {}
        }
        if (from < 9) {
          try {
            await m.createTable(goals);
          } catch (_) {}
          try {
            await m.createTable(goalVersions);
          } catch (_) {}
        }
        if (from < 10) {
          await addColumnSafely(goals, goals.metricsJson);
          await addColumnSafely(goalVersions, goalVersions.metricsTargetsJson);
        }
        if (from < 11) {
          try {
            await m.createTable(deletedLogs);
          } catch (_) {}
        }
      },
      beforeOpen: (details) async {
        AppLogger.info(
          'Database',
          'Opening database (wasCreated=${details.wasCreated}, versionBefore=${details.versionBefore}, versionNow=${details.versionNow})',
        );
        try {
          await customStatement('CREATE TABLE IF NOT EXISTS deleted_logs (id TEXT NOT NULL PRIMARY KEY, template_id TEXT NOT NULL, parent_log_id TEXT, repetitive_log_id TEXT, installment_index INTEGER, log_time INTEGER NOT NULL, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, deleted_at INTEGER NOT NULL, tag1 TEXT, tag2 TEXT, tag3 TEXT, tag4 TEXT, tag5 TEXT, tag6 TEXT, tag7 TEXT, tag8 TEXT, tag9 TEXT, tag10 TEXT, name TEXT, numeric1 REAL, unit1 TEXT, numeric2 REAL, unit2 TEXT, numeric3 REAL, unit3 TEXT, numeric4 REAL, unit4 TEXT, numeric5 REAL, unit5 TEXT, numeric6 REAL, unit6 TEXT, numeric7 REAL, unit7 TEXT, numeric8 REAL, unit8 TEXT, numeric9 REAL, unit9 TEXT, numeric10 REAL, unit10 TEXT, child_count INTEGER, string1 TEXT, string2 TEXT, string3 TEXT, metadata_json TEXT);');
        } catch (_) {}
        // Runtime safeguards for goals and target versions
        try {
          await customStatement('''CREATE TABLE IF NOT EXISTS goals (
            id TEXT NOT NULL PRIMARY KEY,
            template_id TEXT NOT NULL,
            title TEXT NOT NULL,
            notes TEXT,
            status TEXT NOT NULL DEFAULT 'active',
            goal_type TEXT NOT NULL DEFAULT 'recurring',
            target_condition TEXT NOT NULL DEFAULT 'atLeast',
            frequency TEXT,
            formula TEXT NOT NULL,
            unit_label TEXT,
            metrics_json TEXT,
            tag_filter_mode TEXT NOT NULL DEFAULT 'none',
            tag_filters_json TEXT,
            custom_start_of_day TEXT,
            custom_start_of_week INTEGER,
            custom_start_of_month INTEGER,
            custom_start_of_year INTEGER,
            sort_order INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          );''');
        } catch (_) {}
        try {
          await customStatement('''CREATE TABLE IF NOT EXISTS goal_versions (
            id TEXT NOT NULL PRIMARY KEY,
            goal_id TEXT NOT NULL,
            effective_from INTEGER NOT NULL,
            effective_to INTEGER,
            target_value REAL,
            min_target REAL,
            max_target REAL,
            start_value REAL,
            target_date INTEGER,
            metrics_targets_json TEXT,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          );''');
        } catch (_) {}
        try {
          await customStatement('ALTER TABLE goals ADD COLUMN metrics_json TEXT;');
        } catch (_) {}
        try {
          await customStatement('ALTER TABLE goal_versions ADD COLUMN metrics_targets_json TEXT;');
        } catch (_) {}

        // Runtime safeguard: ensure child_count column exists on logs and scheduled_logs
        try {
          await customStatement('ALTER TABLE logs ADD COLUMN child_count INTEGER;');
        } catch (_) {}
        try {
          await customStatement('ALTER TABLE scheduled_logs ADD COLUMN child_count INTEGER;');
        } catch (_) {}

        // Automatically normalize imported and repetitive tags across historical records
        try {
          await customStatement("UPDATE tags SET icon = 'file_download_outlined' WHERE LOWER(name) = 'imported' AND (icon IS NULL OR icon = '⤓' OR icon = '📥');");
          await customStatement("UPDATE tags SET icon = 'repeat_rounded' WHERE LOWER(name) = 'repetitive' AND (icon IS NULL OR icon = '🔁');");
          for (int i = 1; i <= 10; i++) {
            await customStatement("UPDATE logs SET tag$i = 'Imported' WHERE tag$i = '⤓';");
            await customStatement("UPDATE logs SET tag$i = 'Repetitive' WHERE tag$i = '🔁';");
            await customStatement("UPDATE repetitive_logs SET tag$i = 'Repetitive' WHERE tag$i = '🔁';");
          }
          await customStatement("UPDATE templates SET display_format = REPLACE(display_format, ' . ', ' • ') WHERE id = 'nutrition' OR display_format LIKE '% . %';");
        } catch (_) {}
      },
    );
  }

  /// Cascades deleting a tag from [tags] to all [Logs] and [RepetitiveLogs]
  /// belonging to category [templateId].
  ///
  /// Removes the tag name from any of the tag1..tag5 slots and compacts
  /// the remaining tags to the left so no null gaps exist.
  Future<void> removeTagFromCategory({
    required String tagId,
    String? templateId,
  }) async {
    await transaction(() async {
      // 1. Get tag name and templateId
      final tag = await (select(tags)..where((t) => t.id.equals(tagId))).getSingleOrNull();
      final targetTagName = tag?.name;
      final targetTemplateId = (templateId != null && templateId.isNotEmpty) ? templateId : tag?.templateId;

      // 2. Delete from tags table
      await (delete(tags)..where((t) => t.id.equals(tagId))).go();

      if (targetTagName == null || targetTagName.trim().isEmpty || targetTemplateId == null) return;
      final targetLower = targetTagName.trim().toLowerCase();

      // 3. Update all logs belonging to this template that contain the tag
      final matchingLogs = await (select(logs)
            ..where((l) => l.templateId.equals(targetTemplateId)))
          .get();

      for (final log in matchingLogs) {
        final currentTags = [log.tag1, log.tag2, log.tag3, log.tag4, log.tag5]
            .where((t) => t != null && t.trim().isNotEmpty)
            .cast<String>()
            .toList();

        final hasTag = currentTags.any((t) => t.trim().toLowerCase() == targetLower);
        if (!hasTag) continue;

        final newTags = currentTags.where((t) => t.trim().toLowerCase() != targetLower).toList();

        await (update(logs)..where((l) => l.id.equals(log.id))).write(
          LogsCompanion(
            tag1: Value(newTags.isNotEmpty ? newTags[0] : null),
            tag2: Value(newTags.length > 1 ? newTags[1] : null),
            tag3: Value(newTags.length > 2 ? newTags[2] : null),
            tag4: Value(newTags.length > 3 ? newTags[3] : null),
            tag5: Value(newTags.length > 4 ? newTags[4] : null),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }

      // 4. Update all repetitive log schedules belonging to this template that contain the tag
      final matchingRepLogs = await (select(repetitiveLogs)
            ..where((r) => r.templateId.equals(targetTemplateId)))
          .get();

      for (final rep in matchingRepLogs) {
        final currentTags = [rep.tag1, rep.tag2, rep.tag3, rep.tag4, rep.tag5]
            .where((t) => t != null && t.trim().isNotEmpty)
            .cast<String>()
            .toList();

        final hasTag = currentTags.any((t) => t.trim().toLowerCase() == targetLower);
        if (!hasTag) continue;

        final newTags = currentTags.where((t) => t.trim().toLowerCase() != targetLower).toList();

        await (update(repetitiveLogs)..where((r) => r.id.equals(rep.id))).write(
          RepetitiveLogsCompanion(
            tag1: Value(newTags.isNotEmpty ? newTags[0] : null),
            tag2: Value(newTags.length > 1 ? newTags[1] : null),
            tag3: Value(newTags.length > 2 ? newTags[2] : null),
            tag4: Value(newTags.length > 3 ? newTags[3] : null),
            tag5: Value(newTags.length > 4 ? newTags[4] : null),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }
    });
  }

  /// Permanently removes all records (logs, repetitive schedules, scheduled logs) belonging to [templateId],
  /// while detaching any child logs belonging to other categories so they remain safe as standalone logs.
  Future<void> clearTemplateRecords(String templateId) async {
    await transaction(() async {
      final catLogs = await (select(logs)..where((l) => l.templateId.equals(templateId))).get();
      final catLogIds = catLogs.map((l) => l.id).toList();
      if (catLogIds.isNotEmpty) {
        await (update(logs)..where((l) => l.parentLogId.isIn(catLogIds) & l.templateId.equals(templateId).not()))
            .write(const LogsCompanion(parentLogId: Value(null)));
        await (update(scheduledLogs)..where((s) => s.parentLogId.isIn(catLogIds) & s.templateId.equals(templateId).not()))
            .write(const ScheduledLogsCompanion(parentLogId: Value(null)));
        await (delete(logRelations)..where((r) => r.parentLogId.isIn(catLogIds) | r.childLogId.isIn(catLogIds))).go();
      }
      await (delete(scheduledLogs)..where((s) => s.templateId.equals(templateId))).go();
      await (delete(repetitiveLogs)..where((r) => r.templateId.equals(templateId))).go();
      await (delete(logs)..where((l) => l.templateId.equals(templateId))).go();
    });
  }

  /// Remaps numeric columns on all records belonging to [templateId] according to [slotOriginalIndices].
  ///
  /// For index `i` (0-based) corresponding to slot `i + 1`:
  /// - If `slotOriginalIndices[i]` is not null, slot `i + 1` receives data from that original 1-based numeric column.
  /// - If null (newly added field) or out of bounds (deleted field), slot `i + 1` is set to null.
  Future<void> remapTemplateNumerics({
    required String templateId,
    required List<int?> slotOriginalIndices,
  }) async {
    await transaction(() async {
      // 1. Remap logs
      final catLogs = await (select(logs)..where((l) => l.templateId.equals(templateId))).get();
      for (final log in catLogs) {
        double? getVal(int k) {
          switch (k) {
            case 1: return log.numeric1;
            case 2: return log.numeric2;
            case 3: return log.numeric3;
            case 4: return log.numeric4;
            case 5: return log.numeric5;
            case 6: return log.numeric6;
            case 7: return log.numeric7;
            case 8: return log.numeric8;
            case 9: return log.numeric9;
            case 10: return log.numeric10;
            default: return null;
          }
        }
        String? getUnit(int k) {
          switch (k) {
            case 1: return log.unit1;
            case 2: return log.unit2;
            case 3: return log.unit3;
            case 4: return log.unit4;
            case 5: return log.unit5;
            case 6: return log.unit6;
            case 7: return log.unit7;
            case 8: return log.unit8;
            case 9: return log.unit9;
            case 10: return log.unit10;
            default: return null;
          }
        }

        final newValues = <int, double?>{};
        final newUnits = <int, String?>{};
        for (int slot = 1; slot <= 10; slot++) {
          if (slot <= slotOriginalIndices.length && slotOriginalIndices[slot - 1] != null) {
            final orig = slotOriginalIndices[slot - 1]!;
            newValues[slot] = getVal(orig);
            newUnits[slot] = getUnit(orig);
          } else {
            newValues[slot] = null;
            newUnits[slot] = null;
          }
        }

        await (update(logs)..where((l) => l.id.equals(log.id))).write(
          LogsCompanion(
            numeric1: Value(newValues[1]),
            unit1: Value(newUnits[1]),
            numeric2: Value(newValues[2]),
            unit2: Value(newUnits[2]),
            numeric3: Value(newValues[3]),
            unit3: Value(newUnits[3]),
            numeric4: Value(newValues[4]),
            unit4: Value(newUnits[4]),
            numeric5: Value(newValues[5]),
            unit5: Value(newUnits[5]),
            numeric6: Value(newValues[6]),
            unit6: Value(newUnits[6]),
            numeric7: Value(newValues[7]),
            unit7: Value(newUnits[7]),
            numeric8: Value(newValues[8]),
            unit8: Value(newUnits[8]),
            numeric9: Value(newValues[9]),
            unit9: Value(newUnits[9]),
            numeric10: Value(newValues[10]),
            unit10: Value(newUnits[10]),
          ),
        );
      }

      // 2. Remap repetitiveLogs
      final catRepLogs = await (select(repetitiveLogs)..where((r) => r.templateId.equals(templateId))).get();
      for (final rep in catRepLogs) {
        double? getVal(int k) {
          switch (k) {
            case 1: return rep.numeric1;
            case 2: return rep.numeric2;
            case 3: return rep.numeric3;
            case 4: return rep.numeric4;
            case 5: return rep.numeric5;
            case 6: return rep.numeric6;
            case 7: return rep.numeric7;
            case 8: return rep.numeric8;
            case 9: return rep.numeric9;
            case 10: return rep.numeric10;
            default: return null;
          }
        }

        final newValues = <int, double?>{};
        for (int slot = 1; slot <= 10; slot++) {
          if (slot <= slotOriginalIndices.length && slotOriginalIndices[slot - 1] != null) {
            final orig = slotOriginalIndices[slot - 1]!;
            newValues[slot] = getVal(orig);
          } else {
            newValues[slot] = null;
          }
        }

        await (update(repetitiveLogs)..where((r) => r.id.equals(rep.id))).write(
          RepetitiveLogsCompanion(
            numeric1: Value(newValues[1]),
            numeric2: Value(newValues[2]),
            numeric3: Value(newValues[3]),
            numeric4: Value(newValues[4]),
            numeric5: Value(newValues[5]),
            numeric6: Value(newValues[6]),
            numeric7: Value(newValues[7]),
            numeric8: Value(newValues[8]),
            numeric9: Value(newValues[9]),
            numeric10: Value(newValues[10]),
          ),
        );
      }

      // 3. Remap scheduledLogs
      final catSchedLogs = await (select(scheduledLogs)..where((s) => s.templateId.equals(templateId))).get();
      for (final sched in catSchedLogs) {
        double? getVal(int k) {
          switch (k) {
            case 1: return sched.numeric1;
            case 2: return sched.numeric2;
            case 3: return sched.numeric3;
            case 4: return sched.numeric4;
            case 5: return sched.numeric5;
            case 6: return sched.numeric6;
            case 7: return sched.numeric7;
            case 8: return sched.numeric8;
            case 9: return sched.numeric9;
            case 10: return sched.numeric10;
            default: return null;
          }
        }
        String? getUnit(int k) {
          switch (k) {
            case 1: return sched.unit1;
            case 2: return sched.unit2;
            case 3: return sched.unit3;
            case 4: return sched.unit4;
            case 5: return sched.unit5;
            case 6: return sched.unit6;
            case 7: return sched.unit7;
            case 8: return sched.unit8;
            case 9: return sched.unit9;
            case 10: return sched.unit10;
            default: return null;
          }
        }

        final newValues = <int, double?>{};
        final newUnits = <int, String?>{};
        for (int slot = 1; slot <= 10; slot++) {
          if (slot <= slotOriginalIndices.length && slotOriginalIndices[slot - 1] != null) {
            final orig = slotOriginalIndices[slot - 1]!;
            newValues[slot] = getVal(orig);
            newUnits[slot] = getUnit(orig);
          } else {
            newValues[slot] = null;
            newUnits[slot] = null;
          }
        }

        await (update(scheduledLogs)..where((s) => s.id.equals(sched.id))).write(
          ScheduledLogsCompanion(
            numeric1: Value(newValues[1]),
            unit1: Value(newUnits[1]),
            numeric2: Value(newValues[2]),
            unit2: Value(newUnits[2]),
            numeric3: Value(newValues[3]),
            unit3: Value(newUnits[3]),
            numeric4: Value(newValues[4]),
            unit4: Value(newUnits[4]),
            numeric5: Value(newValues[5]),
            unit5: Value(newUnits[5]),
            numeric6: Value(newValues[6]),
            unit6: Value(newUnits[6]),
            numeric7: Value(newValues[7]),
            unit7: Value(newUnits[7]),
            numeric8: Value(newValues[8]),
            unit8: Value(newUnits[8]),
            numeric9: Value(newValues[9]),
            unit9: Value(newUnits[9]),
            numeric10: Value(newValues[10]),
            unit10: Value(newUnits[10]),
          ),
        );
      }
    });
  }

  /// For all existing logs (and scheduled logs) of [templateId], evaluates any configured [formulas]
  /// and updates the corresponding numeric columns with the mathematical calculation results.
  Future<void> populateFormulasForTemplateLogs({
    required String templateId,
    required Map<int, String> formulas,
    required Map<int, String> fieldLabels,
  }) async {
    if (formulas.isEmpty) return;

    // 1. Populate standard logs in chronological order so historical functions (LAST, MAX, MIN, AVG) work
    final existingLogs = await (select(logs)..where((l) => l.templateId.equals(templateId))).get()
      ..sort((a, b) => a.logTime.compareTo(b.logTime));
    for (int i = 0; i < existingLogs.length; i++) {
      final log = existingLogs[i];
      final previousLogs = existingLogs.sublist(0, i);
      final currentValues = <int, double?>{
        1: log.numeric1,
        2: log.numeric2,
        3: log.numeric3,
        4: log.numeric4,
        5: log.numeric5,
        6: log.numeric6,
        7: log.numeric7,
        8: log.numeric8,
        9: log.numeric9,
        10: log.numeric10,
      };

      final updatedValues = <int, double?>{};
      for (final entry in formulas.entries) {
        final slot = entry.key;
        final formula = entry.value;
        if (formula.trim().isNotEmpty) {
          final val = FormulaEvaluator.evaluate(
            formula: formula,
            numericValues: currentValues,
            fieldLabels: fieldLabels,
            previousLogs: previousLogs,
          );
          currentValues[slot] = val;
          updatedValues[slot] = val;
        }
      }

      if (updatedValues.isNotEmpty) {
        await (update(logs)..where((l) => l.id.equals(log.id))).write(
          LogsCompanion(
            numeric1: updatedValues.containsKey(1) ? Value(updatedValues[1]) : const Value.absent(),
            numeric2: updatedValues.containsKey(2) ? Value(updatedValues[2]) : const Value.absent(),
            numeric3: updatedValues.containsKey(3) ? Value(updatedValues[3]) : const Value.absent(),
            numeric4: updatedValues.containsKey(4) ? Value(updatedValues[4]) : const Value.absent(),
            numeric5: updatedValues.containsKey(5) ? Value(updatedValues[5]) : const Value.absent(),
            numeric6: updatedValues.containsKey(6) ? Value(updatedValues[6]) : const Value.absent(),
            numeric7: updatedValues.containsKey(7) ? Value(updatedValues[7]) : const Value.absent(),
            numeric8: updatedValues.containsKey(8) ? Value(updatedValues[8]) : const Value.absent(),
            numeric9: updatedValues.containsKey(9) ? Value(updatedValues[9]) : const Value.absent(),
            numeric10: updatedValues.containsKey(10) ? Value(updatedValues[10]) : const Value.absent(),
          ),
        );
      }
    }

    // 2. Populate scheduled logs
    final existingSched = await (select(scheduledLogs)..where((s) => s.templateId.equals(templateId))).get();
    for (final sched in existingSched) {
      final currentValues = <int, double?>{
        1: sched.numeric1,
        2: sched.numeric2,
        3: sched.numeric3,
        4: sched.numeric4,
        5: sched.numeric5,
        6: sched.numeric6,
        7: sched.numeric7,
        8: sched.numeric8,
        9: sched.numeric9,
        10: sched.numeric10,
      };

      final updatedValues = <int, double?>{};
      for (final entry in formulas.entries) {
        final slot = entry.key;
        final formula = entry.value;
        if (formula.trim().isNotEmpty) {
          final val = FormulaEvaluator.evaluate(
            formula: formula,
            numericValues: currentValues,
            fieldLabels: fieldLabels,
          );
          currentValues[slot] = val;
          updatedValues[slot] = val;
        }
      }

      if (updatedValues.isNotEmpty) {
        await (update(scheduledLogs)..where((s) => s.id.equals(sched.id))).write(
          ScheduledLogsCompanion(
            numeric1: updatedValues.containsKey(1) ? Value(updatedValues[1]) : const Value.absent(),
            numeric2: updatedValues.containsKey(2) ? Value(updatedValues[2]) : const Value.absent(),
            numeric3: updatedValues.containsKey(3) ? Value(updatedValues[3]) : const Value.absent(),
            numeric4: updatedValues.containsKey(4) ? Value(updatedValues[4]) : const Value.absent(),
            numeric5: updatedValues.containsKey(5) ? Value(updatedValues[5]) : const Value.absent(),
            numeric6: updatedValues.containsKey(6) ? Value(updatedValues[6]) : const Value.absent(),
            numeric7: updatedValues.containsKey(7) ? Value(updatedValues[7]) : const Value.absent(),
            numeric8: updatedValues.containsKey(8) ? Value(updatedValues[8]) : const Value.absent(),
            numeric9: updatedValues.containsKey(9) ? Value(updatedValues[9]) : const Value.absent(),
            numeric10: updatedValues.containsKey(10) ? Value(updatedValues[10]) : const Value.absent(),
          ),
        );
      }
    }
  }

  /// Extracts a 1-based field label map (`1..10`) for [tpl].
  static Map<int, String> fieldLabelsForTemplate(Template tpl) {
    final labels = [
      tpl.numeric1Label,
      tpl.numeric2Label,
      tpl.numeric3Label,
      tpl.numeric4Label,
      tpl.numeric5Label,
      tpl.numeric6Label,
      tpl.numeric7Label,
      tpl.numeric8Label,
      tpl.numeric9Label,
      tpl.numeric10Label,
    ];
    final result = <int, String>{};
    for (int i = 0; i < labels.length; i++) {
      final label = labels[i]?.trim();
      if (label != null && label.isNotEmpty) {
        result[i + 1] = label;
      }
    }
    return result;
  }

  /// Recalculates non-editable and historical (`LAST`, `MAX`, `MIN`, `AVG`, `SUM`)
  /// formulas in chronological order for [templateId] when a log is created, edited,
  /// deleted, or imported.
  Future<void> recalculateHistoricalFormulasForTemplate(
    String templateId, {
    DateTime? afterTime,
  }) async {
    final tpl = await (select(templates)..where((t) => t.id.equals(templateId))).getSingleOrNull();
    if (tpl == null) return;

    final formulas = FormulaEvaluator.parseFormulasFromConfig(tpl.fieldsConfigJson);
    if (!formulas.values.any(FormulaEvaluator.hasHistoricalFunctions)) return;

    final editableMap = FormulaEvaluator.parseEditableFromConfig(tpl.fieldsConfigJson);
    final fieldLabels = fieldLabelsForTemplate(tpl);
    final sortedFormulas = formulas.entries.toList()..sort((a, b) => a.key.compareTo(b.key));

    final allLogs = await (select(logs)..where((l) => l.templateId.equals(templateId))).get()
      ..sort((a, b) {
        final cmp = a.logTime.compareTo(b.logTime);
        return cmp != 0 ? cmp : a.createdAt.compareTo(b.createdAt);
      });

    for (int i = 0; i < allLogs.length; i++) {
      final log = allLogs[i];
      if (afterTime != null && log.logTime.isBefore(afterTime)) {
        continue;
      }

      final previousLogs = allLogs
          .where((prev) => prev.id != log.id && prev.logTime.isBefore(log.logTime))
          .toList();

      final currentValues = <int, double?>{
        1: log.numeric1,
        2: log.numeric2,
        3: log.numeric3,
        4: log.numeric4,
        5: log.numeric5,
        6: log.numeric6,
        7: log.numeric7,
        8: log.numeric8,
        9: log.numeric9,
        10: log.numeric10,
      };

      bool changed = false;
      for (final entry in sortedFormulas) {
        final slot = entry.key;
        final formula = entry.value;
        final isEditable = editableMap[slot] ?? true;
        // Only recalculate non-editable formula slots or empty editable slots so
        // manual user overrides on editable fields are preserved.
        if (isEditable && currentValues[slot] != null) continue;

        final val = FormulaEvaluator.evaluate(
          formula: formula,
          numericValues: currentValues,
          fieldLabels: fieldLabels,
          previousLogs: previousLogs,
        );
        if (currentValues[slot] != val) {
          currentValues[slot] = val;
          changed = true;
        }
      }

      if (changed) {
        await (update(logs)..where((l) => l.id.equals(log.id))).write(
          LogsCompanion(
            numeric1: Value(currentValues[1]),
            numeric2: Value(currentValues[2]),
            numeric3: Value(currentValues[3]),
            numeric4: Value(currentValues[4]),
            numeric5: Value(currentValues[5]),
            numeric6: Value(currentValues[6]),
            numeric7: Value(currentValues[7]),
            numeric8: Value(currentValues[8]),
            numeric9: Value(currentValues[9]),
            numeric10: Value(currentValues[10]),
          ),
        );
        allLogs[i] = log.copyWith(
          numeric1: Value(currentValues[1]),
          numeric2: Value(currentValues[2]),
          numeric3: Value(currentValues[3]),
          numeric4: Value(currentValues[4]),
          numeric5: Value(currentValues[5]),
          numeric6: Value(currentValues[6]),
          numeric7: Value(currentValues[7]),
          numeric8: Value(currentValues[8]),
          numeric9: Value(currentValues[9]),
          numeric10: Value(currentValues[10]),
        );
      }
    }
  }

  /// Deletes only the specific records that conflict with deleted category fields,
  /// detaching any external child logs so they remain intact.
  Future<void> deleteSpecificTemplateRecords({
    required Set<String> logIds,
    required Set<String> repetitiveLogIds,
    required Set<String> scheduledLogIds,
  }) async {
    await transaction(() async {
      if (logIds.isNotEmpty) {
        // Detach any child logs
        await (update(logs)..where((l) => l.parentLogId.isIn(logIds) & l.id.isIn(logIds).not()))
            .write(const LogsCompanion(parentLogId: Value(null)));
        await (update(scheduledLogs)..where((s) => s.parentLogId.isIn(logIds) & s.id.isIn(scheduledLogIds).not()))
            .write(const ScheduledLogsCompanion(parentLogId: Value(null)));
        await (delete(logRelations)..where((r) => r.parentLogId.isIn(logIds) | r.childLogId.isIn(logIds))).go();
        await (delete(logs)..where((l) => l.id.isIn(logIds))).go();
      }
      if (repetitiveLogIds.isNotEmpty) {
        await (delete(repetitiveLogs)..where((r) => r.id.isIn(repetitiveLogIds))).go();
      }
      if (scheduledLogIds.isNotEmpty) {
        await (delete(scheduledLogs)..where((s) => s.id.isIn(scheduledLogIds))).go();
      }
    });
  }

  Future<void> _seedInitialData() async {
    // For new users, do not auto-seed any categories.
    // The user will be shown default starter categories to select from.
  }

  /// Fetches all child logs attached to a given [parentLogId], ordered chronologically.
  Future<List<Log>> getChildLogsForParent(String parentLogId) async {
    final relations = await (select(logRelations)
          ..where((r) => r.parentLogId.equals(parentLogId))
          ..orderBy([(r) => OrderingTerm(expression: r.createdAt, mode: OrderingMode.asc)]))
        .get();
    if (relations.isEmpty) return [];
    final childIds = relations.map((r) => r.childLogId).toList();
    final allChildren = await (select(logs)
          ..where((l) => l.id.isIn(childIds)))
        .get();
    // Maintain relation ordering
    final idMap = {for (final l in allChildren) l.id: l};
    return childIds.map((id) => idMap[id]).whereType<Log>().toList();
  }

  /// Fetches all parent logs that the given [childLogId] belongs to.
  Future<List<Log>> getParentLogsForChild(String childLogId) async {
    final relations = await (select(logRelations)
          ..where((r) => r.childLogId.equals(childLogId))
          ..orderBy([(r) => OrderingTerm(expression: r.createdAt, mode: OrderingMode.desc)]))
        .get();
    if (relations.isEmpty) return [];
    final parentIds = relations.map((r) => r.parentLogId).toList();
    final allParents = await (select(logs)
          ..where((l) => l.id.isIn(parentIds)))
        .get();
    final idMap = {for (final l in allParents) l.id: l};
    return parentIds.map((id) => idMap[id]).whereType<Log>().toList();
  }

  /// Attaches one or more child logs to a parent log, ignoring already-linked pairs,
  /// and updates parent's numeric aggregations and count.
  Future<void> attachChildLogs({
    required String parentLogId,
    required List<String> childLogIds,
  }) async {
    final existingRelations = await (select(logRelations)
          ..where((r) => r.parentLogId.equals(parentLogId)))
        .get();
    final existingChildIds = existingRelations.map((r) => r.childLogId).toSet();

    for (final childId in childLogIds) {
      if (childId == parentLogId || existingChildIds.contains(childId)) continue;
      await into(logRelations).insert(
        LogRelationsCompanion.insert(
          parentLogId: parentLogId,
          childLogId: childId,
        ),
      );
      await (update(logs)..where((l) => l.id.equals(childId))).write(
        LogsCompanion(parentLogId: Value(parentLogId)),
      );
    }
    await recalculateParentGroup(parentLogId);
  }

  /// Returns child logs attached to parent logs of [parentTemplateId]
  /// whose category is NOT in [allowedTemplateIds].
  Future<List<Log>> getDisallowedChildLogs(
    String parentTemplateId,
    List<String> allowedTemplateIds,
  ) async {
    final parentLogs = await (select(logs)..where((l) => l.templateId.equals(parentTemplateId))).get();
    if (parentLogs.isEmpty) return [];
    final parentIds = parentLogs.map((p) => p.id).toList();

    final relations = await (select(logRelations)..where((r) => r.parentLogId.isIn(parentIds))).get();
    final childIds = relations.map((r) => r.childLogId).toSet();

    final directChildren = await (select(logs)..where((l) => l.parentLogId.isIn(parentIds))).get();
    for (final c in directChildren) {
      childIds.add(c.id);
    }

    if (childIds.isEmpty) return [];

    final allChildren = await (select(logs)..where((l) => l.id.isIn(childIds.toList()))).get();
    final allowedSet = allowedTemplateIds.toSet();
    return allChildren.where((child) => !allowedSet.contains(child.templateId)).toList();
  }

  /// Detaches specific child logs by removing relations and clearing their parentLogId,
  /// safely converting them to standalone logs without losing data.
  Future<void> detachSpecificChildLogs(List<String> childLogIds) async {
    if (childLogIds.isEmpty) return;

    final relations = await (select(logRelations)..where((r) => r.childLogId.isIn(childLogIds))).get();
    final affectedParentIds = relations.map((r) => r.parentLogId).toSet();

    final directParents = await (select(logs)..where((l) => l.id.isIn(childLogIds) & l.parentLogId.isNotNull())).get();
    for (final dp in directParents) {
      if (dp.parentLogId != null) {
        affectedParentIds.add(dp.parentLogId!);
      }
    }

    await (delete(logRelations)..where((r) => r.childLogId.isIn(childLogIds))).go();

    await (update(logs)..where((l) => l.id.isIn(childLogIds))).write(
      const LogsCompanion(parentLogId: Value(null)),
    );

    for (final parentId in affectedParentIds) {
      await recalculateParentGroup(parentId);
    }
  }

  /// Detaches a child log from a specific parent log and recalculates the parent's aggregations and count.
  Future<void> detachChildLog({
    required String parentLogId,
    required String childLogId,
  }) async {
    await (delete(logRelations)
          ..where((r) => r.parentLogId.equals(parentLogId) & r.childLogId.equals(childLogId)))
        .go();
    await (update(logs)..where((l) => l.id.equals(childLogId) & l.parentLogId.equals(parentLogId))).write(
      const LogsCompanion(parentLogId: Value(null)),
    );
    await recalculateParentGroup(parentLogId);
  }

  /// Ensures that the active SQLite database schema has all latest columns and migrations applied.
  /// Critical when a database snapshot has been restored from an older backup.
  Future<void> ensureLatestSchema() async {
    try {
      await customStatement('ALTER TABLE logs ADD COLUMN child_count INTEGER;');
    } catch (_) {}
    try {
      await customStatement('ALTER TABLE scheduled_logs ADD COLUMN child_count INTEGER;');
    } catch (_) {}
    try {
      await customStatement('''
        UPDATE logs
        SET child_count = (
          SELECT COUNT(*) FROM log_relations WHERE log_relations.parent_log_id = logs.id
        )
        WHERE id IN (SELECT parent_log_id FROM log_relations);
      ''');
    } catch (_) {}
    try {
      await customStatement('''
        UPDATE logs
        SET child_count = NULL
        WHERE child_count > 0 AND id NOT IN (SELECT parent_log_id FROM log_relations);
      ''');
    } catch (_) {}
    try {
      await customStatement('''
        UPDATE logs
        SET numeric6 = NULL
        WHERE template_id IN (
          SELECT id FROM templates WHERE numeric6_label IS NULL OR TRIM(numeric6_label) = ''
        ) AND numeric6 IS NOT NULL;
      ''');
      await customStatement('''
        UPDATE logs
        SET numeric6 = NULL
        WHERE id IN (SELECT parent_log_id FROM log_relations)
          AND (
            template_id IN (
              SELECT id FROM templates WHERE numeric6_label IS NULL OR TRIM(numeric6_label) = ''
            )
            OR numeric6 = child_count
          );
      ''');
    } catch (_) {}
    try {
      await customStatement('CREATE TABLE IF NOT EXISTS deleted_logs (id TEXT NOT NULL PRIMARY KEY, template_id TEXT NOT NULL, parent_log_id TEXT, repetitive_log_id TEXT, installment_index INTEGER, log_time INTEGER NOT NULL, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, deleted_at INTEGER NOT NULL, tag1 TEXT, tag2 TEXT, tag3 TEXT, tag4 TEXT, tag5 TEXT, tag6 TEXT, tag7 TEXT, tag8 TEXT, tag9 TEXT, tag10 TEXT, name TEXT, numeric1 REAL, unit1 TEXT, numeric2 REAL, unit2 TEXT, numeric3 REAL, unit3 TEXT, numeric4 REAL, unit4 TEXT, numeric5 REAL, unit5 TEXT, numeric6 REAL, unit6 TEXT, numeric7 REAL, unit7 TEXT, numeric8 REAL, unit8 TEXT, numeric9 REAL, unit9 TEXT, numeric10 REAL, unit10 TEXT, child_count INTEGER, string1 TEXT, string2 TEXT, string3 TEXT, metadata_json TEXT);');
    } catch (_) {}
    try {
      await customStatement('''CREATE TABLE IF NOT EXISTS goals (
        id TEXT NOT NULL PRIMARY KEY,
        template_id TEXT NOT NULL,
        title TEXT NOT NULL,
        notes TEXT,
        status TEXT NOT NULL DEFAULT 'active',
        goal_type TEXT NOT NULL DEFAULT 'recurring',
        target_condition TEXT NOT NULL DEFAULT 'atLeast',
        frequency TEXT,
        formula TEXT NOT NULL,
        unit_label TEXT,
        metrics_json TEXT,
        tag_filter_mode TEXT NOT NULL DEFAULT 'none',
        tag_filters_json TEXT,
        custom_start_of_day TEXT,
        custom_start_of_week INTEGER,
        custom_start_of_month INTEGER,
        custom_start_of_year INTEGER,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );''');
    } catch (_) {}
    try {
      await customStatement('''CREATE TABLE IF NOT EXISTS goal_versions (
        id TEXT NOT NULL PRIMARY KEY,
        goal_id TEXT NOT NULL,
        effective_from INTEGER NOT NULL,
        effective_to INTEGER,
        target_value REAL,
        min_target REAL,
        max_target REAL,
        start_value REAL,
        target_date INTEGER,
        metrics_targets_json TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );''');
    } catch (_) {}
    try {
      await customStatement('ALTER TABLE goals ADD COLUMN metrics_json TEXT;');
    } catch (_) {}
    try {
      await customStatement('ALTER TABLE goal_versions ADD COLUMN metrics_targets_json TEXT;');
    } catch (_) {}
    try {
      await customStatement('PRAGMA user_version = 11;');
    } catch (_) {}
  }

  /// Ensures that the denormalised `parentLogId` column on `Logs` is consistent with `LogRelations`.
  Future<void> syncParentChildLogRelations() async {
    await customStatement('''
      UPDATE logs 
      SET parent_log_id = (
        SELECT parent_log_id FROM log_relations WHERE child_log_id = logs.id LIMIT 1
      )
      WHERE parent_log_id IS NULL AND id IN (SELECT child_log_id FROM log_relations);
    ''');
    await customStatement('''
      UPDATE logs
      SET parent_log_id = NULL
      WHERE parent_log_id IS NOT NULL AND id NOT IN (SELECT child_log_id FROM log_relations);
    ''');
  }

  /// Recalculates parent log numerics based on child logs:
  /// - Self-grouping (child template matches parent): applies configured aggregation (SUM, AVG, MIN, MAX, COUNT, LAST).
  /// - Mixed-groups: leaves parent numerics independent.
  /// - Updates childCount to reflect total child log count.
  Future<void> recalculateParentGroup(String parentLogId) async {
    final parent = await (select(logs)..where((l) => l.id.equals(parentLogId))).getSingleOrNull();
    if (parent == null) return;

    final template = await (select(templates)..where((t) => t.id.equals(parent.templateId))).getSingleOrNull();
    final relations = await (select(logRelations)..where((r) => r.parentLogId.equals(parentLogId))).get();

    if (relations.isEmpty) {
      if (parent.childCount != null && parent.childCount! > 0) {
        await (update(logs)..where((l) => l.id.equals(parentLogId))).write(
          const LogsCompanion(
            childCount: Value(0),
          ),
        );
      }
      return;
    }

    final childIds = relations.map((r) => r.childLogId).toList();
    final childLogs = await (select(logs)
          ..where((l) => l.id.isIn(childIds))
          ..orderBy([(l) => OrderingTerm(expression: l.logTime, mode: OrderingMode.asc)]))
        .get();

    final childCount = childLogs.length;
    final sameCategoryChildren = childLogs.where((c) => c.templateId == parent.templateId).toList();

    if (sameCategoryChildren.isEmpty) {
      await (update(logs)..where((l) => l.id.equals(parentLogId))).write(
        LogsCompanion(
          childCount: Value(childCount),
        ),
      );
      return;
    }

    Map<String, dynamic> aggregations = {};
    final configJson = template?.fieldsConfigJson;
    if (configJson != null && configJson.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(configJson) as Map<String, dynamic>;
        if (decoded.containsKey('aggregations') && decoded['aggregations'] is Map) {
          aggregations = Map<String, dynamic>.from(decoded['aggregations'] as Map);
        }
      } catch (_) {}
    }

    double? aggregateField(int index, List<double?> values) {
      final valid = values.whereType<double>().toList();
      if (valid.isEmpty) return null;
      final aggRule = (aggregations['numeric$index'] ?? 'SUM').toString().toUpperCase();
      switch (aggRule) {
        case 'AVG':
          return valid.reduce((a, b) => a + b) / valid.length;
        case 'MIN':
          return valid.reduce((a, b) => a < b ? a : b);
        case 'MAX':
          return valid.reduce((a, b) => a > b ? a : b);
        case 'COUNT':
          return valid.length.toDouble();
        case 'LAST':
          return valid.last;
        case 'SUM':
        default:
          return valid.reduce((a, b) => a + b);
      }
    }

    final num1 = aggregateField(1, sameCategoryChildren.map((c) => c.numeric1).toList());
    final num2 = aggregateField(2, sameCategoryChildren.map((c) => c.numeric2).toList());
    final num3 = aggregateField(3, sameCategoryChildren.map((c) => c.numeric3).toList());
    final num4 = aggregateField(4, sameCategoryChildren.map((c) => c.numeric4).toList());
    final num5 = aggregateField(5, sameCategoryChildren.map((c) => c.numeric5).toList());
    final num6 = aggregateField(6, sameCategoryChildren.map((c) => c.numeric6).toList());
    final num7 = aggregateField(7, sameCategoryChildren.map((c) => c.numeric7).toList());
    final num8 = aggregateField(8, sameCategoryChildren.map((c) => c.numeric8).toList());
    final num9 = aggregateField(9, sameCategoryChildren.map((c) => c.numeric9).toList());
    final num10 = aggregateField(10, sameCategoryChildren.map((c) => c.numeric10).toList());

    await (update(logs)..where((l) => l.id.equals(parentLogId))).write(
      LogsCompanion(
        childCount: Value(childCount),
        numeric1: Value(num1),
        numeric2: Value(num2),
        numeric3: Value(num3),
        numeric4: Value(num4),
        numeric5: Value(num5),
        numeric6: Value(num6),
        numeric7: Value(num7),
        numeric8: Value(num8),
        numeric9: Value(num9),
        numeric10: Value(num10),
      ),
    );
  }

  /// Checks all active repetitive logs. If a repetitive log's nextDueDate is <= now
  /// (or today), and no scheduled log or confirmed log already exists for that installment,
  /// automatically creates an installment in [scheduledLogs].
  Future<void> checkAndGenerateScheduledRepetitiveInstallments() async {
    final now = DateTime.now();
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);

    final activeReps = await (select(repetitiveLogs)
          ..where((r) => r.isActive.equals(true) & r.nextDueDate.isSmallerOrEqualValue(todayEnd)))
        .get();

    for (final rep in activeReps) {
      final installmentNum = rep.completedCount + 1;
      // Check if scheduled log already exists for this rep & installment
      final existingScheduled = await (select(scheduledLogs)
            ..where((s) => s.repetitiveLogId.equals(rep.id) & s.installmentIndex.equals(installmentNum)))
          .getSingleOrNull();

      if (existingScheduled != null) continue;

      // Check if already logged into logs
      final existingLog = await (select(logs)
            ..where((l) => l.repetitiveLogId.equals(rep.id) & l.installmentIndex.equals(installmentNum)))
          .getSingleOrNull();

      if (existingLog != null) continue;

      // Create new scheduled log
      final tagList = <String>['Repetitive'];
      final rawTags = [
        rep.tag1, rep.tag2, rep.tag3, rep.tag4, rep.tag5,
        rep.tag6, rep.tag7, rep.tag8, rep.tag9, rep.tag10,
      ].where((t) => t != null && t.trim().isNotEmpty && t.trim().toLowerCase() != 'repetitive').cast<String>().toList();
      tagList.addAll(rawTags.take(9));

      final note = 'Installment #$installmentNum${rep.totalCount != null ? ' of ${rep.totalCount}' : ''}${rep.string1 != null && rep.string1!.trim().isNotEmpty ? ' - ${rep.string1!.trim()}' : ''}';

      final metadata = jsonEncode({
        'repetitiveLogId': rep.id,
        'installment': installmentNum,
        'totalCount': rep.totalCount,
        'frequency': rep.frequency,
      });

      await into(scheduledLogs).insert(
        ScheduledLogsCompanion.insert(
          templateId: rep.templateId,
          repetitiveLogId: Value(rep.id),
          installmentIndex: Value(installmentNum),
          scheduledDate: rep.nextDueDate,
          name: Value(rep.name),
          numeric1: Value(rep.numeric1),
          numeric2: Value(rep.numeric2),
          numeric3: Value(rep.numeric3),
          numeric4: Value(rep.numeric4),
          numeric5: Value(rep.numeric5),
          numeric6: Value(rep.numeric6),
          numeric7: Value(rep.numeric7),
          numeric8: Value(rep.numeric8),
          numeric9: Value(rep.numeric9),
          numeric10: Value(rep.numeric10),
          string1: Value(note),
          string2: Value(rep.string2),
          string3: Value(rep.string3),
          tag1: Value(tagList.isNotEmpty ? tagList[0] : null),
          tag2: Value(tagList.length > 1 ? tagList[1] : null),
          tag3: Value(tagList.length > 2 ? tagList[2] : null),
          tag4: Value(tagList.length > 3 ? tagList[3] : null),
          tag5: Value(tagList.length > 4 ? tagList[4] : null),
          tag6: Value(tagList.length > 5 ? tagList[5] : null),
          tag7: Value(tagList.length > 6 ? tagList[6] : null),
          tag8: Value(tagList.length > 7 ? tagList[7] : null),
          tag9: Value(tagList.length > 8 ? tagList[8] : null),
          tag10: Value(tagList.length > 9 ? tagList[9] : null),
          metadataJson: Value(metadata),
        ),
      );
    }
  }

  /// Confirms a scheduled log by moving it into [logs] table with current timestamp [DateTime.now()].
  /// If it was part of a repetitive log schedule, advances the schedule's nextDueDate and completedCount.
  Future<Log> confirmScheduledLog(String scheduledLogId) async {
    return await transaction(() async {
      final s = await (select(scheduledLogs)..where((t) => t.id.equals(scheduledLogId))).getSingle();

      final now = DateTime.now();

      final newLogId = uuid.v4();
      final isRepetitive = s.repetitiveLogId != null;

      // Ensure 'Repetitive' tag is present when confirming a repetitive scheduled log.
      final rawTags = [
        s.tag1, s.tag2, s.tag3, s.tag4, s.tag5,
        s.tag6, s.tag7, s.tag8, s.tag9, s.tag10,
      ].where((t) => t != null && t.trim().isNotEmpty).cast<String>().toList();

      if (isRepetitive && !rawTags.any((t) => t.trim().toLowerCase() == 'repetitive')) {
        rawTags.insert(0, 'Repetitive');
      }
      String? tagAt(int i) => rawTags.length > i ? rawTags[i] : null;

      await into(logs).insert(
        LogsCompanion.insert(
          id: Value(newLogId),
          templateId: s.templateId,
          parentLogId: Value(s.parentLogId),
          repetitiveLogId: const Value(null),
          installmentIndex: const Value(null),
          childCount: Value(s.childCount),
          logTime: now,
          name: Value(s.name),
          numeric1: Value(s.numeric1),
          numeric2: Value(s.numeric2),
          numeric3: Value(s.numeric3),
          numeric4: Value(s.numeric4),
          numeric5: Value(s.numeric5),
          numeric6: Value(s.numeric6),
          numeric7: Value(s.numeric7),
          numeric8: Value(s.numeric8),
          numeric9: Value(s.numeric9),
          numeric10: Value(s.numeric10),
          string1: Value(s.string1),
          string2: Value(s.string2),
          string3: Value(s.string3),
          tag1: Value(tagAt(0)),
          tag2: Value(tagAt(1)),
          tag3: Value(tagAt(2)),
          tag4: Value(tagAt(3)),
          tag5: Value(tagAt(4)),
          tag6: Value(tagAt(5)),
          tag7: Value(tagAt(6)),
          tag8: Value(tagAt(7)),
          tag9: Value(tagAt(8)),
          tag10: Value(tagAt(9)),
          metadataJson: Value(s.metadataJson),
        ),
      );

      // Delete from scheduled logs
      await (delete(scheduledLogs)..where((t) => t.id.equals(scheduledLogId))).go();

      // If this scheduled log was an installment of a repetitive schedule, update the schedule
      if (s.repetitiveLogId != null) {
        final rep = await (select(repetitiveLogs)..where((r) => r.id.equals(s.repetitiveLogId!))).getSingleOrNull();
        if (rep != null) {
          final remaining = await (select(scheduledLogs)
                ..where((t) => t.repetitiveLogId.equals(rep.id))
                ..orderBy([(t) => OrderingTerm(expression: t.scheduledDate, mode: OrderingMode.asc)]))
              .get();

          final newCompletedCount = rep.completedCount + 1;
          final bool isNowFinished = remaining.isEmpty;
          final DateTime nextDue = remaining.isNotEmpty ? remaining.first.scheduledDate : rep.nextDueDate;

          await (update(repetitiveLogs)..where((r) => r.id.equals(rep.id))).write(
            RepetitiveLogsCompanion(
              completedCount: Value(newCompletedCount),
              nextDueDate: Value(nextDue),
              isActive: Value(!isNowFinished),
              updatedAt: Value(now),
            ),
          );
        }
      }

      // Confirm any child scheduled logs belonging to this grouped scheduled log
      final childScheduled = await (select(scheduledLogs)
            ..where((t) => t.parentLogId.equals(scheduledLogId)))
          .get();
      for (final child in childScheduled) {
        final childLogId = uuid.v4();
        await into(logs).insert(
          LogsCompanion.insert(
            id: Value(childLogId),
            templateId: child.templateId,
            parentLogId: Value(newLogId),
            childCount: Value(child.childCount),
            logTime: now,
            name: Value(child.name),
            numeric1: Value(child.numeric1),
            numeric2: Value(child.numeric2),
            numeric3: Value(child.numeric3),
            numeric4: Value(child.numeric4),
            numeric5: Value(child.numeric5),
            numeric6: Value(child.numeric6),
            numeric7: Value(child.numeric7),
            numeric8: Value(child.numeric8),
            numeric9: Value(child.numeric9),
            numeric10: Value(child.numeric10),
            string1: Value(child.string1),
            string2: Value(child.string2),
            string3: Value(child.string3),
            tag1: Value(child.tag1),
            tag2: Value(child.tag2),
            tag3: Value(child.tag3),
            tag4: Value(child.tag4),
            tag5: Value(child.tag5),
            tag6: Value(child.tag6),
            tag7: Value(child.tag7),
            tag8: Value(child.tag8),
            tag9: Value(child.tag9),
            tag10: Value(child.tag10),
            metadataJson: Value(child.metadataJson),
          ),
        );
        await into(logRelations).insert(
          LogRelationsCompanion.insert(
            parentLogId: newLogId,
            childLogId: childLogId,
          ),
        );
      }
      if (childScheduled.isNotEmpty) {
        await (delete(scheduledLogs)..where((t) => t.parentLogId.equals(scheduledLogId))).go();
      }

      return await (select(logs)..where((l) => l.id.equals(newLogId))).getSingle();
    });
  }

  /// Deletes a scheduled log and any child scheduled logs belonging to it.
  Future<void> deleteScheduledLog(String scheduledLogId) async {
    await transaction(() async {
      await (delete(scheduledLogs)..where((s) => s.parentLogId.equals(scheduledLogId))).go();
      await (delete(scheduledLogs)..where((s) => s.id.equals(scheduledLogId))).go();
    });
  }

  /// Fetches all scheduled installments pending for a repetitive schedule.
  Future<List<ScheduledLog>> getScheduledLogsForRepetitive(String repetitiveLogId) async {
    return await (select(scheduledLogs)
          ..where((s) => s.repetitiveLogId.equals(repetitiveLogId))
          ..orderBy([(s) => OrderingTerm(expression: s.scheduledDate, mode: OrderingMode.asc)]))
        .get();
  }

  /// Directly logs a repetitive installment, advancing the repetitive schedule and skipping
  /// the scheduled logs transition.
  Future<Log> logRepetitiveInstallmentDirectly(
    String repetitiveLogId, {
    DateTime? logTime,
  }) async {
    final pending = await getScheduledLogsForRepetitive(repetitiveLogId);
    if (pending.isNotEmpty) {
      return confirmScheduledLog(pending.first.id);
    }

    return await transaction(() async {
      final rep = await (select(repetitiveLogs)..where((r) => r.id.equals(repetitiveLogId))).getSingle();
      final now = logTime ?? DateTime.now();
      final newCompletedCount = rep.completedCount + 1;
      final newLogId = const Uuid().v4();

      final freq = RepetitionFrequency.fromString(rep.frequency);
      final nextDue = RepetitionCalculator.calculateNextDueDate(
        currentDate: rep.nextDueDate,
        frequency: freq,
        dayOfWeek: rep.dayOfWeek,
        dayOfMonth: rep.dayOfMonth,
        monthOfYear: rep.monthOfYear,
        daysOfWeek: RepetitionCalculator.parseDaysOfWeek(rep.string2),
      );

      bool isNowFinished = false;
      if (rep.totalCount != null && newCompletedCount >= rep.totalCount!) {
        isNowFinished = true;
      }
      if (rep.endDate != null && nextDue.isAfter(rep.endDate!)) {
        isNowFinished = true;
      }

      final note = 'Installment #$newCompletedCount${rep.totalCount != null ? ' of ${rep.totalCount}' : ''}${rep.string1 != null && rep.string1!.trim().isNotEmpty ? ' - ${rep.string1!.trim()}' : ''}';
      final logMetadata = jsonEncode({
        'repetitiveLogId': rep.id,
        'installment': newCompletedCount,
        'totalCount': rep.totalCount,
        'frequency': rep.frequency,
      });

      final otherTags = [
        rep.tag1,
        rep.tag2,
        rep.tag3,
        rep.tag4,
        rep.tag5,
        rep.tag6,
        rep.tag7,
        rep.tag8,
        rep.tag9,
        rep.tag10,
      ]
          .where((t) => t != null && t.trim().isNotEmpty && t.trim().toLowerCase() != 'repetitive')
          .cast<String>()
          .toList();
      final repTags = ['Repetitive', ...otherTags.take(9)];

      // 1. Insert directly into logs table
      await into(logs).insert(
        LogsCompanion.insert(
          id: Value(newLogId),
          templateId: rep.templateId,
          logTime: now,
          name: Value(rep.name),
          repetitiveLogId: Value(rep.id),
          installmentIndex: Value(newCompletedCount),
          numeric1: Value(rep.numeric1),
          numeric2: Value(rep.numeric2),
          numeric3: Value(rep.numeric3),
          numeric4: Value(rep.numeric4),
          numeric5: Value(rep.numeric5),
          numeric6: Value(rep.numeric6),
          numeric7: Value(rep.numeric7),
          numeric8: Value(rep.numeric8),
          numeric9: Value(rep.numeric9),
          numeric10: Value(rep.numeric10),
          string1: Value(note),
          tag1: Value(repTags[0]),
          tag2: Value(repTags.length > 1 ? repTags[1] : null),
          tag3: Value(repTags.length > 2 ? repTags[2] : null),
          tag4: Value(repTags.length > 3 ? repTags[3] : null),
          tag5: Value(repTags.length > 4 ? repTags[4] : null),
          tag6: Value(repTags.length > 5 ? repTags[5] : null),
          tag7: Value(repTags.length > 6 ? repTags[6] : null),
          tag8: Value(repTags.length > 7 ? repTags[7] : null),
          tag9: Value(repTags.length > 8 ? repTags[8] : null),
          tag10: Value(repTags.length > 9 ? repTags[9] : null),
          metadataJson: Value(logMetadata),
        ),
      );

      // 2. Delete any pending scheduled installment for this repetitive log
      await (delete(scheduledLogs)..where((s) => s.repetitiveLogId.equals(rep.id))).go();

      // 3. Update repetitiveLog schedule
      await (update(repetitiveLogs)..where((r) => r.id.equals(rep.id))).write(
        RepetitiveLogsCompanion(
          completedCount: Value(newCompletedCount),
          nextDueDate: Value(nextDue),
          isActive: Value(!isNowFinished),
          updatedAt: Value(DateTime.now()),
        ),
      );

      return await (select(logs)..where((l) => l.id.equals(newLogId))).getSingle();
    });
  }

  /// Fetches all confirmed logs belonging to a repetitive schedule.
  Future<List<Log>> getLogsForRepetitive(String repetitiveLogId) async {
    return await (select(logs)
          ..where((l) => l.repetitiveLogId.equals(repetitiveLogId) | l.metadataJson.like('%"repetitiveLogId":"$repetitiveLogId"%'))
          ..orderBy([(l) => OrderingTerm(expression: l.logTime, mode: OrderingMode.asc)]))
        .get();
  }

  // ==========================================
  // Goals & Goal Versions DAO Methods
  // ==========================================

  /// Watches all goals for a specific template/category.
  Stream<List<Goal>> watchGoalsForTemplate(String templateId) {
    return (select(goals)
          ..where((g) => g.templateId.equals(templateId))
          ..orderBy([(g) => OrderingTerm.asc(g.sortOrder), (g) => OrderingTerm.desc(g.createdAt)]))
        .watch();
  }

  /// Gets all active or paused goals for a specific template.
  Future<List<Goal>> getGoalsForTemplate(String templateId) async {
    return await (select(goals)
          ..where((g) => g.templateId.equals(templateId))
          ..orderBy([(g) => OrderingTerm.asc(g.sortOrder), (g) => OrderingTerm.desc(g.createdAt)]))
        .get();
  }

  /// Gets all goals across all templates.
  Future<List<Goal>> getAllGoals() async {
    return await (select(goals)
          ..orderBy([(g) => OrderingTerm.asc(g.sortOrder), (g) => OrderingTerm.desc(g.createdAt)]))
        .get();
  }

  /// Gets a specific goal by ID.
  Future<Goal?> getGoalById(String id) async {
    return await (select(goals)..where((g) => g.id.equals(id))).getSingleOrNull();
  }

  /// Atomically creates a goal and its initial active target version.
  Future<Goal> createGoalWithInitialVersion({
    required GoalsCompanion goalCompanion,
    required GoalVersionsCompanion versionCompanion,
  }) async {
    return await transaction(() async {
      final goalId = goalCompanion.id.present ? goalCompanion.id.value : uuid.v4();
      final effectiveGoal = goalCompanion.copyWith(id: Value(goalId));
      await into(goals).insert(effectiveGoal);

      final versionId = versionCompanion.id.present ? versionCompanion.id.value : uuid.v4();
      final effectiveVersion = versionCompanion.copyWith(
        id: Value(versionId),
        goalId: Value(goalId),
      );
      await into(goalVersions).insert(effectiveVersion);

      return await (select(goals)..where((g) => g.id.equals(goalId))).getSingle();
    });
  }

  /// Updates goal metadata (title, notes, status, icon, color, tagFilterMode, tagFiltersJson, overrides).
  Future<void> updateGoalMetadata(GoalsCompanion goalCompanion) async {
    await (update(goals)..where((g) => g.id.equals(goalCompanion.id.value))).write(
      goalCompanion.copyWith(updatedAt: Value(DateTime.now())),
    );
  }

  /// Cascading delete of a goal and all of its associated target versions.
  Future<void> deleteGoal(String goalId) async {
    await transaction(() async {
      await (delete(goalVersions)..where((v) => v.goalId.equals(goalId))).go();
      await (delete(goals)..where((g) => g.id.equals(goalId))).go();
    });
  }

  /// Watches all historical target versions for a goal, ordered descending by effective date.
  Stream<List<GoalVersion>> watchVersionsForGoal(String goalId) {
    return (select(goalVersions)
          ..where((v) => v.goalId.equals(goalId))
          ..orderBy([(v) => OrderingTerm.desc(v.effectiveFrom)]))
        .watch();
  }

  /// Gets all versions for a goal.
  Future<List<GoalVersion>> getVersionsForGoal(String goalId) async {
    return await (select(goalVersions)
          ..where((v) => v.goalId.equals(goalId))
          ..orderBy([(v) => OrderingTerm.desc(v.effectiveFrom)]))
        .get();
  }

  /// Gets the currently active version for a goal (where effectiveTo is null).
  Future<GoalVersion?> getActiveVersionForGoal(String goalId) async {
    return await (select(goalVersions)
          ..where((v) => v.goalId.equals(goalId) & v.effectiveTo.isNull())
          ..orderBy([(v) => OrderingTerm.desc(v.effectiveFrom)])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Inserts a new goal target version.
  Future<GoalVersion> createGoalVersion(GoalVersionsCompanion versionCompanion) async {
    final versionId = versionCompanion.id.present ? versionCompanion.id.value : uuid.v4();
    final effectiveVersion = versionCompanion.copyWith(id: Value(versionId));
    await into(goalVersions).insert(effectiveVersion);
    return await (select(goalVersions)..where((v) => v.id.equals(versionId))).getSingle();
  }

  /// Atomically updates a goal target: closes the active version and adds a new active version.
  /// If the active version started on or after [effectiveFrom], updates in-place to avoid 0-day slices.
  Future<GoalVersion> updateGoalTargetVersion({
    required String goalId,
    required DateTime effectiveFrom,
    required double? targetValue,
    double? minTarget,
    double? maxTarget,
    double? startValue,
    DateTime? targetDate,
    String? metricsTargetsJson,
    String? targetCondition,
  }) async {
    return await transaction(() async {
      final activeVersion = await getActiveVersionForGoal(goalId);
      final now = DateTime.now();

      if (activeVersion != null) {
        // Close prior active version: windowEnd is right before the new active version begins
        final windowEnd = effectiveFrom.isAfter(activeVersion.effectiveFrom)
            ? effectiveFrom.subtract(const Duration(seconds: 1))
            : activeVersion.effectiveFrom.add(const Duration(seconds: 1));
        await (update(goalVersions)..where((v) => v.id.equals(activeVersion.id))).write(
          GoalVersionsCompanion(
            effectiveTo: Value(windowEnd),
            updatedAt: Value(now),
          ),
        );
      }

      // Insert new active version
      final newVersionId = uuid.v4();
      final newEffectiveFrom = activeVersion != null && !effectiveFrom.isAfter(activeVersion.effectiveFrom)
          ? activeVersion.effectiveFrom.add(const Duration(seconds: 2))
          : effectiveFrom;

      await into(goalVersions).insert(
        GoalVersionsCompanion.insert(
          id: Value(newVersionId),
          goalId: goalId,
          effectiveFrom: newEffectiveFrom,
          effectiveTo: const Value(null),
          targetValue: Value(targetValue),
          minTarget: Value(minTarget),
          maxTarget: Value(maxTarget),
          startValue: Value(startValue),
          targetDate: Value(targetDate),
          metricsTargetsJson: Value(metricsTargetsJson),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      // Refresh parent goal updatedAt and targetCondition to trigger change notifications
      await (update(goals)..where((g) => g.id.equals(goalId))).write(
        GoalsCompanion(
          updatedAt: Value(now),
          targetCondition: targetCondition != null ? Value(targetCondition) : const Value.absent(),
        ),
      );

      return await (select(goalVersions)..where((v) => v.id.equals(newVersionId))).getSingle();
    });
  }

  /// In-place edit for a specific goal version (e.g. correcting a past typo).
  Future<void> editGoalVersionInPlace({
    required String versionId,
    double? targetValue,
    double? minTarget,
    double? maxTarget,
    double? startValue,
    DateTime? targetDate,
    DateTime? effectiveFrom,
    DateTime? effectiveTo,
    String? metricsTargetsJson,
    String? targetCondition,
  }) async {
    final existingVer = await (select(goalVersions)..where((v) => v.id.equals(versionId))).getSingleOrNull();
    if (existingVer != null) {
      await (update(goals)..where((g) => g.id.equals(existingVer.goalId))).write(
        GoalsCompanion(
          updatedAt: Value(DateTime.now()),
          targetCondition: targetCondition != null ? Value(targetCondition) : const Value.absent(),
        ),
      );
    }
    await (update(goalVersions)..where((v) => v.id.equals(versionId))).write(
      GoalVersionsCompanion(
        targetValue: Value(targetValue),
        minTarget: Value(minTarget),
        maxTarget: Value(maxTarget),
        startValue: Value(startValue),
        targetDate: Value(targetDate),
        effectiveFrom: effectiveFrom != null ? Value(effectiveFrom) : const Value.absent(),
        effectiveTo: Value(effectiveTo),
        metricsTargetsJson: metricsTargetsJson != null ? Value(metricsTargetsJson) : const Value.absent(),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Deletes a specific goal version.
  Future<void> deleteGoalVersion(String versionId) async {
    await (delete(goalVersions)..where((v) => v.id.equals(versionId))).go();
  }

  /// Moves an active log matching [logId] into the [DeletedLogs] recycle bin.
  Future<void> moveToDeletedLogs(String logId) async {
    final log = await (select(logs)..where((l) => l.id.equals(logId))).getSingleOrNull();
    if (log == null) return;

    try {
      await into(deletedLogs).insertOnConflictUpdate(DeletedLogsCompanion(
        id: Value(log.id),
        templateId: Value(log.templateId),
        parentLogId: Value(log.parentLogId),
        repetitiveLogId: Value(log.repetitiveLogId),
        installmentIndex: Value(log.installmentIndex),
        logTime: Value(log.logTime),
        createdAt: Value(log.createdAt),
        updatedAt: Value(log.updatedAt),
        deletedAt: Value(DateTime.now()),
        tag1: Value(log.tag1),
        tag2: Value(log.tag2),
        tag3: Value(log.tag3),
        tag4: Value(log.tag4),
        tag5: Value(log.tag5),
        tag6: Value(log.tag6),
        tag7: Value(log.tag7),
        tag8: Value(log.tag8),
        tag9: Value(log.tag9),
        tag10: Value(log.tag10),
        name: Value(log.name),
        numeric1: Value(log.numeric1),
        unit1: Value(log.unit1),
        numeric2: Value(log.numeric2),
        unit2: Value(log.unit2),
        numeric3: Value(log.numeric3),
        unit3: Value(log.unit3),
        numeric4: Value(log.numeric4),
        unit4: Value(log.unit4),
        numeric5: Value(log.numeric5),
        unit5: Value(log.unit5),
        numeric6: Value(log.numeric6),
        unit6: Value(log.unit6),
        numeric7: Value(log.numeric7),
        unit7: Value(log.unit7),
        numeric8: Value(log.numeric8),
        unit8: Value(log.unit8),
        numeric9: Value(log.numeric9),
        unit9: Value(log.unit9),
        numeric10: Value(log.numeric10),
        unit10: Value(log.unit10),
        childCount: Value(log.childCount),
        string1: Value(log.string1),
        string2: Value(log.string2),
        string3: Value(log.string3),
        metadataJson: Value(log.metadataJson),
      ));
    } catch (_) {}

    await (delete(logs)..where((l) => l.id.equals(logId))).go();
  }

  /// Restores a trashed log matching [logId] from [DeletedLogs] back into active [Logs].
  Future<void> restoreFromDeletedLogs(String logId) async {
    final dLog = await (select(deletedLogs)..where((l) => l.id.equals(logId))).getSingleOrNull();
    if (dLog == null) return;

    await into(logs).insertOnConflictUpdate(LogsCompanion(
      id: Value(dLog.id),
      templateId: Value(dLog.templateId),
      parentLogId: Value(dLog.parentLogId),
      repetitiveLogId: Value(dLog.repetitiveLogId),
      installmentIndex: Value(dLog.installmentIndex),
      logTime: Value(dLog.logTime),
      createdAt: Value(dLog.createdAt),
      updatedAt: Value(DateTime.now()),
      tag1: Value(dLog.tag1),
      tag2: Value(dLog.tag2),
      tag3: Value(dLog.tag3),
      tag4: Value(dLog.tag4),
      tag5: Value(dLog.tag5),
      tag6: Value(dLog.tag6),
      tag7: Value(dLog.tag7),
      tag8: Value(dLog.tag8),
      tag9: Value(dLog.tag9),
      tag10: Value(dLog.tag10),
      name: Value(dLog.name),
      numeric1: Value(dLog.numeric1),
      unit1: Value(dLog.unit1),
      numeric2: Value(dLog.numeric2),
      unit2: Value(dLog.unit2),
      numeric3: Value(dLog.numeric3),
      unit3: Value(dLog.unit3),
      numeric4: Value(dLog.numeric4),
      unit4: Value(dLog.unit4),
      numeric5: Value(dLog.numeric5),
      unit5: Value(dLog.unit5),
      numeric6: Value(dLog.numeric6),
      unit6: Value(dLog.unit6),
      numeric7: Value(dLog.numeric7),
      unit7: Value(dLog.unit7),
      numeric8: Value(dLog.numeric8),
      unit8: Value(dLog.unit8),
      numeric9: Value(dLog.numeric9),
      unit9: Value(dLog.unit9),
      numeric10: Value(dLog.numeric10),
      unit10: Value(dLog.unit10),
      childCount: Value(dLog.childCount),
      string1: Value(dLog.string1),
      string2: Value(dLog.string2),
      string3: Value(dLog.string3),
      metadataJson: Value(dLog.metadataJson),
    ));

    await (delete(deletedLogs)..where((l) => l.id.equals(logId))).go();
  }

  /// Permanently removes a trashed log record from [DeletedLogs].
  Future<void> permanentlyDeleteFromTrash(String logId) async {
    await (delete(deletedLogs)..where((l) => l.id.equals(logId))).go();
  }

  /// Permanently removes all trashed log records from [DeletedLogs].
  Future<void> clearAllDeletedLogs() async {
    await delete(deletedLogs).go();
  }

  /// Fetches all trashed logs ordered by deletion time descending.
  Future<List<DeletedLog>> getDeletedLogs() async {
    return await (select(deletedLogs)..orderBy([(l) => OrderingTerm.desc(l.deletedAt)])).get();
  }

  /// Stream of all trashed logs for reactive UI updates.
  Stream<List<DeletedLog>> watchDeletedLogs() {
    return (select(deletedLogs)..orderBy([(l) => OrderingTerm.desc(l.deletedAt)])).watch();
  }
}

import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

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

  // --- Unit labels paired with each numeric (e.g. "kg", "reps") ---
  TextColumn get unit1Label => text().nullable()();
  TextColumn get unit2Label => text().nullable()();
  TextColumn get unit3Label => text().nullable()();
  TextColumn get unit4Label => text().nullable()();
  TextColumn get unit5Label => text().nullable()();
  TextColumn get unit6Label => text().nullable()();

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
  
  /// Records when the event actually occurred from the user's perspective.
  DateTimeColumn get logTime => dateTime()();
  
  DateTimeColumn get createdAt => dateTime().clientDefault(() => DateTime.now())();
  DateTimeColumn get updatedAt => dateTime().clientDefault(() => DateTime.now())();
  
  TextColumn get tag1 => text().nullable()();
  TextColumn get tag2 => text().nullable()();
  TextColumn get tag3 => text().nullable()();
  TextColumn get tag4 => text().nullable()();
  TextColumn get tag5 => text().nullable()();
  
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
  /// Holds child log count for grouped parent logs, or custom 6th numeric.
  RealColumn get numeric6 => real().nullable()();
  TextColumn get unit6 => text().nullable()();

  TextColumn get string1 => text().nullable()();
  TextColumn get string2 => text().nullable()();
  TextColumn get string3 => text().nullable()();
  
  /// Unindexed escape hatch for future extensibility (e.g. complex grouped metadata).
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
  IntColumn get completedCount => integer().withDefault(const Constant(1))();
  DateTimeColumn get nextDueDate => dateTime()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  RealColumn get numeric1 => real().nullable()();
  RealColumn get numeric2 => real().nullable()();
  RealColumn get numeric3 => real().nullable()();
  RealColumn get numeric4 => real().nullable()();
  RealColumn get numeric5 => real().nullable()();
  RealColumn get numeric6 => real().nullable()();
  TextColumn get string1 => text().nullable()();
  TextColumn get string2 => text().nullable()();
  TextColumn get string3 => text().nullable()();
  TextColumn get tag1 => text().nullable()();
  TextColumn get tag2 => text().nullable()();
  TextColumn get tag3 => text().nullable()();
  TextColumn get tag4 => text().nullable()();
  TextColumn get tag5 => text().nullable()();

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

@DriftDatabase(tables: [Templates, Logs, Tags, LogRelations, RepetitiveLogs])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e]) : super(e ?? _openConnection());

  @override
  int get schemaVersion => 6;

  /// Executes only when the app is installed for the very first time.
  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
        await _seedInitialData();
      },
      onUpgrade: (Migrator m, int from, int to) async {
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
      },
      beforeOpen: (details) async {
        // Automatically normalize imported and repetitive tags across historical records
        try {
          await customStatement("UPDATE tags SET icon = 'file_download_outlined' WHERE LOWER(name) = 'imported' AND (icon IS NULL OR icon = '⤓' OR icon = '📥');");
          await customStatement("UPDATE tags SET icon = 'repeat_rounded' WHERE LOWER(name) = 'repetitive' AND (icon IS NULL OR icon = '🔁');");
          for (int i = 1; i <= 5; i++) {
            await customStatement("UPDATE logs SET tag$i = 'Imported' WHERE tag$i = '⤓';");
            await customStatement("UPDATE logs SET tag$i = 'Repetitive' WHERE tag$i = '🔁';");
            await customStatement("UPDATE repetitive_logs SET tag$i = 'Repetitive' WHERE tag$i = '🔁';");
          }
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

  Future<void> _seedInitialData() async {
    await into(templates).insert(
      TemplatesCompanion.insert(
        name: 'Weight',
        icon: const Value('⚖️'),
        colorSeed: const Value(0xFF4CAF50),
        numeric1Label: const Value('Weight'),
        unit1Label: const Value('kg'),
        isPinnedToDashboard: const Value(true),
      ),
    );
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
    }
    await recalculateParentGroup(parentLogId);
  }

  /// Detaches a child log from a specific parent log and recalculates the parent's aggregations and count.
  Future<void> detachChildLog({
    required String parentLogId,
    required String childLogId,
  }) async {
    await (delete(logRelations)
          ..where((r) => r.parentLogId.equals(parentLogId) & r.childLogId.equals(childLogId)))
        .go();
    await recalculateParentGroup(parentLogId);
  }

  /// Recalculates parent log numerics based on child logs:
  /// - Self-grouping (child template matches parent): applies configured aggregation (SUM, AVG, MIN, MAX, COUNT, LAST).
  /// - Mixed-groups: leaves parent numerics independent.
  /// - Updates numeric6 to reflect total child log count.
  Future<void> recalculateParentGroup(String parentLogId) async {
    final parent = await (select(logs)..where((l) => l.id.equals(parentLogId))).getSingleOrNull();
    if (parent == null) return;

    final template = await (select(templates)..where((t) => t.id.equals(parent.templateId))).getSingleOrNull();
    final relations = await (select(logRelations)..where((r) => r.parentLogId.equals(parentLogId))).get();

    if (relations.isEmpty) {
      await (update(logs)..where((l) => l.id.equals(parentLogId))).write(
        const LogsCompanion(
          numeric6: Value(0.0),
        ),
      );
      return;
    }

    final childIds = relations.map((r) => r.childLogId).toList();
    final childLogs = await (select(logs)
          ..where((l) => l.id.isIn(childIds))
          ..orderBy([(l) => OrderingTerm(expression: l.logTime, mode: OrderingMode.asc)]))
        .get();

    final childCount = childLogs.length.toDouble();
    final sameCategoryChildren = childLogs.where((c) => c.templateId == parent.templateId).toList();

    if (sameCategoryChildren.isEmpty) {
      await (update(logs)..where((l) => l.id.equals(parentLogId))).write(
        LogsCompanion(
          numeric6: Value(childCount),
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

    await (update(logs)..where((l) => l.id.equals(parentLogId))).write(
      LogsCompanion(
        numeric1: Value(num1),
        numeric2: Value(num2),
        numeric3: Value(num3),
        numeric4: Value(num4),
        numeric5: Value(num5),
        numeric6: Value(childCount),
      ),
    );
  }
}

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

  // --- Unit labels paired with each numeric (e.g. "kg", "reps") ---
  TextColumn get unit1Label => text().nullable()();
  TextColumn get unit2Label => text().nullable()();
  TextColumn get unit3Label => text().nullable()();
  TextColumn get unit4Label => text().nullable()();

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

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'universal_ledger.sqlite'));
    return NativeDatabase(file);
  });
}

@DriftDatabase(tables: [Templates, Logs, Tags])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e]) : super(e ?? _openConnection());

  @override
  int get schemaVersion => 2;

  /// Executes only when the app is installed for the very first time.
  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
        await _seedInitialData();
      },
      // During development the schema changes frequently.
      // Drop and recreate everything on upgrade so there are no stale column errors.
      onUpgrade: (Migrator m, int from, int to) async {
        await m.drop(tags);
        await m.drop(logs);
        await m.drop(templates);
        await m.createAll();
        await _seedInitialData();
      },
    );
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
}

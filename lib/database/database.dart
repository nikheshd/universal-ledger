import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

part 'database.g.dart';

const uuid = Uuid();

/// Defines the rulebook for how logs are structured.
@TableIndex(name: 'idx_templates_category', columns: {#category})
class Templates extends Table {
  TextColumn get id => text().clientDefault(() => uuid.v4())();
  
  /// A human-readable name identifying this template, such as "Expense" or "Gym Set".
  TextColumn get name => text()();
  
  /// Groups related templates together.
  TextColumn get category => text()();
  
  /// Determines if instances of this template can act as children to another log.
  BoolColumn get usesParent => boolean().withDefault(const Constant(false))();
  
  TextColumn get numeric1Label => text().nullable()(); 
  TextColumn get numeric2Label => text().nullable()(); 
  TextColumn get numeric3Label => text().nullable()(); 
  TextColumn get numeric4Label => text().nullable()(); 
  TextColumn get string1Label => text().nullable()(); 

  @override
  Set<Column> get primaryKey => {id};
}

/// The central ledger storing all events based on their parent template rules.
@TableIndex(name: 'idx_logs_template_id', columns: {#templateId})
@TableIndex(name: 'idx_logs_time', columns: {#logTime})
@TableIndex(name: 'idx_logs_tag', columns: {#logTag})
class Logs extends Table {
  TextColumn get id => text().clientDefault(() => uuid.v4())();
  
  TextColumn get templateId => text().references(Templates, #id)();
  
  /// Links this log to a parent event for hierarchical tracking.
  TextColumn get parentLogId => text().nullable()(); 
  
  /// Records when the event actually occurred from the user's perspective.
  DateTimeColumn get logTime => dateTime()();
  
  DateTimeColumn get createdAt => dateTime().clientDefault(() => DateTime.now())();
  DateTimeColumn get updatedAt => dateTime().clientDefault(() => DateTime.now())();
  
  /// Allows loose categorization, such as tagging a location or sub-type.
  TextColumn get logTag => text().nullable()();
  
  /// Provides an optional specific note or title for the individual log.
  TextColumn get name => text().nullable()();
  
  RealColumn get numeric1 => real().nullable()();
  RealColumn get numeric2 => real().nullable()();
  RealColumn get numeric3 => real().nullable()();
  RealColumn get numeric4 => real().nullable()();
  TextColumn get string1 => text().nullable()();
  
  /// Strictly reserved as an unindexed escape hatch for future group-sharing features.
  TextColumn get metadataJson => text().nullable()(); 

  @override
  Set<Column> get primaryKey => {id};
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'universal_ledger.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}

@DriftDatabase(tables: [Templates, Logs])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();

        // Insert initial template on first launch for dogfooding
        await into(templates).insert(
          TemplatesCompanion.insert(
            name: 'Expense',
            category: 'Finance',
            numeric1Label: const Value('Amount'),
            string1Label: const Value('Notes'),
          ),
        );
      },
    );
  }
}

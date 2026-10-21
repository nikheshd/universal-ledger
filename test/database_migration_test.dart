import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';

void main() {
  test('Non-destructive migration from v2 to v3 preserves existing templates and logs', () async {
    // 1. Create database in memory
    final database = AppDatabase(NativeDatabase.memory());

    // 2. Insert initial templates, tags, logs
    await database.into(database.templates).insert(
      TemplatesCompanion.insert(
        id: const Value('t-mileage'),
        name: 'Mileage Tracker',
        icon: const Value('🏍️'),
        numeric1Label: const Value('Distance'),
        unit1Label: const Value('km'),
      ),
    );

    await database.into(database.logs).insert(
      LogsCompanion.insert(
        templateId: 't-mileage',
        name: const Value('Morning Ride'),
        numeric1: const Value(45.5),
        logTime: DateTime(2026, 10, 21, 8, 30),
      ),
    );

    // 3. Verify they are accessible
    final templatesBefore = await database.select(database.templates).get();
    expect(templatesBefore.length, equals(2)); // initial seeded Weight + Mileage Tracker

    final logsBefore = await database.select(database.logs).get();
    expect(logsBefore.length, equals(1));
    expect(logsBefore.first.name, equals('Morning Ride'));

    // 4. Test migrator steps directly for v2 -> v3
    final m = database.createMigrator();
    // Verify that running the onUpgrade logic executes cleanly
    await database.migration.onUpgrade(m, 2, 3);

    // Verify existing data is STILL intact
    final templatesAfter = await database.select(database.templates).get();
    expect(templatesAfter.length, equals(2));

    final logsAfter = await database.select(database.logs).get();
    expect(logsAfter.length, equals(1));
    expect(logsAfter.first.name, equals('Morning Ride'));
    expect(logsAfter.first.numeric1, equals(45.5));

    await database.close();
  });
}

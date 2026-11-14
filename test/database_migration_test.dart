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

    // 5. Test migrator steps for v3 -> v4 (RepetitiveLogs table creation)
    await database.migration.onUpgrade(m, 3, 4);

    // Verify inserting into repetitiveLogs works
    await database.into(database.repetitiveLogs).insert(
      RepetitiveLogsCompanion.insert(
        templateId: 't-mileage',
        name: const Value('Weekly Commute'),
        frequency: 'weekly',
        startDate: DateTime(2026, 11, 14),
        nextDueDate: DateTime(2026, 11, 21),
      ),
    );

    final repetitiveList = await database.select(database.repetitiveLogs).get();
    expect(repetitiveList.length, equals(1));
    expect(repetitiveList.first.name, equals('Weekly Commute'));

    // 6. Test migrator steps for v4 -> v5 (RepetitiveLogs monthOfYear column addition)
    await database.migration.onUpgrade(m, 4, 5);

    // Verify monthOfYear can be written and read back safely
    await (database.update(database.repetitiveLogs)
          ..where((t) => t.id.equals(repetitiveList.first.id)))
        .write(const RepetitiveLogsCompanion(monthOfYear: Value(11)));

    final updatedRep = await database.select(database.repetitiveLogs).getSingle();
    expect(updatedRep.monthOfYear, equals(11));

    // 7. Test migrator steps for v5 -> v6 (tag4 and tag5 on logs and repetitiveLogs)
    await database.migration.onUpgrade(m, 5, 6);

    // Verify tag4 and tag5 can be written and read back on logs
    await (database.update(database.logs)
          ..where((l) => l.id.equals(logsAfter.first.id)))
        .write(const LogsCompanion(
          tag4: Value('Tag 4'),
          tag5: Value('Tag 5'),
        ));

    final updatedLog = await database.select(database.logs).getSingle();
    expect(updatedLog.tag4, equals('Tag 4'));
    expect(updatedLog.tag5, equals('Tag 5'));

    // Verify tag4 and tag5 can be written and read back on repetitiveLogs
    await (database.update(database.repetitiveLogs)
          ..where((r) => r.id.equals(repetitiveList.first.id)))
        .write(const RepetitiveLogsCompanion(
          tag4: Value('Rep Tag 4'),
          tag5: Value('Rep Tag 5'),
        ));

    final updatedRep2 = await database.select(database.repetitiveLogs).getSingle();
    expect(updatedRep2.tag4, equals('Rep Tag 4'));
    expect(updatedRep2.tag5, equals('Rep Tag 5'));

    await database.close();
  });

  test('removeTagFromCategory deletes tag and cascades removal to logs and repetitiveLogs with compaction', () async {
    final database = AppDatabase(NativeDatabase.memory());

    await database.into(database.templates).insert(
      TemplatesCompanion.insert(
        id: const Value('t-fin'),
        name: 'Finance',
      ),
    );

    // Insert 3 tags: Food, Drinks, Work
    await database.into(database.tags).insert(
      TagsCompanion.insert(
        id: const Value('tag-food'),
        templateId: 't-fin',
        name: 'Food',
      ),
    );
    await database.into(database.tags).insert(
      TagsCompanion.insert(
        id: const Value('tag-drinks'),
        templateId: 't-fin',
        name: 'Drinks',
      ),
    );
    await database.into(database.tags).insert(
      TagsCompanion.insert(
        id: const Value('tag-work'),
        templateId: 't-fin',
        name: 'Work',
      ),
    );

    // Create log with tag1=Food, tag2=Drinks, tag3=Work
    await database.into(database.logs).insert(
      LogsCompanion.insert(
        id: const Value('l-1'),
        templateId: 't-fin',
        logTime: DateTime.now(),
        tag1: const Value('Food'),
        tag2: const Value('Drinks'),
        tag3: const Value('Work'),
      ),
    );

    // Create repetitive log with tag1=Repetitive, tag2=Food, tag3=Drinks
    await database.into(database.repetitiveLogs).insert(
      RepetitiveLogsCompanion.insert(
        id: const Value('r-1'),
        templateId: 't-fin',
        frequency: 'monthly',
        startDate: DateTime.now(),
        nextDueDate: DateTime.now().add(const Duration(days: 30)),
        tag1: const Value('Repetitive'),
        tag2: const Value('Food'),
        tag3: const Value('Drinks'),
      ),
    );

    // Remove Drinks tag from category
    await database.removeTagFromCategory(tagId: 'tag-drinks', templateId: 't-fin');

    // Tag should be deleted from tags table
    final remainingTags = await database.select(database.tags).get();
    expect(remainingTags.map((t) => t.name), isNot(contains('Drinks')));
    expect(remainingTags.length, equals(2));

    // In log: Drinks was tag2; remaining Food and Work should be compacted to tag1=Food, tag2=Work, tag3=null
    final log = await database.select(database.logs).getSingle();
    expect(log.tag1, equals('Food'));
    expect(log.tag2, equals('Work'));
    expect(log.tag3, isNull);
    expect(log.tag4, isNull);
    expect(log.tag5, isNull);

    // In repetitive log: Drinks was tag3; tag1=Repetitive, tag2=Food, tag3=null
    final rep = await database.select(database.repetitiveLogs).getSingle();
    expect(rep.tag1, equals('Repetitive'));
    expect(rep.tag2, equals('Food'));
    expect(rep.tag3, isNull);

    await database.close();
  });
}

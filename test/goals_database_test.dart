import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/database/database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('Goals & GoalVersions Database Tests', () {
    test('createGoalWithInitialVersion atomically creates goal and first version', () async {
      // 1. Create a parent template
      await db.into(db.templates).insert(
        TemplatesCompanion.insert(
          id: const Value('nutrition-id'),
          name: 'Nutrition',
          numeric1Label: const Value('Calories'),
          unit1Label: const Value('kcal'),
        ),
      );

      final now = DateTime(2026, 11, 21, 10, 0);

      // 2. Create Goal + Initial Version
      final createdGoal = await db.createGoalWithInitialVersion(
        goalCompanion: GoalsCompanion.insert(
          id: const Value('goal-1'),
          templateId: 'nutrition-id',
          title: 'Daily Calories',
          notes: const Value('Maintain calorie target for fat loss'),
          formula: 'SUM(numeric1)',
          unitLabel: const Value('kcal'),
          frequency: const Value('daily'),
          targetCondition: const Value('atMost'),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
        versionCompanion: GoalVersionsCompanion.insert(
          id: const Value('ver-1'),
          goalId: 'goal-1',
          effectiveFrom: DateTime(2026, 11, 20),
          targetValue: const Value(2200.0),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      expect(createdGoal.id, equals('goal-1'));
      expect(createdGoal.title, equals('Daily Calories'));
      expect(createdGoal.status, equals('active'));

      // Verify active version
      final activeVersion = await db.getActiveVersionForGoal('goal-1');
      expect(activeVersion, isNotNull);
      expect(activeVersion!.id, equals('ver-1'));
      expect(activeVersion.targetValue, equals(2200.0));
      expect(activeVersion.effectiveTo, isNull);

      // Verify watching/listing
      final list = await db.getGoalsForTemplate('nutrition-id');
      expect(list.length, equals(1));
      expect(list.first.id, equals('goal-1'));
    });

    test('updateGoalTargetVersion closes prior version when updating on later date', () async {
      await db.into(db.templates).insert(
        TemplatesCompanion.insert(
          id: const Value('nutrition-id'),
          name: 'Nutrition',
        ),
      );

      // Initial version starts Nov 10
      await db.createGoalWithInitialVersion(
        goalCompanion: GoalsCompanion.insert(
          id: const Value('goal-protein'),
          templateId: 'nutrition-id',
          title: 'Daily Protein',
          formula: 'SUM(numeric2)',
          frequency: const Value('daily'),
        ),
        versionCompanion: GoalVersionsCompanion.insert(
          id: const Value('v1'),
          goalId: 'goal-protein',
          effectiveFrom: DateTime(2026, 11, 10),
          targetValue: const Value(130.0),
        ),
      );

      // Update goal on Nov 21 to 150g
      final updateDate = DateTime(2026, 11, 21);
      final newVersion = await db.updateGoalTargetVersion(
        goalId: 'goal-protein',
        effectiveFrom: updateDate,
        targetValue: 150.0,
      );

      expect(newVersion.targetValue, equals(150.0));
      expect(newVersion.effectiveFrom, equals(updateDate));
      expect(newVersion.effectiveTo, isNull);

      // Check all versions
      final allVersions = await db.getVersionsForGoal('goal-protein');
      expect(allVersions.length, equals(2));

      // Prior version should be closed with effectiveTo set before Nov 21
      final oldVersion = allVersions.firstWhere((v) => v.id == 'v1');
      expect(oldVersion.effectiveTo, isNotNull);
      expect(oldVersion.targetValue, equals(130.0));
      expect(oldVersion.effectiveTo!.isBefore(updateDate), isTrue);
    });

    test('updateGoalTargetVersion creates new distinct version when target is updated', () async {
      await db.into(db.templates).insert(
        TemplatesCompanion.insert(
          id: const Value('t1'),
          name: 'Category',
        ),
      );

      final today = DateTime(2026, 11, 21);

      // Version starts today with 2000 kcal
      await db.createGoalWithInitialVersion(
        goalCompanion: GoalsCompanion.insert(
          id: const Value('g1'),
          templateId: 't1',
          title: 'Goal',
          formula: 'COUNT',
        ),
        versionCompanion: GoalVersionsCompanion.insert(
          id: const Value('v1'),
          goalId: 'g1',
          effectiveFrom: today,
          targetValue: const Value(2000.0),
        ),
      );

      // User updates target: creates new version
      final updated = await db.updateGoalTargetVersion(
        goalId: 'g1',
        effectiveFrom: today,
        targetValue: 2100.0,
      );

      expect(updated.id, isNot(equals('v1')));
      expect(updated.targetValue, equals(2100.0));

      final allVersions = await db.getVersionsForGoal('g1');
      expect(allVersions.length, equals(2));
    });

    test('editGoalVersionInPlace modifies version without splitting history', () async {
      await db.into(db.templates).insert(
        TemplatesCompanion.insert(
          id: const Value('t1'),
          name: 'Category',
        ),
      );

      await db.createGoalWithInitialVersion(
        goalCompanion: GoalsCompanion.insert(
          id: const Value('g1'),
          templateId: 't1',
          title: 'Goal',
          formula: 'COUNT',
        ),
        versionCompanion: GoalVersionsCompanion.insert(
          id: const Value('v1'),
          goalId: 'g1',
          effectiveFrom: DateTime(2026, 10, 1),
          targetValue: const Value(50.0),
        ),
      );

      // Correct a typo in the target value
      await db.editGoalVersionInPlace(
        versionId: 'v1',
        targetValue: 55.0,
      );

      final v = await db.getActiveVersionForGoal('g1');
      expect(v!.targetValue, equals(55.0));
      expect(v.id, equals('v1'));
    });

    test('deleteGoal cascades and deletes all goal versions', () async {
      await db.into(db.templates).insert(
        TemplatesCompanion.insert(
          id: const Value('t1'),
          name: 'Category',
        ),
      );

      await db.createGoalWithInitialVersion(
        goalCompanion: GoalsCompanion.insert(
          id: const Value('g-delete'),
          templateId: 't1',
          title: 'Goal To Delete',
          formula: 'SUM(numeric1)',
        ),
        versionCompanion: GoalVersionsCompanion.insert(
          id: const Value('v-del-1'),
          goalId: 'g-delete',
          effectiveFrom: DateTime(2026, 11, 1),
          targetValue: const Value(100.0),
        ),
      );

      // Add a second version
      await db.updateGoalTargetVersion(
        goalId: 'g-delete',
        effectiveFrom: DateTime(2026, 11, 15),
        targetValue: 120.0,
      );

      expect((await db.getVersionsForGoal('g-delete')).length, equals(2));

      // Delete goal
      await db.deleteGoal('g-delete');

      expect(await db.getGoalById('g-delete'), isNull);
      expect((await db.getVersionsForGoal('g-delete')).isEmpty, isTrue);
    });

    test('Migration from v8 to v9 creates goals and goal_versions tables', () async {
      final m = db.createMigrator();
      // Test running upgrade from v8 to v9
      await db.migration.onUpgrade(m, 8, 9);

      final allGoals = await db.getAllGoals();
      expect(allGoals, isEmpty);
    });
  });
}

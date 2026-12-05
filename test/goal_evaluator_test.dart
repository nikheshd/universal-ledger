import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/models/goal_models.dart';
import 'package:universal_ledger/utils/goal_evaluator.dart';

Goal _makeGoal({
  required String id,
  required String templateId,
  required String title,
  required String formula,
  String status = 'active',
  String goalType = 'recurring',
  String targetCondition = 'atLeast',
  String? frequency = 'daily',
  String tagFilterMode = 'none',
  String? tagFiltersJson,
  DateTime? now,
}) {
  final dt = now ?? DateTime(2026, 11, 21, 12, 0);
  return Goal(
    id: id,
    templateId: templateId,
    title: title,
    formula: formula,
    status: status,
    goalType: goalType,
    targetCondition: targetCondition,
    frequency: frequency,
    tagFilterMode: tagFilterMode,
    tagFiltersJson: tagFiltersJson,
    sortOrder: 0,
    createdAt: dt,
    updatedAt: dt,
  );
}

void main() {
  group('GoalEvaluator Tests', () {
    test('Anti-double-counting excludes same-category child logs', () {
      final now = DateTime(2026, 11, 21, 13, 0);

      // Parent dinner log in nutrition category (800 kcal)
      final dinnerLog = Log(
        id: 'dinner-1',
        templateId: 'nutrition-cat',
        name: 'Dinner Meal',
        logTime: now,
        numeric1: 800.0,
        createdAt: now,
        updatedAt: now,
      );

      // Child log 1 in same nutrition category (500 kcal)
      final chickenLog = Log(
        id: 'child-1',
        templateId: 'nutrition-cat',
        parentLogId: 'dinner-1',
        name: 'Chicken Breast',
        logTime: now,
        numeric1: 500.0,
        createdAt: now,
        updatedAt: now,
      );

      // Child log 2 in same nutrition category (300 kcal)
      final riceLog = Log(
        id: 'child-2',
        templateId: 'nutrition-cat',
        parentLogId: 'dinner-1',
        name: 'Rice',
        logTime: now,
        numeric1: 300.0,
        createdAt: now,
        updatedAt: now,
      );

      // Log in a DIFFERENT category with a parent (should NOT be excluded)
      final workoutSet = Log(
        id: 'set-1',
        templateId: 'sets-cat',
        parentLogId: 'gym-session-parent',
        name: 'Bench Press',
        logTime: now,
        numeric1: 100.0,
        createdAt: now,
        updatedAt: now,
      );

      final allLogs = [dinnerLog, chickenLog, riceLog, workoutSet];
      final parentTemplateMap = {
        'dinner-1': 'nutrition-cat',
        'gym-session-parent': 'gym-cat',
      };

      final nutritionGoal = _makeGoal(
        id: 'goal-nutr',
        templateId: 'nutrition-cat',
        title: 'Calorie Target',
        formula: 'SUM(numeric1)',
        targetCondition: 'atMost',
        tagFilterMode: 'none',
        now: now,
      );

      final filterResult = GoalEvaluator.filterLogsForGoal(
        allLogs: allLogs,
        goal: nutritionGoal,
        windowStart: now.subtract(const Duration(hours: 1)),
        windowEnd: now.add(const Duration(hours: 1)),
        parentTemplateIdsById: parentTemplateMap,
      );

      // Should only contain the parent dinner log!
      expect(filterResult.filteredLogs.length, equals(1));
      expect(filterResult.filteredLogs.first.id, equals('dinner-1'));
      expect(filterResult.excludedChildLogCount, equals(2)); // chicken and rice excluded

      // Evaluate formula
      final eval = GoalEvaluator.evaluateFormula(
        formula: 'SUM(numeric1)',
        logs: filterResult.filteredLogs,
      );
      expect(eval.result, equals(800.0)); // Exactly 800 kcal, not doubled to 1600!
    });

    test('Cross-category child log (Finance child of Nutrition parent) is included even if parent is absent', () {
      final now = DateTime(2026, 12, 5, 13, 0);

      final nutritionParent = Log(
        id: 'nutr-parent-1',
        templateId: 'nutrition-cat',
        name: 'Lunch',
        logTime: now,
        numeric1: 600.0,
        createdAt: now,
        updatedAt: now,
      );

      final financeChild = Log(
        id: 'fin-child-1',
        templateId: 'finance-cat',
        parentLogId: 'nutr-parent-1',
        name: 'Lunch Expense',
        logTime: now,
        numeric1: 250.0,
        createdAt: now,
        updatedAt: now,
      );

      final financeGoal = _makeGoal(
        id: 'goal-fin',
        templateId: 'finance-cat',
        title: 'Monthly Spend',
        formula: 'SUM(numeric1)',
        targetCondition: 'atMost',
        tagFilterMode: 'none',
        now: now,
      );

      // 1. With Nutrition parent present in allLogs
      final withParent = GoalEvaluator.filterLogsForGoal(
        allLogs: [nutritionParent, financeChild],
        goal: financeGoal,
        windowStart: now.subtract(const Duration(hours: 1)),
        windowEnd: now.add(const Duration(hours: 1)),
      );
      expect(withParent.filteredLogs.map((l) => l.id), equals(['fin-child-1']));
      expect(withParent.excludedChildLogCount, equals(0));

      // 2. With Nutrition parent absent from allLogs (e.g. deleted or category-scoped list)
      final withoutParent = GoalEvaluator.filterLogsForGoal(
        allLogs: [financeChild],
        goal: financeGoal,
        windowStart: now.subtract(const Duration(hours: 1)),
        windowEnd: now.add(const Duration(hours: 1)),
      );
      expect(withoutParent.filteredLogs.map((l) => l.id), equals(['fin-child-1']));
      expect(withoutParent.excludedChildLogCount, equals(0));
    });

    test('Tag filtering properly handles include and exclude modes', () {
      final now = DateTime(2026, 11, 21, 10, 0);

      final logBreakfast = Log(
        id: 'l1',
        templateId: 'cat1',
        logTime: now,
        numeric1: 400.0,
        tag1: 'Breakfast',
        createdAt: now,
        updatedAt: now,
      );

      final logLunch = Log(
        id: 'l2',
        templateId: 'cat1',
        logTime: now,
        numeric1: 700.0,
        tag1: 'Lunch',
        createdAt: now,
        updatedAt: now,
      );

      final logDinner = Log(
        id: 'l3',
        templateId: 'cat1',
        logTime: now,
        numeric1: 900.0,
        tag1: 'Dinner',
        createdAt: now,
        updatedAt: now,
      );

      final allLogs = [logBreakfast, logLunch, logDinner];

      // Goal 1: Include only Breakfast
      final includeGoal = _makeGoal(
        id: 'g-inc',
        templateId: 'cat1',
        title: 'Breakfast Goal',
        formula: 'SUM(numeric1)',
        tagFilterMode: 'include',
        tagFiltersJson: jsonEncode(['Breakfast']),
        now: now,
      );

      final incResult = GoalEvaluator.filterLogsForGoal(
        allLogs: allLogs,
        goal: includeGoal,
        windowStart: now.subtract(const Duration(hours: 1)),
        windowEnd: now.add(const Duration(hours: 1)),
      );
      expect(incResult.filteredLogs.length, equals(1));
      expect(incResult.filteredLogs.first.id, equals('l1'));

      // Goal 2: Exclude Dinner
      final excludeGoal = _makeGoal(
        id: 'g-exc',
        templateId: 'cat1',
        title: 'Non-Dinner Goal',
        formula: 'SUM(numeric1)',
        tagFilterMode: 'exclude',
        tagFiltersJson: jsonEncode(['Dinner']),
        now: now,
      );

      final excResult = GoalEvaluator.filterLogsForGoal(
        allLogs: allLogs,
        goal: excludeGoal,
        windowStart: now.subtract(const Duration(hours: 1)),
        windowEnd: now.add(const Duration(hours: 1)),
      );
      expect(excResult.filteredLogs.length, equals(2));
      expect(excResult.filteredLogs.any((l) => l.id == 'l3'), isFalse);
    });

    test('Combined Include & Exclude (TagFilterMode.both) includes Dining without Office', () {
      final now = DateTime(2026, 12, 5, 13, 0);

      final diningPersonal = Log(
        id: 'l-dining',
        templateId: 'finance-cat',
        name: 'Dinner Out',
        tag1: 'Dining',
        logTime: now,
        numeric1: 450.0,
        createdAt: now,
        updatedAt: now,
      );

      final diningOffice = Log(
        id: 'l-dining-office',
        templateId: 'finance-cat',
        name: 'Team Lunch',
        tag1: 'Dining',
        tag2: 'Office',
        logTime: now,
        numeric1: 900.0,
        createdAt: now,
        updatedAt: now,
      );

      final coffeeOffice = Log(
        id: 'l-coffee-office',
        templateId: 'finance-cat',
        name: 'Office Coffee',
        tag1: 'Office',
        logTime: now,
        numeric1: 120.0,
        createdAt: now,
        updatedAt: now,
      );

      final groceries = Log(
        id: 'l-groceries',
        templateId: 'finance-cat',
        name: 'Groceries',
        tag1: 'Groceries',
        logTime: now,
        numeric1: 600.0,
        createdAt: now,
        updatedAt: now,
      );

      final encodedJson = GoalTagFilters.encodeJson(
        TagFilterMode.both,
        ['Dining'],
        ['Office'],
      );
      expect(
        GoalTagFilters.resolveMode(['Dining'], ['Office']),
        equals(TagFilterMode.both),
      );

      final combinedGoal = _makeGoal(
        id: 'goal-dining-personal',
        templateId: 'finance-cat',
        title: 'Personal Dining',
        formula: 'SUM(numeric1)',
        targetCondition: 'atMost',
        tagFilterMode: TagFilterMode.both.name,
        tagFiltersJson: encodedJson,
        now: now,
      );

      final res = GoalEvaluator.filterLogsForGoal(
        allLogs: [diningPersonal, diningOffice, coffeeOffice, groceries],
        goal: combinedGoal,
        windowStart: now.subtract(const Duration(hours: 1)),
        windowEnd: now.add(const Duration(hours: 1)),
      );

      expect(res.filteredLogs.map((l) => l.id), equals(['l-dining']));
    });

    test('Formula evaluation with field labels and compound expressions', () {
      final now = DateTime(2026, 11, 21, 12, 0);

      final logs = [
        Log(
          id: '1',
          templateId: 'food',
          logTime: now,
          numeric1: 600.0, // Calories
          numeric2: 40.0, // Protein
          createdAt: now,
          updatedAt: now,
        ),
        Log(
          id: '2',
          templateId: 'food',
          logTime: now.add(const Duration(hours: 4)),
          numeric1: 800.0, // Calories
          numeric2: 60.0, // Protein
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final fieldLabels = {
        1: 'Calories',
        2: 'Protein',
      };

      // 1. Simple SUM by label
      final evalSum = GoalEvaluator.evaluateFormula(
        formula: 'SUM(Calories)',
        logs: logs,
        fieldLabels: fieldLabels,
      );
      expect(evalSum.result, equals(1400.0));

      // 2. Average by label
      final evalAvg = GoalEvaluator.evaluateFormula(
        formula: 'AVG(Protein)',
        logs: logs,
        fieldLabels: fieldLabels,
      );
      expect(evalAvg.result, equals(50.0));

      // 3. Derived ratio: SUM(Calories) / COUNT
      final evalRatio = GoalEvaluator.evaluateFormula(
        formula: 'SUM(Calories) / COUNT',
        logs: logs,
        fieldLabels: fieldLabels,
      );
      expect(evalRatio.result, equals(700.0));
      expect(evalRatio.breakdown['SUM(Calories)'], equals(1400.0));
      expect(evalRatio.breakdown['COUNT'], equals(2.0));
    });

    test('Formula evaluation handles empty logs and division by zero safely', () {
      final evalEmpty = GoalEvaluator.evaluateFormula(
        formula: 'SUM(numeric1) / COUNT',
        logs: [],
      );
      expect(evalEmpty.result, isNull); // Safe null without crash!
    });

    test('Milestone evaluation for weight loss and gain', () {
      final now = DateTime(2026, 11, 21);
      final deadline = DateTime(2027, 3, 1);

      final milestoneGoal = _makeGoal(
        id: 'm1',
        templateId: 'weight-cat',
        title: 'Target Weight',
        goalType: 'milestone',
        formula: 'LATEST(numeric1)',
        now: now,
      );

      // Weight loss: from 80.0 kg to 70.0 kg, current is 75.0 kg
      final versionLoss = GoalVersion(
        id: 'v-loss',
        goalId: 'm1',
        effectiveFrom: now,
        startValue: 80.0,
        targetValue: 70.0,
        targetDate: deadline,
        createdAt: now,
        updatedAt: now,
      );

      final lossLog = Log(
        id: 'wl-1',
        templateId: 'weight-cat',
        logTime: now,
        numeric1: 75.0,
        createdAt: now,
        updatedAt: now,
      );

      final evalLoss = GoalEvaluator.evaluateMilestone(
        goal: milestoneGoal,
        activeVersion: versionLoss,
        logs: [lossLog],
        referenceNow: now,
      );

      // Delta: 10kg, Achieved: 5kg -> 50%
      expect(evalLoss.progressPercentage, equals(50.0));
      expect(evalLoss.isCompleted, isFalse);
      expect(evalLoss.daysRemaining, greaterThan(0));
    });

    test('GoalMetricDefinition.formatValue handles default condition patterns', () {
      const metricAtMost = GoalMetricDefinition(
        id: 'm2',
        name: 'Calories',
        formula: 'SUM(numeric1)',
        targetCondition: GoalCondition.atMost,
      );

      // Default atMost pattern: {value} / {target_low}
      expect(
        metricAtMost.formatValue(650, target: 2000),
        '650 / 2K',
      );

      const metricCustom = GoalMetricDefinition(
        id: 'm3',
        name: 'Water',
        formula: 'SUM(numeric1)',
        displayFormat: '{value}L of {target_low}L',
        targetCondition: GoalCondition.atLeast,
      );

      expect(
        metricCustom.formatValue(2.5, target: 3),
        '2.5 / 3',
      );
    });
  });
}

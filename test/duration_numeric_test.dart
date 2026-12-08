import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/models/goal_models.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/utils/display_format_helper.dart';
import 'package:universal_ledger/utils/duration_utils.dart';
import 'package:universal_ledger/utils/formula_evaluator.dart';
import 'package:universal_ledger/widgets/duration_timer_card.dart';

void main() {
  group('DurationUtils Unit Tests', () {
    test('formatMinutes formats total minutes as h:mm colon format', () {
      expect(DurationUtils.formatMinutes(0), '0:00');
      expect(DurationUtils.formatMinutes(45), '0:45');
      expect(DurationUtils.formatMinutes(90), '1:30');
      expect(DurationUtils.formatMinutes(120), '2:00');
      expect(DurationUtils.formatMinutes(-30), '-0:30');
    });

    test('parseDuration parses colon, unit, and plain numeric formats', () {
      expect(DurationUtils.parseDuration('1:30'), 90.0);
      expect(DurationUtils.parseDuration('0:45'), 45.0);
      expect(DurationUtils.parseDuration('1h 30m'), 90.0);
      expect(DurationUtils.parseDuration('2hr 5min'), 125.0);
      expect(DurationUtils.parseDuration('45m'), 45.0);
      expect(DurationUtils.parseDuration('2h'), 120.0);
      expect(DurationUtils.parseDuration('90'), 90.0);
      expect(DurationUtils.parseDuration(''), isNull);
    });

    test('formatAggregatedMinutes formats top 2 readable units', () {
      expect(DurationUtils.formatAggregatedMinutes(0), '0 mins');
      expect(DurationUtils.formatAggregatedMinutes(1), '1 min');
      expect(DurationUtils.formatAggregatedMinutes(45), '45 mins');
      expect(DurationUtils.formatAggregatedMinutes(60), '1 hr');
      expect(DurationUtils.formatAggregatedMinutes(135), '2 hrs 15 mins');
      expect(DurationUtils.formatAggregatedMinutes(1440), '1 day');
      expect(DurationUtils.formatAggregatedMinutes(2 * 1440 + 10 * 60 + 25), '2 days 10 hrs');
      expect(DurationUtils.formatAggregatedMinutes(121000), '84 days');
      expect(
        GoalMetricDefinition.formatNumber(1530, isDuration: true),
        '1 day 1 hr',
      );
    });

    test('isDurationFormula matches numericN, [Label], and SUM(Label) without brackets', () {
      final configJson = FormulaEvaluator.encodeDurationNumericsToConfig(
        durationNumerics: {1: true},
      );
      final template = Template(
        id: 't1',
        name: 'Focus',
        templateType: 'standard',
        allowsSelfGrouping: false,
        icon: '⏱️',
        colorSeed: 0xFF4FA8F7,
        isPinnedToDashboard: false,
        numeric1Label: 'Duration',
        numeric2Label: 'Sessions',
        fieldsConfigJson: configJson,
      );

      expect(DurationUtils.isDurationFormula('SUM(numeric1)', template), isTrue);
      expect(DurationUtils.isDurationFormula('SUM([Duration])', template), isTrue);
      expect(DurationUtils.isDurationFormula('SUM(Duration)', template), isTrue);
      expect(DurationUtils.isDurationFormula('AVG(Duration)', template), isTrue);
      expect(DurationUtils.isDurationFormula('COUNT(Duration)', template), isFalse);
      expect(DurationUtils.isDurationFormula('SUM(Sessions)', template), isFalse);
    });
  });

  group('FormulaEvaluator Duration Config Tests', () {
    test('encodes and parses durationNumerics in fieldsConfigJson', () {
      final encoded = FormulaEvaluator.encodeDurationNumericsToConfig(
        durationNumerics: {1: true, 3: true},
      );
      expect(encoded, isNotNull);

      final parsed = FormulaEvaluator.parseDurationNumericsFromConfig(encoded);
      expect(parsed[1], isTrue);
      expect(parsed[2], isNull);
      expect(parsed[3], isTrue);
    });
  });

  group('DisplayFormatHelper Duration Formatting', () {
    test('formats duration numeric slots in h:mm without unit suffix', () {
      final configJson = FormulaEvaluator.encodeDurationNumericsToConfig(
        durationNumerics: {1: true},
      );
      final template = Template(
        id: 't1',
        name: 'Workout',
        templateType: 'standard',
        allowsSelfGrouping: false,
        icon: '🏃',
        colorSeed: 0xFF4FA8F7,
        isPinnedToDashboard: false,
        numeric1Label: 'Duration',
        numeric2Label: 'Calories',
        unit2Label: 'kcal',
        fieldsConfigJson: configJson,
      );
      final now = DateTime.now();
      final log = Log(
        id: 'l1',
        templateId: 't1',
        logTime: now,
        numeric1: 90.0,
        numeric2: 450.0,
        createdAt: now,
        updatedAt: now,
      );

      final formatted = DisplayFormatHelper.formatLogValue(
        log: log,
        template: template,
      );
      expect(formatted, '1:30 • 450 kcal');
    });
  });

  group('DurationTimerCard Widget Tests', () {
    testWidgets('starts paused, supports Start/Pause/Reset and Resume from initialMinutes', (tester) async {
      int latestMinutes = -1;
      final controller = DurationTimerController();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: DurationTimerCard(
              fieldLabel: 'Focus Time',
              accentColor: Colors.teal,
              initialMinutes: 90,
              controller: controller,
              onFlooredMinutesChanged: (m) => latestMinutes = m,
            ),
          ),
        ),
      );

      expect(find.text('Focus Time'), findsOneWidget);
      expect(find.text('01:30:00'), findsOneWidget);
      expect(find.text('Paused'), findsOneWidget);
      expect(find.text('Resume'), findsOneWidget);
      expect(controller.isRunning, isFalse);

      await tester.tap(find.byKey(const Key('duration_timer_start_button')));
      await tester.pump();
      expect(controller.isRunning, isTrue);
      expect(find.text('Running'), findsOneWidget);
      expect(find.text('Pause'), findsOneWidget);

      await tester.tap(find.byKey(const Key('duration_timer_pause_button')));
      await tester.pump();
      expect(controller.isRunning, isFalse);
      expect(find.text('Paused'), findsOneWidget);

      await tester.tap(find.byKey(const Key('duration_timer_reset_button')));
      await tester.pump();
      expect(find.text('00:00:00'), findsOneWidget);
      expect(find.text('Ready'), findsOneWidget);
      expect(find.text('Start'), findsOneWidget);
      expect(latestMinutes, 0);
    });
  });
}

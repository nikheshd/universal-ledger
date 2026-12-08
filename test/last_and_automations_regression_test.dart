import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_event.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/services/import/compact_import_export_service.dart';
import 'package:universal_ledger/services/import/log_import_models.dart';
import 'package:universal_ledger/utils/formula_evaluator.dart';

void main() {
  group('LAST() and Automations Regression Tests', () {
    late AppDatabase db;
    late LogsBloc logsBloc;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      logsBloc = LogsBloc(database: db);
    });

    tearDown(() async {
      await logsBloc.close();
      await db.close();
    });

    test('Editing an earlier log recalculates subsequent logs with LAST() formula', () async {
      final config = jsonEncode({
        'numeric2Formula': 'num1 - LAST(num1)',
        'editable': {'numeric2': false},
      });
      await db.into(db.templates).insert(
            TemplatesCompanion.insert(
              id: const Value('tpl-odo'),
              name: 'Odo',
              numeric1Label: const Value('Odometer'),
              numeric2Label: const Value('Trip'),
              fieldsConfigJson: Value(config),
            ),
          );

      final t1 = DateTime(2026, 1, 1, 10, 0);
      final t2 = DateTime(2026, 1, 2, 10, 0);

      await db.into(db.logs).insert(
            LogsCompanion.insert(
              id: const Value('l1'),
              templateId: 'tpl-odo',
              logTime: t1,
              numeric1: const Value(100),
              numeric2: const Value(100),
            ),
          );
      await db.into(db.logs).insert(
            LogsCompanion.insert(
              id: const Value('l2'),
              templateId: 'tpl-odo',
              logTime: t2,
              numeric1: const Value(160),
              numeric2: const Value(60),
            ),
          );

      // Edit l1 odometer from 100 -> 125
      logsBloc.add(
        UpdateLogRequested(
          id: 'l1',
          templateId: 'tpl-odo',
          logTime: t1,
          numeric1: 125,
          numeric2: 125,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));

      final updatedL2 = await (db.select(db.logs)..where((l) => l.id.equals('l2'))).getSingle();
      expect(updatedL2.numeric2, 35.0);
    });

    test('CompactImportExportService uses modified earlier log in batch rather than stale DB row for LAST()', () async {
      final config = jsonEncode({
        'numeric2Formula': 'num1 - LAST(num1)',
        'editable': {'numeric2': false},
      });
      final tpl = Template(
        id: 'tpl-odo',
        name: 'Odo',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        numeric1Label: 'Odometer',
        numeric2Label: 'Trip',
        fieldsConfigJson: config,
      );
      await db.into(db.templates).insert(
            TemplatesCompanion.insert(
              id: Value(tpl.id),
              name: tpl.name,
              numeric1Label: Value(tpl.numeric1Label),
              numeric2Label: Value(tpl.numeric2Label),
              fieldsConfigJson: Value(tpl.fieldsConfigJson),
            ),
          );

      final t1 = DateTime(2026, 1, 1, 10, 0);
      final t2 = DateTime(2026, 1, 2, 10, 0);
      final l1 = Log(
        id: 'l1',
        templateId: 'tpl-odo',
        logTime: t1,
        createdAt: t1,
        updatedAt: t1,
        numeric1: 100,
        numeric2: 100,
      );
      final l2 = Log(
        id: 'l2',
        templateId: 'tpl-odo',
        logTime: t2,
        createdAt: t2,
        updatedAt: t2,
        numeric1: 150,
        numeric2: 50,
      );

      final exported = CompactImportExportService.exportLogsToCompressedString(
        template: tpl,
        logs: [l1, l2],
      );
      // Modify l1's Odometer from 100 -> 120 in the exported text
      final modifiedPayload = exported.replaceFirst('|100|', '|120|');

      final validation = CompactImportExportService.parseCompressedFormat(
        rawText: modifiedPayload,
        template: tpl,
        existingLogs: [l1, l2],
        availableTemplates: [tpl],
      );

      expect(validation.isValid, isTrue);
      final stagedL2 = validation.stagedLogs.firstWhere((c) => c.existingLogId == 'l2');
      // 150 - 120 = 30 (NOT 150 - 100 = 50 from stale DB row)
      expect(stagedL2.numeric2, 30.0);
    });

    test('BatchImportLogsRequested executes Fuel automation on create and updates linked child on edit', () async {
      final fuelConfig = jsonEncode({
        'automations': [
          {
            'id': 'auto_fuel',
            'name': 'Fuel',
            'targetTemplateId': 'tpl-finance',
            'tags': ['Fuel'],
            'numericFormulas': {'1': '[Amount paid]'},
            'isEnabled': true,
          }
        ],
      });

      await db.into(db.templates).insert(
            TemplatesCompanion.insert(
              id: const Value('tpl-finance'),
              name: 'Finance',
              numeric1Label: const Value('Amount'),
            ),
          );
      await db.into(db.templates).insert(
            TemplatesCompanion.insert(
              id: const Value('tpl-fuel'),
              name: 'Fuel',
              numeric4Label: const Value('Amount paid'),
              fieldsConfigJson: Value(fuelConfig),
            ),
          );

      final t1 = DateTime(2026, 2, 1, 9, 0);
      logsBloc.add(
        BatchImportLogsRequested(
          templateId: 'tpl-fuel',
          candidates: [
            LogImportCandidate(
              id: 'cand-1',
              templateId: 'tpl-fuel',
              logTime: t1,
              numeric4: 500,
              tags: const ['Refuel'],
            ),
          ],
          newTags: const [],
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 120));

      final fuelLogs = await (db.select(db.logs)..where((l) => l.templateId.equals('tpl-fuel'))).get();
      final finLogs = await (db.select(db.logs)..where((l) => l.templateId.equals('tpl-finance'))).get();
      expect(fuelLogs, hasLength(1));
      expect(finLogs, hasLength(1));
      expect(finLogs.first.numeric1, 500.0);
      expect(finLogs.first.parentLogId, fuelLogs.first.id);
      expect(finLogs.first.tag1, 'Fuel');

      // Now import-modify the existing Fuel log's Amount paid to 650 without listing the Finance child
      logsBloc.add(
        BatchImportLogsRequested(
          templateId: 'tpl-fuel',
          candidates: [
            LogImportCandidate(
              id: 'cand-edit-1',
              existingLogId: fuelLogs.first.id,
              templateId: 'tpl-fuel',
              logTime: t1,
              numeric4: 650,
              tags: const ['Refuel'],
            ),
          ],
          newTags: const [],
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 120));

      final finLogsAfter = await (db.select(db.logs)..where((l) => l.templateId.equals('tpl-finance'))).get();
      // Still 1 linked Finance child (no duplicate, not unlinked), updated to 650
      expect(finLogsAfter, hasLength(1));
      expect(finLogsAfter.first.numeric1, 650.0);
      expect(finLogsAfter.first.parentLogId, fuelLogs.first.id);
    });

    test('FormulaEvaluator.evaluateAutomationRuleNumerics supports LAST() with previousLogs', () {
      final rule = FormulaEvaluator.parseAutomationsFromConfig(
        jsonEncode({
          'automations': [
            {
              'id': 'a1',
              'name': 'Delta',
              'targetTemplateId': 't2',
              'tags': [],
              'numericFormulas': {'1': 'num1 - LAST(num1)'},
              'isEnabled': true,
            }
          ],
        }),
      ).single;

      final prev = Log(
        id: 'p1',
        templateId: 't1',
        logTime: DateTime(2026, 1, 1),
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
        numeric1: 40,
      );

      final out = FormulaEvaluator.evaluateAutomationRuleNumerics(
        rule: rule,
        parentNumerics: {1: 55},
        parentLabels: {1: 'Reading'},
        previousLogs: [prev],
      );
      expect(out[1], 15.0);
    });

    test('CompactImportExportService parses both editable-only and full positional Fuel rows', () {
      final fuelConfig = jsonEncode({
        'numeric3Formula': 'num1 / num2',
        'numeric5Formula': 'num4 / num2',
        'numeric6Formula': 'num4 / num1',
        'editable': {'numeric3': false, 'numeric5': false, 'numeric6': false},
      });
      final fuelTpl = Template(
        id: 'tpl-fuel',
        name: 'Fuel',
        templateType: 'standard',
        allowsSelfGrouping: false,
        isPinnedToDashboard: false,
        numeric1Label: 'Distance',
        numeric2Label: 'Fuel',
        numeric3Label: 'kmpl',
        numeric4Label: 'Amount paid',
        numeric5Label: 'Cost per litre',
        numeric6Label: 'Cost per km',
        fieldsConfigJson: fuelConfig,
      );

      const raw = '''
# Category: Fuel
2026-12-01|Refuel A|250|10|1050|Refuel|Shell
2026-12-02|Refuel B|200|10|1000||HPCL
2026-12-03|Refuel C|300|15||1500|||Highway|BP
''';

      final res = CompactImportExportService.parseCompressedFormat(
        rawText: raw,
        template: fuelTpl,
        availableTemplates: [fuelTpl],
      );
      expect(res.isValid, isTrue);
      expect(res.stagedLogs, hasLength(3));

      // Row 1: editable-only with tags & notes
      final r1 = res.stagedLogs[0];
      expect(r1.numeric1, 250.0);
      expect(r1.numeric2, 10.0);
      expect(r1.numeric4, 1050.0);
      expect(r1.numeric3, 25.0);
      expect(r1.numeric5, 105.0);
      expect(r1.numeric6, 4.2);
      expect(r1.tags, contains('Refuel'));
      expect(r1.notes, 'Shell');

      // Row 2: editable-only with empty tags & notes
      final r2 = res.stagedLogs[1];
      expect(r2.numeric1, 200.0);
      expect(r2.numeric2, 10.0);
      expect(r2.numeric4, 1000.0);
      expect(r2.numeric3, 20.0);
      expect(r2.notes, 'HPCL');

      // Row 3: full positional with blank || non-editable slots
      final r3 = res.stagedLogs[2];
      expect(r3.numeric1, 300.0);
      expect(r3.numeric2, 15.0);
      expect(r3.numeric4, 1500.0);
      expect(r3.numeric3, 20.0);
      expect(r3.numeric5, 100.0);
      expect(r3.numeric6, 5.0);
      expect(r3.tags, contains('Highway'));
      expect(r3.notes, 'BP');
    });
  });
}

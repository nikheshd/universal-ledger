import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/models/custom_dashboard_models.dart';
import 'package:universal_ledger/models/default_templates.dart';
import 'package:universal_ledger/services/category_order_service.dart';
import 'package:universal_ledger/services/custom_dashboard_service.dart';
import 'package:universal_ledger/services/home_layout_service.dart';
import 'package:universal_ledger/services/logging/app_logger.dart';
import 'package:universal_ledger/utils/formula_evaluator.dart';

import 'templates_event.dart';
import 'templates_state.dart';

/// The BLoC responsible for fetching and creating Templates (The Rulebook).
class TemplatesBloc extends Bloc<TemplatesEvent, TemplatesState> {
  final AppDatabase _database;

  TemplatesBloc({required AppDatabase database})
      // ignore: prefer_initializing_formals
      : _database = database,
        super(const TemplatesState()) {
    on<LoadTemplatesRequested>(_onLoadTemplatesRequested);
    on<SaveTemplateRequested>(_onSaveTemplateRequested);
    on<UpdateTemplateRequested>(_onUpdateTemplateRequested);
    on<DeleteTemplateRequested>(_onDeleteTemplateRequested);
    on<SaveDefaultPresetsRequested>(_onSaveDefaultPresetsRequested);
  }

  /// Handles querying all templates from the database, ordered alphabetically by name.
  Future<void> _onLoadTemplatesRequested(
    LoadTemplatesRequested event,
    Emitter<TemplatesState> emit,
  ) async {
    emit(state.copyWith(status: TemplatesStatus.loading));
    try {
      final templates = await (_database.select(_database.templates)
            ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
          .get();

      emit(state.copyWith(status: TemplatesStatus.success, templates: templates));
    } catch (e, st) {
      AppLogger.error('TemplatesBloc', 'Operation failed', e, st);
      emit(state.copyWith(status: TemplatesStatus.failure, error: e.toString()));
    }
  }

  /// Handles creating and persisting a new template entity into the database.
  Future<void> _onSaveTemplateRequested(
    SaveTemplateRequested event,
    Emitter<TemplatesState> emit,
  ) async {
    final trimmedName = event.name.trim();
    if (trimmedName.isEmpty) {
      emit(state.copyWith(status: TemplatesStatus.failure, error: 'Category name is required.'));
      return;
    }

    try {
      final existingTemplates = await _database.select(_database.templates).get();
      if (existingTemplates.any((t) => t.name.trim().toLowerCase() == trimmedName.toLowerCase())) {
        emit(state.copyWith(
          status: TemplatesStatus.failure,
          error: 'A category named "$trimmedName" already exists.',
        ));
        return;
      }

      emit(state.copyWith(status: TemplatesStatus.loading));
      final templateId = const Uuid().v4();
      await _database.into(_database.templates).insert(
        TemplatesCompanion.insert(
          id: Value(templateId),
          name: event.name,
          description: Value(event.description),
          templateType: Value(event.templateType),
          allowsSelfGrouping: Value(event.allowsSelfGrouping),
          icon: Value(event.icon),
          colorSeed: Value(event.colorSeed),
          numeric1Label: Value(event.numeric1Label),
          unit1Label: Value(event.unit1Label),
          numeric2Label: Value(event.numeric2Label),
          unit2Label: Value(event.unit2Label),
          numeric3Label: Value(event.numeric3Label),
          unit3Label: Value(event.unit3Label),
          numeric4Label: Value(event.numeric4Label),
          unit4Label: Value(event.unit4Label),
          numeric5Label: Value(event.numeric5Label),
          unit5Label: Value(event.unit5Label),
          numeric6Label: Value(event.numeric6Label),
          unit6Label: Value(event.unit6Label),
          numeric7Label: Value(event.numeric7Label),
          unit7Label: Value(event.unit7Label),
          numeric8Label: Value(event.numeric8Label),
          unit8Label: Value(event.unit8Label),
          numeric9Label: Value(event.numeric9Label),
          unit9Label: Value(event.unit9Label),
          numeric10Label: Value(event.numeric10Label),
          unit10Label: Value(event.unit10Label),
          fieldsConfigJson: Value(event.fieldsConfigJson),
          displayFormat: Value(event.displayFormat),
          isPinnedToDashboard: Value(event.isPinnedToDashboard),
        ),
      );

      if (event.initialTags != null && event.initialTags!.isNotEmpty) {
        for (final tag in event.initialTags!) {
          await _database.into(_database.tags).insert(
            tag.copyWith(templateId: Value(templateId)),
          );
        }
      }

      // Re-fetch all templates after insertion to update the UI
      final templates = await (_database.select(_database.templates)
            ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
          .get();

      final isDefaultPresetName = DefaultTemplatePreset.presets.any(
        (p) => p.name.trim().toLowerCase() == trimmedName.toLowerCase(),
      );
      if (isDefaultPresetName) {
        await _seedGoalsAndDashboardsForAddedPresets(
          addedTemplateIds: {templateId},
          allTemplates: templates,
        );
      }

      emit(state.copyWith(status: TemplatesStatus.success, templates: templates));
    } catch (e, st) {
      AppLogger.error('TemplatesBloc', 'Operation failed', e, st);
      emit(state.copyWith(status: TemplatesStatus.failure, error: e.toString()));
    }
  }

  /// Handles updating an existing template's configuration and fields in the database.
  Future<void> _onUpdateTemplateRequested(
    UpdateTemplateRequested event,
    Emitter<TemplatesState> emit,
  ) async {
    final trimmedName = event.name.trim();
    if (trimmedName.isEmpty) {
      emit(state.copyWith(status: TemplatesStatus.failure, error: 'Category name is required.'));
      return;
    }

    try {
      final existingTemplates = await _database.select(_database.templates).get();
      if (existingTemplates.any((t) => t.id != event.id && t.name.trim().toLowerCase() == trimmedName.toLowerCase())) {
        emit(state.copyWith(
          status: TemplatesStatus.failure,
          error: 'A category named "$trimmedName" already exists.',
        ));
        return;
      }

      emit(state.copyWith(status: TemplatesStatus.loading));
      await (_database.update(_database.templates)
            ..where((t) => t.id.equals(event.id)))
          .write(
        TemplatesCompanion(
          name: Value(event.name),
          description: Value(event.description),
          templateType: Value(event.templateType),
          allowsSelfGrouping: Value(event.allowsSelfGrouping),
          icon: Value(event.icon),
          colorSeed: Value(event.colorSeed),
          numeric1Label: Value(event.numeric1Label),
          unit1Label: Value(event.unit1Label),
          numeric2Label: Value(event.numeric2Label),
          unit2Label: Value(event.unit2Label),
          numeric3Label: Value(event.numeric3Label),
          unit3Label: Value(event.unit3Label),
          numeric4Label: Value(event.numeric4Label),
          unit4Label: Value(event.unit4Label),
          numeric5Label: Value(event.numeric5Label),
          unit5Label: Value(event.unit5Label),
          numeric6Label: Value(event.numeric6Label),
          unit6Label: Value(event.unit6Label),
          numeric7Label: Value(event.numeric7Label),
          unit7Label: Value(event.unit7Label),
          numeric8Label: Value(event.numeric8Label),
          unit8Label: Value(event.unit8Label),
          numeric9Label: Value(event.numeric9Label),
          unit9Label: Value(event.unit9Label),
          numeric10Label: Value(event.numeric10Label),
          unit10Label: Value(event.unit10Label),
          fieldsConfigJson: Value(event.fieldsConfigJson),
          displayFormat: Value(event.displayFormat),
          isPinnedToDashboard: Value(event.isPinnedToDashboard),
        ),
      );

      final templates = await (_database.select(_database.templates)
            ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
          .get();

      emit(state.copyWith(status: TemplatesStatus.success, templates: templates));
    } catch (e, st) {
      AppLogger.error('TemplatesBloc', 'Operation failed', e, st);
      emit(state.copyWith(status: TemplatesStatus.failure, error: e.toString()));
    }
  }

  /// Handles deleting a template and cascade-deleting its associated records, while detaching child logs of other categories.
  Future<void> _onDeleteTemplateRequested(
    DeleteTemplateRequested event,
    Emitter<TemplatesState> emit,
  ) async {
    emit(state.copyWith(status: TemplatesStatus.loading));

    try {
      await _database.transaction(() async {
        // Clear all category records while detaching child logs of other categories
        await _database.clearTemplateRecords(event.id);

        // Delete tags of this category
        await (_database.delete(_database.tags)
              ..where((t) => t.templateId.equals(event.id)))
            .go();

        // Delete the template itself
        await (_database.delete(_database.templates)
              ..where((t) => t.id.equals(event.id)))
            .go();
      });

      final templates = await (_database.select(_database.templates)
            ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
          .get();

      emit(state.copyWith(status: TemplatesStatus.success, templates: templates));
    } catch (e, st) {
      AppLogger.error('TemplatesBloc', 'Operation failed', e, st);
      emit(state.copyWith(status: TemplatesStatus.failure, error: e.toString()));
    }
  }

  /// Handles batch inserting one or more default template presets alongside their starter tags.
  Future<void> _onSaveDefaultPresetsRequested(
    SaveDefaultPresetsRequested event,
    Emitter<TemplatesState> emit,
  ) async {
    if (event.presets.isEmpty) return;

    emit(state.copyWith(status: TemplatesStatus.loading));
    try {
      final existingTemplates = await _database.select(_database.templates).get();
      final existingNames = existingTemplates.map((t) => t.name.trim().toLowerCase()).toSet();
      final savedTemplateIds = <String>[];

      for (final preset in event.presets) {
        if (existingNames.contains(preset.name.trim().toLowerCase())) {
          continue;
        }

        final templateId = preset.id.isNotEmpty ? preset.id : const Uuid().v4();
        final fieldsConfigJson = preset.fieldsConfigJson ??
            (preset.formulas != null && preset.formulas!.isNotEmpty
                ? FormulaEvaluator.encodeFormulasToConfig(formulas: preset.formulas!)
                : null);

        await _database.into(_database.templates).insert(
          TemplatesCompanion.insert(
            id: Value(templateId),
            name: preset.name,
            description: Value(preset.description),
            templateType: Value(preset.templateType),
            allowsSelfGrouping: Value(preset.allowsSelfGrouping),
            icon: Value(preset.icon),
            colorSeed: Value(preset.colorSeed),
            numeric1Label: Value(preset.numeric1Label),
            unit1Label: Value(preset.unit1Label),
            numeric2Label: Value(preset.numeric2Label),
            unit2Label: Value(preset.unit2Label),
            numeric3Label: Value(preset.numeric3Label),
            unit3Label: Value(preset.unit3Label),
            numeric4Label: Value(preset.numeric4Label),
            unit4Label: Value(preset.unit4Label),
            numeric5Label: Value(preset.numeric5Label),
            unit5Label: Value(preset.unit5Label),
            numeric6Label: Value(preset.numeric6Label),
            unit6Label: Value(preset.unit6Label),
            numeric7Label: Value(preset.numeric7Label),
            unit7Label: Value(preset.unit7Label),
            numeric8Label: Value(preset.numeric8Label),
            unit8Label: Value(preset.unit8Label),
            numeric9Label: Value(preset.numeric9Label),
            unit9Label: Value(preset.unit9Label),
            numeric10Label: Value(preset.numeric10Label),
            unit10Label: Value(preset.unit10Label),
            fieldsConfigJson: Value(fieldsConfigJson),
            displayFormat: Value(preset.displayFormat),
            isPinnedToDashboard: const Value(false),
          ),
        );

        savedTemplateIds.add(templateId);

        for (final tag in preset.defaultTags) {
          await _database.into(_database.tags).insert(
            TagsCompanion.insert(
              templateId: templateId,
              name: tag.name,
              icon: Value(tag.icon),
            ),
          );
        }
      }

      // If category order is empty, initialize it with the order of saved presets
      final currentOrder = await CategoryOrderService.loadOrder();
      if (currentOrder.isEmpty && savedTemplateIds.isNotEmpty) {
        await CategoryOrderService.saveOrder(savedTemplateIds);
      }

      final templates = await (_database.select(_database.templates)
            ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
          .get();

      if (savedTemplateIds.isNotEmpty) {
        await _seedGoalsAndDashboardsForAddedPresets(
          addedTemplateIds: savedTemplateIds.toSet(),
          allTemplates: templates,
        );
      }

      emit(state.copyWith(status: TemplatesStatus.success, templates: templates));
    } catch (e, st) {
      AppLogger.error('TemplatesBloc', 'Operation failed', e, st);
      emit(state.copyWith(status: TemplatesStatus.failure, error: e.toString()));
    }
  }

  /// Creates starter goals and pins starter custom dashboards to Home when their
  /// backing default categories are added (either via onboarding or CreateTemplateScreen).
  Future<void> _seedGoalsAndDashboardsForAddedPresets({
    required Set<String> addedTemplateIds,
    required List<Template> allTemplates,
  }) async {
    // Map each DefaultTemplatePreset.id to the actual DB Template.id (matching by ID or name),
    // so presets created via CreateTemplateScreen with a fresh UUID still resolve cleanly.
    final presetIdToActualId = <String, String>{};
    final addedPresetIds = <String>{};
    for (final preset in DefaultTemplatePreset.presets) {
      final presetNameLower = preset.name.trim().toLowerCase();
      final match = allTemplates
          .where((t) => t.id == preset.id || t.name.trim().toLowerCase() == presetNameLower)
          .cast<Template?>()
          .firstOrNull;
      if (match != null) {
        presetIdToActualId[preset.id] = match.id;
        if (addedTemplateIds.contains(match.id)) {
          addedPresetIds.add(preset.id);
        }
      }
    }
    if (addedPresetIds.isEmpty) return;

    // 1. Seed starter goals for newly added categories
    final existingGoals = await _database.select(_database.goals).get();
    final now = DateTime.now();
    for (final goalPreset in DefaultGoalPreset.presets) {
      if (!addedPresetIds.contains(goalPreset.categoryId)) continue;
      final actualCategoryId = presetIdToActualId[goalPreset.categoryId];
      if (actualCategoryId == null) continue;

      final alreadyExists = existingGoals.any(
        (g) =>
            g.templateId == actualCategoryId &&
            g.title.trim().toLowerCase() == goalPreset.title.trim().toLowerCase(),
      );
      if (alreadyExists) continue;

      final primaryMetric = goalPreset.metrics.isNotEmpty ? goalPreset.metrics.first : null;
      final metricsJson = DefaultCustomDashboardPreset.encodeMetricsJson(goalPreset.metrics);
      final metricsTargetsMap = <String, dynamic>{
        for (final m in goalPreset.metrics)
          m.id: {
            if (m.targetValue != null) 'targetValue': m.targetValue,
            if (m.minTarget != null) 'minTarget': m.minTarget,
            if (m.maxTarget != null) 'maxTarget': m.maxTarget,
          },
      };

      await _database.createGoalWithInitialVersion(
        goalCompanion: GoalsCompanion.insert(
          templateId: actualCategoryId,
          title: goalPreset.title,
          notes: Value(goalPreset.description),
          goalType: Value(goalPreset.goalType),
          targetCondition: Value(goalPreset.targetCondition),
          frequency: Value(goalPreset.goalType == 'milestone' ? null : goalPreset.frequency),
          formula: primaryMetric?.formula ?? 'COUNT',
          metricsJson: Value(metricsJson),
          tagFilterMode: Value(goalPreset.tagFilterMode),
          tagFiltersJson: Value(
            goalPreset.tagFilters.isNotEmpty ? jsonEncode(goalPreset.tagFilters) : null,
          ),
          customStartOfWeek: Value(goalPreset.customStartOfWeek),
        ),
        versionCompanion: GoalVersionsCompanion.insert(
          goalId: '',
          effectiveFrom: DateTime(now.year, now.month, now.day),
          targetValue: Value(primaryMetric?.targetValue),
          minTarget: Value(primaryMetric?.minTarget),
          maxTarget: Value(primaryMetric?.maxTarget),
          metricsTargetsJson: Value(jsonEncode(metricsTargetsMap)),
        ),
      );
    }

    // 2. Seed custom dashboards and pin them to Home tab when backing categories exist
    try {
      await CustomDashboardService.loadDashboards();
      await HomeLayoutService.loadLayout();
      for (final dashPreset in DefaultCustomDashboardPreset.presets) {
        final hasNewlyAddedDep = dashPreset.templateIds.any(addedPresetIds.contains);
        final hasAllDeps = dashPreset.templateIds.every(presetIdToActualId.containsKey);
        if (!hasNewlyAddedDep || !hasAllDeps) continue;

        final actualTemplateIds = dashPreset.templateIds
            .map((pid) => presetIdToActualId[pid]!)
            .toList();
        final existing = CustomDashboardService.findById(dashPreset.id);
        final CustomDashboardConfig config;
        if (existing != null) {
          config = existing.copyWith(
            templateId: actualTemplateIds.length == 1 ? actualTemplateIds.first : null,
            clearTemplateId: actualTemplateIds.length != 1,
            templateIds: actualTemplateIds,
          );
          await CustomDashboardService.updateDashboard(config);
        } else {
          config = await CustomDashboardService.addDashboard(
            dashPreset.toConfig().copyWith(
                  templateId: actualTemplateIds.length == 1 ? actualTemplateIds.first : null,
                  clearTemplateId: actualTemplateIds.length != 1,
                  templateIds: actualTemplateIds,
                ),
          );
        }
        await HomeLayoutService.addCustomDashboardSection(
          config.id,
          title: config.title,
          colSpan: dashPreset.colSpan,
        );
      }
    } catch (e) {
      AppLogger.warn('TemplatesBloc', 'Skipped custom dashboard pinning', e);
    }
  }
}

import 'package:drift/drift.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/models/default_templates.dart';
import 'package:universal_ledger/services/category_order_service.dart';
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
    on<ResyncDefaultPresetsRequested>(_onResyncDefaultPresetsRequested);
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

      emit(state.copyWith(status: TemplatesStatus.success, templates: templates));
    } catch (e, st) {
      AppLogger.error('TemplatesBloc', 'Operation failed', e, st);
      emit(state.copyWith(status: TemplatesStatus.failure, error: e.toString()));
    }
  }

  Future<void> _onResyncDefaultPresetsRequested(
    ResyncDefaultPresetsRequested event,
    Emitter<TemplatesState> emit,
  ) async {
    emit(state.copyWith(status: TemplatesStatus.loading));
    try {
      final existingTemplates = await _database.select(_database.templates).get();
      final existingTags = await _database.select(_database.tags).get();
      final savedTemplateIds = <String>[];

      for (final preset in DefaultTemplatePreset.presets) {
        final existingIndex = existingTemplates.indexWhere(
          (t) => t.id == preset.id || t.name.trim().toLowerCase() == preset.name.trim().toLowerCase(),
        );

        final fieldsConfigJson = preset.fieldsConfigJson ??
            (preset.formulas != null && preset.formulas!.isNotEmpty
                ? FormulaEvaluator.encodeFormulasToConfig(formulas: preset.formulas!)
                : null);

        String templateId;

        if (existingIndex != -1) {
          final existing = existingTemplates[existingIndex];
          templateId = existing.id;
          // Update existing category with default fields, descriptions, display format, and config
          await (_database.update(_database.templates)..where((t) => t.id.equals(existing.id))).write(
            TemplatesCompanion(
              name: Value(preset.name),
              description: Value(preset.description),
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
            ),
          );
        } else {
          // Insert new preset
          templateId = preset.id.isNotEmpty ? preset.id : const Uuid().v4();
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
        }

        savedTemplateIds.add(templateId);

        // Add any missing default tags
        for (final tag in preset.defaultTags) {
          final exists = existingTags.any(
            (t) => t.templateId == templateId && t.name.trim().toLowerCase() == tag.name.trim().toLowerCase(),
          );
          if (!exists) {
            await _database.into(_database.tags).insert(
              TagsCompanion.insert(
                id: Value(const Uuid().v4()),
                templateId: templateId,
                name: tag.name,
                icon: Value(tag.icon),
              ),
            );
          }
        }
      }

      // If category order is empty, initialize it
      final currentOrder = await CategoryOrderService.loadOrder();
      if (currentOrder.isEmpty && savedTemplateIds.isNotEmpty) {
        await CategoryOrderService.saveOrder(savedTemplateIds);
      }

      final templates = await (_database.select(_database.templates)
            ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
          .get();

      emit(state.copyWith(status: TemplatesStatus.success, templates: templates));
    } catch (e, st) {
      AppLogger.error('TemplatesBloc', 'Operation failed', e, st);
      emit(state.copyWith(status: TemplatesStatus.failure, error: e.toString()));
    }
  }
}

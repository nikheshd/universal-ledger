import 'package:drift/drift.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import 'package:universal_ledger/database/database.dart';

import 'templates_event.dart';
import 'templates_state.dart';

/// The BLoC responsible for fetching and creating Templates (The Rulebook).
class TemplatesBloc extends Bloc<TemplatesEvent, TemplatesState> {
  final AppDatabase _database;

  TemplatesBloc({required this._database})
      : super(const TemplatesState()) {
    on<LoadTemplatesRequested>(_onLoadTemplatesRequested);
    on<SaveTemplateRequested>(_onSaveTemplateRequested);
    on<UpdateTemplateRequested>(_onUpdateTemplateRequested);
    on<DeleteTemplateRequested>(_onDeleteTemplateRequested);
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
    } catch (e) {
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
    } catch (e) {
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
          fieldsConfigJson: Value(event.fieldsConfigJson),
          displayFormat: Value(event.displayFormat),
          isPinnedToDashboard: Value(event.isPinnedToDashboard),
        ),
      );

      final templates = await (_database.select(_database.templates)
            ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
          .get();

      emit(state.copyWith(status: TemplatesStatus.success, templates: templates));
    } catch (e) {
      emit(state.copyWith(status: TemplatesStatus.failure, error: e.toString()));
    }
  }

  /// Handles deleting a template and cascade-deleting its associated tags and logs in a transaction.
  Future<void> _onDeleteTemplateRequested(
    DeleteTemplateRequested event,
    Emitter<TemplatesState> emit,
  ) async {
    emit(state.copyWith(status: TemplatesStatus.loading));

    try {
      await _database.transaction(() async {
        await (_database.delete(_database.tags)
              ..where((t) => t.templateId.equals(event.id)))
            .go();
        await (_database.delete(_database.logs)
              ..where((l) => l.templateId.equals(event.id)))
            .go();
        await (_database.delete(_database.templates)
              ..where((t) => t.id.equals(event.id)))
            .go();
      });

      final templates = await (_database.select(_database.templates)
            ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
          .get();

      emit(state.copyWith(status: TemplatesStatus.success, templates: templates));
    } catch (e) {
      emit(state.copyWith(status: TemplatesStatus.failure, error: e.toString()));
    }
  }
}

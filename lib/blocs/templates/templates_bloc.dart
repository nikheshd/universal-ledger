import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:drift/drift.dart';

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

  Future<void> _onSaveTemplateRequested(
    SaveTemplateRequested event,
    Emitter<TemplatesState> emit,
  ) async {
    emit(state.copyWith(status: TemplatesStatus.loading));

    try {
      await _database.into(_database.templates).insert(
        TemplatesCompanion.insert(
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
          fieldsConfigJson: Value(event.fieldsConfigJson),
          displayFormat: Value(event.displayFormat),
          isPinnedToDashboard: Value(event.isPinnedToDashboard),
        ),
      );

      // Re-fetch all templates after insertion to update the UI
      final templates = await (_database.select(_database.templates)
            ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
          .get();

      emit(state.copyWith(status: TemplatesStatus.success, templates: templates));
    } catch (e) {
      emit(state.copyWith(status: TemplatesStatus.failure, error: e.toString()));
    }
  }

  Future<void> _onUpdateTemplateRequested(
    UpdateTemplateRequested event,
    Emitter<TemplatesState> emit,
  ) async {
    emit(state.copyWith(status: TemplatesStatus.loading));

    try {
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

  Future<void> _onDeleteTemplateRequested(
    DeleteTemplateRequested event,
    Emitter<TemplatesState> emit,
  ) async {
    emit(state.copyWith(status: TemplatesStatus.loading));

    try {
      // NOTE: Consider handling cascading deletes for logs if required later.
      // For now, just delete the template.
      await (_database.delete(_database.templates)
            ..where((t) => t.id.equals(event.id)))
          .go();

      final templates = await (_database.select(_database.templates)
            ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
          .get();

      emit(state.copyWith(status: TemplatesStatus.success, templates: templates));
    } catch (e) {
      emit(state.copyWith(status: TemplatesStatus.failure, error: e.toString()));
    }
  }
}

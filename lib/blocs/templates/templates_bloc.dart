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
          templateType: Value(event.templateType),
          icon: Value(event.icon),
          colorSeed: Value(event.colorSeed),
          fieldsConfigJson: Value(event.fieldsConfigJson),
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
}

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:drift/drift.dart';

import 'weight_event.dart';
import 'weight_state.dart';

/// The BLoC responsible for handling the business logic of saving a weight log.
class WeightBloc extends Bloc<WeightEvent, WeightState> {
  final AppDatabase _database;

  WeightBloc({required AppDatabase database}) 
      : _database = database,
        super(WeightInitial()) {
    on<SaveWeightRequested>(_onSaveWeightRequested);
  }

  /// Processes the [SaveWeightRequested] event by mapping the incoming UI data 
  /// to the generic wide-table columns defined in our schema rules.
  Future<void> _onSaveWeightRequested(
    SaveWeightRequested event,
    Emitter<WeightState> emit,
  ) async {
    emit(WeightSaving());

    try {
      // Step 1: Look up the "Weight" template we inserted automatically during database creation.
      final template = await (_database.select(_database.templates)
            ..where((t) => t.name.equals('Weight'))
            ..limit(1))
          .getSingleOrNull();

      if (template == null) {
        emit(const WeightFailure('Could not find the initial Weight template in the rulebook.'));
        return;
      }

      // Step 2: Insert the log using the generic wide-table payload.
      // Based on our dogfooding rules: numeric1 = Weight, string1 = Notes.
      await _database.into(_database.logs).insert(
        LogsCompanion.insert(
          templateId: template.id,
          logTime: event.logTime ?? DateTime.now(), // When the weight log occurred from the user's perspective
          numeric1: Value(event.weight),
          string1: Value(event.notes),
        ),
      );

      emit(WeightSuccess());
    } catch (e) {
      emit(WeightFailure(e.toString()));
    }
  }
}

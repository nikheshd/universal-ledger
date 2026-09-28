import 'package:equatable/equatable.dart';

/// The base class for all states related to the Weight form.
abstract class WeightState extends Equatable {
  const WeightState();
  
  @override
  List<Object?> get props => [];
}

/// The initial state when the form is fresh and empty.
class WeightInitial extends WeightState {}

/// The state when the app is actively writing the new log to the SQLite database.
class WeightSaving extends WeightState {}

/// The state when the weight was successfully saved, signaling the UI to reset or navigate away.
class WeightSuccess extends WeightState {}

/// The state when something went wrong during the save process, containing the error details.
class WeightFailure extends WeightState {
  final String error;

  const WeightFailure(this.error);

  @override
  List<Object?> get props => [error];
}

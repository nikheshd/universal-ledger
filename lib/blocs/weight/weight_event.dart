import 'package:equatable/equatable.dart';

/// The base class for all events related to the Weight form.
abstract class WeightEvent extends Equatable {
  const WeightEvent();

  @override
  List<Object?> get props => [];
}

/// Dispatched when the user taps the save button on the weight form.
class SaveWeightRequested extends WeightEvent {
  final double weight;
  final String? notes;
  final DateTime? logTime;

  const SaveWeightRequested({
    required this.weight,
    this.notes,
    this.logTime,
  });

  @override
  List<Object?> get props => [weight, notes, logTime];
}

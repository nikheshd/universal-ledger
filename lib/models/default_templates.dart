 import '../database/database.dart';
import '../utils/formula_evaluator.dart';

/// Model representing a default preset category that users can select to get started.
class DefaultTagPreset {
  final String name;
  final String icon;

  const DefaultTagPreset(this.name, this.icon);
}

/// Defines default starter categories (Finance, Weight, Nutrition, Mileage, Runs)
/// with pre-configured schemas, units, display formats, and starter tags.
class DefaultTemplatePreset {
  final String id;
  final String name;
  final String icon;
  final int colorSeed;
  final String description;
  final String? numeric1Label;
  final String? unit1Label;
  final String? numeric2Label;
  final String? unit2Label;
  final String? numeric3Label;
  final String? unit3Label;
  final String? numeric4Label;
  final String? unit4Label;
  final String? numeric5Label;
  final String? unit5Label;
  final Map<int, String>? formulas;
  final String displayFormat;
  final List<DefaultTagPreset> defaultTags;

  const DefaultTemplatePreset({
    required this.id,
    required this.name,
    required this.icon,
    required this.colorSeed,
    required this.description,
    this.numeric1Label,
    this.unit1Label,
    this.numeric2Label,
    this.unit2Label,
    this.numeric3Label,
    this.unit3Label,
    this.numeric4Label,
    this.unit4Label,
    this.numeric5Label,
    this.unit5Label,
    this.formulas,
    required this.displayFormat,
    this.defaultTags = const [],
  });

  /// Converts this preset into a Drift [Template] data entity for previewing or viewing.
  Template toTemplate({String? id}) {
    final fieldsConfigJson = formulas != null && formulas!.isNotEmpty
        ? FormulaEvaluator.encodeFormulasToConfig(formulas: formulas!)
        : null;

    return Template(
      id: id ?? this.id,
      name: name,
      description: description,
      templateType: 'standard',
      allowsSelfGrouping: false,
      icon: icon,
      colorSeed: colorSeed,
      isPinnedToDashboard: false,
      numeric1Label: numeric1Label,
      unit1Label: unit1Label,
      numeric2Label: numeric2Label,
      unit2Label: unit2Label,
      numeric3Label: numeric3Label,
      unit3Label: unit3Label,
      numeric4Label: numeric4Label,
      unit4Label: unit4Label,
      numeric5Label: numeric5Label,
      unit5Label: unit5Label,
      fieldsConfigJson: fieldsConfigJson,
      displayFormat: displayFormat,
    );
  }

  /// The official default starter categories available in Universal Ledger.
  static const List<DefaultTemplatePreset> presets = [
    DefaultTemplatePreset(
      id: 'finance',
      name: 'Finance',
      icon: '💰',
      colorSeed: 0xFF2E7D32, // Dark Green
      description: 'Track daily expenses, bills, income, and cashflow',
      numeric1Label: 'Amount',
      unit1Label: '₹',
      displayFormat: '[₹] [Amount]',
      defaultTags: [
        DefaultTagPreset('Food', '🍔'),
        DefaultTagPreset('Groceries', '🛒'),
        DefaultTagPreset('Transport', '🚕'),
        DefaultTagPreset('Bills', '📄'),
        DefaultTagPreset('Shopping', '🛍️'),
        DefaultTagPreset('Entertainment', '🍿'),
        DefaultTagPreset('Salary', '💵'),
      ],
    ),
    DefaultTemplatePreset(
      id: 'weight',
      name: 'Weight',
      icon: '⚖️',
      colorSeed: 0xFF009688, // Teal
      description: 'Track body weight and daily weigh-ins',
      numeric1Label: 'Weight',
      unit1Label: 'kg',
      displayFormat: '[Weight] [kg]',
      defaultTags: [
        DefaultTagPreset('Morning', '🌅'),
        DefaultTagPreset('Evening', '🌙'),
        DefaultTagPreset('Fasted', '⚡'),
        DefaultTagPreset('Post-Workout', '💪'),
      ],
    ),
    DefaultTemplatePreset(
      id: 'nutrition',
      name: 'Nutrition',
      icon: '🥗',
      colorSeed: 0xFFFF9800, // Orange
      description: 'Track calories, macros (protein, carbs, fats), and fibre',
      numeric1Label: 'Calories',
      unit1Label: 'kcal',
      numeric2Label: 'Protein',
      unit2Label: 'g',
      numeric3Label: 'Carbs',
      unit3Label: 'g',
      numeric4Label: 'Fats',
      unit4Label: 'g',
      numeric5Label: 'Fibre',
      unit5Label: 'g',
      displayFormat: '[Calories][kcal] • [Protein][g] Protein • [Carbs][g] Carbs • [Fats][g] Fats • [Fibre][g] Fibre',
      defaultTags: [
        DefaultTagPreset('Breakfast', '🍳'),
        DefaultTagPreset('Lunch', '🥪'),
        DefaultTagPreset('Dinner', '🍲'),
        DefaultTagPreset('Snack', '🍎'),
        DefaultTagPreset('Pre-Workout', '⚡'),
      ],
    ),
    DefaultTemplatePreset(
      id: 'mileage',
      name: 'Mileage',
      icon: '🚗',
      colorSeed: 0xFF2196F3, // Blue
      description: 'Track vehicle distance, fuel refuels, and mileage',
      numeric1Label: 'Distance',
      unit1Label: 'km',
      numeric2Label: 'Fuel',
      unit2Label: 'L',
      numeric3Label: 'kmpl',
      unit3Label: 'kmpl',
      formulas: {3: 'num1 / num2'},
      displayFormat: '[Distance] [km] • [Fuel] [L] • [kmpl] [kmpl]',
      defaultTags: [
        DefaultTagPreset('Commute', '🏢'),
        DefaultTagPreset('City', '🏙️'),
        DefaultTagPreset('Highway', '🛣️'),
        DefaultTagPreset('Refuel', '⛽'),
        DefaultTagPreset('Maintenance', '🔧'),
      ],
    ),
    DefaultTemplatePreset(
      id: 'runs',
      name: 'Runs',
      icon: '🏃',
      colorSeed: 0xFFE91E63, // Pink
      description: 'Track running workouts, distance, duration, and pace',
      numeric1Label: 'Distance',
      unit1Label: 'km',
      numeric2Label: 'Duration',
      unit2Label: 'min',
      numeric3Label: 'Pace',
      unit3Label: 'min/km',
      formulas: {3: 'num2 / num1'},
      displayFormat: '[Distance] [km] • [Duration] [min] • [Pace] [min/km]',
      defaultTags: [
        DefaultTagPreset('Easy Run', '👟'),
        DefaultTagPreset('Intervals', '⚡'),
        DefaultTagPreset('Long Run', '🏅'),
        DefaultTagPreset('Tempo', '⏱️'),
        DefaultTagPreset('Outdoor', '🌳'),
        DefaultTagPreset('Treadmill', '🏃‍♂️'),
      ],
    ),
  ];
}

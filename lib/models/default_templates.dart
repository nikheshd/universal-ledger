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
    required this.displayFormat,
    this.defaultTags = const [],
  });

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
      displayFormat: '[Amount] [₹]',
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
      description: 'Track body weight, body fat %, and weigh-ins',
      numeric1Label: 'Weight',
      unit1Label: 'kg',
      numeric2Label: 'Body Fat',
      unit2Label: '%',
      displayFormat: '[Weight] [kg] • [Body Fat] [%]',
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
      description: 'Track calories and macros (protein, carbs, fats)',
      numeric1Label: 'Calories',
      unit1Label: 'kcal',
      numeric2Label: 'Protein',
      unit2Label: 'g',
      numeric3Label: 'Carbs',
      unit3Label: 'g',
      numeric4Label: 'Fats',
      unit4Label: 'g',
      displayFormat: '[Calories] [kcal] • [Protein] [g]',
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
      description: 'Track vehicle distance, fuel refuels, and costs',
      numeric1Label: 'Distance',
      unit1Label: 'km',
      numeric2Label: 'Fuel',
      unit2Label: 'L',
      numeric3Label: 'Cost',
      unit3Label: '₹',
      displayFormat: '[Distance] [km] • [Fuel] [L] • [Cost] [₹]',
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
      displayFormat: '[Distance] [km] • [Duration] [min]',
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

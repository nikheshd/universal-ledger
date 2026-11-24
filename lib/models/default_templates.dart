import '../database/database.dart';
import '../utils/formula_evaluator.dart';
import 'automation_rule.dart';

/// Model representing a default preset category that users can select to get started.
class DefaultTagPreset {
  final String name;
  final String icon;

  const DefaultTagPreset(this.name, this.icon);
}

/// Defines default starter categories (Nutrition, Weight, Workout, Gym, Runs, Finance, Gaming, Fuel, Dairy)
/// extracted directly from Pixel 11 with full pre-configured schemas, units, display formats,
/// aggregations, calculation formulas, editable flags, automations, allowed child categories, and starter tags.
class DefaultTemplatePreset {
  final String id;
  final String name;
  final String icon;
  final int colorSeed;
  final String description;
  final String templateType;
  final bool allowsSelfGrouping;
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
  final String? numeric6Label;
  final String? unit6Label;
  final String? numeric7Label;
  final String? unit7Label;
  final String? numeric8Label;
  final String? unit8Label;
  final String? numeric9Label;
  final String? unit9Label;
  final String? numeric10Label;
  final String? unit10Label;
  final String? fieldsConfigJson;
  final Map<int, String>? formulas;
  final String? displayFormat;
  final List<DefaultTagPreset> defaultTags;

  const DefaultTemplatePreset({
    required this.id,
    required this.name,
    required this.icon,
    required this.colorSeed,
    required this.description,
    this.templateType = 'standard',
    this.allowsSelfGrouping = false,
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
    this.numeric6Label,
    this.unit6Label,
    this.numeric7Label,
    this.unit7Label,
    this.numeric8Label,
    this.unit8Label,
    this.numeric9Label,
    this.unit9Label,
    this.numeric10Label,
    this.unit10Label,
    this.fieldsConfigJson,
    this.formulas,
    this.displayFormat,
    this.defaultTags = const [],
  });

  /// Converts this preset into a Drift [Template] data entity for previewing or viewing.
  Template toTemplate({String? id}) {
    final effectiveConfig = fieldsConfigJson ??
        (formulas != null && formulas!.isNotEmpty
            ? FormulaEvaluator.encodeFormulasToConfig(formulas: formulas!)
            : null);

    return Template(
      id: id ?? this.id,
      name: name,
      description: description,
      templateType: templateType,
      allowsSelfGrouping: allowsSelfGrouping,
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
      numeric6Label: numeric6Label,
      unit6Label: unit6Label,
      numeric7Label: numeric7Label,
      unit7Label: unit7Label,
      numeric8Label: numeric8Label,
      unit8Label: unit8Label,
      numeric9Label: numeric9Label,
      unit9Label: unit9Label,
      numeric10Label: numeric10Label,
      unit10Label: unit10Label,
      fieldsConfigJson: effectiveConfig,
      displayFormat: displayFormat,
    );
  }

  /// The official default starter categories available in Universal Ledger.
  static const List<DefaultTemplatePreset> presets = [
    // ===========================================================================
    // Default Starter Categories Extracted From Pixel 11 Device
    // ===========================================================================
    DefaultTemplatePreset(
      id: '322fa7ca-8d7e-4086-bbe1-80653a1af402',
      name: "Nutrition",
      icon: "🥗",
      colorSeed: 0xFFFF9800,
      description: "Calories, macros (protein, carbs, fats), and fibre",
      numeric1Label: "Calories",
      unit1Label: "kcal",
      numeric2Label: "Protein",
      unit2Label: "g",
      numeric3Label: "Carbs",
      unit3Label: "g",
      numeric4Label: "Fats",
      unit4Label: "g",
      numeric5Label: "Fibre",
      unit5Label: "g",
      displayFormat: "[Calories][kcal] • [Protein][g] Protein • [Carbs][g] Carbs • [Fats][g] Fats • [Fibre][g] Fibre",
      fieldsConfigJson: r'''{"tagDescriptions":{"tag1":"Kind of meal: pre-workout, post-workout, breakfast, lunch, dinner, snack","tag2":"More details of the meal like junk, homemade, protein supplement","tag3":"Retaining tags can be anything"}}''',
      defaultTags: [
        DefaultTagPreset("Breakfast", "🍳"),
        DefaultTagPreset("Lunch", "🥪"),
        DefaultTagPreset("Dinner", "🍲"),
        DefaultTagPreset("Snack", "🍎"),
        DefaultTagPreset("Pre-Workout", "⚡"),
        DefaultTagPreset("Airfryer", "🍳"),
        DefaultTagPreset("Homemade", "🏠"),
        DefaultTagPreset("Biryani", "🍛"),
        DefaultTagPreset("Chicken", "🍗"),
        DefaultTagPreset("Cheat", "🍬"),
        DefaultTagPreset("Supplement", "🥤"),
        DefaultTagPreset("Protein", "💪"),
        DefaultTagPreset("Eggs", "🥚"),
        DefaultTagPreset("Sabzi", "🥘"),
        DefaultTagPreset("South Indian", "🥘"),
        DefaultTagPreset("Dosa", "🥞"),
        DefaultTagPreset("Salad", "🥗"),
        DefaultTagPreset("Raita", "🥣"),
        DefaultTagPreset("Fruit", "🍐"),
        DefaultTagPreset("Nuts", "🥜"),
        DefaultTagPreset("Rice", "🍚"),
        DefaultTagPreset("Dal", "🍲"),
        DefaultTagPreset("Chana", "🫘"),
        DefaultTagPreset("Cookies", "🍪"),
        DefaultTagPreset("Makhana", "🍿"),
        DefaultTagPreset("Parotta", "🫓"),
        DefaultTagPreset("Fries", "🍟"),
        DefaultTagPreset("Dairy", "🥛"),
      ],
    ),
    DefaultTemplatePreset(
      id: '68e1c853-e14c-460c-b006-db632431c8e5',
      name: "Weight",
      icon: "⚖️",
      colorSeed: 0xFF009688,
      description: "Daily weigh-ins",
      numeric1Label: "Weight",
      unit1Label: "kg",
      displayFormat: "[Weight] [kg]",
      fieldsConfigJson: r'''{"aggregations":{"numeric1":"LAST"},"allowedChildCategories":[]}''',
      defaultTags: [
        DefaultTagPreset("Morning", "🌅"),
        DefaultTagPreset("Evening", "🌙"),
        DefaultTagPreset("Fasted", "⚡"),
        DefaultTagPreset("Post-Workout", "💪"),
      ],
    ),
    DefaultTemplatePreset(
      id: 'eb3d15a2-b5c5-4118-a767-fc9b4a2ef5b6',
      name: "Workout",
      icon: "💪",
      colorSeed: 0xFFB39DDB,
      description: "Workout sessions",
      numeric1Label: "Session time",
      unit1Label: "min",
      displayFormat: "[Session time][min]",
      fieldsConfigJson: r'''{"allowedChildCategories":["b30a7651-ceea-46e2-9f67-d0deda64d9c5","3878d39a-3dac-44cd-b235-89a89179372c"]}''',
    ),
    DefaultTemplatePreset(
      id: 'b30a7651-ceea-46e2-9f67-d0deda64d9c5',
      name: "Gym",
      icon: "🏋️",
      colorSeed: 0xFFE91E63,
      description: "Gyn exercises",
      numeric1Label: "Weight",
      unit1Label: "kg",
      numeric2Label: "Reps",
      unit2Label: "Reps",
      numeric3Label: "Sets",
      unit3Label: "Sets",
      displayFormat: "[Weight][kg] • [Reps][Reps] • [Sets][Sets]",
      fieldsConfigJson: r'''{"tagDescriptions":{"tag1":"Main muscle that exercise targets","tag2":"Other muscles can be added to the remaining tags"},"aggregations":{"numeric1":"AVG"},"editable":{"numeric1":true}}''',
      defaultTags: [
        DefaultTagPreset("Upper Chest", "🫁"),
        DefaultTagPreset("Front Delts", "🤷"),
        DefaultTagPreset("Triceps", "💪"),
        DefaultTagPreset("Quadriceps", "🦵"),
        DefaultTagPreset("Glutes", "🍑"),
        DefaultTagPreset("Calves", "🦶"),
        DefaultTagPreset("Mid Back", "🔙"),
        DefaultTagPreset("Lats", "🦇"),
        DefaultTagPreset("Biceps", "💪"),
        DefaultTagPreset("Mid Chest", "🫁"),
        DefaultTagPreset("Hamstrings", "🦵"),
        DefaultTagPreset("Lower Back", "🔙"),
        DefaultTagPreset("Abs", "🎯"),
        DefaultTagPreset("Side Delts", "🤷"),
        DefaultTagPreset("Rear Delts", "🤷"),
        DefaultTagPreset("Traps", "⛰️"),
        DefaultTagPreset("Upper Lats", "🏷️"),
        DefaultTagPreset("Upper Body", "🏋️"),
        DefaultTagPreset("Full Body", "🏋️"),
      ],
    ),
    DefaultTemplatePreset(
      id: '3878d39a-3dac-44cd-b235-89a89179372c',
      name: "Runs",
      icon: "🏃",
      colorSeed: 0xFFE91E63,
      description: "Running workouts, distance, duration, and pace",
      numeric1Label: "Distance",
      unit1Label: "km",
      numeric2Label: "Duration",
      unit2Label: "min",
      numeric3Label: "Pace",
      unit3Label: "min/km",
      numeric4Label: "Avg heart rate",
      unit4Label: "bpm",
      numeric5Label: "Max heart rate",
      unit5Label: "bpm",
      displayFormat: "[Distance][km] • [Duration][min] • [Pace][min/km] • Avg [Avg heart rate][bpm] • Max [Max heart rate][bpm]",
      defaultTags: [
        DefaultTagPreset("Easy Run", "👟"),
        DefaultTagPreset("Intervals", "⚡"),
        DefaultTagPreset("Long Run", "🏅"),
        DefaultTagPreset("Tempo", "⏱️"),
        DefaultTagPreset("Outdoor", "🌳"),
        DefaultTagPreset("Treadmill", "🏃‍♂️"),
      ],
    ),
    DefaultTemplatePreset(
      id: 'ed3b2d4d-5835-4825-ad2e-63ffbd9f266d',
      name: "Finance",
      icon: "💰",
      colorSeed: 0xFF2E7D32,
      description: "Daily expenses, bills",
      numeric1Label: "Amount",
      unit1Label: "₹",
      displayFormat: "[₹] [Amount]",
      fieldsConfigJson: r'''{"tagDescriptions":{"tag1":"Main category like Dining, Groceries, Bills, Bike, Fuel, etc.","tag2":"Subcategory of a main. For example, under bike we have:- Maintenance, Riding gear.."}}''',
      defaultTags: [
        DefaultTagPreset("Food", "🍔"),
        DefaultTagPreset("Groceries", "🛒"),
        DefaultTagPreset("Transport", "🚕"),
        DefaultTagPreset("Shopping", "🛍️"),
        DefaultTagPreset("Entertainment", "🍿"),
        DefaultTagPreset("Salary", "💵"),
        DefaultTagPreset("Imported", "file_download_outlined"),
        DefaultTagPreset("Dining", "🍽️"),
        DefaultTagPreset("Cheat", "🍬"),
        DefaultTagPreset("Vacation", "🏖️"),
        DefaultTagPreset("Bike", "🏍️"),
        DefaultTagPreset("Fuel", "⛽"),
        DefaultTagPreset("Bills & Fees", "🧾"),
        DefaultTagPreset("Maintenance", "🔧"),
        DefaultTagPreset("Gear", "🧢"),
        DefaultTagPreset("Travel", "✈️"),
        DefaultTagPreset("Fitness", "🏋️"),
        DefaultTagPreset("Gifts", "🎁"),
        DefaultTagPreset("Medical", "🏥"),
        DefaultTagPreset("Parties", "🎉"),
        DefaultTagPreset("Charity", "🤝"),
        DefaultTagPreset("Transit", "🚇"),
        DefaultTagPreset("Repetitive", "repeat_rounded"),
      ],
    ),
    DefaultTemplatePreset(
      id: '1f2c71a9-b62c-47a0-aafe-3638f4ea14a3',
      name: "Gaming",
      icon: "🎮",
      colorSeed: 0xFF00BCD4,
      description: "Gaming library across",
      numeric1Label: "Time played hours",
      unit1Label: "hr",
      numeric2Label: "Time played minutes",
      unit2Label: "min",
      numeric3Label: "Time played",
      unit3Label: "hr",
      displayFormat: "[Time played][hr]",
      fieldsConfigJson: r'''{"numeric3Formula":"num1 + num2 / 60","aggregations":{"numeric3":"SUM"},"editable":{"numeric3":false},"allowedChildCategories":[]}''',
      defaultTags: [
        DefaultTagPreset("Completed", "✅"),
        DefaultTagPreset("Favourite", "⭐"),
        DefaultTagPreset("Played", "☑️"),
        DefaultTagPreset("Playing", "▶️"),
        DefaultTagPreset("Wishlist", "⏳"),
        DefaultTagPreset("Adventure", "🗺️"),
        DefaultTagPreset("Arcade", "🕹️"),
        DefaultTagPreset("Card & Board Game 🃏", "🏷️"),
        DefaultTagPreset("Fighting", "🥊"),
        DefaultTagPreset("Hack and slash/Beat 'em up", "⚔️"),
        DefaultTagPreset("Indie", "🎨"),
        DefaultTagPreset("Music", "🎵"),
        DefaultTagPreset("Platform", "🏃"),
        DefaultTagPreset("Point-and-click", "🖱️"),
        DefaultTagPreset("Puzzle", "🧩"),
        DefaultTagPreset("Racing", "🏎️"),
        DefaultTagPreset("Role-playing (RPG)", "🧙"),
        DefaultTagPreset("Shooter", "🔫"),
        DefaultTagPreset("Simulator", "🎛️"),
        DefaultTagPreset("Sport", "🏆"),
        DefaultTagPreset("Strategy", "♟️"),
        DefaultTagPreset("Tactical", "🎯"),
        DefaultTagPreset("Turn-based strategy (TBS)", "♟️"),
        DefaultTagPreset("Card & Board Game", "🏷️"),
        DefaultTagPreset("Playing ▶", "️"),
      ],
    ),
    DefaultTemplatePreset(
      id: '5e2726b7-0143-4790-9baa-76e6bd626425',
      name: "Fuel",
      icon: "⛽",
      colorSeed: 0xFF2196F3,
      description: "Vehicle distances, fuel refuels, and mileage",
      numeric1Label: "Distance",
      unit1Label: "km",
      numeric2Label: "Fuel",
      unit2Label: "L",
      numeric3Label: "kmpl",
      unit3Label: "km/L",
      numeric4Label: "Amount paid",
      unit4Label: "₹",
      numeric5Label: "Cost per litre",
      unit5Label: "₹/L",
      numeric6Label: "Cost per kilometre",
      unit6Label: "₹/km",
      displayFormat: "[kmpl][km/L] • [Cost per kilometre][₹/km]",
      fieldsConfigJson: r'''{"numeric3Formula":"num1 / num2","aggregations":{"numeric3":"AVG","numeric5":"AVG","numeric6":"AVG"},"numeric5Formula":"num4 / num2","numeric6Formula":"num4 / num1","editable":{"numeric3":false,"numeric5":false,"numeric6":false},"allowedChildCategories":["ed3b2d4d-5835-4825-ad2e-63ffbd9f266d"],"automations":[{"id":"auto_1795265221613","name":"Fuel","targetTemplateId":"ed3b2d4d-5835-4825-ad2e-63ffbd9f266d","tags":["Fuel"],"numericFormulas":{"1":"[Amount paid]"},"isEnabled":true}]}''',
      defaultTags: [
        DefaultTagPreset("Commute", "🏢"),
        DefaultTagPreset("City", "🏙️"),
        DefaultTagPreset("Highway", "🛣️"),
        DefaultTagPreset("Refuel", "⛽"),
        DefaultTagPreset("Maintenance", "🔧"),
      ],
    ),
    DefaultTemplatePreset(
      id: '49a2ce1b-c3c8-41b1-8c13-8c283587c2cf',
      name: "Dairy",
      icon: "📝",
      colorSeed: 0xFF607D8B,
      description: "Make notes, group logs",
      defaultTags: [
        DefaultTagPreset("Adventure", "🗺️"),
      ],
    ),
  ];
}

/// Represents a single metric target inside a [DefaultGoalPreset].
class DefaultGoalMetricPreset {
  final String id;
  final String name;
  final String formula;
  final String targetCondition;
  final double? targetValue;
  final double? minTarget;
  final double? maxTarget;
  final String? displayFormat;

  const DefaultGoalMetricPreset({
    required this.id,
    required this.name,
    required this.formula,
    required this.targetCondition,
    this.targetValue,
    this.minTarget,
    this.maxTarget,
    this.displayFormat,
  });
}

/// Pre-configured starter goals matching official Pixel 11 setups.
class DefaultGoalPreset {
  final String id;
  final String title;
  final String description;
  final String categoryName;
  final String categoryId;
  final String frequency; // 'daily', 'monthly', etc.
  final List<DefaultGoalMetricPreset> metrics;

  const DefaultGoalPreset({
    required this.id,
    required this.title,
    required this.description,
    required this.categoryName,
    required this.categoryId,
    required this.frequency,
    required this.metrics,
  });

  /// Official preset goals available when underlying categories are added.
  static const List<DefaultGoalPreset> presets = [
    DefaultGoalPreset(
      id: 'preset_goal_all_expenses',
      title: 'All expenses',
      description: 'Monthly budget cap across all expenditures.',
      categoryName: 'Finance',
      categoryId: 'ed3b2d4d-5835-4825-ad2e-63ffbd9f266d',
      frequency: 'monthly',
      metrics: [
        DefaultGoalMetricPreset(
          id: 'metric_amount',
          name: 'Amount',
          formula: 'SUM(Amount)',
          targetCondition: '<=',
          targetValue: 15000.0,
          maxTarget: 15000.0,
          displayFormat: '{value} / ≤ {target_low}',
        ),
      ],
    ),
    DefaultGoalPreset(
      id: 'preset_goal_macros',
      title: 'Macros',
      description: 'Daily targets for protein, carbohydrates, and fats intake.',
      categoryName: 'Nutrition',
      categoryId: '322fa7ca-8d7e-4086-bbe1-80653a1af402',
      frequency: 'daily',
      metrics: [
        DefaultGoalMetricPreset(
          id: 'metric_protein',
          name: 'Protein',
          formula: 'SUM(Protein)',
          targetCondition: '>=',
          targetValue: 120.0,
          minTarget: 120.0,
          displayFormat: '{value} / ≥ {target_low}',
        ),
        DefaultGoalMetricPreset(
          id: 'metric_carbs',
          name: 'Carbs',
          formula: 'SUM(Carbs)',
          targetCondition: '<=',
          targetValue: 250.0,
          maxTarget: 250.0,
          displayFormat: '{value} / ≤ {target_low}',
        ),
        DefaultGoalMetricPreset(
          id: 'metric_fats',
          name: 'Fats',
          formula: 'SUM(Fats)',
          targetCondition: '<=',
          targetValue: 70.0,
          maxTarget: 70.0,
          displayFormat: '{value} / ≤ {target_low}',
        ),
      ],
    ),
    DefaultGoalPreset(
      id: 'preset_goal_thread_the_needle',
      title: 'Thread the needle',
      description: 'Hit the daily caloric sweet spot between minimum and maximum targets.',
      categoryName: 'Nutrition',
      categoryId: '322fa7ca-8d7e-4086-bbe1-80653a1af402',
      frequency: 'daily',
      metrics: [
        DefaultGoalMetricPreset(
          id: 'metric_calories',
          name: 'Calories',
          formula: 'SUM(Calories)',
          targetCondition: 'between',
          targetValue: 2100.0,
          minTarget: 2000.0,
          maxTarget: 2200.0,
          displayFormat: '{value} / {target_low} - {target_high}',
        ),
      ],
    ),
  ];
}

/// Pre-configured starter automations matching official Pixel 11 setups.
class DefaultAutomationPreset {
  final String id;
  final String name;
  final String description;
  final String triggerCategoryName;
  final String triggerCategoryId;
  final String targetCategoryName;
  final String targetCategoryId;
  final AutomationRule rule;

  const DefaultAutomationPreset({
    required this.id,
    required this.name,
    required this.description,
    required this.triggerCategoryName,
    required this.triggerCategoryId,
    required this.targetCategoryName,
    required this.targetCategoryId,
    required this.rule,
  });

  /// Official preset automations available when trigger & target categories exist.
  static const List<DefaultAutomationPreset> presets = [
    DefaultAutomationPreset(
      id: 'preset_auto_fuel',
      name: 'Fuel automation',
      description: 'Whenever Fuel is logged, automatically create a linked expense in Finance with the amount paid.',
      triggerCategoryName: 'Fuel',
      triggerCategoryId: '5e2726b7-0143-4790-9baa-76e6bd626425',
      targetCategoryName: 'Finance',
      targetCategoryId: 'ed3b2d4d-5835-4825-ad2e-63ffbd9f266d',
      rule: AutomationRule(
        id: 'auto_1795265221613',
        name: 'Fuel',
        targetTemplateId: 'ed3b2d4d-5835-4825-ad2e-63ffbd9f266d',
        tags: ['Fuel'],
        numericFormulas: {1: '[Amount paid]'},
        isEnabled: true,
      ),
    ),
  ];
}

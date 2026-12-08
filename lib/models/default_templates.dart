import 'dart:convert';

import '../database/database.dart';
import '../utils/formula_evaluator.dart';
import 'automation_rule.dart';
import 'custom_dashboard_models.dart';
import 'goal_dashboard_models.dart';
import 'goal_models.dart';

/// Model representing a default preset category that users can select to get started.
class DefaultTagPreset {
  final String name;
  final String icon;

  const DefaultTagPreset(this.name, this.icon);
}

/// Defines default starter categories (Nutrition, Finance, Weight, Workout,
/// Calisthenics, Gym, Fuel, Gaming, Runs, Dairy) with full pre-configured schemas,
/// units, display formats, aggregations, calculation formulas, editable flags,
/// automations, allowed child categories, and starter tags.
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

  /// The official default starter categories available in Vidha.
  static const List<DefaultTemplatePreset> presets = [
    DefaultTemplatePreset(
      id: '322fa7ca-8d7e-4086-bbe1-80653a1af402',
      name: "Nutrition",
      icon: "🥗",
      colorSeed: 0xFF8BC34A,
      description: "Track food macros: calories, protein, carbs, fats, and fibre.",
      numeric1Label: "Calories",
      unit1Label: "kcal",
      numeric2Label: "Protein",
      unit2Label: "g",
      numeric3Label: "Carbs",
      unit3Label: "g",
      numeric4Label: "Fats",
      unit4Label: "g",
      numeric5Label: "Fiber",
      unit5Label: "g",
      displayFormat: "[Calories][kcal] • [Protein][g] Protein • [Carbs][g] Carbs • [Fats][g] Fats • [Fiber][g] Fiber",
      fieldsConfigJson: r'''{"tagDescriptions":{"tag1":"Kind of meal: pre-workout, post-workout, breakfast, lunch, dinner, snack","tag2":"More details of the meal, like junk, homemade, or protein supplement.","tag3":"Remaining tags can be anything"},"aggregations":{"numeric5":"SUM"},"editable":{"numeric5":true}}''',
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
        DefaultTagPreset("Fish", "🐟"),
      ],
    ),
    DefaultTemplatePreset(
      id: 'ed3b2d4d-5835-4825-ad2e-63ffbd9f266d',
      name: "Finances",
      icon: "💰",
      colorSeed: 0xFF2E7D32,
      description: "Daily expenses, bills, recurring payments, all kinds of finances",
      numeric1Label: "Amount",
      unit1Label: "₹",
      displayFormat: "[₹][Amount]",
      fieldsConfigJson: r'''{"tagDescriptions":{"tag1":"Main category like Dining, Groceries, Bills, Bike, Fuel, etc.","tag2":"Subcategory of a main that tells more about it"}}''',
      defaultTags: [
        DefaultTagPreset("Food", "🍔"),
        DefaultTagPreset("Groceries", "🛒"),
        DefaultTagPreset("Transport", "🚕"),
        DefaultTagPreset("Shopping", "🛍️"),
        DefaultTagPreset("Entertainment", "🍿"),
        DefaultTagPreset("Salary", "💵"),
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
        DefaultTagPreset("Office", "💻"),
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
      numeric2Label: "Body fat",
      unit2Label: "%",
      numeric3Label: "Fat mass",
      unit3Label: "Kg",
      numeric4Label: "Skeletal muscle",
      unit4Label: "Kg",
      numeric5Label: "Body water",
      unit5Label: "Kg",
      displayFormat: "[Weight][kg] • [Body fat][%]",
      fieldsConfigJson: r'''{"aggregations":{"numeric1":"LAST","numeric2":"LAST","numeric3":"LAST","numeric4":"LAST","numeric5":"LAST"},"allowedChildCategories":[],"tagDescriptions":{"tag1":"Specify when the weight is measured, like pre-breakfast, pre-workout, post-workout, before sleep, etc"},"editable":{"numeric2":true,"numeric3":true,"numeric4":true,"numeric5":true}}''',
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
      colorSeed: 0xFFFF5722,
      description: "Workout sessions",
      numeric1Label: "Duration",
      displayFormat: "[Duration]",
      fieldsConfigJson: r'''{"allowedChildCategories":["b30a7651-ceea-46e2-9f67-d0deda64d9c5","3878d39a-3dac-44cd-b235-89a89179372c","cfcd7553-34fd-45f0-a03f-6b02edb50f89"],"aggregations":{"numeric1":"SUM"},"editable":{"numeric1":true},"durationNumerics":{"numeric1":true}}''',
      defaultTags: [
        DefaultTagPreset("Badminton", "🏸"),
      ],
    ),
    DefaultTemplatePreset(
      id: 'cfcd7553-34fd-45f0-a03f-6b02edb50f89',
      name: "Calisthenics",
      icon: "🤸",
      colorSeed: 0xFFFFC107,
      description: "Bodyweight exercises, reps, and sets",
      numeric1Label: "Reps",
      unit1Label: "Reps",
      numeric2Label: "Sets",
      unit2Label: "Sets",
      numeric3Label: "Total reps",
      unit3Label: "Reps",
      displayFormat: "[Reps] [Reps] • [Sets] [Sets]",
      fieldsConfigJson: r'''{"aggregations":{"numeric1":"SUM","numeric2":"SUM","numeric3":"SUM"},"editable":{"numeric1":true,"numeric2":true,"numeric3":false},"numeric3Formula":"num1 * num2"}''',
      defaultTags: [
        DefaultTagPreset("Pullup", "🏷️"),
        DefaultTagPreset("Squat", "🏷️"),
        DefaultTagPreset("Lower Chest", "🫁"),
        DefaultTagPreset("Obliques", "🎯"),
      ],
    ),
    DefaultTemplatePreset(
      id: 'b30a7651-ceea-46e2-9f67-d0deda64d9c5',
      name: "Gym",
      icon: "🏋️",
      colorSeed: 0xFFE91E63,
      description: "Gym exercises",
      numeric1Label: "Weight",
      unit1Label: "kg",
      numeric2Label: "Reps",
      unit2Label: "Reps",
      numeric3Label: "Sets",
      unit3Label: "Sets",
      displayFormat: "[Weight][kg] • [Reps][Reps] • [Sets][Sets]",
      fieldsConfigJson: r'''{"tagDescriptions":{"tag1":"Main muscle that the exercise targets.","tag2":"Other muscles can be added to the remaining tags."},"aggregations":{"numeric1":"AVG"},"editable":{"numeric1":true}}''',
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
        DefaultTagPreset("Forearms", "💪"),
      ],
    ),
    DefaultTemplatePreset(
      id: '5e2726b7-0143-4790-9baa-76e6bd626425',
      name: "Fuel",
      icon: "⛽",
      colorSeed: 0xFF2196F3,
      description: "Vehicle distances, fuel refuels, and mileage",
      numeric1Label: "Odo",
      unit1Label: "km",
      numeric2Label: "Distance",
      unit2Label: "km",
      numeric3Label: "Fuel",
      unit3Label: "L",
      numeric4Label: "kmpl",
      unit4Label: "km/L",
      numeric5Label: "Amount",
      unit5Label: "₹",
      numeric6Label: "Cost per L",
      unit6Label: "₹/L",
      numeric7Label: "Cost per km",
      unit7Label: "₹/km",
      displayFormat: "[Odo][km] • [Cost per km][₹/km]",
      fieldsConfigJson: r'''{"aggregations":{"numeric1":"SUM","numeric2":"SUM","numeric3":"SUM","numeric4":"AVG","numeric5":"SUM","numeric6":"AVG","numeric7":"SUM"},"editable":{"numeric1":true,"numeric2":false,"numeric3":true,"numeric4":false,"numeric5":true,"numeric6":false,"numeric7":false},"allowedChildCategories":["ed3b2d4d-5835-4825-ad2e-63ffbd9f266d"],"automations":[{"id":"auto_1795265221613","name":"Fuel","targetTemplateId":"ed3b2d4d-5835-4825-ad2e-63ffbd9f266d","tags":["Fuel"],"numericFormulas":{"1":"[Amount]"},"isEnabled":true}],"numeric2Formula":"num1 - LAST(num1)","numeric4Formula":"( num1 - LAST(num1) ) / num3","numeric6Formula":"num5 / num3","numeric7Formula":"num5 / ( num1 - LAST(num1) )"}''',
      defaultTags: [
        DefaultTagPreset("Commute", "🏢"),
        DefaultTagPreset("City", "🏙️"),
        DefaultTagPreset("Highway", "🛣️"),
        DefaultTagPreset("Maintenance", "🔧"),
      ],
    ),
    DefaultTemplatePreset(
      id: '1f2c71a9-b62c-47a0-aafe-3638f4ea14a3',
      name: "Gaming",
      icon: "🎮",
      colorSeed: 0xFFFF9800,
      description: "Games across different libraries",
      numeric1Label: "Time played",
      displayFormat: "[Time played]",
      fieldsConfigJson: r'''{"allowedChildCategories":[],"tagDescriptions":{"tag1":"Completion status:- Wishlist- Played- Completed","tag2":"Favourite or set the remaining tags as genre of the game"},"aggregations":{"numeric1":"SUM"},"editable":{"numeric1":true},"durationNumerics":{"numeric1":true}}''',
      defaultTags: [
        DefaultTagPreset("Completed", "✅"),
        DefaultTagPreset("Favourite", "⭐"),
        DefaultTagPreset("Played", "☑️"),
        DefaultTagPreset("Playing", "▶️"),
        DefaultTagPreset("Wishlist", "⏳"),
        DefaultTagPreset("Adventure", "🗺️"),
        DefaultTagPreset("Arcade", "🕹️"),
        DefaultTagPreset("Card & Board Game", "🃏"),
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
      ],
    ),
    DefaultTemplatePreset(
      id: '3878d39a-3dac-44cd-b235-89a89179372c',
      name: "Runs",
      icon: "🏃",
      colorSeed: 0xFF9C27B0,
      description: "Running workouts: distance, duration, and pace.",
      numeric1Label: "Distance",
      unit1Label: "km",
      numeric2Label: "Duration",
      numeric3Label: "Pace",
      unit3Label: "min/km",
      numeric4Label: "Avg heart rate",
      unit4Label: "bpm",
      numeric5Label: "Max heart rate",
      unit5Label: "bpm",
      numeric6Label: "Calories",
      unit6Label: "Calories",
      displayFormat: "[Distance][km] • [Duration] • [Pace][min/km] • Avg [Avg heart rate][bpm] • Max [Max heart rate][bpm]",
      fieldsConfigJson: r'''{"tagDescriptions":{"tag1":"Where's the run? It's outdoors or on treadmill.","tag2":"What kind of run? Marathon, half marathon, hike, relaxed, tempo, explosive."},"aggregations":{"numeric2":"SUM","numeric3":"SUM","numeric6":"SUM"},"editable":{"numeric2":true,"numeric3":false,"numeric6":true},"durationNumerics":{"numeric2":true},"numeric3Formula":"num2 / num1"}''',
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

/// Pre-configured starter goals matching official default setups (with generic
/// starter placeholder targets rather than personal targets or milestones).
class DefaultGoalPreset {
  final String id;
  final String title;
  final String description;
  final String categoryName;
  final String categoryId;
  final String goalType; // 'recurring' or 'milestone'
  final String targetCondition; // 'atLeast' or 'atMost'
  final String frequency; // 'daily', 'weekly', 'monthly', 'yearly'
  final String tagFilterMode; // 'none', 'include', 'exclude'
  final List<String> tagFilters;
  final int? customStartOfWeek;
  final List<DefaultGoalMetricPreset> metrics;

  const DefaultGoalPreset({
    required this.id,
    required this.title,
    required this.description,
    required this.categoryName,
    required this.categoryId,
    this.goalType = 'recurring',
    this.targetCondition = 'atLeast',
    required this.frequency,
    this.tagFilterMode = 'none',
    this.tagFilters = const [],
    this.customStartOfWeek,
    required this.metrics,
  });

  /// Official preset goals available when underlying categories are added.
  static const List<DefaultGoalPreset> presets = [
    DefaultGoalPreset(
      id: 'preset_goal_macros',
      title: 'Macros',
      description: 'Daily targets for calories, protein, fats, carbs, and fiber.',
      categoryName: 'Nutrition',
      categoryId: '322fa7ca-8d7e-4086-bbe1-80653a1af402',
      frequency: 'daily',
      metrics: [
        DefaultGoalMetricPreset(
          id: 'metric_calories',
          name: 'Calories',
          formula: 'SUM(Calories)',
          targetCondition: '>=',
          targetValue: 2200.0,
          minTarget: 2200.0,
          displayFormat: '{value} / {target_low}',
        ),
        DefaultGoalMetricPreset(
          id: 'metric_protein',
          name: 'Protein',
          formula: 'SUM(Protein)',
          targetCondition: '>=',
          targetValue: 120.0,
          minTarget: 120.0,
          displayFormat: '{value} / {target}',
        ),
        DefaultGoalMetricPreset(
          id: 'metric_fats',
          name: 'Fats',
          formula: 'SUM(Fats)',
          targetCondition: '<=',
          targetValue: 70.0,
          maxTarget: 70.0,
          displayFormat: '{value} / {target_low}',
        ),
        DefaultGoalMetricPreset(
          id: 'metric_carbs',
          name: 'Carbs',
          formula: 'SUM(Carbs)',
          targetCondition: '>=',
          targetValue: 250.0,
          minTarget: 250.0,
          displayFormat: '{value} / {target_low}',
        ),
        DefaultGoalMetricPreset(
          id: 'metric_fiber',
          name: 'Fiber',
          formula: 'SUM(Fiber)',
          targetCondition: '>=',
          targetValue: 30.0,
          minTarget: 30.0,
          displayFormat: '{value} / {target_low}',
        ),
      ],
    ),
    DefaultGoalPreset(
      id: 'preset_goal_all_expenses',
      title: 'All expenses',
      description: 'Monthly spending cap excluding salary entries.',
      categoryName: 'Finances',
      categoryId: 'ed3b2d4d-5835-4825-ad2e-63ffbd9f266d',
      targetCondition: 'atMost',
      frequency: 'monthly',
      tagFilterMode: 'exclude',
      tagFilters: ['Salary'],
      metrics: [
        DefaultGoalMetricPreset(
          id: 'metric_amount_all',
          name: '₹',
          formula: 'SUM(Amount)',
          targetCondition: '<=',
          targetValue: 25000.0,
          maxTarget: 25000.0,
          displayFormat: '{value} / {target_low}',
        ),
      ],
    ),
    DefaultGoalPreset(
      id: 'preset_goal_curated_expenses',
      title: 'Curated expenses',
      description: 'Monthly discretionary spend excluding bills, charity, salary, and vacation.',
      categoryName: 'Finances',
      categoryId: 'ed3b2d4d-5835-4825-ad2e-63ffbd9f266d',
      targetCondition: 'atMost',
      frequency: 'monthly',
      tagFilterMode: 'exclude',
      tagFilters: ['Bills & Fees', 'Charity', 'Salary', 'Vacation'],
      metrics: [
        DefaultGoalMetricPreset(
          id: 'metric_amount_curated',
          name: '₹',
          formula: 'SUM(Amount)',
          targetCondition: '<=',
          targetValue: 12000.0,
          maxTarget: 12000.0,
          displayFormat: '{value} / {target_low}',
        ),
      ],
    ),
    DefaultGoalPreset(
      id: 'preset_goal_bulk_up',
      title: 'Bulk up',
      description: 'Track weekly average weight and body fat toward a target milestone.',
      categoryName: 'Weight',
      categoryId: '68e1c853-e14c-460c-b006-db632431c8e5',
      goalType: 'milestone',
      targetCondition: 'atLeast',
      frequency: 'weekly',
      metrics: [
        DefaultGoalMetricPreset(
          id: 'metric_weight_avg',
          name: 'Kg',
          formula: 'WEEKLY_AVG(Weight)',
          targetCondition: '>=',
          targetValue: 75.0,
          minTarget: 75.0,
          displayFormat: '{value} / {target_low}',
        ),
        DefaultGoalMetricPreset(
          id: 'metric_body_fat_avg',
          name: '%',
          formula: 'WEEKLY_AVG(Body fat)',
          targetCondition: '>=',
          targetValue: 15.0,
          minTarget: 15.0,
          displayFormat: '{value} / {target_low}',
        ),
      ],
    ),
    DefaultGoalPreset(
      id: 'preset_goal_stay_the_course',
      title: 'Stay the course',
      description: 'Weekly workout session consistency target.',
      categoryName: 'Workout',
      categoryId: 'eb3d15a2-b5c5-4118-a767-fc9b4a2ef5b6',
      frequency: 'weekly',
      customStartOfWeek: 1,
      metrics: [
        DefaultGoalMetricPreset(
          id: 'metric_workout_count',
          name: 'Workout sessions',
          formula: 'COUNT',
          targetCondition: '>=',
          targetValue: 4.0,
          minTarget: 4.0,
          displayFormat: '{value} / ≥ {target_low}',
        ),
      ],
    ),
    DefaultGoalPreset(
      id: 'preset_goal_thread_the_needle',
      title: 'Thread the needle',
      description: 'Daily total calisthenics reps goal.',
      categoryName: 'Calisthenics',
      categoryId: 'cfcd7553-34fd-45f0-a03f-6b02edb50f89',
      frequency: 'daily',
      metrics: [
        DefaultGoalMetricPreset(
          id: 'metric_total_reps',
          name: 'Reps',
          formula: 'SUM(Total reps)',
          targetCondition: '>=',
          targetValue: 100.0,
          minTarget: 100.0,
          displayFormat: '{value}/{target_low}',
        ),
      ],
    ),
    DefaultGoalPreset(
      id: 'preset_goal_gym_consistency',
      title: 'Gym consistency',
      description: 'Weekly gym exercises logged.',
      categoryName: 'Gym',
      categoryId: 'b30a7651-ceea-46e2-9f67-d0deda64d9c5',
      frequency: 'weekly',
      metrics: [
        DefaultGoalMetricPreset(
          id: 'metric_gym_count',
          name: 'Sets logged',
          formula: 'COUNT',
          targetCondition: '>=',
          targetValue: 12.0,
          minTarget: 12.0,
          displayFormat: '{value} / {target_low}',
        ),
      ],
    ),
    DefaultGoalPreset(
      id: 'preset_goal_rack_up_road_miles',
      title: 'Rack up road miles',
      description: 'Yearly total distance ridden or driven.',
      categoryName: 'Fuel',
      categoryId: '5e2726b7-0143-4790-9baa-76e6bd626425',
      frequency: 'yearly',
      metrics: [
        DefaultGoalMetricPreset(
          id: 'metric_road_miles',
          name: 'Km',
          formula: 'SUM(Distance)',
          targetCondition: '>=',
          targetValue: 5000.0,
          minTarget: 5000.0,
          displayFormat: '{value} / {target_low}',
        ),
      ],
    ),
    DefaultGoalPreset(
      id: 'preset_goal_pace_up',
      title: 'Pace up',
      description: 'Improve weekly average running pace toward a target.',
      categoryName: 'Runs',
      categoryId: '3878d39a-3dac-44cd-b235-89a89179372c',
      goalType: 'milestone',
      targetCondition: 'atMost',
      frequency: 'weekly',
      metrics: [
        DefaultGoalMetricPreset(
          id: 'metric_pace',
          name: 'Pace',
          formula: 'WEEKLY_AVG(Pace)',
          targetCondition: '<=',
          targetValue: 5.5,
          maxTarget: 5.5,
          displayFormat: '{value} / {target_low}',
        ),
      ],
    ),
    DefaultGoalPreset(
      id: 'preset_goal_playtime_cap',
      title: 'Weekly playtime',
      description: 'Keep weekly gaming time balanced.',
      categoryName: 'Gaming',
      categoryId: '1f2c71a9-b62c-47a0-aafe-3638f4ea14a3',
      targetCondition: 'atMost',
      frequency: 'weekly',
      metrics: [
        DefaultGoalMetricPreset(
          id: 'metric_playtime',
          name: 'Time played',
          formula: 'SUM(Time played)',
          targetCondition: '<=',
          targetValue: 600.0,
          maxTarget: 600.0,
          displayFormat: '{value} / {target_low}',
        ),
      ],
    ),
  ];
}

/// Pre-configured starter custom dashboards matching official default setups.
class DefaultCustomDashboardPreset {
  final String id;
  final String title;
  final List<String> templateIds;
  final CustomDashboardVariant variant;
  final String formula;
  final String? unitLabel;
  final List<GoalMetricDefinition> metrics;
  final GoalFrequency? frequency;
  final TagMultiMode tagMultiMode;
  final List<String> selectedTags;
  final List<String> excludeTags;
  final int colSpan;

  const DefaultCustomDashboardPreset({
    required this.id,
    required this.title,
    required this.templateIds,
    required this.variant,
    this.formula = 'COUNT',
    this.unitLabel,
    this.metrics = const [],
    this.frequency = GoalFrequency.monthly,
    this.tagMultiMode = TagMultiMode.primaryOnly,
    this.selectedTags = const [],
    this.excludeTags = const [],
    this.colSpan = 3,
  });

  /// Converts this preset into a [CustomDashboardConfig] ready for persistence.
  CustomDashboardConfig toConfig() {
    return CustomDashboardConfig(
      id: id,
      title: title,
      templateId: templateIds.length == 1 ? templateIds.first : null,
      templateIds: templateIds,
      variant: variant,
      formula: formula,
      unitLabel: unitLabel,
      metrics: metrics,
      frequency: frequency,
      tagMultiMode: tagMultiMode,
      selectedTags: selectedTags,
      excludeTags: excludeTags,
      includeOverdue: true,
      aggregation: DashboardAggregation.auto,
      createdAt: DateTime.now(),
    );
  }

  /// Official preset custom dashboards pinned to Home when their categories exist.
  static const List<DefaultCustomDashboardPreset> presets = [
    DefaultCustomDashboardPreset(
      id: '4668f8c2',
      title: 'Meals',
      templateIds: ['322fa7ca-8d7e-4086-bbe1-80653a1af402'],
      variant: CustomDashboardVariant.composition,
      formula: 'SUM(Calories)',
      unitLabel: 'kcal',
      frequency: GoalFrequency.daily,
      colSpan: 3,
      metrics: [
        GoalMetricDefinition(
          id: 'm1',
          name: 'Calories',
          formula: 'SUM(Calories)',
          displayFormat: 'kcal',
          targetCondition: GoalCondition.atLeast,
        ),
        GoalMetricDefinition(
          id: 'm2',
          name: 'Protein',
          formula: 'SUM(Protein)',
          displayFormat: 'g',
          targetCondition: GoalCondition.atLeast,
        ),
        GoalMetricDefinition(
          id: 'm3',
          name: 'Carbs',
          formula: 'SUM(Carbs)',
          displayFormat: 'g',
          targetCondition: GoalCondition.atLeast,
        ),
        GoalMetricDefinition(
          id: 'm4',
          name: 'Fats',
          formula: 'SUM(Fats)',
          displayFormat: 'g',
          targetCondition: GoalCondition.atLeast,
        ),
        GoalMetricDefinition(
          id: 'm5',
          name: 'Fiber',
          formula: 'SUM(Fiber)',
          displayFormat: 'g',
          targetCondition: GoalCondition.atLeast,
        ),
      ],
    ),
    DefaultCustomDashboardPreset(
      id: 'a495165d',
      title: 'Upcoming expenses',
      templateIds: ['ed3b2d4d-5835-4825-ad2e-63ffbd9f266d'],
      variant: CustomDashboardVariant.upcoming,
      formula: 'SUM(Amount)',
      unitLabel: '₹',
      frequency: GoalFrequency.monthly,
      colSpan: 1,
      metrics: [
        GoalMetricDefinition(
          id: 'm1',
          name: '',
          formula: 'SUM(Amount)',
          displayFormat: '₹',
          targetCondition: GoalCondition.atLeast,
        ),
      ],
    ),
    DefaultCustomDashboardPreset(
      id: '7b7e32dc',
      title: 'Finances',
      templateIds: ['ed3b2d4d-5835-4825-ad2e-63ffbd9f266d'],
      variant: CustomDashboardVariant.composition,
      formula: 'SUM(Amount)',
      unitLabel: '₹',
      frequency: GoalFrequency.monthly,
      colSpan: 3,
      metrics: [
        GoalMetricDefinition(
          id: 'm1',
          name: '',
          formula: 'SUM(Amount)',
          displayFormat: '₹',
          targetCondition: GoalCondition.atLeast,
        ),
      ],
    ),
    DefaultCustomDashboardPreset(
      id: '13c77dc2',
      title: 'Muscle',
      templateIds: [
        'cfcd7553-34fd-45f0-a03f-6b02edb50f89',
        'b30a7651-ceea-46e2-9f67-d0deda64d9c5',
      ],
      variant: CustomDashboardVariant.composition,
      formula: 'COUNT',
      frequency: GoalFrequency.weekly,
      tagMultiMode: TagMultiMode.eachTag,
      colSpan: 3,
      metrics: [
        GoalMetricDefinition(
          id: 'm1',
          name: '',
          formula: 'COUNT',
          targetCondition: GoalCondition.atLeast,
        ),
      ],
    ),
    DefaultCustomDashboardPreset(
      id: '0d4e09fb',
      title: 'Odometer',
      templateIds: ['5e2726b7-0143-4790-9baa-76e6bd626425'],
      variant: CustomDashboardVariant.summary,
      formula: 'SUM(Distance)',
      unitLabel: 'km',
      colSpan: 1,
      metrics: [
        GoalMetricDefinition(
          id: 'm1',
          name: '',
          formula: 'SUM(Distance)',
          displayFormat: 'km',
          targetCondition: GoalCondition.atLeast,
        ),
      ],
    ),
    DefaultCustomDashboardPreset(
      id: '88932170',
      title: 'Completion',
      templateIds: ['1f2c71a9-b62c-47a0-aafe-3638f4ea14a3'],
      variant: CustomDashboardVariant.composition,
      formula: 'COUNT',
      selectedTags: ['Completed', 'Played', 'Playing', 'Wishlist'],
      colSpan: 3,
      metrics: [
        GoalMetricDefinition(
          id: 'm1',
          name: '',
          formula: 'COUNT',
          targetCondition: GoalCondition.atLeast,
        ),
      ],
    ),
    DefaultCustomDashboardPreset(
      id: 'be3c27f6',
      title: 'Total playtime',
      templateIds: ['1f2c71a9-b62c-47a0-aafe-3638f4ea14a3'],
      variant: CustomDashboardVariant.summary,
      formula: 'SUM(Time played)',
      colSpan: 1,
      metrics: [
        GoalMetricDefinition(
          id: 'm1',
          name: '',
          formula: 'SUM(Time played)',
          targetCondition: GoalCondition.atLeast,
        ),
      ],
    ),
    DefaultCustomDashboardPreset(
      id: 'preset_dash_weight',
      title: 'Body weight',
      templateIds: ['68e1c853-e14c-460c-b006-db632431c8e5'],
      variant: CustomDashboardVariant.summary,
      formula: 'LATEST(Weight)',
      unitLabel: 'kg',
      colSpan: 1,
      metrics: [
        GoalMetricDefinition(
          id: 'm1',
          name: '',
          formula: 'LATEST(Weight)',
          displayFormat: 'kg',
          targetCondition: GoalCondition.atLeast,
        ),
      ],
    ),
    DefaultCustomDashboardPreset(
      id: 'preset_dash_runs',
      title: 'Run distance',
      templateIds: ['3878d39a-3dac-44cd-b235-89a89179372c'],
      variant: CustomDashboardVariant.summary,
      formula: 'SUM(Distance)',
      unitLabel: 'km',
      frequency: GoalFrequency.monthly,
      colSpan: 1,
      metrics: [
        GoalMetricDefinition(
          id: 'm1',
          name: '',
          formula: 'SUM(Distance)',
          displayFormat: 'km',
          targetCondition: GoalCondition.atLeast,
        ),
      ],
    ),
    DefaultCustomDashboardPreset(
      id: 'preset_dash_workout',
      title: 'Workout time',
      templateIds: ['eb3d15a2-b5c5-4118-a767-fc9b4a2ef5b6'],
      variant: CustomDashboardVariant.summary,
      formula: 'SUM(Duration)',
      frequency: GoalFrequency.weekly,
      colSpan: 1,
      metrics: [
        GoalMetricDefinition(
          id: 'm1',
          name: '',
          formula: 'SUM(Duration)',
          targetCondition: GoalCondition.atLeast,
        ),
      ],
    ),
  ];

  /// Helper to encode [metrics] JSON when needed.
  static String encodeMetricsJson(List<DefaultGoalMetricPreset> metrics) {
    return jsonEncode(
      metrics
          .map(
            (m) => {
              'id': m.id,
              'name': m.name,
              'formula': m.formula,
              'displayFormat': m.displayFormat,
              'targetCondition': m.targetCondition == '<=' ? 'atMost' : 'atLeast',
              'sortOrder': 0,
            },
          )
          .toList(),
    );
  }
}

/// Pre-configured starter automations matching official default setups.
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
      targetCategoryName: 'Finances',
      targetCategoryId: 'ed3b2d4d-5835-4825-ad2e-63ffbd9f266d',
      rule: AutomationRule(
        id: 'auto_1795265221613',
        name: 'Fuel',
        targetTemplateId: 'ed3b2d4d-5835-4825-ad2e-63ffbd9f266d',
        tags: ['Fuel'],
        numericFormulas: {1: '[Amount]'},
        isEnabled: true,
      ),
    ),
  ];
}

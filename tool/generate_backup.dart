// ignore_for_file: avoid_print, deprecated_member_use, curly_braces_in_flow_control_structures, unnecessary_brace_in_string_interps
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:sqlite3/sqlite3.dart';

void main() {
  print('Starting backup database generation...');
  final sqliteFile = File('test_backup.sqlite');
  final sqlFile = File('test_backup.sql');

  if (sqliteFile.existsSync()) sqliteFile.deleteSync();
  if (sqlFile.existsSync()) sqlFile.deleteSync();

  final db = sqlite3.open(sqliteFile.path);

  // 1. Setup schema
  db.execute('PRAGMA user_version = 11;');
  db.execute('PRAGMA foreign_keys = OFF;');

  db.execute('''
    CREATE TABLE templates (
      id TEXT NOT NULL PRIMARY KEY,
      name TEXT NOT NULL,
      description TEXT,
      template_type TEXT NOT NULL DEFAULT 'standard',
      allows_self_grouping INTEGER NOT NULL DEFAULT 0,
      icon TEXT,
      color_seed INTEGER,
      is_pinned_to_dashboard INTEGER NOT NULL DEFAULT 0,
      numeric1_label TEXT,
      numeric2_label TEXT,
      numeric3_label TEXT,
      numeric4_label TEXT,
      numeric5_label TEXT,
      numeric6_label TEXT,
      numeric7_label TEXT,
      numeric8_label TEXT,
      numeric9_label TEXT,
      numeric10_label TEXT,
      unit1_label TEXT,
      unit2_label TEXT,
      unit3_label TEXT,
      unit4_label TEXT,
      unit5_label TEXT,
      unit6_label TEXT,
      unit7_label TEXT,
      unit8_label TEXT,
      unit9_label TEXT,
      unit10_label TEXT,
      string1_label TEXT,
      string2_label TEXT,
      string3_label TEXT,
      fields_config_json TEXT,
      display_format TEXT
    );
  ''');
  db.execute('CREATE INDEX idx_templates_name ON templates (name);');

  db.execute('''
    CREATE TABLE logs (
      id TEXT NOT NULL PRIMARY KEY,
      template_id TEXT NOT NULL REFERENCES templates (id),
      parent_log_id TEXT,
      repetitive_log_id TEXT,
      installment_index INTEGER,
      log_time INTEGER NOT NULL,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      tag1 TEXT,
      tag2 TEXT,
      tag3 TEXT,
      tag4 TEXT,
      tag5 TEXT,
      tag6 TEXT,
      tag7 TEXT,
      tag8 TEXT,
      tag9 TEXT,
      tag10 TEXT,
      name TEXT,
      numeric1 REAL,
      unit1 TEXT,
      numeric2 REAL,
      unit2 TEXT,
      numeric3 REAL,
      unit3 TEXT,
      numeric4 REAL,
      unit4 TEXT,
      numeric5 REAL,
      unit5 TEXT,
      numeric6 REAL,
      unit6 TEXT,
      numeric7 REAL,
      unit7 TEXT,
      numeric8 REAL,
      unit8 TEXT,
      numeric9 REAL,
      unit9 TEXT,
      numeric10 REAL,
      unit10 TEXT,
      child_count INTEGER,
      string1 TEXT,
      string2 TEXT,
      string3 TEXT,
      metadata_json TEXT
    );
  ''');
  db.execute('CREATE INDEX idx_logs_template_id ON logs (template_id);');
  db.execute('CREATE INDEX idx_logs_time ON logs (log_time);');

  db.execute('''
    CREATE TABLE deleted_logs (
      id TEXT NOT NULL PRIMARY KEY,
      template_id TEXT NOT NULL,
      parent_log_id TEXT,
      repetitive_log_id TEXT,
      installment_index INTEGER,
      log_time INTEGER NOT NULL,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      deleted_at INTEGER NOT NULL,
      tag1 TEXT, tag2 TEXT, tag3 TEXT, tag4 TEXT, tag5 TEXT,
      tag6 TEXT, tag7 TEXT, tag8 TEXT, tag9 TEXT, tag10 TEXT,
      name TEXT,
      numeric1 REAL, unit1 TEXT,
      numeric2 REAL, unit2 TEXT,
      numeric3 REAL, unit3 TEXT,
      numeric4 REAL, unit4 TEXT,
      numeric5 REAL, unit5 TEXT,
      numeric6 REAL, unit6 TEXT,
      numeric7 REAL, unit7 TEXT,
      numeric8 REAL, unit8 TEXT,
      numeric9 REAL, unit9 TEXT,
      numeric10 REAL, unit10 TEXT,
      child_count INTEGER,
      string1 TEXT, string2 TEXT, string3 TEXT,
      metadata_json TEXT
    );
  ''');
  db.execute('CREATE INDEX idx_deleted_logs_template ON deleted_logs (template_id);');

  db.execute('''
    CREATE TABLE tags (
      id TEXT NOT NULL PRIMARY KEY,
      template_id TEXT NOT NULL REFERENCES templates (id),
      name TEXT NOT NULL,
      icon TEXT,
      color_seed INTEGER
    );
  ''');

  db.execute('''
    CREATE TABLE log_relations (
      id TEXT NOT NULL PRIMARY KEY,
      parent_log_id TEXT NOT NULL REFERENCES logs (id),
      child_log_id TEXT NOT NULL REFERENCES logs (id),
      created_at INTEGER NOT NULL
    );
  ''');
  db.execute('CREATE INDEX idx_log_relations_parent ON log_relations (parent_log_id);');
  db.execute('CREATE INDEX idx_log_relations_child ON log_relations (child_log_id);');

  db.execute('''
    CREATE TABLE repetitive_logs (
      id TEXT NOT NULL PRIMARY KEY,
      template_id TEXT NOT NULL REFERENCES templates (id),
      name TEXT,
      frequency TEXT NOT NULL,
      day_of_week INTEGER,
      day_of_month INTEGER,
      month_of_year INTEGER,
      scheduled_time TEXT,
      start_date INTEGER NOT NULL,
      end_date INTEGER,
      total_count INTEGER,
      completed_count INTEGER NOT NULL DEFAULT 0,
      next_due_date INTEGER NOT NULL,
      is_active INTEGER NOT NULL DEFAULT 1,
      numeric1 REAL, numeric2 REAL, numeric3 REAL, numeric4 REAL, numeric5 REAL,
      numeric6 REAL, numeric7 REAL, numeric8 REAL, numeric9 REAL, numeric10 REAL,
      string1 TEXT, string2 TEXT, string3 TEXT,
      tag1 TEXT, tag2 TEXT, tag3 TEXT, tag4 TEXT, tag5 TEXT,
      tag6 TEXT, tag7 TEXT, tag8 TEXT, tag9 TEXT, tag10 TEXT,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL
    );
  ''');
  db.execute('CREATE INDEX idx_repetitive_logs_template ON repetitive_logs (template_id);');
  db.execute('CREATE INDEX idx_repetitive_logs_due ON repetitive_logs (next_due_date);');

  db.execute('''
    CREATE TABLE scheduled_logs (
      id TEXT NOT NULL PRIMARY KEY,
      template_id TEXT NOT NULL REFERENCES templates (id),
      repetitive_log_id TEXT,
      parent_log_id TEXT,
      installment_index INTEGER,
      scheduled_date INTEGER NOT NULL,
      name TEXT,
      numeric1 REAL, unit1 TEXT,
      numeric2 REAL, unit2 TEXT,
      numeric3 REAL, unit3 TEXT,
      numeric4 REAL, unit4 TEXT,
      numeric5 REAL, unit5 TEXT,
      numeric6 REAL, unit6 TEXT,
      numeric7 REAL, unit7 TEXT,
      numeric8 REAL, unit8 TEXT,
      numeric9 REAL, unit9 TEXT,
      numeric10 REAL, unit10 TEXT,
      child_count INTEGER,
      string1 TEXT, string2 TEXT, string3 TEXT,
      tag1 TEXT, tag2 TEXT, tag3 TEXT, tag4 TEXT, tag5 TEXT,
      tag6 TEXT, tag7 TEXT, tag8 TEXT, tag9 TEXT, tag10 TEXT,
      metadata_json TEXT,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL
    );
  ''');
  db.execute('CREATE INDEX idx_scheduled_logs_template ON scheduled_logs (template_id);');
  db.execute('CREATE INDEX idx_scheduled_logs_date ON scheduled_logs (scheduled_date);');
  db.execute('CREATE INDEX idx_scheduled_logs_repetitive ON scheduled_logs (repetitive_log_id);');

  db.execute('''
    CREATE TABLE goals (
      id TEXT NOT NULL PRIMARY KEY,
      template_id TEXT NOT NULL REFERENCES templates (id),
      title TEXT NOT NULL,
      notes TEXT,
      status TEXT NOT NULL DEFAULT 'active',
      goal_type TEXT NOT NULL DEFAULT 'recurring',
      target_condition TEXT NOT NULL DEFAULT 'atLeast',
      frequency TEXT,
      formula TEXT NOT NULL,
      unit_label TEXT,
      metrics_json TEXT,
      tag_filter_mode TEXT NOT NULL DEFAULT 'none',
      tag_filters_json TEXT,
      custom_start_of_day TEXT,
      custom_start_of_week INTEGER,
      custom_start_of_month INTEGER,
      custom_start_of_year INTEGER,
      sort_order INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL
    );
  ''');
  db.execute('CREATE INDEX idx_goals_template ON goals (template_id);');
  db.execute('CREATE INDEX idx_goals_status ON goals (status);');

  db.execute('''
    CREATE TABLE goal_versions (
      id TEXT NOT NULL PRIMARY KEY,
      goal_id TEXT NOT NULL REFERENCES goals (id),
      effective_from INTEGER NOT NULL,
      effective_to INTEGER,
      target_value REAL,
      min_target REAL,
      max_target REAL,
      start_value REAL,
      target_date INTEGER,
      metrics_targets_json TEXT,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL
    );
  ''');
  db.execute('CREATE INDEX idx_goal_versions_goal ON goal_versions (goal_id);');
  db.execute('CREATE INDEX idx_goal_versions_dates ON goal_versions (effective_from, effective_to);');

  db.execute('''
    CREATE TABLE app_settings_backup (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    );
  ''');

  print('Schema tables created successfully.');

  // Category IDs
  const nutritionId = '322fa7ca-8d7e-4086-bbe1-80653a1af402';
  const weightId = '68e1c853-e14c-460c-b006-db632431c8e5';
  const workoutId = 'eb3d15a2-b5c5-4118-a767-fc9b4a2ef5b6';
  const gymId = 'b30a7651-ceea-46e2-9f67-d0deda64d9c5';
  const runsId = '3878d39a-3dac-44cd-b235-89a89179372c';
  const financeId = 'ed3b2d4d-5835-4825-ad2e-63ffbd9f266d';
  const gamingId = '1f2c71a9-b62c-47a0-aafe-3638f4ea14a3';
  const fuelId = '5e2726b7-0143-4790-9baa-76e6bd626425';
  const dairyId = '49a2ce1b-c3c8-41b1-8c13-8c283587c2cf';

  // 2. Insert Templates
  final templateStmt = db.prepare('''
    INSERT INTO templates (
      id, name, description, template_type, allows_self_grouping, icon, color_seed, is_pinned_to_dashboard,
      numeric1_label, numeric2_label, numeric3_label, numeric4_label, numeric5_label, numeric6_label,
      numeric7_label, numeric8_label, numeric9_label, numeric10_label,
      unit1_label, unit2_label, unit3_label, unit4_label, unit5_label, unit6_label,
      unit7_label, unit8_label, unit9_label, unit10_label,
      string1_label, string2_label, string3_label, fields_config_json, display_format
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
  ''');

  // Nutrition
  templateStmt.execute([
    nutritionId, 'Nutrition', 'Calories, macros (protein, carbs, fats), and fibre', 'standard', 0, '🥗', 0xFFFF9800, 1,
    'Calories', 'Protein', 'Carbs', 'Fats', 'Fibre', null, null, null, null, null,
    'kcal', 'g', 'g', 'g', 'g', null, null, null, null, null,
    null, null, null,
    r'{"tagDescriptions":{"tag1":"Kind of meal: pre-workout, post-workout, breakfast, lunch, dinner, snack","tag2":"More details of the meal like junk, homemade, protein supplement","tag3":"Retaining tags can be anything"}}',
    '[Calories][kcal] • [Protein][g] Protein • [Carbs][g] Carbs • [Fats][g] Fats • [Fibre][g] Fibre'
  ]);

  // Weight
  templateStmt.execute([
    weightId, 'Weight', 'Daily weigh-ins', 'standard', 0, '⚖️', 0xFF009688, 1,
    'Weight', null, null, null, null, null, null, null, null, null,
    'kg', null, null, null, null, null, null, null, null, null,
    null, null, null,
    r'{"aggregations":{"numeric1":"LAST"},"allowedChildCategories":[]}',
    '[Weight] [kg]'
  ]);

  // Workout
  templateStmt.execute([
    workoutId, 'Workout', 'Workout sessions', 'standard', 0, '💪', 0xFFB39DDB, 1,
    'Session time', null, null, null, null, null, null, null, null, null,
    'min', null, null, null, null, null, null, null, null, null,
    null, null, null,
    r'{"allowedChildCategories":["b30a7651-ceea-46e2-9f67-d0deda64d9c5","3878d39a-3dac-44cd-b235-89a89179372c"]}',
    '[Session time][min]'
  ]);

  // Gym
  templateStmt.execute([
    gymId, 'Gym', 'Gym exercises', 'standard', 0, '🏋️', 0xFFE91E63, 0,
    'Weight', 'Reps', 'Sets', null, null, null, null, null, null, null,
    'kg', 'Reps', 'Sets', null, null, null, null, null, null, null,
    null, null, null,
    r'{"tagDescriptions":{"tag1":"Main muscle that exercise targets","tag2":"Other muscles can be added to the remaining tags"},"aggregations":{"numeric1":"AVG"},"editable":{"numeric1":true}}',
    '[Weight][kg] • [Reps][Reps] • [Sets][Sets]'
  ]);

  // Runs
  templateStmt.execute([
    runsId, 'Runs', 'Running workouts, distance, duration, and pace', 'standard', 0, '🏃', 0xFFE91E63, 1,
    'Distance', 'Duration', 'Pace', 'Avg heart rate', 'Max heart rate', null, null, null, null, null,
    'km', 'min', 'min/km', 'bpm', 'bpm', null, null, null, null, null,
    null, null, null,
    null,
    '[Distance][km] • [Duration][min] • [Pace][min/km] • Avg [Avg heart rate][bpm] • Max [Max heart rate][bpm]'
  ]);

  // Finance
  templateStmt.execute([
    financeId, 'Finance', 'Daily expenses, bills', 'standard', 0, '💰', 0xFF2E7D32, 1,
    'Amount', null, null, null, null, null, null, null, null, null,
    '₹', null, null, null, null, null, null, null, null, null,
    null, null, null,
    r'{"tagDescriptions":{"tag1":"Main category like Dining, Groceries, Bills, Bike, Fuel, etc.","tag2":"Subcategory of a main. For example, under bike we have:- Maintenance, Riding gear.."}}',
    '[₹] [Amount]'
  ]);

  // Gaming
  templateStmt.execute([
    gamingId, 'Gaming', 'Gaming library across', 'standard', 0, '🎮', 0xFF00BCD4, 0,
    'Time played hours', 'Time played minutes', 'Time played', null, null, null, null, null, null, null,
    'hr', 'min', 'hr', null, null, null, null, null, null, null,
    null, null, null,
    r'{"numeric3Formula":"num1 + num2 / 60","aggregations":{"numeric3":"SUM"},"editable":{"numeric3":false},"allowedChildCategories":[]}',
    '[Time played][hr]'
  ]);

  // Fuel (includes Fuel -> Finance automation in fields_config_json)
  templateStmt.execute([
    fuelId, 'Fuel', 'Vehicle distances, fuel refuels, and mileage', 'standard', 0, '⛽', 0xFF2196F3, 1,
    'Distance', 'Fuel', 'kmpl', 'Amount paid', 'Cost per litre', 'Cost per kilometre', null, null, null, null,
    'km', 'L', 'km/L', '₹', '₹/L', '₹/km', null, null, null, null,
    null, null, null,
    r'{"numeric3Formula":"num1 / num2","aggregations":{"numeric3":"AVG","numeric5":"AVG","numeric6":"AVG"},"numeric5Formula":"num4 / num2","numeric6Formula":"num4 / num1","editable":{"numeric3":false,"numeric5":false,"numeric6":false},"allowedChildCategories":["ed3b2d4d-5835-4825-ad2e-63ffbd9f266d"],"automations":[{"id":"auto_1795265221613","name":"Fuel","targetTemplateId":"ed3b2d4d-5835-4825-ad2e-63ffbd9f266d","tags":["Fuel"],"numericFormulas":{"1":"[Amount paid]"},"isEnabled":true}]}',
    '[kmpl][km/L] • [Cost per kilometre][₹/km]'
  ]);

  // Dairy
  templateStmt.execute([
    dairyId, 'Dairy', 'Make notes, group logs', 'standard', 0, '📝', 0xFF607D8B, 0,
    null, null, null, null, null, null, null, null, null, null,
    null, null, null, null, null, null, null, null, null, null,
    'Notes', null, null,
    null,
    null
  ]);
  templateStmt.dispose();

  // 3. Insert Starter Tags
  final tagStmt = db.prepare('INSERT INTO tags (id, template_id, name, icon, color_seed) VALUES (?, ?, ?, ?, ?);');
  void addTag(String templateId, String name, String? icon) {
    final id = 'tag_${name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_')}_${templateId.substring(0, 4)}';
    tagStmt.execute([id, templateId, name, icon, null]);
  }

  // Nutrition tags
  final nutritionTags = [
    ["Breakfast", "🍳"], ["Lunch", "🥪"], ["Dinner", "🍲"], ["Snack", "🍎"], ["Pre-Workout", "⚡"],
    ["Homemade", "🏠"], ["Eggs", "🥚"], ["Chicken", "🍗"], ["Rice", "🍚"], ["Dal", "🍲"],
    ["Salad", "🥗"], ["Fruit", "🍐"], ["Nuts", "🥜"], ["Protein", "💪"], ["Supplement", "🥤"],
    ["Biryani", "🍛"], ["Cheat", "🍬"], ["Dairy", "🥛"]
  ];
  for (final t in nutritionTags) addTag(nutritionId, t[0], t[1]);

  // Weight tags
  final weightTags = [["Morning", "🌅"], ["Evening", "🌙"], ["Fasted", "⚡"], ["Post-Workout", "💪"]];
  for (final t in weightTags) addTag(weightId, t[0], t[1]);

  // Gym tags
  final gymTags = [
    ["Upper Chest", "🫁"], ["Front Delts", "🤷"], ["Triceps", "💪"], ["Quadriceps", "🦵"],
    ["Glutes", "🍑"], ["Calves", "🦶"], ["Mid Back", "🔙"], ["Lats", "🦇"], ["Biceps", "💪"],
    ["Mid Chest", "🫁"], ["Hamstrings", "🦵"], ["Lower Back", "🔙"], ["Abs", "🎯"],
    ["Upper Body", "🏋️"], ["Full Body", "🏋️"]
  ];
  for (final t in gymTags) addTag(gymId, t[0], t[1]);

  // Runs tags
  final runsTags = [
    ["Easy Run", "👟"], ["Intervals", "⚡"], ["Long Run", "🏅"], ["Tempo", "⏱️"],
    ["Outdoor", "🌳"], ["Treadmill", "🏃‍♂️"]
  ];
  for (final t in runsTags) addTag(runsId, t[0], t[1]);

  // Finance tags
  final financeTags = [
    ["Food", "🍔"], ["Groceries", "🛒"], ["Transport", "🚕"], ["Shopping", "🛍️"],
    ["Entertainment", "🍿"], ["Salary", "💵"], ["Dining", "🍽️"], ["Bike", "🏍️"],
    ["Fuel", "⛽"], ["Bills & Fees", "🧾"], ["Maintenance", "🔧"], ["Medical", "🏥"],
    ["Repetitive", "repeat_rounded"], ["Imported", "file_download_outlined"]
  ];
  for (final t in financeTags) addTag(financeId, t[0], t[1]);

  // Gaming tags
  final gamingTags = [
    ["Completed", "✅"], ["Favourite", "⭐"], ["Played", "☑️"], ["Playing", "▶️"],
    ["Adventure", "🗺️"], ["Role-playing (RPG)", "🧙"], ["Shooter", "🔫"], ["Strategy", "♟️"]
  ];
  for (final t in gamingTags) addTag(gamingId, t[0], t[1]);

  // Fuel tags
  final fuelTags = [["Commute", "🏢"], ["City", "🏙️"], ["Highway", "🛣️"], ["Refuel", "⛽"], ["Maintenance", "🔧"]];
  for (final t in fuelTags) addTag(fuelId, t[0], t[1]);

  // Dairy tags
  addTag(dairyId, "Reflections", "📝");
  addTag(dairyId, "Milestones", "🏆");
  tagStmt.dispose();

  // 4. Insert Automations (Repetitive Schedules)
  final repStmt = db.prepare('''
    INSERT INTO repetitive_logs (
      id, template_id, name, frequency, day_of_week, day_of_month, month_of_year, scheduled_time,
      start_date, end_date, total_count, completed_count, next_due_date, is_active,
      numeric1, numeric2, numeric3, numeric4, numeric5, numeric6, numeric7, numeric8, numeric9, numeric10,
      string1, string2, string3, tag1, tag2, tag3, tag4, tag5, tag6, tag7, tag8, tag9, tag10,
      created_at, updated_at
    ) VALUES (
      ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?
    );
  ''');

  final now = DateTime(2026, 11, 24, 12, 0, 0);
  final start3Months = DateTime(2026, 8, 25, 8, 0, 0);
  final nowSec = now.millisecondsSinceEpoch ~/ 1000;
  final startSec = start3Months.millisecondsSinceEpoch ~/ 1000;

  // Repetitive Rent: 25,000 on 1st of month
  repStmt.execute([
    'rep_rent_monthly', financeId, 'Monthly Rent', 'monthly', null, 1, null, '10:00',
    startSec, null, null, 3, DateTime(2026, 12, 1, 10, 0).millisecondsSinceEpoch ~/ 1000, 1,
    25000.0, null, null, null, null, null, null, null, null, null,
    'Apartment rent transfer', null, null,
    'Bills & Fees', 'Repetitive', null, null, null, null, null, null, null, null,
    startSec, nowSec
  ]);

  // Repetitive Internet: 999 on 10th of month
  repStmt.execute([
    'rep_internet_monthly', financeId, 'Broadband Internet', 'monthly', null, 10, null, '11:00',
    startSec, null, null, 3, DateTime(2026, 12, 10, 11, 0).millisecondsSinceEpoch ~/ 1000, 1,
    999.0, null, null, null, null, null, null, null, null, null,
    'Fiber broadband connection', null, null,
    'Bills & Fees', 'Repetitive', null, null, null, null, null, null, null, null,
    startSec, nowSec
  ]);

  // Repetitive Netflix: 649 on 15th of month
  repStmt.execute([
    'rep_netflix_monthly', financeId, 'Netflix Subscription', 'monthly', null, 15, null, '09:00',
    startSec, null, null, 3, DateTime(2026, 12, 15, 9, 0).millisecondsSinceEpoch ~/ 1000, 1,
    649.0, null, null, null, null, null, null, null, null, null,
    'Streaming subscription', null, null,
    'Bills & Fees', 'Entertainment', 'Repetitive', null, null, null, null, null, null, null,
    startSec, nowSec
  ]);
  repStmt.dispose();

  // 5. Insert Goals & Goal Versions
  final goalStmt = db.prepare('''
    INSERT INTO goals (
      id, template_id, title, notes, status, goal_type, target_condition, frequency, formula,
      unit_label, metrics_json, tag_filter_mode, tag_filters_json,
      custom_start_of_day, custom_start_of_week, custom_start_of_month, custom_start_of_year,
      sort_order, created_at, updated_at
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
  ''');

  final verStmt = db.prepare('''
    INSERT INTO goal_versions (
      id, goal_id, effective_from, effective_to, target_value, min_target, max_target, start_value,
      target_date, metrics_targets_json, created_at, updated_at
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
  ''');

  // Goal 1: Macros (Nutrition, Daily)
  final macrosMetricsJson = jsonEncode([
    {
      'id': 'metric_protein',
      'name': 'Protein',
      'formula': 'SUM(Protein)',
      'displayFormat': '{value} / ≥ {target_low}',
      'targetCondition': 'atLeast',
      'sortOrder': 0,
    },
    {
      'id': 'metric_carbs',
      'name': 'Carbs',
      'formula': 'SUM(Carbs)',
      'displayFormat': '{value} / ≤ {target_low}',
      'targetCondition': 'atMost',
      'sortOrder': 1,
    },
    {
      'id': 'metric_fats',
      'name': 'Fats',
      'formula': 'SUM(Fats)',
      'displayFormat': '{value} / ≤ {target_low}',
      'targetCondition': 'atMost',
      'sortOrder': 2,
    }
  ]);
  final macrosTargetsJson = jsonEncode({
    'metric_protein': {'targetValue': 120.0, 'minTarget': 120.0, 'condition': 'atLeast'},
    'metric_carbs': {'targetValue': 250.0, 'maxTarget': 250.0, 'condition': 'atMost'},
    'metric_fats': {'targetValue': 70.0, 'maxTarget': 70.0, 'condition': 'atMost'}
  });

  goalStmt.execute([
    'preset_goal_macros', nutritionId, 'Macros', 'Daily targets for protein, carbohydrates, and fats intake.',
    'active', 'recurring', 'atLeast', 'daily', 'SUM(Protein)', 'g', macrosMetricsJson,
    'none', null, null, null, null, null, 0, startSec, nowSec
  ]);
  verStmt.execute([
    'ver_macros_1', 'preset_goal_macros', startSec, null, 120.0, 120.0, 250.0, null, null,
    macrosTargetsJson, startSec, nowSec
  ]);

  // Goal 2: All expenses (Finance, Monthly)
  final expensesMetricsJson = jsonEncode([
    {
      'id': 'metric_amount',
      'name': 'Amount',
      'formula': 'SUM(Amount)',
      'displayFormat': '{value} / ≤ {target_low}',
      'targetCondition': 'atMost',
      'sortOrder': 0,
    }
  ]);
  final expensesTargetsJson = jsonEncode({
    'metric_amount': {'targetValue': 15000.0, 'maxTarget': 15000.0, 'condition': 'atMost'}
  });

  goalStmt.execute([
    'preset_goal_all_expenses', financeId, 'All expenses', 'Monthly budget cap across all personal expenditures.',
    'active', 'recurring', 'atMost', 'monthly', 'SUM(Amount)', '₹', expensesMetricsJson,
    'none', null, null, null, null, null, 1, startSec, nowSec
  ]);
  verStmt.execute([
    'ver_expenses_1', 'preset_goal_all_expenses', startSec, null, 15000.0, null, 15000.0, null, null,
    expensesTargetsJson, startSec, nowSec
  ]);

  // Goal 3: Thread the needle (Nutrition, Daily Calories between 2000 and 2200)
  final caloriesMetricsJson = jsonEncode([
    {
      'id': 'metric_calories',
      'name': 'Calories',
      'formula': 'SUM(Calories)',
      'displayFormat': '{value} / {target_low} - {target_high}',
      'targetCondition': 'between',
      'sortOrder': 0,
    }
  ]);
  final caloriesTargetsJson = jsonEncode({
    'metric_calories': {'targetValue': 2100.0, 'minTarget': 2000.0, 'maxTarget': 2200.0, 'condition': 'between'}
  });

  goalStmt.execute([
    'preset_goal_thread_the_needle', nutritionId, 'Thread the needle', 'Hit the daily caloric sweet spot between 2000 and 2200 kcal.',
    'active', 'recurring', 'between', 'daily', 'SUM(Calories)', 'kcal', caloriesMetricsJson,
    'none', null, null, null, null, null, 2, startSec, nowSec
  ]);
  verStmt.execute([
    'ver_thread_needle_1', 'preset_goal_thread_the_needle', startSec, null, 2100.0, 2000.0, 2200.0, null, null,
    caloriesTargetsJson, startSec, nowSec
  ]);

  // Goal 4: Weekly Running (Runs, Weekly >= 15 km)
  final runningMetricsJson = jsonEncode([
    {
      'id': 'metric_running_dist',
      'name': 'Distance',
      'formula': 'SUM(Distance)',
      'displayFormat': '{value} / ≥ {target_low}',
      'targetCondition': 'atLeast',
      'sortOrder': 0,
    }
  ]);
  final runningTargetsJson = jsonEncode({
    'metric_running_dist': {'targetValue': 15.0, 'minTarget': 15.0, 'condition': 'atLeast'}
  });

  goalStmt.execute([
    'goal_weekly_running', runsId, 'Weekly Running', 'Run at least 15 km every week.',
    'active', 'recurring', 'atLeast', 'weekly', 'SUM(Distance)', 'km', runningMetricsJson,
    'none', null, null, null, null, null, 3, startSec, nowSec
  ]);
  verStmt.execute([
    'ver_running_1', 'goal_weekly_running', startSec, null, 15.0, 15.0, null, null, null,
    runningTargetsJson, startSec, nowSec
  ]);

  // Goal 5: Reach 72 kg (Weight, Milestone target 72 kg)
  final weightMetricsJson = jsonEncode([
    {
      'id': 'metric_weight',
      'name': 'Weight',
      'formula': 'LAST(Weight)',
      'displayFormat': '{value} / ≤ {target_low}',
      'targetCondition': 'atMost',
      'sortOrder': 0,
    }
  ]);
  final weightTargetsJson = jsonEncode({
    'metric_weight': {'startValue': 75.4, 'targetValue': 72.0, 'maxTarget': 72.0, 'condition': 'atMost'}
  });

  final targetDateSec = DateTime(2026, 12, 31, 23, 59, 59).millisecondsSinceEpoch ~/ 1000;
  goalStmt.execute([
    'goal_weight_target', weightId, 'Reach 72 kg', 'Target weigh-in by end of year.',
    'active', 'milestone', 'atMost', null, 'LAST(Weight)', 'kg', weightMetricsJson,
    'none', null, null, null, null, null, 4, startSec, nowSec
  ]);
  verStmt.execute([
    'ver_weight_1', 'goal_weight_target', startSec, null, 72.0, null, 72.0, 75.4, targetDateSec,
    weightTargetsJson, startSec, nowSec
  ]);

  goalStmt.dispose();
  verStmt.dispose();
  print('Templates, tags, automations, and goals configured.');

  // 6. Generate 3 Months of Realistic Logs (Aug 25 to Nov 24, 2026)
  final logStmt = db.prepare('''
    INSERT INTO logs (
      id, template_id, parent_log_id, repetitive_log_id, installment_index,
      log_time, created_at, updated_at,
      tag1, tag2, tag3, tag4, tag5, tag6, tag7, tag8, tag9, tag10,
      name,
      numeric1, unit1, numeric2, unit2, numeric3, unit3, numeric4, unit4, numeric5, unit5,
      numeric6, unit6, numeric7, unit7, numeric8, unit8, numeric9, unit9, numeric10, unit10,
      child_count, string1, string2, string3, metadata_json
    ) VALUES (
      ?, ?, ?, ?, ?,
      ?, ?, ?,
      ?, ?, ?, ?, ?, ?, ?, ?, ?, ?,
      ?,
      ?, ?, ?, ?, ?, ?, ?, ?, ?, ?,
      ?, ?, ?, ?, ?, ?, ?, ?, ?, ?,
      ?, ?, ?, ?, ?
    );
  ''');

  final relationStmt = db.prepare('''
    INSERT INTO log_relations (id, parent_log_id, child_log_id, created_at) VALUES (?, ?, ?, ?);
  ''');

  int logCounter = 0;
  String nextLogId() {
    logCounter++;
    return 'log_${logCounter.toString().padLeft(6, '0')}';
  }

  final random = Random(42); // deterministic seed for reproducible realistic data

  // Day-by-day generation for 91 days
  final daysTotal = 91;
  double currentWeight = 75.4;

  for (int dayOffset = 0; dayOffset <= daysTotal; dayOffset++) {
    final curDate = start3Months.add(Duration(days: dayOffset));
    final isWeekend = curDate.weekday == DateTime.saturday || curDate.weekday == DateTime.sunday;

    // --- WEIGHT LOGS (Daily or every other day morning) ---
    if (dayOffset % 2 == 0 || dayOffset > 80) {
      // Steady gradual weight drop with realistic small day-to-day noise
      final weightNoise = (random.nextDouble() - 0.48) * 0.35;
      currentWeight = (75.4 - (dayOffset / daysTotal) * 3.1) + weightNoise;
      final roundedWeight = (currentWeight * 10).round() / 10.0;
      final weightLogTime = DateTime(curDate.year, curDate.month, curDate.day, 7, 30 + random.nextInt(20));
      final wSec = weightLogTime.millisecondsSinceEpoch ~/ 1000;

      logStmt.execute([
        nextLogId(), weightId, null, null, null,
        wSec, wSec, wSec,
        'Morning', 'Fasted', null, null, null, null, null, null, null, null,
        'Morning weigh-in',
        roundedWeight, 'kg', null, null, null, null, null, null, null, null,
        null, null, null, null, null, null, null, null, null, null,
        null, null, null, null, null
      ]);
    }

    // --- NUTRITION LOGS (Breakfast, Lunch, Dinner, and Afternoon Snack) ---
    // 1. Breakfast (8:30 AM)
    final bTime = DateTime(curDate.year, curDate.month, curDate.day, 8, 30);
    final bSec = bTime.millisecondsSinceEpoch ~/ 1000;
    final bCal = 420.0 + random.nextInt(80);
    final bProt = 28.0 + random.nextInt(10);
    final bCarb = 35.0 + random.nextInt(15);
    final bFat = 14.0 + random.nextInt(6);
    final bFib = 6.0 + random.nextInt(4);

    logStmt.execute([
      nextLogId(), nutritionId, null, null, null,
      bSec, bSec, bSec,
      'Breakfast', 'Eggs', 'Homemade', null, null, null, null, null, null, null,
      'Eggs, toast & black coffee',
      bCal, 'kcal', bProt, 'g', bCarb, 'g', bFat, 'g', bFib, 'g',
      null, null, null, null, null, null, null, null, null, null,
      null, null, null, null, null
    ]);

    // 2. Lunch (1:15 PM)
    final lTime = DateTime(curDate.year, curDate.month, curDate.day, 13, 15);
    final lSec = lTime.millisecondsSinceEpoch ~/ 1000;
    final isBiryani = isWeekend && random.nextDouble() > 0.6;
    final lCal = isBiryani ? 780.0 : 580.0 + random.nextInt(90);
    final lProt = 42.0 + random.nextInt(12);
    final lCarb = isBiryani ? 95.0 : 65.0 + random.nextInt(15);
    final lFat = isBiryani ? 24.0 : 16.0 + random.nextInt(6);
    final lFib = 7.0 + random.nextInt(4);

    logStmt.execute([
      nextLogId(), nutritionId, null, null, null,
      lSec, lSec, lSec,
      'Lunch', isBiryani ? 'Biryani' : 'Rice', isBiryani ? 'Cheat' : 'Chicken', 'Salad', null, null, null, null, null, null,
      isBiryani ? 'Weekend Chicken Biryani' : 'Rice, chicken curry & cucumber salad',
      lCal, 'kcal', lProt, 'g', lCarb, 'g', lFat, 'g', lFib, 'g',
      null, null, null, null, null, null, null, null, null, null,
      null, null, null, null, null
    ]);

    // 3. Evening Snack (5:30 PM)
    final sTime = DateTime(curDate.year, curDate.month, curDate.day, 17, 30);
    final sSec = sTime.millisecondsSinceEpoch ~/ 1000;
    final sCal = 280.0 + random.nextInt(50);
    final sProt = 26.0 + random.nextInt(6);
    final sCarb = 20.0 + random.nextInt(10);
    final sFat = 6.0 + random.nextInt(4);
    final sFib = 4.0 + random.nextInt(3);

    logStmt.execute([
      nextLogId(), nutritionId, null, null, null,
      sSec, sSec, sSec,
      'Snack', 'Protein', 'Supplement', 'Fruit', null, null, null, null, null, null,
      'Whey protein shake with apple',
      sCal, 'kcal', sProt, 'g', sCarb, 'g', sFat, 'g', sFib, 'g',
      null, null, null, null, null, null, null, null, null, null,
      null, null, null, null, null
    ]);

    // 4. Dinner (8:45 PM)
    final dTime = DateTime(curDate.year, curDate.month, curDate.day, 20, 45);
    final dSec = dTime.millisecondsSinceEpoch ~/ 1000;
    final dCal = 520.0 + random.nextInt(80);
    final dProt = 34.0 + random.nextInt(8);
    final dCarb = 55.0 + random.nextInt(15);
    final dFat = 14.0 + random.nextInt(5);
    final dFib = 8.0 + random.nextInt(4);

    logStmt.execute([
      nextLogId(), nutritionId, null, null, null,
      dSec, dSec, dSec,
      'Dinner', 'Dal', 'Homemade', 'Sabzi', null, null, null, null, null, null,
      'Yellow dal tadka, steamed rice & veggies',
      dCal, 'kcal', dProt, 'g', dCarb, 'g', dFat, 'g', dFib, 'g',
      null, null, null, null, null, null, null, null, null, null,
      null, null, null, null, null
    ]);

    // --- WORKOUT & GYM (Mon, Wed, Fri, Sat) ---
    if ([DateTime.monday, DateTime.wednesday, DateTime.friday, DateTime.saturday].contains(curDate.weekday)) {
      final wTime = DateTime(curDate.year, curDate.month, curDate.day, 18, 0);
      final wSec = wTime.millisecondsSinceEpoch ~/ 1000;
      final sessionTime = 55.0 + random.nextInt(20);
      final parentWorkoutId = nextLogId();

      // Parent Workout Log
      logStmt.execute([
        parentWorkoutId, workoutId, null, null, null,
        wSec, wSec, wSec,
        'Upper Body', null, null, null, null, null, null, null, null, null,
        curDate.weekday == DateTime.monday ? 'Push Day Session' : (curDate.weekday == DateTime.wednesday ? 'Pull Day Session' : 'Legs / Core Session'),
        sessionTime, 'min', null, null, null, null, null, null, null, null,
        null, null, null, null, null, null, null, null, null, null,
        3, null, null, null, null
      ]);

      // Child Gym Exercise 1
      final child1Id = nextLogId();
      final gWeight1 = curDate.weekday == DateTime.monday ? 75.0 : (curDate.weekday == DateTime.wednesday ? 65.0 : 85.0);
      logStmt.execute([
        child1Id, gymId, parentWorkoutId, null, null,
        wSec + 600, wSec + 600, wSec + 600,
        curDate.weekday == DateTime.monday ? 'Mid Chest' : (curDate.weekday == DateTime.wednesday ? 'Lats' : 'Quadriceps'), null, null, null, null, null, null, null, null, null,
        curDate.weekday == DateTime.monday ? 'Barbell Bench Press' : (curDate.weekday == DateTime.wednesday ? 'Barbell Rows' : 'Barbell Squats'),
        gWeight1, 'kg', 10.0, 'Reps', 4.0, 'Sets', null, null, null, null,
        null, null, null, null, null, null, null, null, null, null,
        null, null, null, null, null
      ]);
      relationStmt.execute(['rel_${child1Id}', parentWorkoutId, child1Id, wSec + 600]);

      // Child Gym Exercise 2
      final child2Id = nextLogId();
      final gWeight2 = curDate.weekday == DateTime.monday ? 24.0 : (curDate.weekday == DateTime.wednesday ? 15.0 : 45.0);
      logStmt.execute([
        child2Id, gymId, parentWorkoutId, null, null,
        wSec + 1200, wSec + 1200, wSec + 1200,
        curDate.weekday == DateTime.monday ? 'Upper Chest' : (curDate.weekday == DateTime.wednesday ? 'Biceps' : 'Hamstrings'), null, null, null, null, null, null, null, null, null,
        curDate.weekday == DateTime.monday ? 'Incline DB Press' : (curDate.weekday == DateTime.wednesday ? 'Dumbbell Curls' : 'Romanian Deadlifts'),
        gWeight2, 'kg', 12.0, 'Reps', 3.0, 'Sets', null, null, null, null,
        null, null, null, null, null, null, null, null, null, null,
        null, null, null, null, null
      ]);
      relationStmt.execute(['rel_${child2Id}', parentWorkoutId, child2Id, wSec + 1200]);

      // Child Gym Exercise 3
      final child3Id = nextLogId();
      final gWeight3 = curDate.weekday == DateTime.monday ? 30.0 : (curDate.weekday == DateTime.wednesday ? 0.0 : 60.0);
      logStmt.execute([
        child3Id, gymId, parentWorkoutId, null, null,
        wSec + 1800, wSec + 1800, wSec + 1800,
        curDate.weekday == DateTime.monday ? 'Triceps' : (curDate.weekday == DateTime.wednesday ? 'Mid Back' : 'Calves'), null, null, null, null, null, null, null, null, null,
        curDate.weekday == DateTime.monday ? 'Cable Tricep Pushdown' : (curDate.weekday == DateTime.wednesday ? 'Bodyweight Pull-ups' : 'Standing Calf Raises'),
        gWeight3, 'kg', 12.0, 'Reps', 3.0, 'Sets', null, null, null, null,
        null, null, null, null, null, null, null, null, null, null,
        null, null, null, null, null
      ]);
      relationStmt.execute(['rel_${child3Id}', parentWorkoutId, child3Id, wSec + 1800]);
    }

    // --- RUNNING LOGS (Tuesday or Sunday) ---
    if ([DateTime.tuesday, DateTime.sunday].contains(curDate.weekday) && dayOffset % 3 != 0) {
      final rTime = DateTime(curDate.year, curDate.month, curDate.day, 6, 45);
      final rSec = rTime.millisecondsSinceEpoch ~/ 1000;
      final distance = curDate.weekday == DateTime.sunday ? (7.5 + (random.nextDouble() * 2.0)) : (4.5 + (random.nextDouble() * 1.5));
      final roundedDist = (distance * 10).round() / 10.0;
      final pace = 5.2 + (random.nextDouble() * 0.5);
      final duration = (roundedDist * pace).roundToDouble();
      final roundedPace = (pace * 10).round() / 10.0;
      final avgHr = 148.0 + random.nextInt(12);
      final maxHr = avgHr + 18.0 + random.nextInt(8);

      logStmt.execute([
        nextLogId(), runsId, null, null, null,
        rSec, rSec, rSec,
        curDate.weekday == DateTime.sunday ? 'Long Run' : 'Easy Run', 'Outdoor', null, null, null, null, null, null, null, null,
        curDate.weekday == DateTime.sunday ? 'Sunday Morning Long Run' : 'Morning neighborhood jog',
        roundedDist, 'km', duration, 'min', roundedPace, 'min/km', avgHr, 'bpm', maxHr, 'bpm',
        null, null, null, null, null, null, null, null, null, null,
        null, null, null, null, null
      ]);
    }

    // --- FINANCE LOGS (Daily expenses: Groceries, Dining, Commute) ---
    if (dayOffset % 2 == 0) {
      final fTime = DateTime(curDate.year, curDate.month, curDate.day, 14, 0);
      final fSec = fTime.millisecondsSinceEpoch ~/ 1000;
      final isGroceries = dayOffset % 6 == 0;
      final amount = isGroceries ? (450.0 + random.nextInt(400)) : (120.0 + random.nextInt(180));

      logStmt.execute([
        nextLogId(), financeId, null, null, null,
        fSec, fSec, fSec,
        isGroceries ? 'Groceries' : 'Food', isGroceries ? 'Shopping' : 'Dining', null, null, null, null, null, null, null, null,
        isGroceries ? 'Supermarket essentials & fruits' : 'Quick lunch / coffee',
        amount.toDouble(), '₹', null, null, null, null, null, null, null, null,
        null, null, null, null, null, null, null, null, null, null,
        null, null, null, null, null
      ]);
    }

    // Monthly Rent & Bills on the 1st, 10th, 15th
    if (curDate.day == 1) {
      final rTime = DateTime(curDate.year, curDate.month, 1, 10, 0);
      final rSec = rTime.millisecondsSinceEpoch ~/ 1000;
      logStmt.execute([
        nextLogId(), financeId, null, 'rep_rent_monthly', 1,
        rSec, rSec, rSec,
        'Bills & Fees', 'Repetitive', null, null, null, null, null, null, null, null,
        'Monthly Apartment Rent',
        25000.0, '₹', null, null, null, null, null, null, null, null,
        null, null, null, null, null, null, null, null, null, null,
        null, null, null, null, null
      ]);
    }
    if (curDate.day == 10) {
      final bTime = DateTime(curDate.year, curDate.month, 10, 11, 0);
      final bSec = bTime.millisecondsSinceEpoch ~/ 1000;
      logStmt.execute([
        nextLogId(), financeId, null, 'rep_internet_monthly', 1,
        bSec, bSec, bSec,
        'Bills & Fees', 'Repetitive', null, null, null, null, null, null, null, null,
        'Fiber Broadband Internet Bill',
        999.0, '₹', null, null, null, null, null, null, null, null,
        null, null, null, null, null, null, null, null, null, null,
        null, null, null, null, null
      ]);
    }
    if (curDate.day == 15) {
      final nTime = DateTime(curDate.year, curDate.month, 15, 9, 0);
      final nSec = nTime.millisecondsSinceEpoch ~/ 1000;
      logStmt.execute([
        nextLogId(), financeId, null, 'rep_netflix_monthly', 1,
        nSec, nSec, nSec,
        'Bills & Fees', 'Entertainment', 'Repetitive', null, null, null, null, null, null, null,
        'Netflix 4K Subscription',
        649.0, '₹', null, null, null, null, null, null, null, null,
        null, null, null, null, null, null, null, null, null, null,
        null, null, null, null, null
      ]);
    }

    // --- FUEL LOGS & AUTOMATION (Refuel every 11-13 days) ---
    if (dayOffset % 12 == 3) {
      final fuelLogTime = DateTime(curDate.year, curDate.month, curDate.day, 16, 30);
      final flSec = fuelLogTime.millisecondsSinceEpoch ~/ 1000;
      final dist = 310.0 + random.nextInt(40);
      final fuelL = 30.0 + (random.nextDouble() * 4.0);
      final roundedFuel = (fuelL * 10).round() / 10.0;
      final costPerL = 102.5;
      final amountPaid = (roundedFuel * costPerL).roundToDouble();
      final kmpl = (dist / roundedFuel * 10).round() / 10.0;
      final costPerKm = (amountPaid / dist * 100).round() / 100.0;

      final fuelLogId = nextLogId();
      logStmt.execute([
        fuelLogId, fuelId, null, null, null,
        flSec, flSec, flSec,
        'Refuel', 'City', null, null, null, null, null, null, null, null,
        'Full tank refuel',
        dist, 'km', roundedFuel, 'L', kmpl, 'km/L', amountPaid, '₹', costPerL, '₹/L',
        costPerKm, '₹/km', null, null, null, null, null, null, null, null,
        1, null, null, null, null
      ]);

      // Linked Expense in Finance triggered by Fuel Automation!
      final expenseChildId = nextLogId();
      logStmt.execute([
        expenseChildId, financeId, fuelLogId, null, null,
        flSec, flSec, flSec,
        'Fuel', 'Bike', null, null, null, null, null, null, null, null,
        'Fuel auto-expense',
        amountPaid, '₹', null, null, null, null, null, null, null, null,
        null, null, null, null, null, null, null, null, null, null,
        null, null, null, null, null
      ]);
      relationStmt.execute(['rel_${expenseChildId}', fuelLogId, expenseChildId, flSec]);
    }

    // --- GAMING LOGS (2 sessions a week) ---
    if (curDate.weekday == DateTime.saturday || curDate.weekday == DateTime.wednesday) {
      final gTime = DateTime(curDate.year, curDate.month, curDate.day, 21, 30);
      final gSec = gTime.millisecondsSinceEpoch ~/ 1000;
      final hrs = 1.0 + random.nextInt(2);
      final mins = (random.nextInt(6) * 10).toDouble();
      final totalHrs = ((hrs + mins / 60.0) * 10).round() / 10.0;

      logStmt.execute([
        nextLogId(), gamingId, null, null, null,
        gSec, gSec, gSec,
        'Playing', 'Role-playing (RPG)', 'Adventure', null, null, null, null, null, null, null,
        'Elden Ring exploration & boss fight',
        hrs, 'hr', mins, 'min', totalHrs, 'hr', null, null, null, null,
        null, null, null, null, null, null, null, null, null, null,
        null, null, null, null, null
      ]);
    }

    // --- DAIRY / NOTES (Weekly reflections) ---
    if (curDate.weekday == DateTime.sunday) {
      final dNoteTime = DateTime(curDate.year, curDate.month, curDate.day, 22, 15);
      final dnSec = dNoteTime.millisecondsSinceEpoch ~/ 1000;
      final reflectionText = dayOffset > 70
          ? 'Weight hit 72.5 kg this week! Caloric targets are consistent, energy levels during morning runs are high.'
          : (dayOffset > 40
              ? 'Good weekly training progress. Upper body pressing strength is up, diet adherence at 90%.'
              : 'Productive week of clean meals and consistent workouts. Keeping water intake high.');

      logStmt.execute([
        nextLogId(), dairyId, null, null, null,
        dnSec, dnSec, dnSec,
        'Reflections', null, null, null, null, null, null, null, null, null,
        'Weekly Reflection & Check-in',
        null, null, null, null, null, null, null, null, null, null,
        null, null, null, null, null, null, null, null, null, null,
        null, reflectionText, null, null, null
      ]);
    }
  }

  logStmt.dispose();
  relationStmt.dispose();
  print('Generated $logCounter logs spanning the last 3 months.');

  // 7. Store app_settings_backup with Home Tab Layout including Goal Cards!
  final homeLayout = [
    {'id': 'greeting', 'isVisible': true, 'colSpan': 3, 'rowSpan': 1},
    {'id': 'category_filter', 'isVisible': true, 'colSpan': 3, 'rowSpan': 1},
    {'id': 'quick_actions', 'isVisible': true, 'colSpan': 3, 'rowSpan': 1},
    // Pinned Goal Cards on Home Tab:
    {'id': 'goal_preset_goal_macros', 'isVisible': true, 'colSpan': 3, 'rowSpan': 1},
    {'id': 'goal_preset_goal_all_expenses', 'isVisible': true, 'colSpan': 3, 'rowSpan': 1},
    {'id': 'goal_weekly_running', 'isVisible': true, 'colSpan': 3, 'rowSpan': 1},
    {'id': 'overview', 'isVisible': true, 'colSpan': 3, 'rowSpan': 1},
    {'id': 'calendar', 'isVisible': true, 'colSpan': 3, 'rowSpan': 1},
  ];

  final categoryOrder = [
    nutritionId, weightId, workoutId, gymId, runsId, financeId, gamingId, fuelId, dairyId
  ];

  final settingsBackupStmt = db.prepare('INSERT OR REPLACE INTO app_settings_backup (key, value) VALUES (?, ?);');

  // Home layout JSON
  final layoutJsonString = jsonEncode(homeLayout);
  settingsBackupStmt.execute(['home_layout_sections_v2', jsonEncode(layoutJsonString)]);

  // Category order
  settingsBackupStmt.execute(['category_order_backup', jsonEncode(categoryOrder)]);

  // Appearance & regional preferences
  settingsBackupStmt.execute(['theme_mode', jsonEncode('dark')]);
  settingsBackupStmt.execute(['use_material_you', jsonEncode(true)]);
  settingsBackupStmt.execute(['accent_preset', jsonEncode('amethyst')]);
  settingsBackupStmt.execute(['date_format', jsonEncode('iso')]);
  settingsBackupStmt.execute(['time_format', jsonEncode('h12')]);
  settingsBackupStmt.execute(['first_day_of_week', jsonEncode('monday')]);
  settingsBackupStmt.execute(['start_of_month_day', jsonEncode(1)]);
  settingsBackupStmt.execute(['auto_scroll_horizontal_lists', jsonEncode(true)]);
  settingsBackupStmt.execute(['show_toast_messages', jsonEncode(true)]);
  settingsBackupStmt.execute(['animate_streak_fire', jsonEncode(true)]);
  settingsBackupStmt.execute(['concise_across_all_categories', jsonEncode(false)]);
  settingsBackupStmt.execute(['auto_backup_enabled', jsonEncode(true)]);
  settingsBackupStmt.execute(['auto_backup_frequency_days', jsonEncode(7)]);
  settingsBackupStmt.execute(['max_cloud_backups', jsonEncode(5)]);

  // Overview config
  settingsBackupStmt.execute(['overview_default_period', jsonEncode('month')]);
  settingsBackupStmt.execute([
    'overview_category_numerics',
    jsonEncode(jsonEncode({
      nutritionId: 1, // Calories
      weightId: 1,    // Weight
      workoutId: 1,   // Session time
      runsId: 1,      // Distance
      financeId: 1,   // Amount
      gamingId: 3,    // Time played
      fuelId: 1,      // Distance
    }))
  ]);

  settingsBackupStmt.dispose();
  print('Saved app_settings_backup with Home tab layout and pinned goal cards.');

  // 8. Generate SQL Dump (test_backup.sql)
  print('Exporting SQL dump to test_backup.sql...');
  final sqlBuffer = StringBuffer();
  sqlBuffer.writeln('-- ========================================================');
  sqlBuffer.writeln('-- Universal Ledger (Vidha) - Full Backup Database Dump');
  sqlBuffer.writeln('-- Generated: 2026-11-24');
  sqlBuffer.writeln('-- Period: Last 3 Months (Aug 25, 2026 to Nov 24, 2026)');
  sqlBuffer.writeln('-- Schema Version: 11');
  sqlBuffer.writeln('-- ========================================================');
  sqlBuffer.writeln();
  sqlBuffer.writeln('PRAGMA foreign_keys = OFF;');
  sqlBuffer.writeln('BEGIN TRANSACTION;');
  sqlBuffer.writeln();

  // Dump tables & indices schema
  final schemaObjects = db.select(
    "SELECT type, name, sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT LIKE 'sqlite_%' ORDER BY type = 'table' DESC, name;"
  );

  for (final obj in schemaObjects) {
    final type = obj['type'] as String;
    final name = obj['name'] as String;
    final sql = obj['sql'] as String;
    sqlBuffer.writeln('-- $type: $name');
    sqlBuffer.writeln('$sql;');
    sqlBuffer.writeln();
  }

  // Dump table rows
  final tableNames = [
    'templates', 'tags', 'repetitive_logs', 'scheduled_logs', 'goals', 'goal_versions',
    'logs', 'log_relations', 'deleted_logs', 'app_settings_backup'
  ];

  for (final tbl in tableNames) {
    final rows = db.select('SELECT * FROM $tbl;');
    if (rows.isEmpty) continue;

    sqlBuffer.writeln('-- --------------------------------------------------------');
    sqlBuffer.writeln('-- Records for table `$tbl` (${rows.length} rows)');
    sqlBuffer.writeln('-- --------------------------------------------------------');

    final colNames = rows.first.keys.toList();
    final colListStr = colNames.map((c) => '`$c`').join(', ');

    for (final row in rows) {
      final values = colNames.map((col) {
        final val = row[col];
        if (val == null) return 'NULL';
        if (val is num) return val.toString();
        if (val is String) {
          final escaped = val.replaceAll("'", "''");
          return "'$escaped'";
        }
        return "'${val.toString().replaceAll("'", "''")}'";
      }).join(', ');

      sqlBuffer.writeln('INSERT INTO `$tbl` ($colListStr) VALUES ($values);');
    }
    sqlBuffer.writeln();
  }

  sqlBuffer.writeln('PRAGMA user_version = 11;');
  sqlBuffer.writeln('COMMIT;');

  sqlFile.writeAsStringSync(sqlBuffer.toString());
  db.close();

  print('Database generation complete!');
  print('Binary SQLite file: ${sqliteFile.path} (${(sqliteFile.lengthSync() / 1024).toStringAsFixed(1)} KB)');
  print('SQL Dump file:     ${sqlFile.path} (${(sqlFile.lengthSync() / 1024).toStringAsFixed(1)} KB)');
}

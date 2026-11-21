// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $TemplatesTable extends Templates
    with TableInfo<$TemplatesTable, Template> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TemplatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: () => uuid.v4(),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _templateTypeMeta = const VerificationMeta(
    'templateType',
  );
  @override
  late final GeneratedColumn<String> templateType = GeneratedColumn<String>(
    'template_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('standard'),
  );
  static const VerificationMeta _allowsSelfGroupingMeta =
      const VerificationMeta('allowsSelfGrouping');
  @override
  late final GeneratedColumn<bool> allowsSelfGrouping = GeneratedColumn<bool>(
    'allows_self_grouping',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("allows_self_grouping" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorSeedMeta = const VerificationMeta(
    'colorSeed',
  );
  @override
  late final GeneratedColumn<int> colorSeed = GeneratedColumn<int>(
    'color_seed',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isPinnedToDashboardMeta =
      const VerificationMeta('isPinnedToDashboard');
  @override
  late final GeneratedColumn<bool> isPinnedToDashboard = GeneratedColumn<bool>(
    'is_pinned_to_dashboard',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_pinned_to_dashboard" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _numeric1LabelMeta = const VerificationMeta(
    'numeric1Label',
  );
  @override
  late final GeneratedColumn<String> numeric1Label = GeneratedColumn<String>(
    'numeric1_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric2LabelMeta = const VerificationMeta(
    'numeric2Label',
  );
  @override
  late final GeneratedColumn<String> numeric2Label = GeneratedColumn<String>(
    'numeric2_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric3LabelMeta = const VerificationMeta(
    'numeric3Label',
  );
  @override
  late final GeneratedColumn<String> numeric3Label = GeneratedColumn<String>(
    'numeric3_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric4LabelMeta = const VerificationMeta(
    'numeric4Label',
  );
  @override
  late final GeneratedColumn<String> numeric4Label = GeneratedColumn<String>(
    'numeric4_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric5LabelMeta = const VerificationMeta(
    'numeric5Label',
  );
  @override
  late final GeneratedColumn<String> numeric5Label = GeneratedColumn<String>(
    'numeric5_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric6LabelMeta = const VerificationMeta(
    'numeric6Label',
  );
  @override
  late final GeneratedColumn<String> numeric6Label = GeneratedColumn<String>(
    'numeric6_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric7LabelMeta = const VerificationMeta(
    'numeric7Label',
  );
  @override
  late final GeneratedColumn<String> numeric7Label = GeneratedColumn<String>(
    'numeric7_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric8LabelMeta = const VerificationMeta(
    'numeric8Label',
  );
  @override
  late final GeneratedColumn<String> numeric8Label = GeneratedColumn<String>(
    'numeric8_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric9LabelMeta = const VerificationMeta(
    'numeric9Label',
  );
  @override
  late final GeneratedColumn<String> numeric9Label = GeneratedColumn<String>(
    'numeric9_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric10LabelMeta = const VerificationMeta(
    'numeric10Label',
  );
  @override
  late final GeneratedColumn<String> numeric10Label = GeneratedColumn<String>(
    'numeric10_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit1LabelMeta = const VerificationMeta(
    'unit1Label',
  );
  @override
  late final GeneratedColumn<String> unit1Label = GeneratedColumn<String>(
    'unit1_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit2LabelMeta = const VerificationMeta(
    'unit2Label',
  );
  @override
  late final GeneratedColumn<String> unit2Label = GeneratedColumn<String>(
    'unit2_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit3LabelMeta = const VerificationMeta(
    'unit3Label',
  );
  @override
  late final GeneratedColumn<String> unit3Label = GeneratedColumn<String>(
    'unit3_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit4LabelMeta = const VerificationMeta(
    'unit4Label',
  );
  @override
  late final GeneratedColumn<String> unit4Label = GeneratedColumn<String>(
    'unit4_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit5LabelMeta = const VerificationMeta(
    'unit5Label',
  );
  @override
  late final GeneratedColumn<String> unit5Label = GeneratedColumn<String>(
    'unit5_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit6LabelMeta = const VerificationMeta(
    'unit6Label',
  );
  @override
  late final GeneratedColumn<String> unit6Label = GeneratedColumn<String>(
    'unit6_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit7LabelMeta = const VerificationMeta(
    'unit7Label',
  );
  @override
  late final GeneratedColumn<String> unit7Label = GeneratedColumn<String>(
    'unit7_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit8LabelMeta = const VerificationMeta(
    'unit8Label',
  );
  @override
  late final GeneratedColumn<String> unit8Label = GeneratedColumn<String>(
    'unit8_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit9LabelMeta = const VerificationMeta(
    'unit9Label',
  );
  @override
  late final GeneratedColumn<String> unit9Label = GeneratedColumn<String>(
    'unit9_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit10LabelMeta = const VerificationMeta(
    'unit10Label',
  );
  @override
  late final GeneratedColumn<String> unit10Label = GeneratedColumn<String>(
    'unit10_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _string1LabelMeta = const VerificationMeta(
    'string1Label',
  );
  @override
  late final GeneratedColumn<String> string1Label = GeneratedColumn<String>(
    'string1_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _string2LabelMeta = const VerificationMeta(
    'string2Label',
  );
  @override
  late final GeneratedColumn<String> string2Label = GeneratedColumn<String>(
    'string2_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _string3LabelMeta = const VerificationMeta(
    'string3Label',
  );
  @override
  late final GeneratedColumn<String> string3Label = GeneratedColumn<String>(
    'string3_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fieldsConfigJsonMeta = const VerificationMeta(
    'fieldsConfigJson',
  );
  @override
  late final GeneratedColumn<String> fieldsConfigJson = GeneratedColumn<String>(
    'fields_config_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _displayFormatMeta = const VerificationMeta(
    'displayFormat',
  );
  @override
  late final GeneratedColumn<String> displayFormat = GeneratedColumn<String>(
    'display_format',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    description,
    templateType,
    allowsSelfGrouping,
    icon,
    colorSeed,
    isPinnedToDashboard,
    numeric1Label,
    numeric2Label,
    numeric3Label,
    numeric4Label,
    numeric5Label,
    numeric6Label,
    numeric7Label,
    numeric8Label,
    numeric9Label,
    numeric10Label,
    unit1Label,
    unit2Label,
    unit3Label,
    unit4Label,
    unit5Label,
    unit6Label,
    unit7Label,
    unit8Label,
    unit9Label,
    unit10Label,
    string1Label,
    string2Label,
    string3Label,
    fieldsConfigJson,
    displayFormat,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'templates';
  @override
  VerificationContext validateIntegrity(
    Insertable<Template> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('template_type')) {
      context.handle(
        _templateTypeMeta,
        templateType.isAcceptableOrUnknown(
          data['template_type']!,
          _templateTypeMeta,
        ),
      );
    }
    if (data.containsKey('allows_self_grouping')) {
      context.handle(
        _allowsSelfGroupingMeta,
        allowsSelfGrouping.isAcceptableOrUnknown(
          data['allows_self_grouping']!,
          _allowsSelfGroupingMeta,
        ),
      );
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    if (data.containsKey('color_seed')) {
      context.handle(
        _colorSeedMeta,
        colorSeed.isAcceptableOrUnknown(data['color_seed']!, _colorSeedMeta),
      );
    }
    if (data.containsKey('is_pinned_to_dashboard')) {
      context.handle(
        _isPinnedToDashboardMeta,
        isPinnedToDashboard.isAcceptableOrUnknown(
          data['is_pinned_to_dashboard']!,
          _isPinnedToDashboardMeta,
        ),
      );
    }
    if (data.containsKey('numeric1_label')) {
      context.handle(
        _numeric1LabelMeta,
        numeric1Label.isAcceptableOrUnknown(
          data['numeric1_label']!,
          _numeric1LabelMeta,
        ),
      );
    }
    if (data.containsKey('numeric2_label')) {
      context.handle(
        _numeric2LabelMeta,
        numeric2Label.isAcceptableOrUnknown(
          data['numeric2_label']!,
          _numeric2LabelMeta,
        ),
      );
    }
    if (data.containsKey('numeric3_label')) {
      context.handle(
        _numeric3LabelMeta,
        numeric3Label.isAcceptableOrUnknown(
          data['numeric3_label']!,
          _numeric3LabelMeta,
        ),
      );
    }
    if (data.containsKey('numeric4_label')) {
      context.handle(
        _numeric4LabelMeta,
        numeric4Label.isAcceptableOrUnknown(
          data['numeric4_label']!,
          _numeric4LabelMeta,
        ),
      );
    }
    if (data.containsKey('numeric5_label')) {
      context.handle(
        _numeric5LabelMeta,
        numeric5Label.isAcceptableOrUnknown(
          data['numeric5_label']!,
          _numeric5LabelMeta,
        ),
      );
    }
    if (data.containsKey('numeric6_label')) {
      context.handle(
        _numeric6LabelMeta,
        numeric6Label.isAcceptableOrUnknown(
          data['numeric6_label']!,
          _numeric6LabelMeta,
        ),
      );
    }
    if (data.containsKey('numeric7_label')) {
      context.handle(
        _numeric7LabelMeta,
        numeric7Label.isAcceptableOrUnknown(
          data['numeric7_label']!,
          _numeric7LabelMeta,
        ),
      );
    }
    if (data.containsKey('numeric8_label')) {
      context.handle(
        _numeric8LabelMeta,
        numeric8Label.isAcceptableOrUnknown(
          data['numeric8_label']!,
          _numeric8LabelMeta,
        ),
      );
    }
    if (data.containsKey('numeric9_label')) {
      context.handle(
        _numeric9LabelMeta,
        numeric9Label.isAcceptableOrUnknown(
          data['numeric9_label']!,
          _numeric9LabelMeta,
        ),
      );
    }
    if (data.containsKey('numeric10_label')) {
      context.handle(
        _numeric10LabelMeta,
        numeric10Label.isAcceptableOrUnknown(
          data['numeric10_label']!,
          _numeric10LabelMeta,
        ),
      );
    }
    if (data.containsKey('unit1_label')) {
      context.handle(
        _unit1LabelMeta,
        unit1Label.isAcceptableOrUnknown(data['unit1_label']!, _unit1LabelMeta),
      );
    }
    if (data.containsKey('unit2_label')) {
      context.handle(
        _unit2LabelMeta,
        unit2Label.isAcceptableOrUnknown(data['unit2_label']!, _unit2LabelMeta),
      );
    }
    if (data.containsKey('unit3_label')) {
      context.handle(
        _unit3LabelMeta,
        unit3Label.isAcceptableOrUnknown(data['unit3_label']!, _unit3LabelMeta),
      );
    }
    if (data.containsKey('unit4_label')) {
      context.handle(
        _unit4LabelMeta,
        unit4Label.isAcceptableOrUnknown(data['unit4_label']!, _unit4LabelMeta),
      );
    }
    if (data.containsKey('unit5_label')) {
      context.handle(
        _unit5LabelMeta,
        unit5Label.isAcceptableOrUnknown(data['unit5_label']!, _unit5LabelMeta),
      );
    }
    if (data.containsKey('unit6_label')) {
      context.handle(
        _unit6LabelMeta,
        unit6Label.isAcceptableOrUnknown(data['unit6_label']!, _unit6LabelMeta),
      );
    }
    if (data.containsKey('unit7_label')) {
      context.handle(
        _unit7LabelMeta,
        unit7Label.isAcceptableOrUnknown(data['unit7_label']!, _unit7LabelMeta),
      );
    }
    if (data.containsKey('unit8_label')) {
      context.handle(
        _unit8LabelMeta,
        unit8Label.isAcceptableOrUnknown(data['unit8_label']!, _unit8LabelMeta),
      );
    }
    if (data.containsKey('unit9_label')) {
      context.handle(
        _unit9LabelMeta,
        unit9Label.isAcceptableOrUnknown(data['unit9_label']!, _unit9LabelMeta),
      );
    }
    if (data.containsKey('unit10_label')) {
      context.handle(
        _unit10LabelMeta,
        unit10Label.isAcceptableOrUnknown(
          data['unit10_label']!,
          _unit10LabelMeta,
        ),
      );
    }
    if (data.containsKey('string1_label')) {
      context.handle(
        _string1LabelMeta,
        string1Label.isAcceptableOrUnknown(
          data['string1_label']!,
          _string1LabelMeta,
        ),
      );
    }
    if (data.containsKey('string2_label')) {
      context.handle(
        _string2LabelMeta,
        string2Label.isAcceptableOrUnknown(
          data['string2_label']!,
          _string2LabelMeta,
        ),
      );
    }
    if (data.containsKey('string3_label')) {
      context.handle(
        _string3LabelMeta,
        string3Label.isAcceptableOrUnknown(
          data['string3_label']!,
          _string3LabelMeta,
        ),
      );
    }
    if (data.containsKey('fields_config_json')) {
      context.handle(
        _fieldsConfigJsonMeta,
        fieldsConfigJson.isAcceptableOrUnknown(
          data['fields_config_json']!,
          _fieldsConfigJsonMeta,
        ),
      );
    }
    if (data.containsKey('display_format')) {
      context.handle(
        _displayFormatMeta,
        displayFormat.isAcceptableOrUnknown(
          data['display_format']!,
          _displayFormatMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Template map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Template(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      templateType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_type'],
      )!,
      allowsSelfGrouping: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}allows_self_grouping'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      ),
      colorSeed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color_seed'],
      ),
      isPinnedToDashboard: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_pinned_to_dashboard'],
      )!,
      numeric1Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}numeric1_label'],
      ),
      numeric2Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}numeric2_label'],
      ),
      numeric3Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}numeric3_label'],
      ),
      numeric4Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}numeric4_label'],
      ),
      numeric5Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}numeric5_label'],
      ),
      numeric6Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}numeric6_label'],
      ),
      numeric7Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}numeric7_label'],
      ),
      numeric8Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}numeric8_label'],
      ),
      numeric9Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}numeric9_label'],
      ),
      numeric10Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}numeric10_label'],
      ),
      unit1Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit1_label'],
      ),
      unit2Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit2_label'],
      ),
      unit3Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit3_label'],
      ),
      unit4Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit4_label'],
      ),
      unit5Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit5_label'],
      ),
      unit6Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit6_label'],
      ),
      unit7Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit7_label'],
      ),
      unit8Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit8_label'],
      ),
      unit9Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit9_label'],
      ),
      unit10Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit10_label'],
      ),
      string1Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}string1_label'],
      ),
      string2Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}string2_label'],
      ),
      string3Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}string3_label'],
      ),
      fieldsConfigJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fields_config_json'],
      ),
      displayFormat: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_format'],
      ),
    );
  }

  @override
  $TemplatesTable createAlias(String alias) {
    return $TemplatesTable(attachedDatabase, alias);
  }
}

class Template extends DataClass implements Insertable<Template> {
  final String id;

  /// The user-facing name of this category, e.g. "Weight" or "Gym Workout".
  final String name;

  /// Optional description shown to the user in the category detail view.
  final String? description;

  /// "standard" | "grouped" — determines the logging UX and formula evaluation.
  final String templateType;

  /// When true, a Standard template can be logged as a self-grouped session
  /// where all child logs share this same template. The aggregation formulas
  /// for each numeric become mandatory when this is enabled.
  /// Only applies when templateType == "standard".
  final bool allowsSelfGrouping;

  /// User-chosen emoji or icon code for this category.
  final String? icon;

  /// Color seed for Material 3 colour generation, stored as an int (e.g. 0xFF4CAF50).
  final int? colorSeed;

  /// Whether this category is pinned to the home dashboard.
  final bool isPinnedToDashboard;
  final String? numeric1Label;
  final String? numeric2Label;
  final String? numeric3Label;
  final String? numeric4Label;
  final String? numeric5Label;
  final String? numeric6Label;
  final String? numeric7Label;
  final String? numeric8Label;
  final String? numeric9Label;
  final String? numeric10Label;
  final String? unit1Label;
  final String? unit2Label;
  final String? unit3Label;
  final String? unit4Label;
  final String? unit5Label;
  final String? unit6Label;
  final String? unit7Label;
  final String? unit8Label;
  final String? unit9Label;
  final String? unit10Label;
  final String? string1Label;
  final String? string2Label;
  final String? string3Label;

  /// Stores intra-numeric formula expressions for Standard templates
  /// (e.g. numeric3 = numeric1 + numeric2) and aggregation AST + child
  /// template reference for Grouped templates. Serialised as JSON.
  final String? fieldsConfigJson;

  /// User-defined log display format string, e.g. "[numeric1] [unit1Label]".
  final String? displayFormat;
  const Template({
    required this.id,
    required this.name,
    this.description,
    required this.templateType,
    required this.allowsSelfGrouping,
    this.icon,
    this.colorSeed,
    required this.isPinnedToDashboard,
    this.numeric1Label,
    this.numeric2Label,
    this.numeric3Label,
    this.numeric4Label,
    this.numeric5Label,
    this.numeric6Label,
    this.numeric7Label,
    this.numeric8Label,
    this.numeric9Label,
    this.numeric10Label,
    this.unit1Label,
    this.unit2Label,
    this.unit3Label,
    this.unit4Label,
    this.unit5Label,
    this.unit6Label,
    this.unit7Label,
    this.unit8Label,
    this.unit9Label,
    this.unit10Label,
    this.string1Label,
    this.string2Label,
    this.string3Label,
    this.fieldsConfigJson,
    this.displayFormat,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['template_type'] = Variable<String>(templateType);
    map['allows_self_grouping'] = Variable<bool>(allowsSelfGrouping);
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    if (!nullToAbsent || colorSeed != null) {
      map['color_seed'] = Variable<int>(colorSeed);
    }
    map['is_pinned_to_dashboard'] = Variable<bool>(isPinnedToDashboard);
    if (!nullToAbsent || numeric1Label != null) {
      map['numeric1_label'] = Variable<String>(numeric1Label);
    }
    if (!nullToAbsent || numeric2Label != null) {
      map['numeric2_label'] = Variable<String>(numeric2Label);
    }
    if (!nullToAbsent || numeric3Label != null) {
      map['numeric3_label'] = Variable<String>(numeric3Label);
    }
    if (!nullToAbsent || numeric4Label != null) {
      map['numeric4_label'] = Variable<String>(numeric4Label);
    }
    if (!nullToAbsent || numeric5Label != null) {
      map['numeric5_label'] = Variable<String>(numeric5Label);
    }
    if (!nullToAbsent || numeric6Label != null) {
      map['numeric6_label'] = Variable<String>(numeric6Label);
    }
    if (!nullToAbsent || numeric7Label != null) {
      map['numeric7_label'] = Variable<String>(numeric7Label);
    }
    if (!nullToAbsent || numeric8Label != null) {
      map['numeric8_label'] = Variable<String>(numeric8Label);
    }
    if (!nullToAbsent || numeric9Label != null) {
      map['numeric9_label'] = Variable<String>(numeric9Label);
    }
    if (!nullToAbsent || numeric10Label != null) {
      map['numeric10_label'] = Variable<String>(numeric10Label);
    }
    if (!nullToAbsent || unit1Label != null) {
      map['unit1_label'] = Variable<String>(unit1Label);
    }
    if (!nullToAbsent || unit2Label != null) {
      map['unit2_label'] = Variable<String>(unit2Label);
    }
    if (!nullToAbsent || unit3Label != null) {
      map['unit3_label'] = Variable<String>(unit3Label);
    }
    if (!nullToAbsent || unit4Label != null) {
      map['unit4_label'] = Variable<String>(unit4Label);
    }
    if (!nullToAbsent || unit5Label != null) {
      map['unit5_label'] = Variable<String>(unit5Label);
    }
    if (!nullToAbsent || unit6Label != null) {
      map['unit6_label'] = Variable<String>(unit6Label);
    }
    if (!nullToAbsent || unit7Label != null) {
      map['unit7_label'] = Variable<String>(unit7Label);
    }
    if (!nullToAbsent || unit8Label != null) {
      map['unit8_label'] = Variable<String>(unit8Label);
    }
    if (!nullToAbsent || unit9Label != null) {
      map['unit9_label'] = Variable<String>(unit9Label);
    }
    if (!nullToAbsent || unit10Label != null) {
      map['unit10_label'] = Variable<String>(unit10Label);
    }
    if (!nullToAbsent || string1Label != null) {
      map['string1_label'] = Variable<String>(string1Label);
    }
    if (!nullToAbsent || string2Label != null) {
      map['string2_label'] = Variable<String>(string2Label);
    }
    if (!nullToAbsent || string3Label != null) {
      map['string3_label'] = Variable<String>(string3Label);
    }
    if (!nullToAbsent || fieldsConfigJson != null) {
      map['fields_config_json'] = Variable<String>(fieldsConfigJson);
    }
    if (!nullToAbsent || displayFormat != null) {
      map['display_format'] = Variable<String>(displayFormat);
    }
    return map;
  }

  TemplatesCompanion toCompanion(bool nullToAbsent) {
    return TemplatesCompanion(
      id: Value(id),
      name: Value(name),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      templateType: Value(templateType),
      allowsSelfGrouping: Value(allowsSelfGrouping),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      colorSeed: colorSeed == null && nullToAbsent
          ? const Value.absent()
          : Value(colorSeed),
      isPinnedToDashboard: Value(isPinnedToDashboard),
      numeric1Label: numeric1Label == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric1Label),
      numeric2Label: numeric2Label == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric2Label),
      numeric3Label: numeric3Label == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric3Label),
      numeric4Label: numeric4Label == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric4Label),
      numeric5Label: numeric5Label == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric5Label),
      numeric6Label: numeric6Label == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric6Label),
      numeric7Label: numeric7Label == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric7Label),
      numeric8Label: numeric8Label == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric8Label),
      numeric9Label: numeric9Label == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric9Label),
      numeric10Label: numeric10Label == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric10Label),
      unit1Label: unit1Label == null && nullToAbsent
          ? const Value.absent()
          : Value(unit1Label),
      unit2Label: unit2Label == null && nullToAbsent
          ? const Value.absent()
          : Value(unit2Label),
      unit3Label: unit3Label == null && nullToAbsent
          ? const Value.absent()
          : Value(unit3Label),
      unit4Label: unit4Label == null && nullToAbsent
          ? const Value.absent()
          : Value(unit4Label),
      unit5Label: unit5Label == null && nullToAbsent
          ? const Value.absent()
          : Value(unit5Label),
      unit6Label: unit6Label == null && nullToAbsent
          ? const Value.absent()
          : Value(unit6Label),
      unit7Label: unit7Label == null && nullToAbsent
          ? const Value.absent()
          : Value(unit7Label),
      unit8Label: unit8Label == null && nullToAbsent
          ? const Value.absent()
          : Value(unit8Label),
      unit9Label: unit9Label == null && nullToAbsent
          ? const Value.absent()
          : Value(unit9Label),
      unit10Label: unit10Label == null && nullToAbsent
          ? const Value.absent()
          : Value(unit10Label),
      string1Label: string1Label == null && nullToAbsent
          ? const Value.absent()
          : Value(string1Label),
      string2Label: string2Label == null && nullToAbsent
          ? const Value.absent()
          : Value(string2Label),
      string3Label: string3Label == null && nullToAbsent
          ? const Value.absent()
          : Value(string3Label),
      fieldsConfigJson: fieldsConfigJson == null && nullToAbsent
          ? const Value.absent()
          : Value(fieldsConfigJson),
      displayFormat: displayFormat == null && nullToAbsent
          ? const Value.absent()
          : Value(displayFormat),
    );
  }

  factory Template.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Template(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String?>(json['description']),
      templateType: serializer.fromJson<String>(json['templateType']),
      allowsSelfGrouping: serializer.fromJson<bool>(json['allowsSelfGrouping']),
      icon: serializer.fromJson<String?>(json['icon']),
      colorSeed: serializer.fromJson<int?>(json['colorSeed']),
      isPinnedToDashboard: serializer.fromJson<bool>(
        json['isPinnedToDashboard'],
      ),
      numeric1Label: serializer.fromJson<String?>(json['numeric1Label']),
      numeric2Label: serializer.fromJson<String?>(json['numeric2Label']),
      numeric3Label: serializer.fromJson<String?>(json['numeric3Label']),
      numeric4Label: serializer.fromJson<String?>(json['numeric4Label']),
      numeric5Label: serializer.fromJson<String?>(json['numeric5Label']),
      numeric6Label: serializer.fromJson<String?>(json['numeric6Label']),
      numeric7Label: serializer.fromJson<String?>(json['numeric7Label']),
      numeric8Label: serializer.fromJson<String?>(json['numeric8Label']),
      numeric9Label: serializer.fromJson<String?>(json['numeric9Label']),
      numeric10Label: serializer.fromJson<String?>(json['numeric10Label']),
      unit1Label: serializer.fromJson<String?>(json['unit1Label']),
      unit2Label: serializer.fromJson<String?>(json['unit2Label']),
      unit3Label: serializer.fromJson<String?>(json['unit3Label']),
      unit4Label: serializer.fromJson<String?>(json['unit4Label']),
      unit5Label: serializer.fromJson<String?>(json['unit5Label']),
      unit6Label: serializer.fromJson<String?>(json['unit6Label']),
      unit7Label: serializer.fromJson<String?>(json['unit7Label']),
      unit8Label: serializer.fromJson<String?>(json['unit8Label']),
      unit9Label: serializer.fromJson<String?>(json['unit9Label']),
      unit10Label: serializer.fromJson<String?>(json['unit10Label']),
      string1Label: serializer.fromJson<String?>(json['string1Label']),
      string2Label: serializer.fromJson<String?>(json['string2Label']),
      string3Label: serializer.fromJson<String?>(json['string3Label']),
      fieldsConfigJson: serializer.fromJson<String?>(json['fieldsConfigJson']),
      displayFormat: serializer.fromJson<String?>(json['displayFormat']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String?>(description),
      'templateType': serializer.toJson<String>(templateType),
      'allowsSelfGrouping': serializer.toJson<bool>(allowsSelfGrouping),
      'icon': serializer.toJson<String?>(icon),
      'colorSeed': serializer.toJson<int?>(colorSeed),
      'isPinnedToDashboard': serializer.toJson<bool>(isPinnedToDashboard),
      'numeric1Label': serializer.toJson<String?>(numeric1Label),
      'numeric2Label': serializer.toJson<String?>(numeric2Label),
      'numeric3Label': serializer.toJson<String?>(numeric3Label),
      'numeric4Label': serializer.toJson<String?>(numeric4Label),
      'numeric5Label': serializer.toJson<String?>(numeric5Label),
      'numeric6Label': serializer.toJson<String?>(numeric6Label),
      'numeric7Label': serializer.toJson<String?>(numeric7Label),
      'numeric8Label': serializer.toJson<String?>(numeric8Label),
      'numeric9Label': serializer.toJson<String?>(numeric9Label),
      'numeric10Label': serializer.toJson<String?>(numeric10Label),
      'unit1Label': serializer.toJson<String?>(unit1Label),
      'unit2Label': serializer.toJson<String?>(unit2Label),
      'unit3Label': serializer.toJson<String?>(unit3Label),
      'unit4Label': serializer.toJson<String?>(unit4Label),
      'unit5Label': serializer.toJson<String?>(unit5Label),
      'unit6Label': serializer.toJson<String?>(unit6Label),
      'unit7Label': serializer.toJson<String?>(unit7Label),
      'unit8Label': serializer.toJson<String?>(unit8Label),
      'unit9Label': serializer.toJson<String?>(unit9Label),
      'unit10Label': serializer.toJson<String?>(unit10Label),
      'string1Label': serializer.toJson<String?>(string1Label),
      'string2Label': serializer.toJson<String?>(string2Label),
      'string3Label': serializer.toJson<String?>(string3Label),
      'fieldsConfigJson': serializer.toJson<String?>(fieldsConfigJson),
      'displayFormat': serializer.toJson<String?>(displayFormat),
    };
  }

  Template copyWith({
    String? id,
    String? name,
    Value<String?> description = const Value.absent(),
    String? templateType,
    bool? allowsSelfGrouping,
    Value<String?> icon = const Value.absent(),
    Value<int?> colorSeed = const Value.absent(),
    bool? isPinnedToDashboard,
    Value<String?> numeric1Label = const Value.absent(),
    Value<String?> numeric2Label = const Value.absent(),
    Value<String?> numeric3Label = const Value.absent(),
    Value<String?> numeric4Label = const Value.absent(),
    Value<String?> numeric5Label = const Value.absent(),
    Value<String?> numeric6Label = const Value.absent(),
    Value<String?> numeric7Label = const Value.absent(),
    Value<String?> numeric8Label = const Value.absent(),
    Value<String?> numeric9Label = const Value.absent(),
    Value<String?> numeric10Label = const Value.absent(),
    Value<String?> unit1Label = const Value.absent(),
    Value<String?> unit2Label = const Value.absent(),
    Value<String?> unit3Label = const Value.absent(),
    Value<String?> unit4Label = const Value.absent(),
    Value<String?> unit5Label = const Value.absent(),
    Value<String?> unit6Label = const Value.absent(),
    Value<String?> unit7Label = const Value.absent(),
    Value<String?> unit8Label = const Value.absent(),
    Value<String?> unit9Label = const Value.absent(),
    Value<String?> unit10Label = const Value.absent(),
    Value<String?> string1Label = const Value.absent(),
    Value<String?> string2Label = const Value.absent(),
    Value<String?> string3Label = const Value.absent(),
    Value<String?> fieldsConfigJson = const Value.absent(),
    Value<String?> displayFormat = const Value.absent(),
  }) => Template(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description.present ? description.value : this.description,
    templateType: templateType ?? this.templateType,
    allowsSelfGrouping: allowsSelfGrouping ?? this.allowsSelfGrouping,
    icon: icon.present ? icon.value : this.icon,
    colorSeed: colorSeed.present ? colorSeed.value : this.colorSeed,
    isPinnedToDashboard: isPinnedToDashboard ?? this.isPinnedToDashboard,
    numeric1Label: numeric1Label.present
        ? numeric1Label.value
        : this.numeric1Label,
    numeric2Label: numeric2Label.present
        ? numeric2Label.value
        : this.numeric2Label,
    numeric3Label: numeric3Label.present
        ? numeric3Label.value
        : this.numeric3Label,
    numeric4Label: numeric4Label.present
        ? numeric4Label.value
        : this.numeric4Label,
    numeric5Label: numeric5Label.present
        ? numeric5Label.value
        : this.numeric5Label,
    numeric6Label: numeric6Label.present
        ? numeric6Label.value
        : this.numeric6Label,
    numeric7Label: numeric7Label.present
        ? numeric7Label.value
        : this.numeric7Label,
    numeric8Label: numeric8Label.present
        ? numeric8Label.value
        : this.numeric8Label,
    numeric9Label: numeric9Label.present
        ? numeric9Label.value
        : this.numeric9Label,
    numeric10Label: numeric10Label.present
        ? numeric10Label.value
        : this.numeric10Label,
    unit1Label: unit1Label.present ? unit1Label.value : this.unit1Label,
    unit2Label: unit2Label.present ? unit2Label.value : this.unit2Label,
    unit3Label: unit3Label.present ? unit3Label.value : this.unit3Label,
    unit4Label: unit4Label.present ? unit4Label.value : this.unit4Label,
    unit5Label: unit5Label.present ? unit5Label.value : this.unit5Label,
    unit6Label: unit6Label.present ? unit6Label.value : this.unit6Label,
    unit7Label: unit7Label.present ? unit7Label.value : this.unit7Label,
    unit8Label: unit8Label.present ? unit8Label.value : this.unit8Label,
    unit9Label: unit9Label.present ? unit9Label.value : this.unit9Label,
    unit10Label: unit10Label.present ? unit10Label.value : this.unit10Label,
    string1Label: string1Label.present ? string1Label.value : this.string1Label,
    string2Label: string2Label.present ? string2Label.value : this.string2Label,
    string3Label: string3Label.present ? string3Label.value : this.string3Label,
    fieldsConfigJson: fieldsConfigJson.present
        ? fieldsConfigJson.value
        : this.fieldsConfigJson,
    displayFormat: displayFormat.present
        ? displayFormat.value
        : this.displayFormat,
  );
  Template copyWithCompanion(TemplatesCompanion data) {
    return Template(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      description: data.description.present
          ? data.description.value
          : this.description,
      templateType: data.templateType.present
          ? data.templateType.value
          : this.templateType,
      allowsSelfGrouping: data.allowsSelfGrouping.present
          ? data.allowsSelfGrouping.value
          : this.allowsSelfGrouping,
      icon: data.icon.present ? data.icon.value : this.icon,
      colorSeed: data.colorSeed.present ? data.colorSeed.value : this.colorSeed,
      isPinnedToDashboard: data.isPinnedToDashboard.present
          ? data.isPinnedToDashboard.value
          : this.isPinnedToDashboard,
      numeric1Label: data.numeric1Label.present
          ? data.numeric1Label.value
          : this.numeric1Label,
      numeric2Label: data.numeric2Label.present
          ? data.numeric2Label.value
          : this.numeric2Label,
      numeric3Label: data.numeric3Label.present
          ? data.numeric3Label.value
          : this.numeric3Label,
      numeric4Label: data.numeric4Label.present
          ? data.numeric4Label.value
          : this.numeric4Label,
      numeric5Label: data.numeric5Label.present
          ? data.numeric5Label.value
          : this.numeric5Label,
      numeric6Label: data.numeric6Label.present
          ? data.numeric6Label.value
          : this.numeric6Label,
      numeric7Label: data.numeric7Label.present
          ? data.numeric7Label.value
          : this.numeric7Label,
      numeric8Label: data.numeric8Label.present
          ? data.numeric8Label.value
          : this.numeric8Label,
      numeric9Label: data.numeric9Label.present
          ? data.numeric9Label.value
          : this.numeric9Label,
      numeric10Label: data.numeric10Label.present
          ? data.numeric10Label.value
          : this.numeric10Label,
      unit1Label: data.unit1Label.present
          ? data.unit1Label.value
          : this.unit1Label,
      unit2Label: data.unit2Label.present
          ? data.unit2Label.value
          : this.unit2Label,
      unit3Label: data.unit3Label.present
          ? data.unit3Label.value
          : this.unit3Label,
      unit4Label: data.unit4Label.present
          ? data.unit4Label.value
          : this.unit4Label,
      unit5Label: data.unit5Label.present
          ? data.unit5Label.value
          : this.unit5Label,
      unit6Label: data.unit6Label.present
          ? data.unit6Label.value
          : this.unit6Label,
      unit7Label: data.unit7Label.present
          ? data.unit7Label.value
          : this.unit7Label,
      unit8Label: data.unit8Label.present
          ? data.unit8Label.value
          : this.unit8Label,
      unit9Label: data.unit9Label.present
          ? data.unit9Label.value
          : this.unit9Label,
      unit10Label: data.unit10Label.present
          ? data.unit10Label.value
          : this.unit10Label,
      string1Label: data.string1Label.present
          ? data.string1Label.value
          : this.string1Label,
      string2Label: data.string2Label.present
          ? data.string2Label.value
          : this.string2Label,
      string3Label: data.string3Label.present
          ? data.string3Label.value
          : this.string3Label,
      fieldsConfigJson: data.fieldsConfigJson.present
          ? data.fieldsConfigJson.value
          : this.fieldsConfigJson,
      displayFormat: data.displayFormat.present
          ? data.displayFormat.value
          : this.displayFormat,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Template(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('templateType: $templateType, ')
          ..write('allowsSelfGrouping: $allowsSelfGrouping, ')
          ..write('icon: $icon, ')
          ..write('colorSeed: $colorSeed, ')
          ..write('isPinnedToDashboard: $isPinnedToDashboard, ')
          ..write('numeric1Label: $numeric1Label, ')
          ..write('numeric2Label: $numeric2Label, ')
          ..write('numeric3Label: $numeric3Label, ')
          ..write('numeric4Label: $numeric4Label, ')
          ..write('numeric5Label: $numeric5Label, ')
          ..write('numeric6Label: $numeric6Label, ')
          ..write('numeric7Label: $numeric7Label, ')
          ..write('numeric8Label: $numeric8Label, ')
          ..write('numeric9Label: $numeric9Label, ')
          ..write('numeric10Label: $numeric10Label, ')
          ..write('unit1Label: $unit1Label, ')
          ..write('unit2Label: $unit2Label, ')
          ..write('unit3Label: $unit3Label, ')
          ..write('unit4Label: $unit4Label, ')
          ..write('unit5Label: $unit5Label, ')
          ..write('unit6Label: $unit6Label, ')
          ..write('unit7Label: $unit7Label, ')
          ..write('unit8Label: $unit8Label, ')
          ..write('unit9Label: $unit9Label, ')
          ..write('unit10Label: $unit10Label, ')
          ..write('string1Label: $string1Label, ')
          ..write('string2Label: $string2Label, ')
          ..write('string3Label: $string3Label, ')
          ..write('fieldsConfigJson: $fieldsConfigJson, ')
          ..write('displayFormat: $displayFormat')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    name,
    description,
    templateType,
    allowsSelfGrouping,
    icon,
    colorSeed,
    isPinnedToDashboard,
    numeric1Label,
    numeric2Label,
    numeric3Label,
    numeric4Label,
    numeric5Label,
    numeric6Label,
    numeric7Label,
    numeric8Label,
    numeric9Label,
    numeric10Label,
    unit1Label,
    unit2Label,
    unit3Label,
    unit4Label,
    unit5Label,
    unit6Label,
    unit7Label,
    unit8Label,
    unit9Label,
    unit10Label,
    string1Label,
    string2Label,
    string3Label,
    fieldsConfigJson,
    displayFormat,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Template &&
          other.id == this.id &&
          other.name == this.name &&
          other.description == this.description &&
          other.templateType == this.templateType &&
          other.allowsSelfGrouping == this.allowsSelfGrouping &&
          other.icon == this.icon &&
          other.colorSeed == this.colorSeed &&
          other.isPinnedToDashboard == this.isPinnedToDashboard &&
          other.numeric1Label == this.numeric1Label &&
          other.numeric2Label == this.numeric2Label &&
          other.numeric3Label == this.numeric3Label &&
          other.numeric4Label == this.numeric4Label &&
          other.numeric5Label == this.numeric5Label &&
          other.numeric6Label == this.numeric6Label &&
          other.numeric7Label == this.numeric7Label &&
          other.numeric8Label == this.numeric8Label &&
          other.numeric9Label == this.numeric9Label &&
          other.numeric10Label == this.numeric10Label &&
          other.unit1Label == this.unit1Label &&
          other.unit2Label == this.unit2Label &&
          other.unit3Label == this.unit3Label &&
          other.unit4Label == this.unit4Label &&
          other.unit5Label == this.unit5Label &&
          other.unit6Label == this.unit6Label &&
          other.unit7Label == this.unit7Label &&
          other.unit8Label == this.unit8Label &&
          other.unit9Label == this.unit9Label &&
          other.unit10Label == this.unit10Label &&
          other.string1Label == this.string1Label &&
          other.string2Label == this.string2Label &&
          other.string3Label == this.string3Label &&
          other.fieldsConfigJson == this.fieldsConfigJson &&
          other.displayFormat == this.displayFormat);
}

class TemplatesCompanion extends UpdateCompanion<Template> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> description;
  final Value<String> templateType;
  final Value<bool> allowsSelfGrouping;
  final Value<String?> icon;
  final Value<int?> colorSeed;
  final Value<bool> isPinnedToDashboard;
  final Value<String?> numeric1Label;
  final Value<String?> numeric2Label;
  final Value<String?> numeric3Label;
  final Value<String?> numeric4Label;
  final Value<String?> numeric5Label;
  final Value<String?> numeric6Label;
  final Value<String?> numeric7Label;
  final Value<String?> numeric8Label;
  final Value<String?> numeric9Label;
  final Value<String?> numeric10Label;
  final Value<String?> unit1Label;
  final Value<String?> unit2Label;
  final Value<String?> unit3Label;
  final Value<String?> unit4Label;
  final Value<String?> unit5Label;
  final Value<String?> unit6Label;
  final Value<String?> unit7Label;
  final Value<String?> unit8Label;
  final Value<String?> unit9Label;
  final Value<String?> unit10Label;
  final Value<String?> string1Label;
  final Value<String?> string2Label;
  final Value<String?> string3Label;
  final Value<String?> fieldsConfigJson;
  final Value<String?> displayFormat;
  final Value<int> rowid;
  const TemplatesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.templateType = const Value.absent(),
    this.allowsSelfGrouping = const Value.absent(),
    this.icon = const Value.absent(),
    this.colorSeed = const Value.absent(),
    this.isPinnedToDashboard = const Value.absent(),
    this.numeric1Label = const Value.absent(),
    this.numeric2Label = const Value.absent(),
    this.numeric3Label = const Value.absent(),
    this.numeric4Label = const Value.absent(),
    this.numeric5Label = const Value.absent(),
    this.numeric6Label = const Value.absent(),
    this.numeric7Label = const Value.absent(),
    this.numeric8Label = const Value.absent(),
    this.numeric9Label = const Value.absent(),
    this.numeric10Label = const Value.absent(),
    this.unit1Label = const Value.absent(),
    this.unit2Label = const Value.absent(),
    this.unit3Label = const Value.absent(),
    this.unit4Label = const Value.absent(),
    this.unit5Label = const Value.absent(),
    this.unit6Label = const Value.absent(),
    this.unit7Label = const Value.absent(),
    this.unit8Label = const Value.absent(),
    this.unit9Label = const Value.absent(),
    this.unit10Label = const Value.absent(),
    this.string1Label = const Value.absent(),
    this.string2Label = const Value.absent(),
    this.string3Label = const Value.absent(),
    this.fieldsConfigJson = const Value.absent(),
    this.displayFormat = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TemplatesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.description = const Value.absent(),
    this.templateType = const Value.absent(),
    this.allowsSelfGrouping = const Value.absent(),
    this.icon = const Value.absent(),
    this.colorSeed = const Value.absent(),
    this.isPinnedToDashboard = const Value.absent(),
    this.numeric1Label = const Value.absent(),
    this.numeric2Label = const Value.absent(),
    this.numeric3Label = const Value.absent(),
    this.numeric4Label = const Value.absent(),
    this.numeric5Label = const Value.absent(),
    this.numeric6Label = const Value.absent(),
    this.numeric7Label = const Value.absent(),
    this.numeric8Label = const Value.absent(),
    this.numeric9Label = const Value.absent(),
    this.numeric10Label = const Value.absent(),
    this.unit1Label = const Value.absent(),
    this.unit2Label = const Value.absent(),
    this.unit3Label = const Value.absent(),
    this.unit4Label = const Value.absent(),
    this.unit5Label = const Value.absent(),
    this.unit6Label = const Value.absent(),
    this.unit7Label = const Value.absent(),
    this.unit8Label = const Value.absent(),
    this.unit9Label = const Value.absent(),
    this.unit10Label = const Value.absent(),
    this.string1Label = const Value.absent(),
    this.string2Label = const Value.absent(),
    this.string3Label = const Value.absent(),
    this.fieldsConfigJson = const Value.absent(),
    this.displayFormat = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : name = Value(name);
  static Insertable<Template> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? description,
    Expression<String>? templateType,
    Expression<bool>? allowsSelfGrouping,
    Expression<String>? icon,
    Expression<int>? colorSeed,
    Expression<bool>? isPinnedToDashboard,
    Expression<String>? numeric1Label,
    Expression<String>? numeric2Label,
    Expression<String>? numeric3Label,
    Expression<String>? numeric4Label,
    Expression<String>? numeric5Label,
    Expression<String>? numeric6Label,
    Expression<String>? numeric7Label,
    Expression<String>? numeric8Label,
    Expression<String>? numeric9Label,
    Expression<String>? numeric10Label,
    Expression<String>? unit1Label,
    Expression<String>? unit2Label,
    Expression<String>? unit3Label,
    Expression<String>? unit4Label,
    Expression<String>? unit5Label,
    Expression<String>? unit6Label,
    Expression<String>? unit7Label,
    Expression<String>? unit8Label,
    Expression<String>? unit9Label,
    Expression<String>? unit10Label,
    Expression<String>? string1Label,
    Expression<String>? string2Label,
    Expression<String>? string3Label,
    Expression<String>? fieldsConfigJson,
    Expression<String>? displayFormat,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (templateType != null) 'template_type': templateType,
      if (allowsSelfGrouping != null)
        'allows_self_grouping': allowsSelfGrouping,
      if (icon != null) 'icon': icon,
      if (colorSeed != null) 'color_seed': colorSeed,
      if (isPinnedToDashboard != null)
        'is_pinned_to_dashboard': isPinnedToDashboard,
      if (numeric1Label != null) 'numeric1_label': numeric1Label,
      if (numeric2Label != null) 'numeric2_label': numeric2Label,
      if (numeric3Label != null) 'numeric3_label': numeric3Label,
      if (numeric4Label != null) 'numeric4_label': numeric4Label,
      if (numeric5Label != null) 'numeric5_label': numeric5Label,
      if (numeric6Label != null) 'numeric6_label': numeric6Label,
      if (numeric7Label != null) 'numeric7_label': numeric7Label,
      if (numeric8Label != null) 'numeric8_label': numeric8Label,
      if (numeric9Label != null) 'numeric9_label': numeric9Label,
      if (numeric10Label != null) 'numeric10_label': numeric10Label,
      if (unit1Label != null) 'unit1_label': unit1Label,
      if (unit2Label != null) 'unit2_label': unit2Label,
      if (unit3Label != null) 'unit3_label': unit3Label,
      if (unit4Label != null) 'unit4_label': unit4Label,
      if (unit5Label != null) 'unit5_label': unit5Label,
      if (unit6Label != null) 'unit6_label': unit6Label,
      if (unit7Label != null) 'unit7_label': unit7Label,
      if (unit8Label != null) 'unit8_label': unit8Label,
      if (unit9Label != null) 'unit9_label': unit9Label,
      if (unit10Label != null) 'unit10_label': unit10Label,
      if (string1Label != null) 'string1_label': string1Label,
      if (string2Label != null) 'string2_label': string2Label,
      if (string3Label != null) 'string3_label': string3Label,
      if (fieldsConfigJson != null) 'fields_config_json': fieldsConfigJson,
      if (displayFormat != null) 'display_format': displayFormat,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TemplatesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? description,
    Value<String>? templateType,
    Value<bool>? allowsSelfGrouping,
    Value<String?>? icon,
    Value<int?>? colorSeed,
    Value<bool>? isPinnedToDashboard,
    Value<String?>? numeric1Label,
    Value<String?>? numeric2Label,
    Value<String?>? numeric3Label,
    Value<String?>? numeric4Label,
    Value<String?>? numeric5Label,
    Value<String?>? numeric6Label,
    Value<String?>? numeric7Label,
    Value<String?>? numeric8Label,
    Value<String?>? numeric9Label,
    Value<String?>? numeric10Label,
    Value<String?>? unit1Label,
    Value<String?>? unit2Label,
    Value<String?>? unit3Label,
    Value<String?>? unit4Label,
    Value<String?>? unit5Label,
    Value<String?>? unit6Label,
    Value<String?>? unit7Label,
    Value<String?>? unit8Label,
    Value<String?>? unit9Label,
    Value<String?>? unit10Label,
    Value<String?>? string1Label,
    Value<String?>? string2Label,
    Value<String?>? string3Label,
    Value<String?>? fieldsConfigJson,
    Value<String?>? displayFormat,
    Value<int>? rowid,
  }) {
    return TemplatesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      templateType: templateType ?? this.templateType,
      allowsSelfGrouping: allowsSelfGrouping ?? this.allowsSelfGrouping,
      icon: icon ?? this.icon,
      colorSeed: colorSeed ?? this.colorSeed,
      isPinnedToDashboard: isPinnedToDashboard ?? this.isPinnedToDashboard,
      numeric1Label: numeric1Label ?? this.numeric1Label,
      numeric2Label: numeric2Label ?? this.numeric2Label,
      numeric3Label: numeric3Label ?? this.numeric3Label,
      numeric4Label: numeric4Label ?? this.numeric4Label,
      numeric5Label: numeric5Label ?? this.numeric5Label,
      numeric6Label: numeric6Label ?? this.numeric6Label,
      numeric7Label: numeric7Label ?? this.numeric7Label,
      numeric8Label: numeric8Label ?? this.numeric8Label,
      numeric9Label: numeric9Label ?? this.numeric9Label,
      numeric10Label: numeric10Label ?? this.numeric10Label,
      unit1Label: unit1Label ?? this.unit1Label,
      unit2Label: unit2Label ?? this.unit2Label,
      unit3Label: unit3Label ?? this.unit3Label,
      unit4Label: unit4Label ?? this.unit4Label,
      unit5Label: unit5Label ?? this.unit5Label,
      unit6Label: unit6Label ?? this.unit6Label,
      unit7Label: unit7Label ?? this.unit7Label,
      unit8Label: unit8Label ?? this.unit8Label,
      unit9Label: unit9Label ?? this.unit9Label,
      unit10Label: unit10Label ?? this.unit10Label,
      string1Label: string1Label ?? this.string1Label,
      string2Label: string2Label ?? this.string2Label,
      string3Label: string3Label ?? this.string3Label,
      fieldsConfigJson: fieldsConfigJson ?? this.fieldsConfigJson,
      displayFormat: displayFormat ?? this.displayFormat,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (templateType.present) {
      map['template_type'] = Variable<String>(templateType.value);
    }
    if (allowsSelfGrouping.present) {
      map['allows_self_grouping'] = Variable<bool>(allowsSelfGrouping.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (colorSeed.present) {
      map['color_seed'] = Variable<int>(colorSeed.value);
    }
    if (isPinnedToDashboard.present) {
      map['is_pinned_to_dashboard'] = Variable<bool>(isPinnedToDashboard.value);
    }
    if (numeric1Label.present) {
      map['numeric1_label'] = Variable<String>(numeric1Label.value);
    }
    if (numeric2Label.present) {
      map['numeric2_label'] = Variable<String>(numeric2Label.value);
    }
    if (numeric3Label.present) {
      map['numeric3_label'] = Variable<String>(numeric3Label.value);
    }
    if (numeric4Label.present) {
      map['numeric4_label'] = Variable<String>(numeric4Label.value);
    }
    if (numeric5Label.present) {
      map['numeric5_label'] = Variable<String>(numeric5Label.value);
    }
    if (numeric6Label.present) {
      map['numeric6_label'] = Variable<String>(numeric6Label.value);
    }
    if (numeric7Label.present) {
      map['numeric7_label'] = Variable<String>(numeric7Label.value);
    }
    if (numeric8Label.present) {
      map['numeric8_label'] = Variable<String>(numeric8Label.value);
    }
    if (numeric9Label.present) {
      map['numeric9_label'] = Variable<String>(numeric9Label.value);
    }
    if (numeric10Label.present) {
      map['numeric10_label'] = Variable<String>(numeric10Label.value);
    }
    if (unit1Label.present) {
      map['unit1_label'] = Variable<String>(unit1Label.value);
    }
    if (unit2Label.present) {
      map['unit2_label'] = Variable<String>(unit2Label.value);
    }
    if (unit3Label.present) {
      map['unit3_label'] = Variable<String>(unit3Label.value);
    }
    if (unit4Label.present) {
      map['unit4_label'] = Variable<String>(unit4Label.value);
    }
    if (unit5Label.present) {
      map['unit5_label'] = Variable<String>(unit5Label.value);
    }
    if (unit6Label.present) {
      map['unit6_label'] = Variable<String>(unit6Label.value);
    }
    if (unit7Label.present) {
      map['unit7_label'] = Variable<String>(unit7Label.value);
    }
    if (unit8Label.present) {
      map['unit8_label'] = Variable<String>(unit8Label.value);
    }
    if (unit9Label.present) {
      map['unit9_label'] = Variable<String>(unit9Label.value);
    }
    if (unit10Label.present) {
      map['unit10_label'] = Variable<String>(unit10Label.value);
    }
    if (string1Label.present) {
      map['string1_label'] = Variable<String>(string1Label.value);
    }
    if (string2Label.present) {
      map['string2_label'] = Variable<String>(string2Label.value);
    }
    if (string3Label.present) {
      map['string3_label'] = Variable<String>(string3Label.value);
    }
    if (fieldsConfigJson.present) {
      map['fields_config_json'] = Variable<String>(fieldsConfigJson.value);
    }
    if (displayFormat.present) {
      map['display_format'] = Variable<String>(displayFormat.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TemplatesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('templateType: $templateType, ')
          ..write('allowsSelfGrouping: $allowsSelfGrouping, ')
          ..write('icon: $icon, ')
          ..write('colorSeed: $colorSeed, ')
          ..write('isPinnedToDashboard: $isPinnedToDashboard, ')
          ..write('numeric1Label: $numeric1Label, ')
          ..write('numeric2Label: $numeric2Label, ')
          ..write('numeric3Label: $numeric3Label, ')
          ..write('numeric4Label: $numeric4Label, ')
          ..write('numeric5Label: $numeric5Label, ')
          ..write('numeric6Label: $numeric6Label, ')
          ..write('numeric7Label: $numeric7Label, ')
          ..write('numeric8Label: $numeric8Label, ')
          ..write('numeric9Label: $numeric9Label, ')
          ..write('numeric10Label: $numeric10Label, ')
          ..write('unit1Label: $unit1Label, ')
          ..write('unit2Label: $unit2Label, ')
          ..write('unit3Label: $unit3Label, ')
          ..write('unit4Label: $unit4Label, ')
          ..write('unit5Label: $unit5Label, ')
          ..write('unit6Label: $unit6Label, ')
          ..write('unit7Label: $unit7Label, ')
          ..write('unit8Label: $unit8Label, ')
          ..write('unit9Label: $unit9Label, ')
          ..write('unit10Label: $unit10Label, ')
          ..write('string1Label: $string1Label, ')
          ..write('string2Label: $string2Label, ')
          ..write('string3Label: $string3Label, ')
          ..write('fieldsConfigJson: $fieldsConfigJson, ')
          ..write('displayFormat: $displayFormat, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LogsTable extends Logs with TableInfo<$LogsTable, Log> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: () => uuid.v4(),
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES templates (id)',
    ),
  );
  static const VerificationMeta _parentLogIdMeta = const VerificationMeta(
    'parentLogId',
  );
  @override
  late final GeneratedColumn<String> parentLogId = GeneratedColumn<String>(
    'parent_log_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _repetitiveLogIdMeta = const VerificationMeta(
    'repetitiveLogId',
  );
  @override
  late final GeneratedColumn<String> repetitiveLogId = GeneratedColumn<String>(
    'repetitive_log_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _installmentIndexMeta = const VerificationMeta(
    'installmentIndex',
  );
  @override
  late final GeneratedColumn<int> installmentIndex = GeneratedColumn<int>(
    'installment_index',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _logTimeMeta = const VerificationMeta(
    'logTime',
  );
  @override
  late final GeneratedColumn<DateTime> logTime = GeneratedColumn<DateTime>(
    'log_time',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    clientDefault: () => DateTime.now(),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    clientDefault: () => DateTime.now(),
  );
  static const VerificationMeta _tag1Meta = const VerificationMeta('tag1');
  @override
  late final GeneratedColumn<String> tag1 = GeneratedColumn<String>(
    'tag1',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag2Meta = const VerificationMeta('tag2');
  @override
  late final GeneratedColumn<String> tag2 = GeneratedColumn<String>(
    'tag2',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag3Meta = const VerificationMeta('tag3');
  @override
  late final GeneratedColumn<String> tag3 = GeneratedColumn<String>(
    'tag3',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag4Meta = const VerificationMeta('tag4');
  @override
  late final GeneratedColumn<String> tag4 = GeneratedColumn<String>(
    'tag4',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag5Meta = const VerificationMeta('tag5');
  @override
  late final GeneratedColumn<String> tag5 = GeneratedColumn<String>(
    'tag5',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag6Meta = const VerificationMeta('tag6');
  @override
  late final GeneratedColumn<String> tag6 = GeneratedColumn<String>(
    'tag6',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag7Meta = const VerificationMeta('tag7');
  @override
  late final GeneratedColumn<String> tag7 = GeneratedColumn<String>(
    'tag7',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag8Meta = const VerificationMeta('tag8');
  @override
  late final GeneratedColumn<String> tag8 = GeneratedColumn<String>(
    'tag8',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag9Meta = const VerificationMeta('tag9');
  @override
  late final GeneratedColumn<String> tag9 = GeneratedColumn<String>(
    'tag9',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag10Meta = const VerificationMeta('tag10');
  @override
  late final GeneratedColumn<String> tag10 = GeneratedColumn<String>(
    'tag10',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric1Meta = const VerificationMeta(
    'numeric1',
  );
  @override
  late final GeneratedColumn<double> numeric1 = GeneratedColumn<double>(
    'numeric1',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit1Meta = const VerificationMeta('unit1');
  @override
  late final GeneratedColumn<String> unit1 = GeneratedColumn<String>(
    'unit1',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric2Meta = const VerificationMeta(
    'numeric2',
  );
  @override
  late final GeneratedColumn<double> numeric2 = GeneratedColumn<double>(
    'numeric2',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit2Meta = const VerificationMeta('unit2');
  @override
  late final GeneratedColumn<String> unit2 = GeneratedColumn<String>(
    'unit2',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric3Meta = const VerificationMeta(
    'numeric3',
  );
  @override
  late final GeneratedColumn<double> numeric3 = GeneratedColumn<double>(
    'numeric3',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit3Meta = const VerificationMeta('unit3');
  @override
  late final GeneratedColumn<String> unit3 = GeneratedColumn<String>(
    'unit3',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric4Meta = const VerificationMeta(
    'numeric4',
  );
  @override
  late final GeneratedColumn<double> numeric4 = GeneratedColumn<double>(
    'numeric4',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit4Meta = const VerificationMeta('unit4');
  @override
  late final GeneratedColumn<String> unit4 = GeneratedColumn<String>(
    'unit4',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric5Meta = const VerificationMeta(
    'numeric5',
  );
  @override
  late final GeneratedColumn<double> numeric5 = GeneratedColumn<double>(
    'numeric5',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit5Meta = const VerificationMeta('unit5');
  @override
  late final GeneratedColumn<String> unit5 = GeneratedColumn<String>(
    'unit5',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric6Meta = const VerificationMeta(
    'numeric6',
  );
  @override
  late final GeneratedColumn<double> numeric6 = GeneratedColumn<double>(
    'numeric6',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit6Meta = const VerificationMeta('unit6');
  @override
  late final GeneratedColumn<String> unit6 = GeneratedColumn<String>(
    'unit6',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric7Meta = const VerificationMeta(
    'numeric7',
  );
  @override
  late final GeneratedColumn<double> numeric7 = GeneratedColumn<double>(
    'numeric7',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit7Meta = const VerificationMeta('unit7');
  @override
  late final GeneratedColumn<String> unit7 = GeneratedColumn<String>(
    'unit7',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric8Meta = const VerificationMeta(
    'numeric8',
  );
  @override
  late final GeneratedColumn<double> numeric8 = GeneratedColumn<double>(
    'numeric8',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit8Meta = const VerificationMeta('unit8');
  @override
  late final GeneratedColumn<String> unit8 = GeneratedColumn<String>(
    'unit8',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric9Meta = const VerificationMeta(
    'numeric9',
  );
  @override
  late final GeneratedColumn<double> numeric9 = GeneratedColumn<double>(
    'numeric9',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit9Meta = const VerificationMeta('unit9');
  @override
  late final GeneratedColumn<String> unit9 = GeneratedColumn<String>(
    'unit9',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric10Meta = const VerificationMeta(
    'numeric10',
  );
  @override
  late final GeneratedColumn<double> numeric10 = GeneratedColumn<double>(
    'numeric10',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit10Meta = const VerificationMeta('unit10');
  @override
  late final GeneratedColumn<String> unit10 = GeneratedColumn<String>(
    'unit10',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _childCountMeta = const VerificationMeta(
    'childCount',
  );
  @override
  late final GeneratedColumn<int> childCount = GeneratedColumn<int>(
    'child_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _string1Meta = const VerificationMeta(
    'string1',
  );
  @override
  late final GeneratedColumn<String> string1 = GeneratedColumn<String>(
    'string1',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _string2Meta = const VerificationMeta(
    'string2',
  );
  @override
  late final GeneratedColumn<String> string2 = GeneratedColumn<String>(
    'string2',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _string3Meta = const VerificationMeta(
    'string3',
  );
  @override
  late final GeneratedColumn<String> string3 = GeneratedColumn<String>(
    'string3',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _metadataJsonMeta = const VerificationMeta(
    'metadataJson',
  );
  @override
  late final GeneratedColumn<String> metadataJson = GeneratedColumn<String>(
    'metadata_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    templateId,
    parentLogId,
    repetitiveLogId,
    installmentIndex,
    logTime,
    createdAt,
    updatedAt,
    tag1,
    tag2,
    tag3,
    tag4,
    tag5,
    tag6,
    tag7,
    tag8,
    tag9,
    tag10,
    name,
    numeric1,
    unit1,
    numeric2,
    unit2,
    numeric3,
    unit3,
    numeric4,
    unit4,
    numeric5,
    unit5,
    numeric6,
    unit6,
    numeric7,
    unit7,
    numeric8,
    unit8,
    numeric9,
    unit9,
    numeric10,
    unit10,
    childCount,
    string1,
    string2,
    string3,
    metadataJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<Log> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    } else if (isInserting) {
      context.missing(_templateIdMeta);
    }
    if (data.containsKey('parent_log_id')) {
      context.handle(
        _parentLogIdMeta,
        parentLogId.isAcceptableOrUnknown(
          data['parent_log_id']!,
          _parentLogIdMeta,
        ),
      );
    }
    if (data.containsKey('repetitive_log_id')) {
      context.handle(
        _repetitiveLogIdMeta,
        repetitiveLogId.isAcceptableOrUnknown(
          data['repetitive_log_id']!,
          _repetitiveLogIdMeta,
        ),
      );
    }
    if (data.containsKey('installment_index')) {
      context.handle(
        _installmentIndexMeta,
        installmentIndex.isAcceptableOrUnknown(
          data['installment_index']!,
          _installmentIndexMeta,
        ),
      );
    }
    if (data.containsKey('log_time')) {
      context.handle(
        _logTimeMeta,
        logTime.isAcceptableOrUnknown(data['log_time']!, _logTimeMeta),
      );
    } else if (isInserting) {
      context.missing(_logTimeMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('tag1')) {
      context.handle(
        _tag1Meta,
        tag1.isAcceptableOrUnknown(data['tag1']!, _tag1Meta),
      );
    }
    if (data.containsKey('tag2')) {
      context.handle(
        _tag2Meta,
        tag2.isAcceptableOrUnknown(data['tag2']!, _tag2Meta),
      );
    }
    if (data.containsKey('tag3')) {
      context.handle(
        _tag3Meta,
        tag3.isAcceptableOrUnknown(data['tag3']!, _tag3Meta),
      );
    }
    if (data.containsKey('tag4')) {
      context.handle(
        _tag4Meta,
        tag4.isAcceptableOrUnknown(data['tag4']!, _tag4Meta),
      );
    }
    if (data.containsKey('tag5')) {
      context.handle(
        _tag5Meta,
        tag5.isAcceptableOrUnknown(data['tag5']!, _tag5Meta),
      );
    }
    if (data.containsKey('tag6')) {
      context.handle(
        _tag6Meta,
        tag6.isAcceptableOrUnknown(data['tag6']!, _tag6Meta),
      );
    }
    if (data.containsKey('tag7')) {
      context.handle(
        _tag7Meta,
        tag7.isAcceptableOrUnknown(data['tag7']!, _tag7Meta),
      );
    }
    if (data.containsKey('tag8')) {
      context.handle(
        _tag8Meta,
        tag8.isAcceptableOrUnknown(data['tag8']!, _tag8Meta),
      );
    }
    if (data.containsKey('tag9')) {
      context.handle(
        _tag9Meta,
        tag9.isAcceptableOrUnknown(data['tag9']!, _tag9Meta),
      );
    }
    if (data.containsKey('tag10')) {
      context.handle(
        _tag10Meta,
        tag10.isAcceptableOrUnknown(data['tag10']!, _tag10Meta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('numeric1')) {
      context.handle(
        _numeric1Meta,
        numeric1.isAcceptableOrUnknown(data['numeric1']!, _numeric1Meta),
      );
    }
    if (data.containsKey('unit1')) {
      context.handle(
        _unit1Meta,
        unit1.isAcceptableOrUnknown(data['unit1']!, _unit1Meta),
      );
    }
    if (data.containsKey('numeric2')) {
      context.handle(
        _numeric2Meta,
        numeric2.isAcceptableOrUnknown(data['numeric2']!, _numeric2Meta),
      );
    }
    if (data.containsKey('unit2')) {
      context.handle(
        _unit2Meta,
        unit2.isAcceptableOrUnknown(data['unit2']!, _unit2Meta),
      );
    }
    if (data.containsKey('numeric3')) {
      context.handle(
        _numeric3Meta,
        numeric3.isAcceptableOrUnknown(data['numeric3']!, _numeric3Meta),
      );
    }
    if (data.containsKey('unit3')) {
      context.handle(
        _unit3Meta,
        unit3.isAcceptableOrUnknown(data['unit3']!, _unit3Meta),
      );
    }
    if (data.containsKey('numeric4')) {
      context.handle(
        _numeric4Meta,
        numeric4.isAcceptableOrUnknown(data['numeric4']!, _numeric4Meta),
      );
    }
    if (data.containsKey('unit4')) {
      context.handle(
        _unit4Meta,
        unit4.isAcceptableOrUnknown(data['unit4']!, _unit4Meta),
      );
    }
    if (data.containsKey('numeric5')) {
      context.handle(
        _numeric5Meta,
        numeric5.isAcceptableOrUnknown(data['numeric5']!, _numeric5Meta),
      );
    }
    if (data.containsKey('unit5')) {
      context.handle(
        _unit5Meta,
        unit5.isAcceptableOrUnknown(data['unit5']!, _unit5Meta),
      );
    }
    if (data.containsKey('numeric6')) {
      context.handle(
        _numeric6Meta,
        numeric6.isAcceptableOrUnknown(data['numeric6']!, _numeric6Meta),
      );
    }
    if (data.containsKey('unit6')) {
      context.handle(
        _unit6Meta,
        unit6.isAcceptableOrUnknown(data['unit6']!, _unit6Meta),
      );
    }
    if (data.containsKey('numeric7')) {
      context.handle(
        _numeric7Meta,
        numeric7.isAcceptableOrUnknown(data['numeric7']!, _numeric7Meta),
      );
    }
    if (data.containsKey('unit7')) {
      context.handle(
        _unit7Meta,
        unit7.isAcceptableOrUnknown(data['unit7']!, _unit7Meta),
      );
    }
    if (data.containsKey('numeric8')) {
      context.handle(
        _numeric8Meta,
        numeric8.isAcceptableOrUnknown(data['numeric8']!, _numeric8Meta),
      );
    }
    if (data.containsKey('unit8')) {
      context.handle(
        _unit8Meta,
        unit8.isAcceptableOrUnknown(data['unit8']!, _unit8Meta),
      );
    }
    if (data.containsKey('numeric9')) {
      context.handle(
        _numeric9Meta,
        numeric9.isAcceptableOrUnknown(data['numeric9']!, _numeric9Meta),
      );
    }
    if (data.containsKey('unit9')) {
      context.handle(
        _unit9Meta,
        unit9.isAcceptableOrUnknown(data['unit9']!, _unit9Meta),
      );
    }
    if (data.containsKey('numeric10')) {
      context.handle(
        _numeric10Meta,
        numeric10.isAcceptableOrUnknown(data['numeric10']!, _numeric10Meta),
      );
    }
    if (data.containsKey('unit10')) {
      context.handle(
        _unit10Meta,
        unit10.isAcceptableOrUnknown(data['unit10']!, _unit10Meta),
      );
    }
    if (data.containsKey('child_count')) {
      context.handle(
        _childCountMeta,
        childCount.isAcceptableOrUnknown(data['child_count']!, _childCountMeta),
      );
    }
    if (data.containsKey('string1')) {
      context.handle(
        _string1Meta,
        string1.isAcceptableOrUnknown(data['string1']!, _string1Meta),
      );
    }
    if (data.containsKey('string2')) {
      context.handle(
        _string2Meta,
        string2.isAcceptableOrUnknown(data['string2']!, _string2Meta),
      );
    }
    if (data.containsKey('string3')) {
      context.handle(
        _string3Meta,
        string3.isAcceptableOrUnknown(data['string3']!, _string3Meta),
      );
    }
    if (data.containsKey('metadata_json')) {
      context.handle(
        _metadataJsonMeta,
        metadataJson.isAcceptableOrUnknown(
          data['metadata_json']!,
          _metadataJsonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Log map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Log(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      )!,
      parentLogId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_log_id'],
      ),
      repetitiveLogId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}repetitive_log_id'],
      ),
      installmentIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}installment_index'],
      ),
      logTime: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}log_time'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      tag1: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag1'],
      ),
      tag2: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag2'],
      ),
      tag3: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag3'],
      ),
      tag4: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag4'],
      ),
      tag5: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag5'],
      ),
      tag6: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag6'],
      ),
      tag7: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag7'],
      ),
      tag8: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag8'],
      ),
      tag9: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag9'],
      ),
      tag10: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag10'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
      numeric1: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric1'],
      ),
      unit1: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit1'],
      ),
      numeric2: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric2'],
      ),
      unit2: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit2'],
      ),
      numeric3: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric3'],
      ),
      unit3: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit3'],
      ),
      numeric4: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric4'],
      ),
      unit4: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit4'],
      ),
      numeric5: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric5'],
      ),
      unit5: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit5'],
      ),
      numeric6: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric6'],
      ),
      unit6: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit6'],
      ),
      numeric7: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric7'],
      ),
      unit7: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit7'],
      ),
      numeric8: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric8'],
      ),
      unit8: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit8'],
      ),
      numeric9: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric9'],
      ),
      unit9: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit9'],
      ),
      numeric10: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric10'],
      ),
      unit10: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit10'],
      ),
      childCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}child_count'],
      ),
      string1: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}string1'],
      ),
      string2: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}string2'],
      ),
      string3: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}string3'],
      ),
      metadataJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}metadata_json'],
      ),
    );
  }

  @override
  $LogsTable createAlias(String alias) {
    return $LogsTable(attachedDatabase, alias);
  }
}

class Log extends DataClass implements Insertable<Log> {
  final String id;
  final String templateId;

  /// Links this log to a parent session log for hierarchical (grouped) tracking.
  final String? parentLogId;

  /// Links this log to a repetitive schedule rule if it originated from a repetition.
  final String? repetitiveLogId;

  /// Installment number if this log is an installment of a repetitive schedule.
  final int? installmentIndex;

  /// Records when the event actually occurred from the user's perspective.
  final DateTime logTime;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? tag1;
  final String? tag2;
  final String? tag3;
  final String? tag4;
  final String? tag5;
  final String? tag6;
  final String? tag7;
  final String? tag8;
  final String? tag9;
  final String? tag10;

  /// Provides an optional specific note or title for the individual log.
  final String? name;
  final double? numeric1;
  final String? unit1;
  final double? numeric2;
  final String? unit2;
  final double? numeric3;
  final String? unit3;
  final double? numeric4;
  final String? unit4;
  final double? numeric5;
  final String? unit5;

  /// Holds custom 6th numeric.
  final double? numeric6;
  final String? unit6;
  final double? numeric7;
  final String? unit7;
  final double? numeric8;
  final String? unit8;
  final double? numeric9;
  final String? unit9;
  final double? numeric10;
  final String? unit10;

  /// Cached count of child sub-logs attached to this parent entry.
  final int? childCount;
  final String? string1;
  final String? string2;
  final String? string3;

  /// Unindexed escape hatch for future extensibility (e.g. complex grouped metadata).
  final String? metadataJson;
  const Log({
    required this.id,
    required this.templateId,
    this.parentLogId,
    this.repetitiveLogId,
    this.installmentIndex,
    required this.logTime,
    required this.createdAt,
    required this.updatedAt,
    this.tag1,
    this.tag2,
    this.tag3,
    this.tag4,
    this.tag5,
    this.tag6,
    this.tag7,
    this.tag8,
    this.tag9,
    this.tag10,
    this.name,
    this.numeric1,
    this.unit1,
    this.numeric2,
    this.unit2,
    this.numeric3,
    this.unit3,
    this.numeric4,
    this.unit4,
    this.numeric5,
    this.unit5,
    this.numeric6,
    this.unit6,
    this.numeric7,
    this.unit7,
    this.numeric8,
    this.unit8,
    this.numeric9,
    this.unit9,
    this.numeric10,
    this.unit10,
    this.childCount,
    this.string1,
    this.string2,
    this.string3,
    this.metadataJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['template_id'] = Variable<String>(templateId);
    if (!nullToAbsent || parentLogId != null) {
      map['parent_log_id'] = Variable<String>(parentLogId);
    }
    if (!nullToAbsent || repetitiveLogId != null) {
      map['repetitive_log_id'] = Variable<String>(repetitiveLogId);
    }
    if (!nullToAbsent || installmentIndex != null) {
      map['installment_index'] = Variable<int>(installmentIndex);
    }
    map['log_time'] = Variable<DateTime>(logTime);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || tag1 != null) {
      map['tag1'] = Variable<String>(tag1);
    }
    if (!nullToAbsent || tag2 != null) {
      map['tag2'] = Variable<String>(tag2);
    }
    if (!nullToAbsent || tag3 != null) {
      map['tag3'] = Variable<String>(tag3);
    }
    if (!nullToAbsent || tag4 != null) {
      map['tag4'] = Variable<String>(tag4);
    }
    if (!nullToAbsent || tag5 != null) {
      map['tag5'] = Variable<String>(tag5);
    }
    if (!nullToAbsent || tag6 != null) {
      map['tag6'] = Variable<String>(tag6);
    }
    if (!nullToAbsent || tag7 != null) {
      map['tag7'] = Variable<String>(tag7);
    }
    if (!nullToAbsent || tag8 != null) {
      map['tag8'] = Variable<String>(tag8);
    }
    if (!nullToAbsent || tag9 != null) {
      map['tag9'] = Variable<String>(tag9);
    }
    if (!nullToAbsent || tag10 != null) {
      map['tag10'] = Variable<String>(tag10);
    }
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    if (!nullToAbsent || numeric1 != null) {
      map['numeric1'] = Variable<double>(numeric1);
    }
    if (!nullToAbsent || unit1 != null) {
      map['unit1'] = Variable<String>(unit1);
    }
    if (!nullToAbsent || numeric2 != null) {
      map['numeric2'] = Variable<double>(numeric2);
    }
    if (!nullToAbsent || unit2 != null) {
      map['unit2'] = Variable<String>(unit2);
    }
    if (!nullToAbsent || numeric3 != null) {
      map['numeric3'] = Variable<double>(numeric3);
    }
    if (!nullToAbsent || unit3 != null) {
      map['unit3'] = Variable<String>(unit3);
    }
    if (!nullToAbsent || numeric4 != null) {
      map['numeric4'] = Variable<double>(numeric4);
    }
    if (!nullToAbsent || unit4 != null) {
      map['unit4'] = Variable<String>(unit4);
    }
    if (!nullToAbsent || numeric5 != null) {
      map['numeric5'] = Variable<double>(numeric5);
    }
    if (!nullToAbsent || unit5 != null) {
      map['unit5'] = Variable<String>(unit5);
    }
    if (!nullToAbsent || numeric6 != null) {
      map['numeric6'] = Variable<double>(numeric6);
    }
    if (!nullToAbsent || unit6 != null) {
      map['unit6'] = Variable<String>(unit6);
    }
    if (!nullToAbsent || numeric7 != null) {
      map['numeric7'] = Variable<double>(numeric7);
    }
    if (!nullToAbsent || unit7 != null) {
      map['unit7'] = Variable<String>(unit7);
    }
    if (!nullToAbsent || numeric8 != null) {
      map['numeric8'] = Variable<double>(numeric8);
    }
    if (!nullToAbsent || unit8 != null) {
      map['unit8'] = Variable<String>(unit8);
    }
    if (!nullToAbsent || numeric9 != null) {
      map['numeric9'] = Variable<double>(numeric9);
    }
    if (!nullToAbsent || unit9 != null) {
      map['unit9'] = Variable<String>(unit9);
    }
    if (!nullToAbsent || numeric10 != null) {
      map['numeric10'] = Variable<double>(numeric10);
    }
    if (!nullToAbsent || unit10 != null) {
      map['unit10'] = Variable<String>(unit10);
    }
    if (!nullToAbsent || childCount != null) {
      map['child_count'] = Variable<int>(childCount);
    }
    if (!nullToAbsent || string1 != null) {
      map['string1'] = Variable<String>(string1);
    }
    if (!nullToAbsent || string2 != null) {
      map['string2'] = Variable<String>(string2);
    }
    if (!nullToAbsent || string3 != null) {
      map['string3'] = Variable<String>(string3);
    }
    if (!nullToAbsent || metadataJson != null) {
      map['metadata_json'] = Variable<String>(metadataJson);
    }
    return map;
  }

  LogsCompanion toCompanion(bool nullToAbsent) {
    return LogsCompanion(
      id: Value(id),
      templateId: Value(templateId),
      parentLogId: parentLogId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentLogId),
      repetitiveLogId: repetitiveLogId == null && nullToAbsent
          ? const Value.absent()
          : Value(repetitiveLogId),
      installmentIndex: installmentIndex == null && nullToAbsent
          ? const Value.absent()
          : Value(installmentIndex),
      logTime: Value(logTime),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      tag1: tag1 == null && nullToAbsent ? const Value.absent() : Value(tag1),
      tag2: tag2 == null && nullToAbsent ? const Value.absent() : Value(tag2),
      tag3: tag3 == null && nullToAbsent ? const Value.absent() : Value(tag3),
      tag4: tag4 == null && nullToAbsent ? const Value.absent() : Value(tag4),
      tag5: tag5 == null && nullToAbsent ? const Value.absent() : Value(tag5),
      tag6: tag6 == null && nullToAbsent ? const Value.absent() : Value(tag6),
      tag7: tag7 == null && nullToAbsent ? const Value.absent() : Value(tag7),
      tag8: tag8 == null && nullToAbsent ? const Value.absent() : Value(tag8),
      tag9: tag9 == null && nullToAbsent ? const Value.absent() : Value(tag9),
      tag10: tag10 == null && nullToAbsent
          ? const Value.absent()
          : Value(tag10),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      numeric1: numeric1 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric1),
      unit1: unit1 == null && nullToAbsent
          ? const Value.absent()
          : Value(unit1),
      numeric2: numeric2 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric2),
      unit2: unit2 == null && nullToAbsent
          ? const Value.absent()
          : Value(unit2),
      numeric3: numeric3 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric3),
      unit3: unit3 == null && nullToAbsent
          ? const Value.absent()
          : Value(unit3),
      numeric4: numeric4 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric4),
      unit4: unit4 == null && nullToAbsent
          ? const Value.absent()
          : Value(unit4),
      numeric5: numeric5 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric5),
      unit5: unit5 == null && nullToAbsent
          ? const Value.absent()
          : Value(unit5),
      numeric6: numeric6 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric6),
      unit6: unit6 == null && nullToAbsent
          ? const Value.absent()
          : Value(unit6),
      numeric7: numeric7 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric7),
      unit7: unit7 == null && nullToAbsent
          ? const Value.absent()
          : Value(unit7),
      numeric8: numeric8 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric8),
      unit8: unit8 == null && nullToAbsent
          ? const Value.absent()
          : Value(unit8),
      numeric9: numeric9 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric9),
      unit9: unit9 == null && nullToAbsent
          ? const Value.absent()
          : Value(unit9),
      numeric10: numeric10 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric10),
      unit10: unit10 == null && nullToAbsent
          ? const Value.absent()
          : Value(unit10),
      childCount: childCount == null && nullToAbsent
          ? const Value.absent()
          : Value(childCount),
      string1: string1 == null && nullToAbsent
          ? const Value.absent()
          : Value(string1),
      string2: string2 == null && nullToAbsent
          ? const Value.absent()
          : Value(string2),
      string3: string3 == null && nullToAbsent
          ? const Value.absent()
          : Value(string3),
      metadataJson: metadataJson == null && nullToAbsent
          ? const Value.absent()
          : Value(metadataJson),
    );
  }

  factory Log.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Log(
      id: serializer.fromJson<String>(json['id']),
      templateId: serializer.fromJson<String>(json['templateId']),
      parentLogId: serializer.fromJson<String?>(json['parentLogId']),
      repetitiveLogId: serializer.fromJson<String?>(json['repetitiveLogId']),
      installmentIndex: serializer.fromJson<int?>(json['installmentIndex']),
      logTime: serializer.fromJson<DateTime>(json['logTime']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      tag1: serializer.fromJson<String?>(json['tag1']),
      tag2: serializer.fromJson<String?>(json['tag2']),
      tag3: serializer.fromJson<String?>(json['tag3']),
      tag4: serializer.fromJson<String?>(json['tag4']),
      tag5: serializer.fromJson<String?>(json['tag5']),
      tag6: serializer.fromJson<String?>(json['tag6']),
      tag7: serializer.fromJson<String?>(json['tag7']),
      tag8: serializer.fromJson<String?>(json['tag8']),
      tag9: serializer.fromJson<String?>(json['tag9']),
      tag10: serializer.fromJson<String?>(json['tag10']),
      name: serializer.fromJson<String?>(json['name']),
      numeric1: serializer.fromJson<double?>(json['numeric1']),
      unit1: serializer.fromJson<String?>(json['unit1']),
      numeric2: serializer.fromJson<double?>(json['numeric2']),
      unit2: serializer.fromJson<String?>(json['unit2']),
      numeric3: serializer.fromJson<double?>(json['numeric3']),
      unit3: serializer.fromJson<String?>(json['unit3']),
      numeric4: serializer.fromJson<double?>(json['numeric4']),
      unit4: serializer.fromJson<String?>(json['unit4']),
      numeric5: serializer.fromJson<double?>(json['numeric5']),
      unit5: serializer.fromJson<String?>(json['unit5']),
      numeric6: serializer.fromJson<double?>(json['numeric6']),
      unit6: serializer.fromJson<String?>(json['unit6']),
      numeric7: serializer.fromJson<double?>(json['numeric7']),
      unit7: serializer.fromJson<String?>(json['unit7']),
      numeric8: serializer.fromJson<double?>(json['numeric8']),
      unit8: serializer.fromJson<String?>(json['unit8']),
      numeric9: serializer.fromJson<double?>(json['numeric9']),
      unit9: serializer.fromJson<String?>(json['unit9']),
      numeric10: serializer.fromJson<double?>(json['numeric10']),
      unit10: serializer.fromJson<String?>(json['unit10']),
      childCount: serializer.fromJson<int?>(json['childCount']),
      string1: serializer.fromJson<String?>(json['string1']),
      string2: serializer.fromJson<String?>(json['string2']),
      string3: serializer.fromJson<String?>(json['string3']),
      metadataJson: serializer.fromJson<String?>(json['metadataJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'templateId': serializer.toJson<String>(templateId),
      'parentLogId': serializer.toJson<String?>(parentLogId),
      'repetitiveLogId': serializer.toJson<String?>(repetitiveLogId),
      'installmentIndex': serializer.toJson<int?>(installmentIndex),
      'logTime': serializer.toJson<DateTime>(logTime),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'tag1': serializer.toJson<String?>(tag1),
      'tag2': serializer.toJson<String?>(tag2),
      'tag3': serializer.toJson<String?>(tag3),
      'tag4': serializer.toJson<String?>(tag4),
      'tag5': serializer.toJson<String?>(tag5),
      'tag6': serializer.toJson<String?>(tag6),
      'tag7': serializer.toJson<String?>(tag7),
      'tag8': serializer.toJson<String?>(tag8),
      'tag9': serializer.toJson<String?>(tag9),
      'tag10': serializer.toJson<String?>(tag10),
      'name': serializer.toJson<String?>(name),
      'numeric1': serializer.toJson<double?>(numeric1),
      'unit1': serializer.toJson<String?>(unit1),
      'numeric2': serializer.toJson<double?>(numeric2),
      'unit2': serializer.toJson<String?>(unit2),
      'numeric3': serializer.toJson<double?>(numeric3),
      'unit3': serializer.toJson<String?>(unit3),
      'numeric4': serializer.toJson<double?>(numeric4),
      'unit4': serializer.toJson<String?>(unit4),
      'numeric5': serializer.toJson<double?>(numeric5),
      'unit5': serializer.toJson<String?>(unit5),
      'numeric6': serializer.toJson<double?>(numeric6),
      'unit6': serializer.toJson<String?>(unit6),
      'numeric7': serializer.toJson<double?>(numeric7),
      'unit7': serializer.toJson<String?>(unit7),
      'numeric8': serializer.toJson<double?>(numeric8),
      'unit8': serializer.toJson<String?>(unit8),
      'numeric9': serializer.toJson<double?>(numeric9),
      'unit9': serializer.toJson<String?>(unit9),
      'numeric10': serializer.toJson<double?>(numeric10),
      'unit10': serializer.toJson<String?>(unit10),
      'childCount': serializer.toJson<int?>(childCount),
      'string1': serializer.toJson<String?>(string1),
      'string2': serializer.toJson<String?>(string2),
      'string3': serializer.toJson<String?>(string3),
      'metadataJson': serializer.toJson<String?>(metadataJson),
    };
  }

  Log copyWith({
    String? id,
    String? templateId,
    Value<String?> parentLogId = const Value.absent(),
    Value<String?> repetitiveLogId = const Value.absent(),
    Value<int?> installmentIndex = const Value.absent(),
    DateTime? logTime,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<String?> tag1 = const Value.absent(),
    Value<String?> tag2 = const Value.absent(),
    Value<String?> tag3 = const Value.absent(),
    Value<String?> tag4 = const Value.absent(),
    Value<String?> tag5 = const Value.absent(),
    Value<String?> tag6 = const Value.absent(),
    Value<String?> tag7 = const Value.absent(),
    Value<String?> tag8 = const Value.absent(),
    Value<String?> tag9 = const Value.absent(),
    Value<String?> tag10 = const Value.absent(),
    Value<String?> name = const Value.absent(),
    Value<double?> numeric1 = const Value.absent(),
    Value<String?> unit1 = const Value.absent(),
    Value<double?> numeric2 = const Value.absent(),
    Value<String?> unit2 = const Value.absent(),
    Value<double?> numeric3 = const Value.absent(),
    Value<String?> unit3 = const Value.absent(),
    Value<double?> numeric4 = const Value.absent(),
    Value<String?> unit4 = const Value.absent(),
    Value<double?> numeric5 = const Value.absent(),
    Value<String?> unit5 = const Value.absent(),
    Value<double?> numeric6 = const Value.absent(),
    Value<String?> unit6 = const Value.absent(),
    Value<double?> numeric7 = const Value.absent(),
    Value<String?> unit7 = const Value.absent(),
    Value<double?> numeric8 = const Value.absent(),
    Value<String?> unit8 = const Value.absent(),
    Value<double?> numeric9 = const Value.absent(),
    Value<String?> unit9 = const Value.absent(),
    Value<double?> numeric10 = const Value.absent(),
    Value<String?> unit10 = const Value.absent(),
    Value<int?> childCount = const Value.absent(),
    Value<String?> string1 = const Value.absent(),
    Value<String?> string2 = const Value.absent(),
    Value<String?> string3 = const Value.absent(),
    Value<String?> metadataJson = const Value.absent(),
  }) => Log(
    id: id ?? this.id,
    templateId: templateId ?? this.templateId,
    parentLogId: parentLogId.present ? parentLogId.value : this.parentLogId,
    repetitiveLogId: repetitiveLogId.present
        ? repetitiveLogId.value
        : this.repetitiveLogId,
    installmentIndex: installmentIndex.present
        ? installmentIndex.value
        : this.installmentIndex,
    logTime: logTime ?? this.logTime,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    tag1: tag1.present ? tag1.value : this.tag1,
    tag2: tag2.present ? tag2.value : this.tag2,
    tag3: tag3.present ? tag3.value : this.tag3,
    tag4: tag4.present ? tag4.value : this.tag4,
    tag5: tag5.present ? tag5.value : this.tag5,
    tag6: tag6.present ? tag6.value : this.tag6,
    tag7: tag7.present ? tag7.value : this.tag7,
    tag8: tag8.present ? tag8.value : this.tag8,
    tag9: tag9.present ? tag9.value : this.tag9,
    tag10: tag10.present ? tag10.value : this.tag10,
    name: name.present ? name.value : this.name,
    numeric1: numeric1.present ? numeric1.value : this.numeric1,
    unit1: unit1.present ? unit1.value : this.unit1,
    numeric2: numeric2.present ? numeric2.value : this.numeric2,
    unit2: unit2.present ? unit2.value : this.unit2,
    numeric3: numeric3.present ? numeric3.value : this.numeric3,
    unit3: unit3.present ? unit3.value : this.unit3,
    numeric4: numeric4.present ? numeric4.value : this.numeric4,
    unit4: unit4.present ? unit4.value : this.unit4,
    numeric5: numeric5.present ? numeric5.value : this.numeric5,
    unit5: unit5.present ? unit5.value : this.unit5,
    numeric6: numeric6.present ? numeric6.value : this.numeric6,
    unit6: unit6.present ? unit6.value : this.unit6,
    numeric7: numeric7.present ? numeric7.value : this.numeric7,
    unit7: unit7.present ? unit7.value : this.unit7,
    numeric8: numeric8.present ? numeric8.value : this.numeric8,
    unit8: unit8.present ? unit8.value : this.unit8,
    numeric9: numeric9.present ? numeric9.value : this.numeric9,
    unit9: unit9.present ? unit9.value : this.unit9,
    numeric10: numeric10.present ? numeric10.value : this.numeric10,
    unit10: unit10.present ? unit10.value : this.unit10,
    childCount: childCount.present ? childCount.value : this.childCount,
    string1: string1.present ? string1.value : this.string1,
    string2: string2.present ? string2.value : this.string2,
    string3: string3.present ? string3.value : this.string3,
    metadataJson: metadataJson.present ? metadataJson.value : this.metadataJson,
  );
  Log copyWithCompanion(LogsCompanion data) {
    return Log(
      id: data.id.present ? data.id.value : this.id,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      parentLogId: data.parentLogId.present
          ? data.parentLogId.value
          : this.parentLogId,
      repetitiveLogId: data.repetitiveLogId.present
          ? data.repetitiveLogId.value
          : this.repetitiveLogId,
      installmentIndex: data.installmentIndex.present
          ? data.installmentIndex.value
          : this.installmentIndex,
      logTime: data.logTime.present ? data.logTime.value : this.logTime,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      tag1: data.tag1.present ? data.tag1.value : this.tag1,
      tag2: data.tag2.present ? data.tag2.value : this.tag2,
      tag3: data.tag3.present ? data.tag3.value : this.tag3,
      tag4: data.tag4.present ? data.tag4.value : this.tag4,
      tag5: data.tag5.present ? data.tag5.value : this.tag5,
      tag6: data.tag6.present ? data.tag6.value : this.tag6,
      tag7: data.tag7.present ? data.tag7.value : this.tag7,
      tag8: data.tag8.present ? data.tag8.value : this.tag8,
      tag9: data.tag9.present ? data.tag9.value : this.tag9,
      tag10: data.tag10.present ? data.tag10.value : this.tag10,
      name: data.name.present ? data.name.value : this.name,
      numeric1: data.numeric1.present ? data.numeric1.value : this.numeric1,
      unit1: data.unit1.present ? data.unit1.value : this.unit1,
      numeric2: data.numeric2.present ? data.numeric2.value : this.numeric2,
      unit2: data.unit2.present ? data.unit2.value : this.unit2,
      numeric3: data.numeric3.present ? data.numeric3.value : this.numeric3,
      unit3: data.unit3.present ? data.unit3.value : this.unit3,
      numeric4: data.numeric4.present ? data.numeric4.value : this.numeric4,
      unit4: data.unit4.present ? data.unit4.value : this.unit4,
      numeric5: data.numeric5.present ? data.numeric5.value : this.numeric5,
      unit5: data.unit5.present ? data.unit5.value : this.unit5,
      numeric6: data.numeric6.present ? data.numeric6.value : this.numeric6,
      unit6: data.unit6.present ? data.unit6.value : this.unit6,
      numeric7: data.numeric7.present ? data.numeric7.value : this.numeric7,
      unit7: data.unit7.present ? data.unit7.value : this.unit7,
      numeric8: data.numeric8.present ? data.numeric8.value : this.numeric8,
      unit8: data.unit8.present ? data.unit8.value : this.unit8,
      numeric9: data.numeric9.present ? data.numeric9.value : this.numeric9,
      unit9: data.unit9.present ? data.unit9.value : this.unit9,
      numeric10: data.numeric10.present ? data.numeric10.value : this.numeric10,
      unit10: data.unit10.present ? data.unit10.value : this.unit10,
      childCount: data.childCount.present
          ? data.childCount.value
          : this.childCount,
      string1: data.string1.present ? data.string1.value : this.string1,
      string2: data.string2.present ? data.string2.value : this.string2,
      string3: data.string3.present ? data.string3.value : this.string3,
      metadataJson: data.metadataJson.present
          ? data.metadataJson.value
          : this.metadataJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Log(')
          ..write('id: $id, ')
          ..write('templateId: $templateId, ')
          ..write('parentLogId: $parentLogId, ')
          ..write('repetitiveLogId: $repetitiveLogId, ')
          ..write('installmentIndex: $installmentIndex, ')
          ..write('logTime: $logTime, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('tag1: $tag1, ')
          ..write('tag2: $tag2, ')
          ..write('tag3: $tag3, ')
          ..write('tag4: $tag4, ')
          ..write('tag5: $tag5, ')
          ..write('tag6: $tag6, ')
          ..write('tag7: $tag7, ')
          ..write('tag8: $tag8, ')
          ..write('tag9: $tag9, ')
          ..write('tag10: $tag10, ')
          ..write('name: $name, ')
          ..write('numeric1: $numeric1, ')
          ..write('unit1: $unit1, ')
          ..write('numeric2: $numeric2, ')
          ..write('unit2: $unit2, ')
          ..write('numeric3: $numeric3, ')
          ..write('unit3: $unit3, ')
          ..write('numeric4: $numeric4, ')
          ..write('unit4: $unit4, ')
          ..write('numeric5: $numeric5, ')
          ..write('unit5: $unit5, ')
          ..write('numeric6: $numeric6, ')
          ..write('unit6: $unit6, ')
          ..write('numeric7: $numeric7, ')
          ..write('unit7: $unit7, ')
          ..write('numeric8: $numeric8, ')
          ..write('unit8: $unit8, ')
          ..write('numeric9: $numeric9, ')
          ..write('unit9: $unit9, ')
          ..write('numeric10: $numeric10, ')
          ..write('unit10: $unit10, ')
          ..write('childCount: $childCount, ')
          ..write('string1: $string1, ')
          ..write('string2: $string2, ')
          ..write('string3: $string3, ')
          ..write('metadataJson: $metadataJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    templateId,
    parentLogId,
    repetitiveLogId,
    installmentIndex,
    logTime,
    createdAt,
    updatedAt,
    tag1,
    tag2,
    tag3,
    tag4,
    tag5,
    tag6,
    tag7,
    tag8,
    tag9,
    tag10,
    name,
    numeric1,
    unit1,
    numeric2,
    unit2,
    numeric3,
    unit3,
    numeric4,
    unit4,
    numeric5,
    unit5,
    numeric6,
    unit6,
    numeric7,
    unit7,
    numeric8,
    unit8,
    numeric9,
    unit9,
    numeric10,
    unit10,
    childCount,
    string1,
    string2,
    string3,
    metadataJson,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Log &&
          other.id == this.id &&
          other.templateId == this.templateId &&
          other.parentLogId == this.parentLogId &&
          other.repetitiveLogId == this.repetitiveLogId &&
          other.installmentIndex == this.installmentIndex &&
          other.logTime == this.logTime &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.tag1 == this.tag1 &&
          other.tag2 == this.tag2 &&
          other.tag3 == this.tag3 &&
          other.tag4 == this.tag4 &&
          other.tag5 == this.tag5 &&
          other.tag6 == this.tag6 &&
          other.tag7 == this.tag7 &&
          other.tag8 == this.tag8 &&
          other.tag9 == this.tag9 &&
          other.tag10 == this.tag10 &&
          other.name == this.name &&
          other.numeric1 == this.numeric1 &&
          other.unit1 == this.unit1 &&
          other.numeric2 == this.numeric2 &&
          other.unit2 == this.unit2 &&
          other.numeric3 == this.numeric3 &&
          other.unit3 == this.unit3 &&
          other.numeric4 == this.numeric4 &&
          other.unit4 == this.unit4 &&
          other.numeric5 == this.numeric5 &&
          other.unit5 == this.unit5 &&
          other.numeric6 == this.numeric6 &&
          other.unit6 == this.unit6 &&
          other.numeric7 == this.numeric7 &&
          other.unit7 == this.unit7 &&
          other.numeric8 == this.numeric8 &&
          other.unit8 == this.unit8 &&
          other.numeric9 == this.numeric9 &&
          other.unit9 == this.unit9 &&
          other.numeric10 == this.numeric10 &&
          other.unit10 == this.unit10 &&
          other.childCount == this.childCount &&
          other.string1 == this.string1 &&
          other.string2 == this.string2 &&
          other.string3 == this.string3 &&
          other.metadataJson == this.metadataJson);
}

class LogsCompanion extends UpdateCompanion<Log> {
  final Value<String> id;
  final Value<String> templateId;
  final Value<String?> parentLogId;
  final Value<String?> repetitiveLogId;
  final Value<int?> installmentIndex;
  final Value<DateTime> logTime;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<String?> tag1;
  final Value<String?> tag2;
  final Value<String?> tag3;
  final Value<String?> tag4;
  final Value<String?> tag5;
  final Value<String?> tag6;
  final Value<String?> tag7;
  final Value<String?> tag8;
  final Value<String?> tag9;
  final Value<String?> tag10;
  final Value<String?> name;
  final Value<double?> numeric1;
  final Value<String?> unit1;
  final Value<double?> numeric2;
  final Value<String?> unit2;
  final Value<double?> numeric3;
  final Value<String?> unit3;
  final Value<double?> numeric4;
  final Value<String?> unit4;
  final Value<double?> numeric5;
  final Value<String?> unit5;
  final Value<double?> numeric6;
  final Value<String?> unit6;
  final Value<double?> numeric7;
  final Value<String?> unit7;
  final Value<double?> numeric8;
  final Value<String?> unit8;
  final Value<double?> numeric9;
  final Value<String?> unit9;
  final Value<double?> numeric10;
  final Value<String?> unit10;
  final Value<int?> childCount;
  final Value<String?> string1;
  final Value<String?> string2;
  final Value<String?> string3;
  final Value<String?> metadataJson;
  final Value<int> rowid;
  const LogsCompanion({
    this.id = const Value.absent(),
    this.templateId = const Value.absent(),
    this.parentLogId = const Value.absent(),
    this.repetitiveLogId = const Value.absent(),
    this.installmentIndex = const Value.absent(),
    this.logTime = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.tag1 = const Value.absent(),
    this.tag2 = const Value.absent(),
    this.tag3 = const Value.absent(),
    this.tag4 = const Value.absent(),
    this.tag5 = const Value.absent(),
    this.tag6 = const Value.absent(),
    this.tag7 = const Value.absent(),
    this.tag8 = const Value.absent(),
    this.tag9 = const Value.absent(),
    this.tag10 = const Value.absent(),
    this.name = const Value.absent(),
    this.numeric1 = const Value.absent(),
    this.unit1 = const Value.absent(),
    this.numeric2 = const Value.absent(),
    this.unit2 = const Value.absent(),
    this.numeric3 = const Value.absent(),
    this.unit3 = const Value.absent(),
    this.numeric4 = const Value.absent(),
    this.unit4 = const Value.absent(),
    this.numeric5 = const Value.absent(),
    this.unit5 = const Value.absent(),
    this.numeric6 = const Value.absent(),
    this.unit6 = const Value.absent(),
    this.numeric7 = const Value.absent(),
    this.unit7 = const Value.absent(),
    this.numeric8 = const Value.absent(),
    this.unit8 = const Value.absent(),
    this.numeric9 = const Value.absent(),
    this.unit9 = const Value.absent(),
    this.numeric10 = const Value.absent(),
    this.unit10 = const Value.absent(),
    this.childCount = const Value.absent(),
    this.string1 = const Value.absent(),
    this.string2 = const Value.absent(),
    this.string3 = const Value.absent(),
    this.metadataJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LogsCompanion.insert({
    this.id = const Value.absent(),
    required String templateId,
    this.parentLogId = const Value.absent(),
    this.repetitiveLogId = const Value.absent(),
    this.installmentIndex = const Value.absent(),
    required DateTime logTime,
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.tag1 = const Value.absent(),
    this.tag2 = const Value.absent(),
    this.tag3 = const Value.absent(),
    this.tag4 = const Value.absent(),
    this.tag5 = const Value.absent(),
    this.tag6 = const Value.absent(),
    this.tag7 = const Value.absent(),
    this.tag8 = const Value.absent(),
    this.tag9 = const Value.absent(),
    this.tag10 = const Value.absent(),
    this.name = const Value.absent(),
    this.numeric1 = const Value.absent(),
    this.unit1 = const Value.absent(),
    this.numeric2 = const Value.absent(),
    this.unit2 = const Value.absent(),
    this.numeric3 = const Value.absent(),
    this.unit3 = const Value.absent(),
    this.numeric4 = const Value.absent(),
    this.unit4 = const Value.absent(),
    this.numeric5 = const Value.absent(),
    this.unit5 = const Value.absent(),
    this.numeric6 = const Value.absent(),
    this.unit6 = const Value.absent(),
    this.numeric7 = const Value.absent(),
    this.unit7 = const Value.absent(),
    this.numeric8 = const Value.absent(),
    this.unit8 = const Value.absent(),
    this.numeric9 = const Value.absent(),
    this.unit9 = const Value.absent(),
    this.numeric10 = const Value.absent(),
    this.unit10 = const Value.absent(),
    this.childCount = const Value.absent(),
    this.string1 = const Value.absent(),
    this.string2 = const Value.absent(),
    this.string3 = const Value.absent(),
    this.metadataJson = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : templateId = Value(templateId),
       logTime = Value(logTime);
  static Insertable<Log> custom({
    Expression<String>? id,
    Expression<String>? templateId,
    Expression<String>? parentLogId,
    Expression<String>? repetitiveLogId,
    Expression<int>? installmentIndex,
    Expression<DateTime>? logTime,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<String>? tag1,
    Expression<String>? tag2,
    Expression<String>? tag3,
    Expression<String>? tag4,
    Expression<String>? tag5,
    Expression<String>? tag6,
    Expression<String>? tag7,
    Expression<String>? tag8,
    Expression<String>? tag9,
    Expression<String>? tag10,
    Expression<String>? name,
    Expression<double>? numeric1,
    Expression<String>? unit1,
    Expression<double>? numeric2,
    Expression<String>? unit2,
    Expression<double>? numeric3,
    Expression<String>? unit3,
    Expression<double>? numeric4,
    Expression<String>? unit4,
    Expression<double>? numeric5,
    Expression<String>? unit5,
    Expression<double>? numeric6,
    Expression<String>? unit6,
    Expression<double>? numeric7,
    Expression<String>? unit7,
    Expression<double>? numeric8,
    Expression<String>? unit8,
    Expression<double>? numeric9,
    Expression<String>? unit9,
    Expression<double>? numeric10,
    Expression<String>? unit10,
    Expression<int>? childCount,
    Expression<String>? string1,
    Expression<String>? string2,
    Expression<String>? string3,
    Expression<String>? metadataJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (templateId != null) 'template_id': templateId,
      if (parentLogId != null) 'parent_log_id': parentLogId,
      if (repetitiveLogId != null) 'repetitive_log_id': repetitiveLogId,
      if (installmentIndex != null) 'installment_index': installmentIndex,
      if (logTime != null) 'log_time': logTime,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (tag1 != null) 'tag1': tag1,
      if (tag2 != null) 'tag2': tag2,
      if (tag3 != null) 'tag3': tag3,
      if (tag4 != null) 'tag4': tag4,
      if (tag5 != null) 'tag5': tag5,
      if (tag6 != null) 'tag6': tag6,
      if (tag7 != null) 'tag7': tag7,
      if (tag8 != null) 'tag8': tag8,
      if (tag9 != null) 'tag9': tag9,
      if (tag10 != null) 'tag10': tag10,
      if (name != null) 'name': name,
      if (numeric1 != null) 'numeric1': numeric1,
      if (unit1 != null) 'unit1': unit1,
      if (numeric2 != null) 'numeric2': numeric2,
      if (unit2 != null) 'unit2': unit2,
      if (numeric3 != null) 'numeric3': numeric3,
      if (unit3 != null) 'unit3': unit3,
      if (numeric4 != null) 'numeric4': numeric4,
      if (unit4 != null) 'unit4': unit4,
      if (numeric5 != null) 'numeric5': numeric5,
      if (unit5 != null) 'unit5': unit5,
      if (numeric6 != null) 'numeric6': numeric6,
      if (unit6 != null) 'unit6': unit6,
      if (numeric7 != null) 'numeric7': numeric7,
      if (unit7 != null) 'unit7': unit7,
      if (numeric8 != null) 'numeric8': numeric8,
      if (unit8 != null) 'unit8': unit8,
      if (numeric9 != null) 'numeric9': numeric9,
      if (unit9 != null) 'unit9': unit9,
      if (numeric10 != null) 'numeric10': numeric10,
      if (unit10 != null) 'unit10': unit10,
      if (childCount != null) 'child_count': childCount,
      if (string1 != null) 'string1': string1,
      if (string2 != null) 'string2': string2,
      if (string3 != null) 'string3': string3,
      if (metadataJson != null) 'metadata_json': metadataJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LogsCompanion copyWith({
    Value<String>? id,
    Value<String>? templateId,
    Value<String?>? parentLogId,
    Value<String?>? repetitiveLogId,
    Value<int?>? installmentIndex,
    Value<DateTime>? logTime,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<String?>? tag1,
    Value<String?>? tag2,
    Value<String?>? tag3,
    Value<String?>? tag4,
    Value<String?>? tag5,
    Value<String?>? tag6,
    Value<String?>? tag7,
    Value<String?>? tag8,
    Value<String?>? tag9,
    Value<String?>? tag10,
    Value<String?>? name,
    Value<double?>? numeric1,
    Value<String?>? unit1,
    Value<double?>? numeric2,
    Value<String?>? unit2,
    Value<double?>? numeric3,
    Value<String?>? unit3,
    Value<double?>? numeric4,
    Value<String?>? unit4,
    Value<double?>? numeric5,
    Value<String?>? unit5,
    Value<double?>? numeric6,
    Value<String?>? unit6,
    Value<double?>? numeric7,
    Value<String?>? unit7,
    Value<double?>? numeric8,
    Value<String?>? unit8,
    Value<double?>? numeric9,
    Value<String?>? unit9,
    Value<double?>? numeric10,
    Value<String?>? unit10,
    Value<int?>? childCount,
    Value<String?>? string1,
    Value<String?>? string2,
    Value<String?>? string3,
    Value<String?>? metadataJson,
    Value<int>? rowid,
  }) {
    return LogsCompanion(
      id: id ?? this.id,
      templateId: templateId ?? this.templateId,
      parentLogId: parentLogId ?? this.parentLogId,
      repetitiveLogId: repetitiveLogId ?? this.repetitiveLogId,
      installmentIndex: installmentIndex ?? this.installmentIndex,
      logTime: logTime ?? this.logTime,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      tag1: tag1 ?? this.tag1,
      tag2: tag2 ?? this.tag2,
      tag3: tag3 ?? this.tag3,
      tag4: tag4 ?? this.tag4,
      tag5: tag5 ?? this.tag5,
      tag6: tag6 ?? this.tag6,
      tag7: tag7 ?? this.tag7,
      tag8: tag8 ?? this.tag8,
      tag9: tag9 ?? this.tag9,
      tag10: tag10 ?? this.tag10,
      name: name ?? this.name,
      numeric1: numeric1 ?? this.numeric1,
      unit1: unit1 ?? this.unit1,
      numeric2: numeric2 ?? this.numeric2,
      unit2: unit2 ?? this.unit2,
      numeric3: numeric3 ?? this.numeric3,
      unit3: unit3 ?? this.unit3,
      numeric4: numeric4 ?? this.numeric4,
      unit4: unit4 ?? this.unit4,
      numeric5: numeric5 ?? this.numeric5,
      unit5: unit5 ?? this.unit5,
      numeric6: numeric6 ?? this.numeric6,
      unit6: unit6 ?? this.unit6,
      numeric7: numeric7 ?? this.numeric7,
      unit7: unit7 ?? this.unit7,
      numeric8: numeric8 ?? this.numeric8,
      unit8: unit8 ?? this.unit8,
      numeric9: numeric9 ?? this.numeric9,
      unit9: unit9 ?? this.unit9,
      numeric10: numeric10 ?? this.numeric10,
      unit10: unit10 ?? this.unit10,
      childCount: childCount ?? this.childCount,
      string1: string1 ?? this.string1,
      string2: string2 ?? this.string2,
      string3: string3 ?? this.string3,
      metadataJson: metadataJson ?? this.metadataJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (parentLogId.present) {
      map['parent_log_id'] = Variable<String>(parentLogId.value);
    }
    if (repetitiveLogId.present) {
      map['repetitive_log_id'] = Variable<String>(repetitiveLogId.value);
    }
    if (installmentIndex.present) {
      map['installment_index'] = Variable<int>(installmentIndex.value);
    }
    if (logTime.present) {
      map['log_time'] = Variable<DateTime>(logTime.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (tag1.present) {
      map['tag1'] = Variable<String>(tag1.value);
    }
    if (tag2.present) {
      map['tag2'] = Variable<String>(tag2.value);
    }
    if (tag3.present) {
      map['tag3'] = Variable<String>(tag3.value);
    }
    if (tag4.present) {
      map['tag4'] = Variable<String>(tag4.value);
    }
    if (tag5.present) {
      map['tag5'] = Variable<String>(tag5.value);
    }
    if (tag6.present) {
      map['tag6'] = Variable<String>(tag6.value);
    }
    if (tag7.present) {
      map['tag7'] = Variable<String>(tag7.value);
    }
    if (tag8.present) {
      map['tag8'] = Variable<String>(tag8.value);
    }
    if (tag9.present) {
      map['tag9'] = Variable<String>(tag9.value);
    }
    if (tag10.present) {
      map['tag10'] = Variable<String>(tag10.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (numeric1.present) {
      map['numeric1'] = Variable<double>(numeric1.value);
    }
    if (unit1.present) {
      map['unit1'] = Variable<String>(unit1.value);
    }
    if (numeric2.present) {
      map['numeric2'] = Variable<double>(numeric2.value);
    }
    if (unit2.present) {
      map['unit2'] = Variable<String>(unit2.value);
    }
    if (numeric3.present) {
      map['numeric3'] = Variable<double>(numeric3.value);
    }
    if (unit3.present) {
      map['unit3'] = Variable<String>(unit3.value);
    }
    if (numeric4.present) {
      map['numeric4'] = Variable<double>(numeric4.value);
    }
    if (unit4.present) {
      map['unit4'] = Variable<String>(unit4.value);
    }
    if (numeric5.present) {
      map['numeric5'] = Variable<double>(numeric5.value);
    }
    if (unit5.present) {
      map['unit5'] = Variable<String>(unit5.value);
    }
    if (numeric6.present) {
      map['numeric6'] = Variable<double>(numeric6.value);
    }
    if (unit6.present) {
      map['unit6'] = Variable<String>(unit6.value);
    }
    if (numeric7.present) {
      map['numeric7'] = Variable<double>(numeric7.value);
    }
    if (unit7.present) {
      map['unit7'] = Variable<String>(unit7.value);
    }
    if (numeric8.present) {
      map['numeric8'] = Variable<double>(numeric8.value);
    }
    if (unit8.present) {
      map['unit8'] = Variable<String>(unit8.value);
    }
    if (numeric9.present) {
      map['numeric9'] = Variable<double>(numeric9.value);
    }
    if (unit9.present) {
      map['unit9'] = Variable<String>(unit9.value);
    }
    if (numeric10.present) {
      map['numeric10'] = Variable<double>(numeric10.value);
    }
    if (unit10.present) {
      map['unit10'] = Variable<String>(unit10.value);
    }
    if (childCount.present) {
      map['child_count'] = Variable<int>(childCount.value);
    }
    if (string1.present) {
      map['string1'] = Variable<String>(string1.value);
    }
    if (string2.present) {
      map['string2'] = Variable<String>(string2.value);
    }
    if (string3.present) {
      map['string3'] = Variable<String>(string3.value);
    }
    if (metadataJson.present) {
      map['metadata_json'] = Variable<String>(metadataJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LogsCompanion(')
          ..write('id: $id, ')
          ..write('templateId: $templateId, ')
          ..write('parentLogId: $parentLogId, ')
          ..write('repetitiveLogId: $repetitiveLogId, ')
          ..write('installmentIndex: $installmentIndex, ')
          ..write('logTime: $logTime, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('tag1: $tag1, ')
          ..write('tag2: $tag2, ')
          ..write('tag3: $tag3, ')
          ..write('tag4: $tag4, ')
          ..write('tag5: $tag5, ')
          ..write('tag6: $tag6, ')
          ..write('tag7: $tag7, ')
          ..write('tag8: $tag8, ')
          ..write('tag9: $tag9, ')
          ..write('tag10: $tag10, ')
          ..write('name: $name, ')
          ..write('numeric1: $numeric1, ')
          ..write('unit1: $unit1, ')
          ..write('numeric2: $numeric2, ')
          ..write('unit2: $unit2, ')
          ..write('numeric3: $numeric3, ')
          ..write('unit3: $unit3, ')
          ..write('numeric4: $numeric4, ')
          ..write('unit4: $unit4, ')
          ..write('numeric5: $numeric5, ')
          ..write('unit5: $unit5, ')
          ..write('numeric6: $numeric6, ')
          ..write('unit6: $unit6, ')
          ..write('numeric7: $numeric7, ')
          ..write('unit7: $unit7, ')
          ..write('numeric8: $numeric8, ')
          ..write('unit8: $unit8, ')
          ..write('numeric9: $numeric9, ')
          ..write('unit9: $unit9, ')
          ..write('numeric10: $numeric10, ')
          ..write('unit10: $unit10, ')
          ..write('childCount: $childCount, ')
          ..write('string1: $string1, ')
          ..write('string2: $string2, ')
          ..write('string3: $string3, ')
          ..write('metadataJson: $metadataJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TagsTable extends Tags with TableInfo<$TagsTable, Tag> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: () => uuid.v4(),
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES templates (id)',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorSeedMeta = const VerificationMeta(
    'colorSeed',
  );
  @override
  late final GeneratedColumn<int> colorSeed = GeneratedColumn<int>(
    'color_seed',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, templateId, name, icon, colorSeed];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<Tag> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    } else if (isInserting) {
      context.missing(_templateIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    if (data.containsKey('color_seed')) {
      context.handle(
        _colorSeedMeta,
        colorSeed.isAcceptableOrUnknown(data['color_seed']!, _colorSeedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Tag map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Tag(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      ),
      colorSeed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color_seed'],
      ),
    );
  }

  @override
  $TagsTable createAlias(String alias) {
    return $TagsTable(attachedDatabase, alias);
  }
}

class Tag extends DataClass implements Insertable<Tag> {
  final String id;
  final String templateId;
  final String name;
  final String? icon;
  final int? colorSeed;
  const Tag({
    required this.id,
    required this.templateId,
    required this.name,
    this.icon,
    this.colorSeed,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['template_id'] = Variable<String>(templateId);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    if (!nullToAbsent || colorSeed != null) {
      map['color_seed'] = Variable<int>(colorSeed);
    }
    return map;
  }

  TagsCompanion toCompanion(bool nullToAbsent) {
    return TagsCompanion(
      id: Value(id),
      templateId: Value(templateId),
      name: Value(name),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      colorSeed: colorSeed == null && nullToAbsent
          ? const Value.absent()
          : Value(colorSeed),
    );
  }

  factory Tag.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Tag(
      id: serializer.fromJson<String>(json['id']),
      templateId: serializer.fromJson<String>(json['templateId']),
      name: serializer.fromJson<String>(json['name']),
      icon: serializer.fromJson<String?>(json['icon']),
      colorSeed: serializer.fromJson<int?>(json['colorSeed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'templateId': serializer.toJson<String>(templateId),
      'name': serializer.toJson<String>(name),
      'icon': serializer.toJson<String?>(icon),
      'colorSeed': serializer.toJson<int?>(colorSeed),
    };
  }

  Tag copyWith({
    String? id,
    String? templateId,
    String? name,
    Value<String?> icon = const Value.absent(),
    Value<int?> colorSeed = const Value.absent(),
  }) => Tag(
    id: id ?? this.id,
    templateId: templateId ?? this.templateId,
    name: name ?? this.name,
    icon: icon.present ? icon.value : this.icon,
    colorSeed: colorSeed.present ? colorSeed.value : this.colorSeed,
  );
  Tag copyWithCompanion(TagsCompanion data) {
    return Tag(
      id: data.id.present ? data.id.value : this.id,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      name: data.name.present ? data.name.value : this.name,
      icon: data.icon.present ? data.icon.value : this.icon,
      colorSeed: data.colorSeed.present ? data.colorSeed.value : this.colorSeed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Tag(')
          ..write('id: $id, ')
          ..write('templateId: $templateId, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('colorSeed: $colorSeed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, templateId, name, icon, colorSeed);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Tag &&
          other.id == this.id &&
          other.templateId == this.templateId &&
          other.name == this.name &&
          other.icon == this.icon &&
          other.colorSeed == this.colorSeed);
}

class TagsCompanion extends UpdateCompanion<Tag> {
  final Value<String> id;
  final Value<String> templateId;
  final Value<String> name;
  final Value<String?> icon;
  final Value<int?> colorSeed;
  final Value<int> rowid;
  const TagsCompanion({
    this.id = const Value.absent(),
    this.templateId = const Value.absent(),
    this.name = const Value.absent(),
    this.icon = const Value.absent(),
    this.colorSeed = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TagsCompanion.insert({
    this.id = const Value.absent(),
    required String templateId,
    required String name,
    this.icon = const Value.absent(),
    this.colorSeed = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : templateId = Value(templateId),
       name = Value(name);
  static Insertable<Tag> custom({
    Expression<String>? id,
    Expression<String>? templateId,
    Expression<String>? name,
    Expression<String>? icon,
    Expression<int>? colorSeed,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (templateId != null) 'template_id': templateId,
      if (name != null) 'name': name,
      if (icon != null) 'icon': icon,
      if (colorSeed != null) 'color_seed': colorSeed,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TagsCompanion copyWith({
    Value<String>? id,
    Value<String>? templateId,
    Value<String>? name,
    Value<String?>? icon,
    Value<int?>? colorSeed,
    Value<int>? rowid,
  }) {
    return TagsCompanion(
      id: id ?? this.id,
      templateId: templateId ?? this.templateId,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      colorSeed: colorSeed ?? this.colorSeed,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (colorSeed.present) {
      map['color_seed'] = Variable<int>(colorSeed.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TagsCompanion(')
          ..write('id: $id, ')
          ..write('templateId: $templateId, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('colorSeed: $colorSeed, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LogRelationsTable extends LogRelations
    with TableInfo<$LogRelationsTable, LogRelation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LogRelationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: () => uuid.v4(),
  );
  static const VerificationMeta _parentLogIdMeta = const VerificationMeta(
    'parentLogId',
  );
  @override
  late final GeneratedColumn<String> parentLogId = GeneratedColumn<String>(
    'parent_log_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES logs (id)',
    ),
  );
  static const VerificationMeta _childLogIdMeta = const VerificationMeta(
    'childLogId',
  );
  @override
  late final GeneratedColumn<String> childLogId = GeneratedColumn<String>(
    'child_log_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES logs (id)',
    ),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    clientDefault: () => DateTime.now(),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    parentLogId,
    childLogId,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'log_relations';
  @override
  VerificationContext validateIntegrity(
    Insertable<LogRelation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('parent_log_id')) {
      context.handle(
        _parentLogIdMeta,
        parentLogId.isAcceptableOrUnknown(
          data['parent_log_id']!,
          _parentLogIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_parentLogIdMeta);
    }
    if (data.containsKey('child_log_id')) {
      context.handle(
        _childLogIdMeta,
        childLogId.isAcceptableOrUnknown(
          data['child_log_id']!,
          _childLogIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_childLogIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LogRelation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LogRelation(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      parentLogId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_log_id'],
      )!,
      childLogId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}child_log_id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $LogRelationsTable createAlias(String alias) {
    return $LogRelationsTable(attachedDatabase, alias);
  }
}

class LogRelation extends DataClass implements Insertable<LogRelation> {
  final String id;
  final String parentLogId;
  final String childLogId;
  final DateTime createdAt;
  const LogRelation({
    required this.id,
    required this.parentLogId,
    required this.childLogId,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['parent_log_id'] = Variable<String>(parentLogId);
    map['child_log_id'] = Variable<String>(childLogId);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  LogRelationsCompanion toCompanion(bool nullToAbsent) {
    return LogRelationsCompanion(
      id: Value(id),
      parentLogId: Value(parentLogId),
      childLogId: Value(childLogId),
      createdAt: Value(createdAt),
    );
  }

  factory LogRelation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LogRelation(
      id: serializer.fromJson<String>(json['id']),
      parentLogId: serializer.fromJson<String>(json['parentLogId']),
      childLogId: serializer.fromJson<String>(json['childLogId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'parentLogId': serializer.toJson<String>(parentLogId),
      'childLogId': serializer.toJson<String>(childLogId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  LogRelation copyWith({
    String? id,
    String? parentLogId,
    String? childLogId,
    DateTime? createdAt,
  }) => LogRelation(
    id: id ?? this.id,
    parentLogId: parentLogId ?? this.parentLogId,
    childLogId: childLogId ?? this.childLogId,
    createdAt: createdAt ?? this.createdAt,
  );
  LogRelation copyWithCompanion(LogRelationsCompanion data) {
    return LogRelation(
      id: data.id.present ? data.id.value : this.id,
      parentLogId: data.parentLogId.present
          ? data.parentLogId.value
          : this.parentLogId,
      childLogId: data.childLogId.present
          ? data.childLogId.value
          : this.childLogId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LogRelation(')
          ..write('id: $id, ')
          ..write('parentLogId: $parentLogId, ')
          ..write('childLogId: $childLogId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, parentLogId, childLogId, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LogRelation &&
          other.id == this.id &&
          other.parentLogId == this.parentLogId &&
          other.childLogId == this.childLogId &&
          other.createdAt == this.createdAt);
}

class LogRelationsCompanion extends UpdateCompanion<LogRelation> {
  final Value<String> id;
  final Value<String> parentLogId;
  final Value<String> childLogId;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const LogRelationsCompanion({
    this.id = const Value.absent(),
    this.parentLogId = const Value.absent(),
    this.childLogId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LogRelationsCompanion.insert({
    this.id = const Value.absent(),
    required String parentLogId,
    required String childLogId,
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : parentLogId = Value(parentLogId),
       childLogId = Value(childLogId);
  static Insertable<LogRelation> custom({
    Expression<String>? id,
    Expression<String>? parentLogId,
    Expression<String>? childLogId,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (parentLogId != null) 'parent_log_id': parentLogId,
      if (childLogId != null) 'child_log_id': childLogId,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LogRelationsCompanion copyWith({
    Value<String>? id,
    Value<String>? parentLogId,
    Value<String>? childLogId,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return LogRelationsCompanion(
      id: id ?? this.id,
      parentLogId: parentLogId ?? this.parentLogId,
      childLogId: childLogId ?? this.childLogId,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (parentLogId.present) {
      map['parent_log_id'] = Variable<String>(parentLogId.value);
    }
    if (childLogId.present) {
      map['child_log_id'] = Variable<String>(childLogId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LogRelationsCompanion(')
          ..write('id: $id, ')
          ..write('parentLogId: $parentLogId, ')
          ..write('childLogId: $childLogId, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RepetitiveLogsTable extends RepetitiveLogs
    with TableInfo<$RepetitiveLogsTable, RepetitiveLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RepetitiveLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: () => uuid.v4(),
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES templates (id)',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _frequencyMeta = const VerificationMeta(
    'frequency',
  );
  @override
  late final GeneratedColumn<String> frequency = GeneratedColumn<String>(
    'frequency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayOfWeekMeta = const VerificationMeta(
    'dayOfWeek',
  );
  @override
  late final GeneratedColumn<int> dayOfWeek = GeneratedColumn<int>(
    'day_of_week',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dayOfMonthMeta = const VerificationMeta(
    'dayOfMonth',
  );
  @override
  late final GeneratedColumn<int> dayOfMonth = GeneratedColumn<int>(
    'day_of_month',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _monthOfYearMeta = const VerificationMeta(
    'monthOfYear',
  );
  @override
  late final GeneratedColumn<int> monthOfYear = GeneratedColumn<int>(
    'month_of_year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scheduledTimeMeta = const VerificationMeta(
    'scheduledTime',
  );
  @override
  late final GeneratedColumn<String> scheduledTime = GeneratedColumn<String>(
    'scheduled_time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startDateMeta = const VerificationMeta(
    'startDate',
  );
  @override
  late final GeneratedColumn<DateTime> startDate = GeneratedColumn<DateTime>(
    'start_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endDateMeta = const VerificationMeta(
    'endDate',
  );
  @override
  late final GeneratedColumn<DateTime> endDate = GeneratedColumn<DateTime>(
    'end_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _totalCountMeta = const VerificationMeta(
    'totalCount',
  );
  @override
  late final GeneratedColumn<int> totalCount = GeneratedColumn<int>(
    'total_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _completedCountMeta = const VerificationMeta(
    'completedCount',
  );
  @override
  late final GeneratedColumn<int> completedCount = GeneratedColumn<int>(
    'completed_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _nextDueDateMeta = const VerificationMeta(
    'nextDueDate',
  );
  @override
  late final GeneratedColumn<DateTime> nextDueDate = GeneratedColumn<DateTime>(
    'next_due_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _numeric1Meta = const VerificationMeta(
    'numeric1',
  );
  @override
  late final GeneratedColumn<double> numeric1 = GeneratedColumn<double>(
    'numeric1',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric2Meta = const VerificationMeta(
    'numeric2',
  );
  @override
  late final GeneratedColumn<double> numeric2 = GeneratedColumn<double>(
    'numeric2',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric3Meta = const VerificationMeta(
    'numeric3',
  );
  @override
  late final GeneratedColumn<double> numeric3 = GeneratedColumn<double>(
    'numeric3',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric4Meta = const VerificationMeta(
    'numeric4',
  );
  @override
  late final GeneratedColumn<double> numeric4 = GeneratedColumn<double>(
    'numeric4',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric5Meta = const VerificationMeta(
    'numeric5',
  );
  @override
  late final GeneratedColumn<double> numeric5 = GeneratedColumn<double>(
    'numeric5',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric6Meta = const VerificationMeta(
    'numeric6',
  );
  @override
  late final GeneratedColumn<double> numeric6 = GeneratedColumn<double>(
    'numeric6',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric7Meta = const VerificationMeta(
    'numeric7',
  );
  @override
  late final GeneratedColumn<double> numeric7 = GeneratedColumn<double>(
    'numeric7',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric8Meta = const VerificationMeta(
    'numeric8',
  );
  @override
  late final GeneratedColumn<double> numeric8 = GeneratedColumn<double>(
    'numeric8',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric9Meta = const VerificationMeta(
    'numeric9',
  );
  @override
  late final GeneratedColumn<double> numeric9 = GeneratedColumn<double>(
    'numeric9',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric10Meta = const VerificationMeta(
    'numeric10',
  );
  @override
  late final GeneratedColumn<double> numeric10 = GeneratedColumn<double>(
    'numeric10',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _string1Meta = const VerificationMeta(
    'string1',
  );
  @override
  late final GeneratedColumn<String> string1 = GeneratedColumn<String>(
    'string1',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _string2Meta = const VerificationMeta(
    'string2',
  );
  @override
  late final GeneratedColumn<String> string2 = GeneratedColumn<String>(
    'string2',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _string3Meta = const VerificationMeta(
    'string3',
  );
  @override
  late final GeneratedColumn<String> string3 = GeneratedColumn<String>(
    'string3',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag1Meta = const VerificationMeta('tag1');
  @override
  late final GeneratedColumn<String> tag1 = GeneratedColumn<String>(
    'tag1',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag2Meta = const VerificationMeta('tag2');
  @override
  late final GeneratedColumn<String> tag2 = GeneratedColumn<String>(
    'tag2',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag3Meta = const VerificationMeta('tag3');
  @override
  late final GeneratedColumn<String> tag3 = GeneratedColumn<String>(
    'tag3',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag4Meta = const VerificationMeta('tag4');
  @override
  late final GeneratedColumn<String> tag4 = GeneratedColumn<String>(
    'tag4',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag5Meta = const VerificationMeta('tag5');
  @override
  late final GeneratedColumn<String> tag5 = GeneratedColumn<String>(
    'tag5',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag6Meta = const VerificationMeta('tag6');
  @override
  late final GeneratedColumn<String> tag6 = GeneratedColumn<String>(
    'tag6',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag7Meta = const VerificationMeta('tag7');
  @override
  late final GeneratedColumn<String> tag7 = GeneratedColumn<String>(
    'tag7',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag8Meta = const VerificationMeta('tag8');
  @override
  late final GeneratedColumn<String> tag8 = GeneratedColumn<String>(
    'tag8',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag9Meta = const VerificationMeta('tag9');
  @override
  late final GeneratedColumn<String> tag9 = GeneratedColumn<String>(
    'tag9',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag10Meta = const VerificationMeta('tag10');
  @override
  late final GeneratedColumn<String> tag10 = GeneratedColumn<String>(
    'tag10',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    clientDefault: () => DateTime.now(),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    clientDefault: () => DateTime.now(),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    templateId,
    name,
    frequency,
    dayOfWeek,
    dayOfMonth,
    monthOfYear,
    scheduledTime,
    startDate,
    endDate,
    totalCount,
    completedCount,
    nextDueDate,
    isActive,
    numeric1,
    numeric2,
    numeric3,
    numeric4,
    numeric5,
    numeric6,
    numeric7,
    numeric8,
    numeric9,
    numeric10,
    string1,
    string2,
    string3,
    tag1,
    tag2,
    tag3,
    tag4,
    tag5,
    tag6,
    tag7,
    tag8,
    tag9,
    tag10,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'repetitive_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<RepetitiveLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    } else if (isInserting) {
      context.missing(_templateIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('frequency')) {
      context.handle(
        _frequencyMeta,
        frequency.isAcceptableOrUnknown(data['frequency']!, _frequencyMeta),
      );
    } else if (isInserting) {
      context.missing(_frequencyMeta);
    }
    if (data.containsKey('day_of_week')) {
      context.handle(
        _dayOfWeekMeta,
        dayOfWeek.isAcceptableOrUnknown(data['day_of_week']!, _dayOfWeekMeta),
      );
    }
    if (data.containsKey('day_of_month')) {
      context.handle(
        _dayOfMonthMeta,
        dayOfMonth.isAcceptableOrUnknown(
          data['day_of_month']!,
          _dayOfMonthMeta,
        ),
      );
    }
    if (data.containsKey('month_of_year')) {
      context.handle(
        _monthOfYearMeta,
        monthOfYear.isAcceptableOrUnknown(
          data['month_of_year']!,
          _monthOfYearMeta,
        ),
      );
    }
    if (data.containsKey('scheduled_time')) {
      context.handle(
        _scheduledTimeMeta,
        scheduledTime.isAcceptableOrUnknown(
          data['scheduled_time']!,
          _scheduledTimeMeta,
        ),
      );
    }
    if (data.containsKey('start_date')) {
      context.handle(
        _startDateMeta,
        startDate.isAcceptableOrUnknown(data['start_date']!, _startDateMeta),
      );
    } else if (isInserting) {
      context.missing(_startDateMeta);
    }
    if (data.containsKey('end_date')) {
      context.handle(
        _endDateMeta,
        endDate.isAcceptableOrUnknown(data['end_date']!, _endDateMeta),
      );
    }
    if (data.containsKey('total_count')) {
      context.handle(
        _totalCountMeta,
        totalCount.isAcceptableOrUnknown(data['total_count']!, _totalCountMeta),
      );
    }
    if (data.containsKey('completed_count')) {
      context.handle(
        _completedCountMeta,
        completedCount.isAcceptableOrUnknown(
          data['completed_count']!,
          _completedCountMeta,
        ),
      );
    }
    if (data.containsKey('next_due_date')) {
      context.handle(
        _nextDueDateMeta,
        nextDueDate.isAcceptableOrUnknown(
          data['next_due_date']!,
          _nextDueDateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_nextDueDateMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('numeric1')) {
      context.handle(
        _numeric1Meta,
        numeric1.isAcceptableOrUnknown(data['numeric1']!, _numeric1Meta),
      );
    }
    if (data.containsKey('numeric2')) {
      context.handle(
        _numeric2Meta,
        numeric2.isAcceptableOrUnknown(data['numeric2']!, _numeric2Meta),
      );
    }
    if (data.containsKey('numeric3')) {
      context.handle(
        _numeric3Meta,
        numeric3.isAcceptableOrUnknown(data['numeric3']!, _numeric3Meta),
      );
    }
    if (data.containsKey('numeric4')) {
      context.handle(
        _numeric4Meta,
        numeric4.isAcceptableOrUnknown(data['numeric4']!, _numeric4Meta),
      );
    }
    if (data.containsKey('numeric5')) {
      context.handle(
        _numeric5Meta,
        numeric5.isAcceptableOrUnknown(data['numeric5']!, _numeric5Meta),
      );
    }
    if (data.containsKey('numeric6')) {
      context.handle(
        _numeric6Meta,
        numeric6.isAcceptableOrUnknown(data['numeric6']!, _numeric6Meta),
      );
    }
    if (data.containsKey('numeric7')) {
      context.handle(
        _numeric7Meta,
        numeric7.isAcceptableOrUnknown(data['numeric7']!, _numeric7Meta),
      );
    }
    if (data.containsKey('numeric8')) {
      context.handle(
        _numeric8Meta,
        numeric8.isAcceptableOrUnknown(data['numeric8']!, _numeric8Meta),
      );
    }
    if (data.containsKey('numeric9')) {
      context.handle(
        _numeric9Meta,
        numeric9.isAcceptableOrUnknown(data['numeric9']!, _numeric9Meta),
      );
    }
    if (data.containsKey('numeric10')) {
      context.handle(
        _numeric10Meta,
        numeric10.isAcceptableOrUnknown(data['numeric10']!, _numeric10Meta),
      );
    }
    if (data.containsKey('string1')) {
      context.handle(
        _string1Meta,
        string1.isAcceptableOrUnknown(data['string1']!, _string1Meta),
      );
    }
    if (data.containsKey('string2')) {
      context.handle(
        _string2Meta,
        string2.isAcceptableOrUnknown(data['string2']!, _string2Meta),
      );
    }
    if (data.containsKey('string3')) {
      context.handle(
        _string3Meta,
        string3.isAcceptableOrUnknown(data['string3']!, _string3Meta),
      );
    }
    if (data.containsKey('tag1')) {
      context.handle(
        _tag1Meta,
        tag1.isAcceptableOrUnknown(data['tag1']!, _tag1Meta),
      );
    }
    if (data.containsKey('tag2')) {
      context.handle(
        _tag2Meta,
        tag2.isAcceptableOrUnknown(data['tag2']!, _tag2Meta),
      );
    }
    if (data.containsKey('tag3')) {
      context.handle(
        _tag3Meta,
        tag3.isAcceptableOrUnknown(data['tag3']!, _tag3Meta),
      );
    }
    if (data.containsKey('tag4')) {
      context.handle(
        _tag4Meta,
        tag4.isAcceptableOrUnknown(data['tag4']!, _tag4Meta),
      );
    }
    if (data.containsKey('tag5')) {
      context.handle(
        _tag5Meta,
        tag5.isAcceptableOrUnknown(data['tag5']!, _tag5Meta),
      );
    }
    if (data.containsKey('tag6')) {
      context.handle(
        _tag6Meta,
        tag6.isAcceptableOrUnknown(data['tag6']!, _tag6Meta),
      );
    }
    if (data.containsKey('tag7')) {
      context.handle(
        _tag7Meta,
        tag7.isAcceptableOrUnknown(data['tag7']!, _tag7Meta),
      );
    }
    if (data.containsKey('tag8')) {
      context.handle(
        _tag8Meta,
        tag8.isAcceptableOrUnknown(data['tag8']!, _tag8Meta),
      );
    }
    if (data.containsKey('tag9')) {
      context.handle(
        _tag9Meta,
        tag9.isAcceptableOrUnknown(data['tag9']!, _tag9Meta),
      );
    }
    if (data.containsKey('tag10')) {
      context.handle(
        _tag10Meta,
        tag10.isAcceptableOrUnknown(data['tag10']!, _tag10Meta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RepetitiveLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RepetitiveLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
      frequency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}frequency'],
      )!,
      dayOfWeek: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day_of_week'],
      ),
      dayOfMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day_of_month'],
      ),
      monthOfYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}month_of_year'],
      ),
      scheduledTime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scheduled_time'],
      ),
      startDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start_date'],
      )!,
      endDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}end_date'],
      ),
      totalCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_count'],
      ),
      completedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}completed_count'],
      )!,
      nextDueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_due_date'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      numeric1: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric1'],
      ),
      numeric2: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric2'],
      ),
      numeric3: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric3'],
      ),
      numeric4: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric4'],
      ),
      numeric5: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric5'],
      ),
      numeric6: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric6'],
      ),
      numeric7: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric7'],
      ),
      numeric8: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric8'],
      ),
      numeric9: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric9'],
      ),
      numeric10: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric10'],
      ),
      string1: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}string1'],
      ),
      string2: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}string2'],
      ),
      string3: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}string3'],
      ),
      tag1: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag1'],
      ),
      tag2: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag2'],
      ),
      tag3: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag3'],
      ),
      tag4: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag4'],
      ),
      tag5: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag5'],
      ),
      tag6: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag6'],
      ),
      tag7: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag7'],
      ),
      tag8: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag8'],
      ),
      tag9: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag9'],
      ),
      tag10: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag10'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $RepetitiveLogsTable createAlias(String alias) {
    return $RepetitiveLogsTable(attachedDatabase, alias);
  }
}

class RepetitiveLog extends DataClass implements Insertable<RepetitiveLog> {
  final String id;
  final String templateId;
  final String? name;
  final String frequency;
  final int? dayOfWeek;
  final int? dayOfMonth;
  final int? monthOfYear;
  final String? scheduledTime;
  final DateTime startDate;
  final DateTime? endDate;
  final int? totalCount;
  final int completedCount;
  final DateTime nextDueDate;
  final bool isActive;
  final double? numeric1;
  final double? numeric2;
  final double? numeric3;
  final double? numeric4;
  final double? numeric5;
  final double? numeric6;
  final double? numeric7;
  final double? numeric8;
  final double? numeric9;
  final double? numeric10;
  final String? string1;
  final String? string2;
  final String? string3;
  final String? tag1;
  final String? tag2;
  final String? tag3;
  final String? tag4;
  final String? tag5;
  final String? tag6;
  final String? tag7;
  final String? tag8;
  final String? tag9;
  final String? tag10;
  final DateTime createdAt;
  final DateTime updatedAt;
  const RepetitiveLog({
    required this.id,
    required this.templateId,
    this.name,
    required this.frequency,
    this.dayOfWeek,
    this.dayOfMonth,
    this.monthOfYear,
    this.scheduledTime,
    required this.startDate,
    this.endDate,
    this.totalCount,
    required this.completedCount,
    required this.nextDueDate,
    required this.isActive,
    this.numeric1,
    this.numeric2,
    this.numeric3,
    this.numeric4,
    this.numeric5,
    this.numeric6,
    this.numeric7,
    this.numeric8,
    this.numeric9,
    this.numeric10,
    this.string1,
    this.string2,
    this.string3,
    this.tag1,
    this.tag2,
    this.tag3,
    this.tag4,
    this.tag5,
    this.tag6,
    this.tag7,
    this.tag8,
    this.tag9,
    this.tag10,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['template_id'] = Variable<String>(templateId);
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    map['frequency'] = Variable<String>(frequency);
    if (!nullToAbsent || dayOfWeek != null) {
      map['day_of_week'] = Variable<int>(dayOfWeek);
    }
    if (!nullToAbsent || dayOfMonth != null) {
      map['day_of_month'] = Variable<int>(dayOfMonth);
    }
    if (!nullToAbsent || monthOfYear != null) {
      map['month_of_year'] = Variable<int>(monthOfYear);
    }
    if (!nullToAbsent || scheduledTime != null) {
      map['scheduled_time'] = Variable<String>(scheduledTime);
    }
    map['start_date'] = Variable<DateTime>(startDate);
    if (!nullToAbsent || endDate != null) {
      map['end_date'] = Variable<DateTime>(endDate);
    }
    if (!nullToAbsent || totalCount != null) {
      map['total_count'] = Variable<int>(totalCount);
    }
    map['completed_count'] = Variable<int>(completedCount);
    map['next_due_date'] = Variable<DateTime>(nextDueDate);
    map['is_active'] = Variable<bool>(isActive);
    if (!nullToAbsent || numeric1 != null) {
      map['numeric1'] = Variable<double>(numeric1);
    }
    if (!nullToAbsent || numeric2 != null) {
      map['numeric2'] = Variable<double>(numeric2);
    }
    if (!nullToAbsent || numeric3 != null) {
      map['numeric3'] = Variable<double>(numeric3);
    }
    if (!nullToAbsent || numeric4 != null) {
      map['numeric4'] = Variable<double>(numeric4);
    }
    if (!nullToAbsent || numeric5 != null) {
      map['numeric5'] = Variable<double>(numeric5);
    }
    if (!nullToAbsent || numeric6 != null) {
      map['numeric6'] = Variable<double>(numeric6);
    }
    if (!nullToAbsent || numeric7 != null) {
      map['numeric7'] = Variable<double>(numeric7);
    }
    if (!nullToAbsent || numeric8 != null) {
      map['numeric8'] = Variable<double>(numeric8);
    }
    if (!nullToAbsent || numeric9 != null) {
      map['numeric9'] = Variable<double>(numeric9);
    }
    if (!nullToAbsent || numeric10 != null) {
      map['numeric10'] = Variable<double>(numeric10);
    }
    if (!nullToAbsent || string1 != null) {
      map['string1'] = Variable<String>(string1);
    }
    if (!nullToAbsent || string2 != null) {
      map['string2'] = Variable<String>(string2);
    }
    if (!nullToAbsent || string3 != null) {
      map['string3'] = Variable<String>(string3);
    }
    if (!nullToAbsent || tag1 != null) {
      map['tag1'] = Variable<String>(tag1);
    }
    if (!nullToAbsent || tag2 != null) {
      map['tag2'] = Variable<String>(tag2);
    }
    if (!nullToAbsent || tag3 != null) {
      map['tag3'] = Variable<String>(tag3);
    }
    if (!nullToAbsent || tag4 != null) {
      map['tag4'] = Variable<String>(tag4);
    }
    if (!nullToAbsent || tag5 != null) {
      map['tag5'] = Variable<String>(tag5);
    }
    if (!nullToAbsent || tag6 != null) {
      map['tag6'] = Variable<String>(tag6);
    }
    if (!nullToAbsent || tag7 != null) {
      map['tag7'] = Variable<String>(tag7);
    }
    if (!nullToAbsent || tag8 != null) {
      map['tag8'] = Variable<String>(tag8);
    }
    if (!nullToAbsent || tag9 != null) {
      map['tag9'] = Variable<String>(tag9);
    }
    if (!nullToAbsent || tag10 != null) {
      map['tag10'] = Variable<String>(tag10);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  RepetitiveLogsCompanion toCompanion(bool nullToAbsent) {
    return RepetitiveLogsCompanion(
      id: Value(id),
      templateId: Value(templateId),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      frequency: Value(frequency),
      dayOfWeek: dayOfWeek == null && nullToAbsent
          ? const Value.absent()
          : Value(dayOfWeek),
      dayOfMonth: dayOfMonth == null && nullToAbsent
          ? const Value.absent()
          : Value(dayOfMonth),
      monthOfYear: monthOfYear == null && nullToAbsent
          ? const Value.absent()
          : Value(monthOfYear),
      scheduledTime: scheduledTime == null && nullToAbsent
          ? const Value.absent()
          : Value(scheduledTime),
      startDate: Value(startDate),
      endDate: endDate == null && nullToAbsent
          ? const Value.absent()
          : Value(endDate),
      totalCount: totalCount == null && nullToAbsent
          ? const Value.absent()
          : Value(totalCount),
      completedCount: Value(completedCount),
      nextDueDate: Value(nextDueDate),
      isActive: Value(isActive),
      numeric1: numeric1 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric1),
      numeric2: numeric2 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric2),
      numeric3: numeric3 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric3),
      numeric4: numeric4 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric4),
      numeric5: numeric5 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric5),
      numeric6: numeric6 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric6),
      numeric7: numeric7 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric7),
      numeric8: numeric8 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric8),
      numeric9: numeric9 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric9),
      numeric10: numeric10 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric10),
      string1: string1 == null && nullToAbsent
          ? const Value.absent()
          : Value(string1),
      string2: string2 == null && nullToAbsent
          ? const Value.absent()
          : Value(string2),
      string3: string3 == null && nullToAbsent
          ? const Value.absent()
          : Value(string3),
      tag1: tag1 == null && nullToAbsent ? const Value.absent() : Value(tag1),
      tag2: tag2 == null && nullToAbsent ? const Value.absent() : Value(tag2),
      tag3: tag3 == null && nullToAbsent ? const Value.absent() : Value(tag3),
      tag4: tag4 == null && nullToAbsent ? const Value.absent() : Value(tag4),
      tag5: tag5 == null && nullToAbsent ? const Value.absent() : Value(tag5),
      tag6: tag6 == null && nullToAbsent ? const Value.absent() : Value(tag6),
      tag7: tag7 == null && nullToAbsent ? const Value.absent() : Value(tag7),
      tag8: tag8 == null && nullToAbsent ? const Value.absent() : Value(tag8),
      tag9: tag9 == null && nullToAbsent ? const Value.absent() : Value(tag9),
      tag10: tag10 == null && nullToAbsent
          ? const Value.absent()
          : Value(tag10),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory RepetitiveLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RepetitiveLog(
      id: serializer.fromJson<String>(json['id']),
      templateId: serializer.fromJson<String>(json['templateId']),
      name: serializer.fromJson<String?>(json['name']),
      frequency: serializer.fromJson<String>(json['frequency']),
      dayOfWeek: serializer.fromJson<int?>(json['dayOfWeek']),
      dayOfMonth: serializer.fromJson<int?>(json['dayOfMonth']),
      monthOfYear: serializer.fromJson<int?>(json['monthOfYear']),
      scheduledTime: serializer.fromJson<String?>(json['scheduledTime']),
      startDate: serializer.fromJson<DateTime>(json['startDate']),
      endDate: serializer.fromJson<DateTime?>(json['endDate']),
      totalCount: serializer.fromJson<int?>(json['totalCount']),
      completedCount: serializer.fromJson<int>(json['completedCount']),
      nextDueDate: serializer.fromJson<DateTime>(json['nextDueDate']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      numeric1: serializer.fromJson<double?>(json['numeric1']),
      numeric2: serializer.fromJson<double?>(json['numeric2']),
      numeric3: serializer.fromJson<double?>(json['numeric3']),
      numeric4: serializer.fromJson<double?>(json['numeric4']),
      numeric5: serializer.fromJson<double?>(json['numeric5']),
      numeric6: serializer.fromJson<double?>(json['numeric6']),
      numeric7: serializer.fromJson<double?>(json['numeric7']),
      numeric8: serializer.fromJson<double?>(json['numeric8']),
      numeric9: serializer.fromJson<double?>(json['numeric9']),
      numeric10: serializer.fromJson<double?>(json['numeric10']),
      string1: serializer.fromJson<String?>(json['string1']),
      string2: serializer.fromJson<String?>(json['string2']),
      string3: serializer.fromJson<String?>(json['string3']),
      tag1: serializer.fromJson<String?>(json['tag1']),
      tag2: serializer.fromJson<String?>(json['tag2']),
      tag3: serializer.fromJson<String?>(json['tag3']),
      tag4: serializer.fromJson<String?>(json['tag4']),
      tag5: serializer.fromJson<String?>(json['tag5']),
      tag6: serializer.fromJson<String?>(json['tag6']),
      tag7: serializer.fromJson<String?>(json['tag7']),
      tag8: serializer.fromJson<String?>(json['tag8']),
      tag9: serializer.fromJson<String?>(json['tag9']),
      tag10: serializer.fromJson<String?>(json['tag10']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'templateId': serializer.toJson<String>(templateId),
      'name': serializer.toJson<String?>(name),
      'frequency': serializer.toJson<String>(frequency),
      'dayOfWeek': serializer.toJson<int?>(dayOfWeek),
      'dayOfMonth': serializer.toJson<int?>(dayOfMonth),
      'monthOfYear': serializer.toJson<int?>(monthOfYear),
      'scheduledTime': serializer.toJson<String?>(scheduledTime),
      'startDate': serializer.toJson<DateTime>(startDate),
      'endDate': serializer.toJson<DateTime?>(endDate),
      'totalCount': serializer.toJson<int?>(totalCount),
      'completedCount': serializer.toJson<int>(completedCount),
      'nextDueDate': serializer.toJson<DateTime>(nextDueDate),
      'isActive': serializer.toJson<bool>(isActive),
      'numeric1': serializer.toJson<double?>(numeric1),
      'numeric2': serializer.toJson<double?>(numeric2),
      'numeric3': serializer.toJson<double?>(numeric3),
      'numeric4': serializer.toJson<double?>(numeric4),
      'numeric5': serializer.toJson<double?>(numeric5),
      'numeric6': serializer.toJson<double?>(numeric6),
      'numeric7': serializer.toJson<double?>(numeric7),
      'numeric8': serializer.toJson<double?>(numeric8),
      'numeric9': serializer.toJson<double?>(numeric9),
      'numeric10': serializer.toJson<double?>(numeric10),
      'string1': serializer.toJson<String?>(string1),
      'string2': serializer.toJson<String?>(string2),
      'string3': serializer.toJson<String?>(string3),
      'tag1': serializer.toJson<String?>(tag1),
      'tag2': serializer.toJson<String?>(tag2),
      'tag3': serializer.toJson<String?>(tag3),
      'tag4': serializer.toJson<String?>(tag4),
      'tag5': serializer.toJson<String?>(tag5),
      'tag6': serializer.toJson<String?>(tag6),
      'tag7': serializer.toJson<String?>(tag7),
      'tag8': serializer.toJson<String?>(tag8),
      'tag9': serializer.toJson<String?>(tag9),
      'tag10': serializer.toJson<String?>(tag10),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  RepetitiveLog copyWith({
    String? id,
    String? templateId,
    Value<String?> name = const Value.absent(),
    String? frequency,
    Value<int?> dayOfWeek = const Value.absent(),
    Value<int?> dayOfMonth = const Value.absent(),
    Value<int?> monthOfYear = const Value.absent(),
    Value<String?> scheduledTime = const Value.absent(),
    DateTime? startDate,
    Value<DateTime?> endDate = const Value.absent(),
    Value<int?> totalCount = const Value.absent(),
    int? completedCount,
    DateTime? nextDueDate,
    bool? isActive,
    Value<double?> numeric1 = const Value.absent(),
    Value<double?> numeric2 = const Value.absent(),
    Value<double?> numeric3 = const Value.absent(),
    Value<double?> numeric4 = const Value.absent(),
    Value<double?> numeric5 = const Value.absent(),
    Value<double?> numeric6 = const Value.absent(),
    Value<double?> numeric7 = const Value.absent(),
    Value<double?> numeric8 = const Value.absent(),
    Value<double?> numeric9 = const Value.absent(),
    Value<double?> numeric10 = const Value.absent(),
    Value<String?> string1 = const Value.absent(),
    Value<String?> string2 = const Value.absent(),
    Value<String?> string3 = const Value.absent(),
    Value<String?> tag1 = const Value.absent(),
    Value<String?> tag2 = const Value.absent(),
    Value<String?> tag3 = const Value.absent(),
    Value<String?> tag4 = const Value.absent(),
    Value<String?> tag5 = const Value.absent(),
    Value<String?> tag6 = const Value.absent(),
    Value<String?> tag7 = const Value.absent(),
    Value<String?> tag8 = const Value.absent(),
    Value<String?> tag9 = const Value.absent(),
    Value<String?> tag10 = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => RepetitiveLog(
    id: id ?? this.id,
    templateId: templateId ?? this.templateId,
    name: name.present ? name.value : this.name,
    frequency: frequency ?? this.frequency,
    dayOfWeek: dayOfWeek.present ? dayOfWeek.value : this.dayOfWeek,
    dayOfMonth: dayOfMonth.present ? dayOfMonth.value : this.dayOfMonth,
    monthOfYear: monthOfYear.present ? monthOfYear.value : this.monthOfYear,
    scheduledTime: scheduledTime.present
        ? scheduledTime.value
        : this.scheduledTime,
    startDate: startDate ?? this.startDate,
    endDate: endDate.present ? endDate.value : this.endDate,
    totalCount: totalCount.present ? totalCount.value : this.totalCount,
    completedCount: completedCount ?? this.completedCount,
    nextDueDate: nextDueDate ?? this.nextDueDate,
    isActive: isActive ?? this.isActive,
    numeric1: numeric1.present ? numeric1.value : this.numeric1,
    numeric2: numeric2.present ? numeric2.value : this.numeric2,
    numeric3: numeric3.present ? numeric3.value : this.numeric3,
    numeric4: numeric4.present ? numeric4.value : this.numeric4,
    numeric5: numeric5.present ? numeric5.value : this.numeric5,
    numeric6: numeric6.present ? numeric6.value : this.numeric6,
    numeric7: numeric7.present ? numeric7.value : this.numeric7,
    numeric8: numeric8.present ? numeric8.value : this.numeric8,
    numeric9: numeric9.present ? numeric9.value : this.numeric9,
    numeric10: numeric10.present ? numeric10.value : this.numeric10,
    string1: string1.present ? string1.value : this.string1,
    string2: string2.present ? string2.value : this.string2,
    string3: string3.present ? string3.value : this.string3,
    tag1: tag1.present ? tag1.value : this.tag1,
    tag2: tag2.present ? tag2.value : this.tag2,
    tag3: tag3.present ? tag3.value : this.tag3,
    tag4: tag4.present ? tag4.value : this.tag4,
    tag5: tag5.present ? tag5.value : this.tag5,
    tag6: tag6.present ? tag6.value : this.tag6,
    tag7: tag7.present ? tag7.value : this.tag7,
    tag8: tag8.present ? tag8.value : this.tag8,
    tag9: tag9.present ? tag9.value : this.tag9,
    tag10: tag10.present ? tag10.value : this.tag10,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  RepetitiveLog copyWithCompanion(RepetitiveLogsCompanion data) {
    return RepetitiveLog(
      id: data.id.present ? data.id.value : this.id,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      name: data.name.present ? data.name.value : this.name,
      frequency: data.frequency.present ? data.frequency.value : this.frequency,
      dayOfWeek: data.dayOfWeek.present ? data.dayOfWeek.value : this.dayOfWeek,
      dayOfMonth: data.dayOfMonth.present
          ? data.dayOfMonth.value
          : this.dayOfMonth,
      monthOfYear: data.monthOfYear.present
          ? data.monthOfYear.value
          : this.monthOfYear,
      scheduledTime: data.scheduledTime.present
          ? data.scheduledTime.value
          : this.scheduledTime,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
      totalCount: data.totalCount.present
          ? data.totalCount.value
          : this.totalCount,
      completedCount: data.completedCount.present
          ? data.completedCount.value
          : this.completedCount,
      nextDueDate: data.nextDueDate.present
          ? data.nextDueDate.value
          : this.nextDueDate,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      numeric1: data.numeric1.present ? data.numeric1.value : this.numeric1,
      numeric2: data.numeric2.present ? data.numeric2.value : this.numeric2,
      numeric3: data.numeric3.present ? data.numeric3.value : this.numeric3,
      numeric4: data.numeric4.present ? data.numeric4.value : this.numeric4,
      numeric5: data.numeric5.present ? data.numeric5.value : this.numeric5,
      numeric6: data.numeric6.present ? data.numeric6.value : this.numeric6,
      numeric7: data.numeric7.present ? data.numeric7.value : this.numeric7,
      numeric8: data.numeric8.present ? data.numeric8.value : this.numeric8,
      numeric9: data.numeric9.present ? data.numeric9.value : this.numeric9,
      numeric10: data.numeric10.present ? data.numeric10.value : this.numeric10,
      string1: data.string1.present ? data.string1.value : this.string1,
      string2: data.string2.present ? data.string2.value : this.string2,
      string3: data.string3.present ? data.string3.value : this.string3,
      tag1: data.tag1.present ? data.tag1.value : this.tag1,
      tag2: data.tag2.present ? data.tag2.value : this.tag2,
      tag3: data.tag3.present ? data.tag3.value : this.tag3,
      tag4: data.tag4.present ? data.tag4.value : this.tag4,
      tag5: data.tag5.present ? data.tag5.value : this.tag5,
      tag6: data.tag6.present ? data.tag6.value : this.tag6,
      tag7: data.tag7.present ? data.tag7.value : this.tag7,
      tag8: data.tag8.present ? data.tag8.value : this.tag8,
      tag9: data.tag9.present ? data.tag9.value : this.tag9,
      tag10: data.tag10.present ? data.tag10.value : this.tag10,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RepetitiveLog(')
          ..write('id: $id, ')
          ..write('templateId: $templateId, ')
          ..write('name: $name, ')
          ..write('frequency: $frequency, ')
          ..write('dayOfWeek: $dayOfWeek, ')
          ..write('dayOfMonth: $dayOfMonth, ')
          ..write('monthOfYear: $monthOfYear, ')
          ..write('scheduledTime: $scheduledTime, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('totalCount: $totalCount, ')
          ..write('completedCount: $completedCount, ')
          ..write('nextDueDate: $nextDueDate, ')
          ..write('isActive: $isActive, ')
          ..write('numeric1: $numeric1, ')
          ..write('numeric2: $numeric2, ')
          ..write('numeric3: $numeric3, ')
          ..write('numeric4: $numeric4, ')
          ..write('numeric5: $numeric5, ')
          ..write('numeric6: $numeric6, ')
          ..write('numeric7: $numeric7, ')
          ..write('numeric8: $numeric8, ')
          ..write('numeric9: $numeric9, ')
          ..write('numeric10: $numeric10, ')
          ..write('string1: $string1, ')
          ..write('string2: $string2, ')
          ..write('string3: $string3, ')
          ..write('tag1: $tag1, ')
          ..write('tag2: $tag2, ')
          ..write('tag3: $tag3, ')
          ..write('tag4: $tag4, ')
          ..write('tag5: $tag5, ')
          ..write('tag6: $tag6, ')
          ..write('tag7: $tag7, ')
          ..write('tag8: $tag8, ')
          ..write('tag9: $tag9, ')
          ..write('tag10: $tag10, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    templateId,
    name,
    frequency,
    dayOfWeek,
    dayOfMonth,
    monthOfYear,
    scheduledTime,
    startDate,
    endDate,
    totalCount,
    completedCount,
    nextDueDate,
    isActive,
    numeric1,
    numeric2,
    numeric3,
    numeric4,
    numeric5,
    numeric6,
    numeric7,
    numeric8,
    numeric9,
    numeric10,
    string1,
    string2,
    string3,
    tag1,
    tag2,
    tag3,
    tag4,
    tag5,
    tag6,
    tag7,
    tag8,
    tag9,
    tag10,
    createdAt,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RepetitiveLog &&
          other.id == this.id &&
          other.templateId == this.templateId &&
          other.name == this.name &&
          other.frequency == this.frequency &&
          other.dayOfWeek == this.dayOfWeek &&
          other.dayOfMonth == this.dayOfMonth &&
          other.monthOfYear == this.monthOfYear &&
          other.scheduledTime == this.scheduledTime &&
          other.startDate == this.startDate &&
          other.endDate == this.endDate &&
          other.totalCount == this.totalCount &&
          other.completedCount == this.completedCount &&
          other.nextDueDate == this.nextDueDate &&
          other.isActive == this.isActive &&
          other.numeric1 == this.numeric1 &&
          other.numeric2 == this.numeric2 &&
          other.numeric3 == this.numeric3 &&
          other.numeric4 == this.numeric4 &&
          other.numeric5 == this.numeric5 &&
          other.numeric6 == this.numeric6 &&
          other.numeric7 == this.numeric7 &&
          other.numeric8 == this.numeric8 &&
          other.numeric9 == this.numeric9 &&
          other.numeric10 == this.numeric10 &&
          other.string1 == this.string1 &&
          other.string2 == this.string2 &&
          other.string3 == this.string3 &&
          other.tag1 == this.tag1 &&
          other.tag2 == this.tag2 &&
          other.tag3 == this.tag3 &&
          other.tag4 == this.tag4 &&
          other.tag5 == this.tag5 &&
          other.tag6 == this.tag6 &&
          other.tag7 == this.tag7 &&
          other.tag8 == this.tag8 &&
          other.tag9 == this.tag9 &&
          other.tag10 == this.tag10 &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class RepetitiveLogsCompanion extends UpdateCompanion<RepetitiveLog> {
  final Value<String> id;
  final Value<String> templateId;
  final Value<String?> name;
  final Value<String> frequency;
  final Value<int?> dayOfWeek;
  final Value<int?> dayOfMonth;
  final Value<int?> monthOfYear;
  final Value<String?> scheduledTime;
  final Value<DateTime> startDate;
  final Value<DateTime?> endDate;
  final Value<int?> totalCount;
  final Value<int> completedCount;
  final Value<DateTime> nextDueDate;
  final Value<bool> isActive;
  final Value<double?> numeric1;
  final Value<double?> numeric2;
  final Value<double?> numeric3;
  final Value<double?> numeric4;
  final Value<double?> numeric5;
  final Value<double?> numeric6;
  final Value<double?> numeric7;
  final Value<double?> numeric8;
  final Value<double?> numeric9;
  final Value<double?> numeric10;
  final Value<String?> string1;
  final Value<String?> string2;
  final Value<String?> string3;
  final Value<String?> tag1;
  final Value<String?> tag2;
  final Value<String?> tag3;
  final Value<String?> tag4;
  final Value<String?> tag5;
  final Value<String?> tag6;
  final Value<String?> tag7;
  final Value<String?> tag8;
  final Value<String?> tag9;
  final Value<String?> tag10;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const RepetitiveLogsCompanion({
    this.id = const Value.absent(),
    this.templateId = const Value.absent(),
    this.name = const Value.absent(),
    this.frequency = const Value.absent(),
    this.dayOfWeek = const Value.absent(),
    this.dayOfMonth = const Value.absent(),
    this.monthOfYear = const Value.absent(),
    this.scheduledTime = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.totalCount = const Value.absent(),
    this.completedCount = const Value.absent(),
    this.nextDueDate = const Value.absent(),
    this.isActive = const Value.absent(),
    this.numeric1 = const Value.absent(),
    this.numeric2 = const Value.absent(),
    this.numeric3 = const Value.absent(),
    this.numeric4 = const Value.absent(),
    this.numeric5 = const Value.absent(),
    this.numeric6 = const Value.absent(),
    this.numeric7 = const Value.absent(),
    this.numeric8 = const Value.absent(),
    this.numeric9 = const Value.absent(),
    this.numeric10 = const Value.absent(),
    this.string1 = const Value.absent(),
    this.string2 = const Value.absent(),
    this.string3 = const Value.absent(),
    this.tag1 = const Value.absent(),
    this.tag2 = const Value.absent(),
    this.tag3 = const Value.absent(),
    this.tag4 = const Value.absent(),
    this.tag5 = const Value.absent(),
    this.tag6 = const Value.absent(),
    this.tag7 = const Value.absent(),
    this.tag8 = const Value.absent(),
    this.tag9 = const Value.absent(),
    this.tag10 = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RepetitiveLogsCompanion.insert({
    this.id = const Value.absent(),
    required String templateId,
    this.name = const Value.absent(),
    required String frequency,
    this.dayOfWeek = const Value.absent(),
    this.dayOfMonth = const Value.absent(),
    this.monthOfYear = const Value.absent(),
    this.scheduledTime = const Value.absent(),
    required DateTime startDate,
    this.endDate = const Value.absent(),
    this.totalCount = const Value.absent(),
    this.completedCount = const Value.absent(),
    required DateTime nextDueDate,
    this.isActive = const Value.absent(),
    this.numeric1 = const Value.absent(),
    this.numeric2 = const Value.absent(),
    this.numeric3 = const Value.absent(),
    this.numeric4 = const Value.absent(),
    this.numeric5 = const Value.absent(),
    this.numeric6 = const Value.absent(),
    this.numeric7 = const Value.absent(),
    this.numeric8 = const Value.absent(),
    this.numeric9 = const Value.absent(),
    this.numeric10 = const Value.absent(),
    this.string1 = const Value.absent(),
    this.string2 = const Value.absent(),
    this.string3 = const Value.absent(),
    this.tag1 = const Value.absent(),
    this.tag2 = const Value.absent(),
    this.tag3 = const Value.absent(),
    this.tag4 = const Value.absent(),
    this.tag5 = const Value.absent(),
    this.tag6 = const Value.absent(),
    this.tag7 = const Value.absent(),
    this.tag8 = const Value.absent(),
    this.tag9 = const Value.absent(),
    this.tag10 = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : templateId = Value(templateId),
       frequency = Value(frequency),
       startDate = Value(startDate),
       nextDueDate = Value(nextDueDate);
  static Insertable<RepetitiveLog> custom({
    Expression<String>? id,
    Expression<String>? templateId,
    Expression<String>? name,
    Expression<String>? frequency,
    Expression<int>? dayOfWeek,
    Expression<int>? dayOfMonth,
    Expression<int>? monthOfYear,
    Expression<String>? scheduledTime,
    Expression<DateTime>? startDate,
    Expression<DateTime>? endDate,
    Expression<int>? totalCount,
    Expression<int>? completedCount,
    Expression<DateTime>? nextDueDate,
    Expression<bool>? isActive,
    Expression<double>? numeric1,
    Expression<double>? numeric2,
    Expression<double>? numeric3,
    Expression<double>? numeric4,
    Expression<double>? numeric5,
    Expression<double>? numeric6,
    Expression<double>? numeric7,
    Expression<double>? numeric8,
    Expression<double>? numeric9,
    Expression<double>? numeric10,
    Expression<String>? string1,
    Expression<String>? string2,
    Expression<String>? string3,
    Expression<String>? tag1,
    Expression<String>? tag2,
    Expression<String>? tag3,
    Expression<String>? tag4,
    Expression<String>? tag5,
    Expression<String>? tag6,
    Expression<String>? tag7,
    Expression<String>? tag8,
    Expression<String>? tag9,
    Expression<String>? tag10,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (templateId != null) 'template_id': templateId,
      if (name != null) 'name': name,
      if (frequency != null) 'frequency': frequency,
      if (dayOfWeek != null) 'day_of_week': dayOfWeek,
      if (dayOfMonth != null) 'day_of_month': dayOfMonth,
      if (monthOfYear != null) 'month_of_year': monthOfYear,
      if (scheduledTime != null) 'scheduled_time': scheduledTime,
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
      if (totalCount != null) 'total_count': totalCount,
      if (completedCount != null) 'completed_count': completedCount,
      if (nextDueDate != null) 'next_due_date': nextDueDate,
      if (isActive != null) 'is_active': isActive,
      if (numeric1 != null) 'numeric1': numeric1,
      if (numeric2 != null) 'numeric2': numeric2,
      if (numeric3 != null) 'numeric3': numeric3,
      if (numeric4 != null) 'numeric4': numeric4,
      if (numeric5 != null) 'numeric5': numeric5,
      if (numeric6 != null) 'numeric6': numeric6,
      if (numeric7 != null) 'numeric7': numeric7,
      if (numeric8 != null) 'numeric8': numeric8,
      if (numeric9 != null) 'numeric9': numeric9,
      if (numeric10 != null) 'numeric10': numeric10,
      if (string1 != null) 'string1': string1,
      if (string2 != null) 'string2': string2,
      if (string3 != null) 'string3': string3,
      if (tag1 != null) 'tag1': tag1,
      if (tag2 != null) 'tag2': tag2,
      if (tag3 != null) 'tag3': tag3,
      if (tag4 != null) 'tag4': tag4,
      if (tag5 != null) 'tag5': tag5,
      if (tag6 != null) 'tag6': tag6,
      if (tag7 != null) 'tag7': tag7,
      if (tag8 != null) 'tag8': tag8,
      if (tag9 != null) 'tag9': tag9,
      if (tag10 != null) 'tag10': tag10,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RepetitiveLogsCompanion copyWith({
    Value<String>? id,
    Value<String>? templateId,
    Value<String?>? name,
    Value<String>? frequency,
    Value<int?>? dayOfWeek,
    Value<int?>? dayOfMonth,
    Value<int?>? monthOfYear,
    Value<String?>? scheduledTime,
    Value<DateTime>? startDate,
    Value<DateTime?>? endDate,
    Value<int?>? totalCount,
    Value<int>? completedCount,
    Value<DateTime>? nextDueDate,
    Value<bool>? isActive,
    Value<double?>? numeric1,
    Value<double?>? numeric2,
    Value<double?>? numeric3,
    Value<double?>? numeric4,
    Value<double?>? numeric5,
    Value<double?>? numeric6,
    Value<double?>? numeric7,
    Value<double?>? numeric8,
    Value<double?>? numeric9,
    Value<double?>? numeric10,
    Value<String?>? string1,
    Value<String?>? string2,
    Value<String?>? string3,
    Value<String?>? tag1,
    Value<String?>? tag2,
    Value<String?>? tag3,
    Value<String?>? tag4,
    Value<String?>? tag5,
    Value<String?>? tag6,
    Value<String?>? tag7,
    Value<String?>? tag8,
    Value<String?>? tag9,
    Value<String?>? tag10,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return RepetitiveLogsCompanion(
      id: id ?? this.id,
      templateId: templateId ?? this.templateId,
      name: name ?? this.name,
      frequency: frequency ?? this.frequency,
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      dayOfMonth: dayOfMonth ?? this.dayOfMonth,
      monthOfYear: monthOfYear ?? this.monthOfYear,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      totalCount: totalCount ?? this.totalCount,
      completedCount: completedCount ?? this.completedCount,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      isActive: isActive ?? this.isActive,
      numeric1: numeric1 ?? this.numeric1,
      numeric2: numeric2 ?? this.numeric2,
      numeric3: numeric3 ?? this.numeric3,
      numeric4: numeric4 ?? this.numeric4,
      numeric5: numeric5 ?? this.numeric5,
      numeric6: numeric6 ?? this.numeric6,
      numeric7: numeric7 ?? this.numeric7,
      numeric8: numeric8 ?? this.numeric8,
      numeric9: numeric9 ?? this.numeric9,
      numeric10: numeric10 ?? this.numeric10,
      string1: string1 ?? this.string1,
      string2: string2 ?? this.string2,
      string3: string3 ?? this.string3,
      tag1: tag1 ?? this.tag1,
      tag2: tag2 ?? this.tag2,
      tag3: tag3 ?? this.tag3,
      tag4: tag4 ?? this.tag4,
      tag5: tag5 ?? this.tag5,
      tag6: tag6 ?? this.tag6,
      tag7: tag7 ?? this.tag7,
      tag8: tag8 ?? this.tag8,
      tag9: tag9 ?? this.tag9,
      tag10: tag10 ?? this.tag10,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (frequency.present) {
      map['frequency'] = Variable<String>(frequency.value);
    }
    if (dayOfWeek.present) {
      map['day_of_week'] = Variable<int>(dayOfWeek.value);
    }
    if (dayOfMonth.present) {
      map['day_of_month'] = Variable<int>(dayOfMonth.value);
    }
    if (monthOfYear.present) {
      map['month_of_year'] = Variable<int>(monthOfYear.value);
    }
    if (scheduledTime.present) {
      map['scheduled_time'] = Variable<String>(scheduledTime.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<DateTime>(startDate.value);
    }
    if (endDate.present) {
      map['end_date'] = Variable<DateTime>(endDate.value);
    }
    if (totalCount.present) {
      map['total_count'] = Variable<int>(totalCount.value);
    }
    if (completedCount.present) {
      map['completed_count'] = Variable<int>(completedCount.value);
    }
    if (nextDueDate.present) {
      map['next_due_date'] = Variable<DateTime>(nextDueDate.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (numeric1.present) {
      map['numeric1'] = Variable<double>(numeric1.value);
    }
    if (numeric2.present) {
      map['numeric2'] = Variable<double>(numeric2.value);
    }
    if (numeric3.present) {
      map['numeric3'] = Variable<double>(numeric3.value);
    }
    if (numeric4.present) {
      map['numeric4'] = Variable<double>(numeric4.value);
    }
    if (numeric5.present) {
      map['numeric5'] = Variable<double>(numeric5.value);
    }
    if (numeric6.present) {
      map['numeric6'] = Variable<double>(numeric6.value);
    }
    if (numeric7.present) {
      map['numeric7'] = Variable<double>(numeric7.value);
    }
    if (numeric8.present) {
      map['numeric8'] = Variable<double>(numeric8.value);
    }
    if (numeric9.present) {
      map['numeric9'] = Variable<double>(numeric9.value);
    }
    if (numeric10.present) {
      map['numeric10'] = Variable<double>(numeric10.value);
    }
    if (string1.present) {
      map['string1'] = Variable<String>(string1.value);
    }
    if (string2.present) {
      map['string2'] = Variable<String>(string2.value);
    }
    if (string3.present) {
      map['string3'] = Variable<String>(string3.value);
    }
    if (tag1.present) {
      map['tag1'] = Variable<String>(tag1.value);
    }
    if (tag2.present) {
      map['tag2'] = Variable<String>(tag2.value);
    }
    if (tag3.present) {
      map['tag3'] = Variable<String>(tag3.value);
    }
    if (tag4.present) {
      map['tag4'] = Variable<String>(tag4.value);
    }
    if (tag5.present) {
      map['tag5'] = Variable<String>(tag5.value);
    }
    if (tag6.present) {
      map['tag6'] = Variable<String>(tag6.value);
    }
    if (tag7.present) {
      map['tag7'] = Variable<String>(tag7.value);
    }
    if (tag8.present) {
      map['tag8'] = Variable<String>(tag8.value);
    }
    if (tag9.present) {
      map['tag9'] = Variable<String>(tag9.value);
    }
    if (tag10.present) {
      map['tag10'] = Variable<String>(tag10.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RepetitiveLogsCompanion(')
          ..write('id: $id, ')
          ..write('templateId: $templateId, ')
          ..write('name: $name, ')
          ..write('frequency: $frequency, ')
          ..write('dayOfWeek: $dayOfWeek, ')
          ..write('dayOfMonth: $dayOfMonth, ')
          ..write('monthOfYear: $monthOfYear, ')
          ..write('scheduledTime: $scheduledTime, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('totalCount: $totalCount, ')
          ..write('completedCount: $completedCount, ')
          ..write('nextDueDate: $nextDueDate, ')
          ..write('isActive: $isActive, ')
          ..write('numeric1: $numeric1, ')
          ..write('numeric2: $numeric2, ')
          ..write('numeric3: $numeric3, ')
          ..write('numeric4: $numeric4, ')
          ..write('numeric5: $numeric5, ')
          ..write('numeric6: $numeric6, ')
          ..write('numeric7: $numeric7, ')
          ..write('numeric8: $numeric8, ')
          ..write('numeric9: $numeric9, ')
          ..write('numeric10: $numeric10, ')
          ..write('string1: $string1, ')
          ..write('string2: $string2, ')
          ..write('string3: $string3, ')
          ..write('tag1: $tag1, ')
          ..write('tag2: $tag2, ')
          ..write('tag3: $tag3, ')
          ..write('tag4: $tag4, ')
          ..write('tag5: $tag5, ')
          ..write('tag6: $tag6, ')
          ..write('tag7: $tag7, ')
          ..write('tag8: $tag8, ')
          ..write('tag9: $tag9, ')
          ..write('tag10: $tag10, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ScheduledLogsTable extends ScheduledLogs
    with TableInfo<$ScheduledLogsTable, ScheduledLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScheduledLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: () => uuid.v4(),
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES templates (id)',
    ),
  );
  static const VerificationMeta _repetitiveLogIdMeta = const VerificationMeta(
    'repetitiveLogId',
  );
  @override
  late final GeneratedColumn<String> repetitiveLogId = GeneratedColumn<String>(
    'repetitive_log_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _parentLogIdMeta = const VerificationMeta(
    'parentLogId',
  );
  @override
  late final GeneratedColumn<String> parentLogId = GeneratedColumn<String>(
    'parent_log_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _installmentIndexMeta = const VerificationMeta(
    'installmentIndex',
  );
  @override
  late final GeneratedColumn<int> installmentIndex = GeneratedColumn<int>(
    'installment_index',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scheduledDateMeta = const VerificationMeta(
    'scheduledDate',
  );
  @override
  late final GeneratedColumn<DateTime> scheduledDate =
      GeneratedColumn<DateTime>(
        'scheduled_date',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric1Meta = const VerificationMeta(
    'numeric1',
  );
  @override
  late final GeneratedColumn<double> numeric1 = GeneratedColumn<double>(
    'numeric1',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit1Meta = const VerificationMeta('unit1');
  @override
  late final GeneratedColumn<String> unit1 = GeneratedColumn<String>(
    'unit1',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric2Meta = const VerificationMeta(
    'numeric2',
  );
  @override
  late final GeneratedColumn<double> numeric2 = GeneratedColumn<double>(
    'numeric2',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit2Meta = const VerificationMeta('unit2');
  @override
  late final GeneratedColumn<String> unit2 = GeneratedColumn<String>(
    'unit2',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric3Meta = const VerificationMeta(
    'numeric3',
  );
  @override
  late final GeneratedColumn<double> numeric3 = GeneratedColumn<double>(
    'numeric3',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit3Meta = const VerificationMeta('unit3');
  @override
  late final GeneratedColumn<String> unit3 = GeneratedColumn<String>(
    'unit3',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric4Meta = const VerificationMeta(
    'numeric4',
  );
  @override
  late final GeneratedColumn<double> numeric4 = GeneratedColumn<double>(
    'numeric4',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit4Meta = const VerificationMeta('unit4');
  @override
  late final GeneratedColumn<String> unit4 = GeneratedColumn<String>(
    'unit4',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric5Meta = const VerificationMeta(
    'numeric5',
  );
  @override
  late final GeneratedColumn<double> numeric5 = GeneratedColumn<double>(
    'numeric5',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit5Meta = const VerificationMeta('unit5');
  @override
  late final GeneratedColumn<String> unit5 = GeneratedColumn<String>(
    'unit5',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric6Meta = const VerificationMeta(
    'numeric6',
  );
  @override
  late final GeneratedColumn<double> numeric6 = GeneratedColumn<double>(
    'numeric6',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit6Meta = const VerificationMeta('unit6');
  @override
  late final GeneratedColumn<String> unit6 = GeneratedColumn<String>(
    'unit6',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric7Meta = const VerificationMeta(
    'numeric7',
  );
  @override
  late final GeneratedColumn<double> numeric7 = GeneratedColumn<double>(
    'numeric7',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit7Meta = const VerificationMeta('unit7');
  @override
  late final GeneratedColumn<String> unit7 = GeneratedColumn<String>(
    'unit7',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric8Meta = const VerificationMeta(
    'numeric8',
  );
  @override
  late final GeneratedColumn<double> numeric8 = GeneratedColumn<double>(
    'numeric8',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit8Meta = const VerificationMeta('unit8');
  @override
  late final GeneratedColumn<String> unit8 = GeneratedColumn<String>(
    'unit8',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric9Meta = const VerificationMeta(
    'numeric9',
  );
  @override
  late final GeneratedColumn<double> numeric9 = GeneratedColumn<double>(
    'numeric9',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit9Meta = const VerificationMeta('unit9');
  @override
  late final GeneratedColumn<String> unit9 = GeneratedColumn<String>(
    'unit9',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numeric10Meta = const VerificationMeta(
    'numeric10',
  );
  @override
  late final GeneratedColumn<double> numeric10 = GeneratedColumn<double>(
    'numeric10',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unit10Meta = const VerificationMeta('unit10');
  @override
  late final GeneratedColumn<String> unit10 = GeneratedColumn<String>(
    'unit10',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _childCountMeta = const VerificationMeta(
    'childCount',
  );
  @override
  late final GeneratedColumn<int> childCount = GeneratedColumn<int>(
    'child_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _string1Meta = const VerificationMeta(
    'string1',
  );
  @override
  late final GeneratedColumn<String> string1 = GeneratedColumn<String>(
    'string1',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _string2Meta = const VerificationMeta(
    'string2',
  );
  @override
  late final GeneratedColumn<String> string2 = GeneratedColumn<String>(
    'string2',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _string3Meta = const VerificationMeta(
    'string3',
  );
  @override
  late final GeneratedColumn<String> string3 = GeneratedColumn<String>(
    'string3',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag1Meta = const VerificationMeta('tag1');
  @override
  late final GeneratedColumn<String> tag1 = GeneratedColumn<String>(
    'tag1',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag2Meta = const VerificationMeta('tag2');
  @override
  late final GeneratedColumn<String> tag2 = GeneratedColumn<String>(
    'tag2',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag3Meta = const VerificationMeta('tag3');
  @override
  late final GeneratedColumn<String> tag3 = GeneratedColumn<String>(
    'tag3',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag4Meta = const VerificationMeta('tag4');
  @override
  late final GeneratedColumn<String> tag4 = GeneratedColumn<String>(
    'tag4',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag5Meta = const VerificationMeta('tag5');
  @override
  late final GeneratedColumn<String> tag5 = GeneratedColumn<String>(
    'tag5',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag6Meta = const VerificationMeta('tag6');
  @override
  late final GeneratedColumn<String> tag6 = GeneratedColumn<String>(
    'tag6',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag7Meta = const VerificationMeta('tag7');
  @override
  late final GeneratedColumn<String> tag7 = GeneratedColumn<String>(
    'tag7',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag8Meta = const VerificationMeta('tag8');
  @override
  late final GeneratedColumn<String> tag8 = GeneratedColumn<String>(
    'tag8',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag9Meta = const VerificationMeta('tag9');
  @override
  late final GeneratedColumn<String> tag9 = GeneratedColumn<String>(
    'tag9',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tag10Meta = const VerificationMeta('tag10');
  @override
  late final GeneratedColumn<String> tag10 = GeneratedColumn<String>(
    'tag10',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _metadataJsonMeta = const VerificationMeta(
    'metadataJson',
  );
  @override
  late final GeneratedColumn<String> metadataJson = GeneratedColumn<String>(
    'metadata_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    clientDefault: () => DateTime.now(),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    clientDefault: () => DateTime.now(),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    templateId,
    repetitiveLogId,
    parentLogId,
    installmentIndex,
    scheduledDate,
    name,
    numeric1,
    unit1,
    numeric2,
    unit2,
    numeric3,
    unit3,
    numeric4,
    unit4,
    numeric5,
    unit5,
    numeric6,
    unit6,
    numeric7,
    unit7,
    numeric8,
    unit8,
    numeric9,
    unit9,
    numeric10,
    unit10,
    childCount,
    string1,
    string2,
    string3,
    tag1,
    tag2,
    tag3,
    tag4,
    tag5,
    tag6,
    tag7,
    tag8,
    tag9,
    tag10,
    metadataJson,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'scheduled_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScheduledLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    } else if (isInserting) {
      context.missing(_templateIdMeta);
    }
    if (data.containsKey('repetitive_log_id')) {
      context.handle(
        _repetitiveLogIdMeta,
        repetitiveLogId.isAcceptableOrUnknown(
          data['repetitive_log_id']!,
          _repetitiveLogIdMeta,
        ),
      );
    }
    if (data.containsKey('parent_log_id')) {
      context.handle(
        _parentLogIdMeta,
        parentLogId.isAcceptableOrUnknown(
          data['parent_log_id']!,
          _parentLogIdMeta,
        ),
      );
    }
    if (data.containsKey('installment_index')) {
      context.handle(
        _installmentIndexMeta,
        installmentIndex.isAcceptableOrUnknown(
          data['installment_index']!,
          _installmentIndexMeta,
        ),
      );
    }
    if (data.containsKey('scheduled_date')) {
      context.handle(
        _scheduledDateMeta,
        scheduledDate.isAcceptableOrUnknown(
          data['scheduled_date']!,
          _scheduledDateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduledDateMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('numeric1')) {
      context.handle(
        _numeric1Meta,
        numeric1.isAcceptableOrUnknown(data['numeric1']!, _numeric1Meta),
      );
    }
    if (data.containsKey('unit1')) {
      context.handle(
        _unit1Meta,
        unit1.isAcceptableOrUnknown(data['unit1']!, _unit1Meta),
      );
    }
    if (data.containsKey('numeric2')) {
      context.handle(
        _numeric2Meta,
        numeric2.isAcceptableOrUnknown(data['numeric2']!, _numeric2Meta),
      );
    }
    if (data.containsKey('unit2')) {
      context.handle(
        _unit2Meta,
        unit2.isAcceptableOrUnknown(data['unit2']!, _unit2Meta),
      );
    }
    if (data.containsKey('numeric3')) {
      context.handle(
        _numeric3Meta,
        numeric3.isAcceptableOrUnknown(data['numeric3']!, _numeric3Meta),
      );
    }
    if (data.containsKey('unit3')) {
      context.handle(
        _unit3Meta,
        unit3.isAcceptableOrUnknown(data['unit3']!, _unit3Meta),
      );
    }
    if (data.containsKey('numeric4')) {
      context.handle(
        _numeric4Meta,
        numeric4.isAcceptableOrUnknown(data['numeric4']!, _numeric4Meta),
      );
    }
    if (data.containsKey('unit4')) {
      context.handle(
        _unit4Meta,
        unit4.isAcceptableOrUnknown(data['unit4']!, _unit4Meta),
      );
    }
    if (data.containsKey('numeric5')) {
      context.handle(
        _numeric5Meta,
        numeric5.isAcceptableOrUnknown(data['numeric5']!, _numeric5Meta),
      );
    }
    if (data.containsKey('unit5')) {
      context.handle(
        _unit5Meta,
        unit5.isAcceptableOrUnknown(data['unit5']!, _unit5Meta),
      );
    }
    if (data.containsKey('numeric6')) {
      context.handle(
        _numeric6Meta,
        numeric6.isAcceptableOrUnknown(data['numeric6']!, _numeric6Meta),
      );
    }
    if (data.containsKey('unit6')) {
      context.handle(
        _unit6Meta,
        unit6.isAcceptableOrUnknown(data['unit6']!, _unit6Meta),
      );
    }
    if (data.containsKey('numeric7')) {
      context.handle(
        _numeric7Meta,
        numeric7.isAcceptableOrUnknown(data['numeric7']!, _numeric7Meta),
      );
    }
    if (data.containsKey('unit7')) {
      context.handle(
        _unit7Meta,
        unit7.isAcceptableOrUnknown(data['unit7']!, _unit7Meta),
      );
    }
    if (data.containsKey('numeric8')) {
      context.handle(
        _numeric8Meta,
        numeric8.isAcceptableOrUnknown(data['numeric8']!, _numeric8Meta),
      );
    }
    if (data.containsKey('unit8')) {
      context.handle(
        _unit8Meta,
        unit8.isAcceptableOrUnknown(data['unit8']!, _unit8Meta),
      );
    }
    if (data.containsKey('numeric9')) {
      context.handle(
        _numeric9Meta,
        numeric9.isAcceptableOrUnknown(data['numeric9']!, _numeric9Meta),
      );
    }
    if (data.containsKey('unit9')) {
      context.handle(
        _unit9Meta,
        unit9.isAcceptableOrUnknown(data['unit9']!, _unit9Meta),
      );
    }
    if (data.containsKey('numeric10')) {
      context.handle(
        _numeric10Meta,
        numeric10.isAcceptableOrUnknown(data['numeric10']!, _numeric10Meta),
      );
    }
    if (data.containsKey('unit10')) {
      context.handle(
        _unit10Meta,
        unit10.isAcceptableOrUnknown(data['unit10']!, _unit10Meta),
      );
    }
    if (data.containsKey('child_count')) {
      context.handle(
        _childCountMeta,
        childCount.isAcceptableOrUnknown(data['child_count']!, _childCountMeta),
      );
    }
    if (data.containsKey('string1')) {
      context.handle(
        _string1Meta,
        string1.isAcceptableOrUnknown(data['string1']!, _string1Meta),
      );
    }
    if (data.containsKey('string2')) {
      context.handle(
        _string2Meta,
        string2.isAcceptableOrUnknown(data['string2']!, _string2Meta),
      );
    }
    if (data.containsKey('string3')) {
      context.handle(
        _string3Meta,
        string3.isAcceptableOrUnknown(data['string3']!, _string3Meta),
      );
    }
    if (data.containsKey('tag1')) {
      context.handle(
        _tag1Meta,
        tag1.isAcceptableOrUnknown(data['tag1']!, _tag1Meta),
      );
    }
    if (data.containsKey('tag2')) {
      context.handle(
        _tag2Meta,
        tag2.isAcceptableOrUnknown(data['tag2']!, _tag2Meta),
      );
    }
    if (data.containsKey('tag3')) {
      context.handle(
        _tag3Meta,
        tag3.isAcceptableOrUnknown(data['tag3']!, _tag3Meta),
      );
    }
    if (data.containsKey('tag4')) {
      context.handle(
        _tag4Meta,
        tag4.isAcceptableOrUnknown(data['tag4']!, _tag4Meta),
      );
    }
    if (data.containsKey('tag5')) {
      context.handle(
        _tag5Meta,
        tag5.isAcceptableOrUnknown(data['tag5']!, _tag5Meta),
      );
    }
    if (data.containsKey('tag6')) {
      context.handle(
        _tag6Meta,
        tag6.isAcceptableOrUnknown(data['tag6']!, _tag6Meta),
      );
    }
    if (data.containsKey('tag7')) {
      context.handle(
        _tag7Meta,
        tag7.isAcceptableOrUnknown(data['tag7']!, _tag7Meta),
      );
    }
    if (data.containsKey('tag8')) {
      context.handle(
        _tag8Meta,
        tag8.isAcceptableOrUnknown(data['tag8']!, _tag8Meta),
      );
    }
    if (data.containsKey('tag9')) {
      context.handle(
        _tag9Meta,
        tag9.isAcceptableOrUnknown(data['tag9']!, _tag9Meta),
      );
    }
    if (data.containsKey('tag10')) {
      context.handle(
        _tag10Meta,
        tag10.isAcceptableOrUnknown(data['tag10']!, _tag10Meta),
      );
    }
    if (data.containsKey('metadata_json')) {
      context.handle(
        _metadataJsonMeta,
        metadataJson.isAcceptableOrUnknown(
          data['metadata_json']!,
          _metadataJsonMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ScheduledLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScheduledLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      )!,
      repetitiveLogId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}repetitive_log_id'],
      ),
      parentLogId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_log_id'],
      ),
      installmentIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}installment_index'],
      ),
      scheduledDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}scheduled_date'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
      numeric1: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric1'],
      ),
      unit1: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit1'],
      ),
      numeric2: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric2'],
      ),
      unit2: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit2'],
      ),
      numeric3: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric3'],
      ),
      unit3: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit3'],
      ),
      numeric4: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric4'],
      ),
      unit4: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit4'],
      ),
      numeric5: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric5'],
      ),
      unit5: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit5'],
      ),
      numeric6: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric6'],
      ),
      unit6: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit6'],
      ),
      numeric7: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric7'],
      ),
      unit7: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit7'],
      ),
      numeric8: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric8'],
      ),
      unit8: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit8'],
      ),
      numeric9: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric9'],
      ),
      unit9: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit9'],
      ),
      numeric10: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}numeric10'],
      ),
      unit10: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit10'],
      ),
      childCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}child_count'],
      ),
      string1: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}string1'],
      ),
      string2: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}string2'],
      ),
      string3: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}string3'],
      ),
      tag1: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag1'],
      ),
      tag2: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag2'],
      ),
      tag3: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag3'],
      ),
      tag4: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag4'],
      ),
      tag5: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag5'],
      ),
      tag6: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag6'],
      ),
      tag7: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag7'],
      ),
      tag8: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag8'],
      ),
      tag9: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag9'],
      ),
      tag10: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag10'],
      ),
      metadataJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}metadata_json'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ScheduledLogsTable createAlias(String alias) {
    return $ScheduledLogsTable(attachedDatabase, alias);
  }
}

class ScheduledLog extends DataClass implements Insertable<ScheduledLog> {
  final String id;
  final String templateId;
  final String? repetitiveLogId;
  final String? parentLogId;
  final int? installmentIndex;
  final DateTime scheduledDate;
  final String? name;
  final double? numeric1;
  final String? unit1;
  final double? numeric2;
  final String? unit2;
  final double? numeric3;
  final String? unit3;
  final double? numeric4;
  final String? unit4;
  final double? numeric5;
  final String? unit5;
  final double? numeric6;
  final String? unit6;
  final double? numeric7;
  final String? unit7;
  final double? numeric8;
  final String? unit8;
  final double? numeric9;
  final String? unit9;
  final double? numeric10;
  final String? unit10;

  /// Cached count of child sub-logs attached to this scheduled parent entry.
  final int? childCount;
  final String? string1;
  final String? string2;
  final String? string3;
  final String? tag1;
  final String? tag2;
  final String? tag3;
  final String? tag4;
  final String? tag5;
  final String? tag6;
  final String? tag7;
  final String? tag8;
  final String? tag9;
  final String? tag10;
  final String? metadataJson;
  final DateTime createdAt;
  final DateTime updatedAt;
  const ScheduledLog({
    required this.id,
    required this.templateId,
    this.repetitiveLogId,
    this.parentLogId,
    this.installmentIndex,
    required this.scheduledDate,
    this.name,
    this.numeric1,
    this.unit1,
    this.numeric2,
    this.unit2,
    this.numeric3,
    this.unit3,
    this.numeric4,
    this.unit4,
    this.numeric5,
    this.unit5,
    this.numeric6,
    this.unit6,
    this.numeric7,
    this.unit7,
    this.numeric8,
    this.unit8,
    this.numeric9,
    this.unit9,
    this.numeric10,
    this.unit10,
    this.childCount,
    this.string1,
    this.string2,
    this.string3,
    this.tag1,
    this.tag2,
    this.tag3,
    this.tag4,
    this.tag5,
    this.tag6,
    this.tag7,
    this.tag8,
    this.tag9,
    this.tag10,
    this.metadataJson,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['template_id'] = Variable<String>(templateId);
    if (!nullToAbsent || repetitiveLogId != null) {
      map['repetitive_log_id'] = Variable<String>(repetitiveLogId);
    }
    if (!nullToAbsent || parentLogId != null) {
      map['parent_log_id'] = Variable<String>(parentLogId);
    }
    if (!nullToAbsent || installmentIndex != null) {
      map['installment_index'] = Variable<int>(installmentIndex);
    }
    map['scheduled_date'] = Variable<DateTime>(scheduledDate);
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    if (!nullToAbsent || numeric1 != null) {
      map['numeric1'] = Variable<double>(numeric1);
    }
    if (!nullToAbsent || unit1 != null) {
      map['unit1'] = Variable<String>(unit1);
    }
    if (!nullToAbsent || numeric2 != null) {
      map['numeric2'] = Variable<double>(numeric2);
    }
    if (!nullToAbsent || unit2 != null) {
      map['unit2'] = Variable<String>(unit2);
    }
    if (!nullToAbsent || numeric3 != null) {
      map['numeric3'] = Variable<double>(numeric3);
    }
    if (!nullToAbsent || unit3 != null) {
      map['unit3'] = Variable<String>(unit3);
    }
    if (!nullToAbsent || numeric4 != null) {
      map['numeric4'] = Variable<double>(numeric4);
    }
    if (!nullToAbsent || unit4 != null) {
      map['unit4'] = Variable<String>(unit4);
    }
    if (!nullToAbsent || numeric5 != null) {
      map['numeric5'] = Variable<double>(numeric5);
    }
    if (!nullToAbsent || unit5 != null) {
      map['unit5'] = Variable<String>(unit5);
    }
    if (!nullToAbsent || numeric6 != null) {
      map['numeric6'] = Variable<double>(numeric6);
    }
    if (!nullToAbsent || unit6 != null) {
      map['unit6'] = Variable<String>(unit6);
    }
    if (!nullToAbsent || numeric7 != null) {
      map['numeric7'] = Variable<double>(numeric7);
    }
    if (!nullToAbsent || unit7 != null) {
      map['unit7'] = Variable<String>(unit7);
    }
    if (!nullToAbsent || numeric8 != null) {
      map['numeric8'] = Variable<double>(numeric8);
    }
    if (!nullToAbsent || unit8 != null) {
      map['unit8'] = Variable<String>(unit8);
    }
    if (!nullToAbsent || numeric9 != null) {
      map['numeric9'] = Variable<double>(numeric9);
    }
    if (!nullToAbsent || unit9 != null) {
      map['unit9'] = Variable<String>(unit9);
    }
    if (!nullToAbsent || numeric10 != null) {
      map['numeric10'] = Variable<double>(numeric10);
    }
    if (!nullToAbsent || unit10 != null) {
      map['unit10'] = Variable<String>(unit10);
    }
    if (!nullToAbsent || childCount != null) {
      map['child_count'] = Variable<int>(childCount);
    }
    if (!nullToAbsent || string1 != null) {
      map['string1'] = Variable<String>(string1);
    }
    if (!nullToAbsent || string2 != null) {
      map['string2'] = Variable<String>(string2);
    }
    if (!nullToAbsent || string3 != null) {
      map['string3'] = Variable<String>(string3);
    }
    if (!nullToAbsent || tag1 != null) {
      map['tag1'] = Variable<String>(tag1);
    }
    if (!nullToAbsent || tag2 != null) {
      map['tag2'] = Variable<String>(tag2);
    }
    if (!nullToAbsent || tag3 != null) {
      map['tag3'] = Variable<String>(tag3);
    }
    if (!nullToAbsent || tag4 != null) {
      map['tag4'] = Variable<String>(tag4);
    }
    if (!nullToAbsent || tag5 != null) {
      map['tag5'] = Variable<String>(tag5);
    }
    if (!nullToAbsent || tag6 != null) {
      map['tag6'] = Variable<String>(tag6);
    }
    if (!nullToAbsent || tag7 != null) {
      map['tag7'] = Variable<String>(tag7);
    }
    if (!nullToAbsent || tag8 != null) {
      map['tag8'] = Variable<String>(tag8);
    }
    if (!nullToAbsent || tag9 != null) {
      map['tag9'] = Variable<String>(tag9);
    }
    if (!nullToAbsent || tag10 != null) {
      map['tag10'] = Variable<String>(tag10);
    }
    if (!nullToAbsent || metadataJson != null) {
      map['metadata_json'] = Variable<String>(metadataJson);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ScheduledLogsCompanion toCompanion(bool nullToAbsent) {
    return ScheduledLogsCompanion(
      id: Value(id),
      templateId: Value(templateId),
      repetitiveLogId: repetitiveLogId == null && nullToAbsent
          ? const Value.absent()
          : Value(repetitiveLogId),
      parentLogId: parentLogId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentLogId),
      installmentIndex: installmentIndex == null && nullToAbsent
          ? const Value.absent()
          : Value(installmentIndex),
      scheduledDate: Value(scheduledDate),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      numeric1: numeric1 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric1),
      unit1: unit1 == null && nullToAbsent
          ? const Value.absent()
          : Value(unit1),
      numeric2: numeric2 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric2),
      unit2: unit2 == null && nullToAbsent
          ? const Value.absent()
          : Value(unit2),
      numeric3: numeric3 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric3),
      unit3: unit3 == null && nullToAbsent
          ? const Value.absent()
          : Value(unit3),
      numeric4: numeric4 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric4),
      unit4: unit4 == null && nullToAbsent
          ? const Value.absent()
          : Value(unit4),
      numeric5: numeric5 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric5),
      unit5: unit5 == null && nullToAbsent
          ? const Value.absent()
          : Value(unit5),
      numeric6: numeric6 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric6),
      unit6: unit6 == null && nullToAbsent
          ? const Value.absent()
          : Value(unit6),
      numeric7: numeric7 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric7),
      unit7: unit7 == null && nullToAbsent
          ? const Value.absent()
          : Value(unit7),
      numeric8: numeric8 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric8),
      unit8: unit8 == null && nullToAbsent
          ? const Value.absent()
          : Value(unit8),
      numeric9: numeric9 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric9),
      unit9: unit9 == null && nullToAbsent
          ? const Value.absent()
          : Value(unit9),
      numeric10: numeric10 == null && nullToAbsent
          ? const Value.absent()
          : Value(numeric10),
      unit10: unit10 == null && nullToAbsent
          ? const Value.absent()
          : Value(unit10),
      childCount: childCount == null && nullToAbsent
          ? const Value.absent()
          : Value(childCount),
      string1: string1 == null && nullToAbsent
          ? const Value.absent()
          : Value(string1),
      string2: string2 == null && nullToAbsent
          ? const Value.absent()
          : Value(string2),
      string3: string3 == null && nullToAbsent
          ? const Value.absent()
          : Value(string3),
      tag1: tag1 == null && nullToAbsent ? const Value.absent() : Value(tag1),
      tag2: tag2 == null && nullToAbsent ? const Value.absent() : Value(tag2),
      tag3: tag3 == null && nullToAbsent ? const Value.absent() : Value(tag3),
      tag4: tag4 == null && nullToAbsent ? const Value.absent() : Value(tag4),
      tag5: tag5 == null && nullToAbsent ? const Value.absent() : Value(tag5),
      tag6: tag6 == null && nullToAbsent ? const Value.absent() : Value(tag6),
      tag7: tag7 == null && nullToAbsent ? const Value.absent() : Value(tag7),
      tag8: tag8 == null && nullToAbsent ? const Value.absent() : Value(tag8),
      tag9: tag9 == null && nullToAbsent ? const Value.absent() : Value(tag9),
      tag10: tag10 == null && nullToAbsent
          ? const Value.absent()
          : Value(tag10),
      metadataJson: metadataJson == null && nullToAbsent
          ? const Value.absent()
          : Value(metadataJson),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ScheduledLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScheduledLog(
      id: serializer.fromJson<String>(json['id']),
      templateId: serializer.fromJson<String>(json['templateId']),
      repetitiveLogId: serializer.fromJson<String?>(json['repetitiveLogId']),
      parentLogId: serializer.fromJson<String?>(json['parentLogId']),
      installmentIndex: serializer.fromJson<int?>(json['installmentIndex']),
      scheduledDate: serializer.fromJson<DateTime>(json['scheduledDate']),
      name: serializer.fromJson<String?>(json['name']),
      numeric1: serializer.fromJson<double?>(json['numeric1']),
      unit1: serializer.fromJson<String?>(json['unit1']),
      numeric2: serializer.fromJson<double?>(json['numeric2']),
      unit2: serializer.fromJson<String?>(json['unit2']),
      numeric3: serializer.fromJson<double?>(json['numeric3']),
      unit3: serializer.fromJson<String?>(json['unit3']),
      numeric4: serializer.fromJson<double?>(json['numeric4']),
      unit4: serializer.fromJson<String?>(json['unit4']),
      numeric5: serializer.fromJson<double?>(json['numeric5']),
      unit5: serializer.fromJson<String?>(json['unit5']),
      numeric6: serializer.fromJson<double?>(json['numeric6']),
      unit6: serializer.fromJson<String?>(json['unit6']),
      numeric7: serializer.fromJson<double?>(json['numeric7']),
      unit7: serializer.fromJson<String?>(json['unit7']),
      numeric8: serializer.fromJson<double?>(json['numeric8']),
      unit8: serializer.fromJson<String?>(json['unit8']),
      numeric9: serializer.fromJson<double?>(json['numeric9']),
      unit9: serializer.fromJson<String?>(json['unit9']),
      numeric10: serializer.fromJson<double?>(json['numeric10']),
      unit10: serializer.fromJson<String?>(json['unit10']),
      childCount: serializer.fromJson<int?>(json['childCount']),
      string1: serializer.fromJson<String?>(json['string1']),
      string2: serializer.fromJson<String?>(json['string2']),
      string3: serializer.fromJson<String?>(json['string3']),
      tag1: serializer.fromJson<String?>(json['tag1']),
      tag2: serializer.fromJson<String?>(json['tag2']),
      tag3: serializer.fromJson<String?>(json['tag3']),
      tag4: serializer.fromJson<String?>(json['tag4']),
      tag5: serializer.fromJson<String?>(json['tag5']),
      tag6: serializer.fromJson<String?>(json['tag6']),
      tag7: serializer.fromJson<String?>(json['tag7']),
      tag8: serializer.fromJson<String?>(json['tag8']),
      tag9: serializer.fromJson<String?>(json['tag9']),
      tag10: serializer.fromJson<String?>(json['tag10']),
      metadataJson: serializer.fromJson<String?>(json['metadataJson']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'templateId': serializer.toJson<String>(templateId),
      'repetitiveLogId': serializer.toJson<String?>(repetitiveLogId),
      'parentLogId': serializer.toJson<String?>(parentLogId),
      'installmentIndex': serializer.toJson<int?>(installmentIndex),
      'scheduledDate': serializer.toJson<DateTime>(scheduledDate),
      'name': serializer.toJson<String?>(name),
      'numeric1': serializer.toJson<double?>(numeric1),
      'unit1': serializer.toJson<String?>(unit1),
      'numeric2': serializer.toJson<double?>(numeric2),
      'unit2': serializer.toJson<String?>(unit2),
      'numeric3': serializer.toJson<double?>(numeric3),
      'unit3': serializer.toJson<String?>(unit3),
      'numeric4': serializer.toJson<double?>(numeric4),
      'unit4': serializer.toJson<String?>(unit4),
      'numeric5': serializer.toJson<double?>(numeric5),
      'unit5': serializer.toJson<String?>(unit5),
      'numeric6': serializer.toJson<double?>(numeric6),
      'unit6': serializer.toJson<String?>(unit6),
      'numeric7': serializer.toJson<double?>(numeric7),
      'unit7': serializer.toJson<String?>(unit7),
      'numeric8': serializer.toJson<double?>(numeric8),
      'unit8': serializer.toJson<String?>(unit8),
      'numeric9': serializer.toJson<double?>(numeric9),
      'unit9': serializer.toJson<String?>(unit9),
      'numeric10': serializer.toJson<double?>(numeric10),
      'unit10': serializer.toJson<String?>(unit10),
      'childCount': serializer.toJson<int?>(childCount),
      'string1': serializer.toJson<String?>(string1),
      'string2': serializer.toJson<String?>(string2),
      'string3': serializer.toJson<String?>(string3),
      'tag1': serializer.toJson<String?>(tag1),
      'tag2': serializer.toJson<String?>(tag2),
      'tag3': serializer.toJson<String?>(tag3),
      'tag4': serializer.toJson<String?>(tag4),
      'tag5': serializer.toJson<String?>(tag5),
      'tag6': serializer.toJson<String?>(tag6),
      'tag7': serializer.toJson<String?>(tag7),
      'tag8': serializer.toJson<String?>(tag8),
      'tag9': serializer.toJson<String?>(tag9),
      'tag10': serializer.toJson<String?>(tag10),
      'metadataJson': serializer.toJson<String?>(metadataJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ScheduledLog copyWith({
    String? id,
    String? templateId,
    Value<String?> repetitiveLogId = const Value.absent(),
    Value<String?> parentLogId = const Value.absent(),
    Value<int?> installmentIndex = const Value.absent(),
    DateTime? scheduledDate,
    Value<String?> name = const Value.absent(),
    Value<double?> numeric1 = const Value.absent(),
    Value<String?> unit1 = const Value.absent(),
    Value<double?> numeric2 = const Value.absent(),
    Value<String?> unit2 = const Value.absent(),
    Value<double?> numeric3 = const Value.absent(),
    Value<String?> unit3 = const Value.absent(),
    Value<double?> numeric4 = const Value.absent(),
    Value<String?> unit4 = const Value.absent(),
    Value<double?> numeric5 = const Value.absent(),
    Value<String?> unit5 = const Value.absent(),
    Value<double?> numeric6 = const Value.absent(),
    Value<String?> unit6 = const Value.absent(),
    Value<double?> numeric7 = const Value.absent(),
    Value<String?> unit7 = const Value.absent(),
    Value<double?> numeric8 = const Value.absent(),
    Value<String?> unit8 = const Value.absent(),
    Value<double?> numeric9 = const Value.absent(),
    Value<String?> unit9 = const Value.absent(),
    Value<double?> numeric10 = const Value.absent(),
    Value<String?> unit10 = const Value.absent(),
    Value<int?> childCount = const Value.absent(),
    Value<String?> string1 = const Value.absent(),
    Value<String?> string2 = const Value.absent(),
    Value<String?> string3 = const Value.absent(),
    Value<String?> tag1 = const Value.absent(),
    Value<String?> tag2 = const Value.absent(),
    Value<String?> tag3 = const Value.absent(),
    Value<String?> tag4 = const Value.absent(),
    Value<String?> tag5 = const Value.absent(),
    Value<String?> tag6 = const Value.absent(),
    Value<String?> tag7 = const Value.absent(),
    Value<String?> tag8 = const Value.absent(),
    Value<String?> tag9 = const Value.absent(),
    Value<String?> tag10 = const Value.absent(),
    Value<String?> metadataJson = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => ScheduledLog(
    id: id ?? this.id,
    templateId: templateId ?? this.templateId,
    repetitiveLogId: repetitiveLogId.present
        ? repetitiveLogId.value
        : this.repetitiveLogId,
    parentLogId: parentLogId.present ? parentLogId.value : this.parentLogId,
    installmentIndex: installmentIndex.present
        ? installmentIndex.value
        : this.installmentIndex,
    scheduledDate: scheduledDate ?? this.scheduledDate,
    name: name.present ? name.value : this.name,
    numeric1: numeric1.present ? numeric1.value : this.numeric1,
    unit1: unit1.present ? unit1.value : this.unit1,
    numeric2: numeric2.present ? numeric2.value : this.numeric2,
    unit2: unit2.present ? unit2.value : this.unit2,
    numeric3: numeric3.present ? numeric3.value : this.numeric3,
    unit3: unit3.present ? unit3.value : this.unit3,
    numeric4: numeric4.present ? numeric4.value : this.numeric4,
    unit4: unit4.present ? unit4.value : this.unit4,
    numeric5: numeric5.present ? numeric5.value : this.numeric5,
    unit5: unit5.present ? unit5.value : this.unit5,
    numeric6: numeric6.present ? numeric6.value : this.numeric6,
    unit6: unit6.present ? unit6.value : this.unit6,
    numeric7: numeric7.present ? numeric7.value : this.numeric7,
    unit7: unit7.present ? unit7.value : this.unit7,
    numeric8: numeric8.present ? numeric8.value : this.numeric8,
    unit8: unit8.present ? unit8.value : this.unit8,
    numeric9: numeric9.present ? numeric9.value : this.numeric9,
    unit9: unit9.present ? unit9.value : this.unit9,
    numeric10: numeric10.present ? numeric10.value : this.numeric10,
    unit10: unit10.present ? unit10.value : this.unit10,
    childCount: childCount.present ? childCount.value : this.childCount,
    string1: string1.present ? string1.value : this.string1,
    string2: string2.present ? string2.value : this.string2,
    string3: string3.present ? string3.value : this.string3,
    tag1: tag1.present ? tag1.value : this.tag1,
    tag2: tag2.present ? tag2.value : this.tag2,
    tag3: tag3.present ? tag3.value : this.tag3,
    tag4: tag4.present ? tag4.value : this.tag4,
    tag5: tag5.present ? tag5.value : this.tag5,
    tag6: tag6.present ? tag6.value : this.tag6,
    tag7: tag7.present ? tag7.value : this.tag7,
    tag8: tag8.present ? tag8.value : this.tag8,
    tag9: tag9.present ? tag9.value : this.tag9,
    tag10: tag10.present ? tag10.value : this.tag10,
    metadataJson: metadataJson.present ? metadataJson.value : this.metadataJson,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ScheduledLog copyWithCompanion(ScheduledLogsCompanion data) {
    return ScheduledLog(
      id: data.id.present ? data.id.value : this.id,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      repetitiveLogId: data.repetitiveLogId.present
          ? data.repetitiveLogId.value
          : this.repetitiveLogId,
      parentLogId: data.parentLogId.present
          ? data.parentLogId.value
          : this.parentLogId,
      installmentIndex: data.installmentIndex.present
          ? data.installmentIndex.value
          : this.installmentIndex,
      scheduledDate: data.scheduledDate.present
          ? data.scheduledDate.value
          : this.scheduledDate,
      name: data.name.present ? data.name.value : this.name,
      numeric1: data.numeric1.present ? data.numeric1.value : this.numeric1,
      unit1: data.unit1.present ? data.unit1.value : this.unit1,
      numeric2: data.numeric2.present ? data.numeric2.value : this.numeric2,
      unit2: data.unit2.present ? data.unit2.value : this.unit2,
      numeric3: data.numeric3.present ? data.numeric3.value : this.numeric3,
      unit3: data.unit3.present ? data.unit3.value : this.unit3,
      numeric4: data.numeric4.present ? data.numeric4.value : this.numeric4,
      unit4: data.unit4.present ? data.unit4.value : this.unit4,
      numeric5: data.numeric5.present ? data.numeric5.value : this.numeric5,
      unit5: data.unit5.present ? data.unit5.value : this.unit5,
      numeric6: data.numeric6.present ? data.numeric6.value : this.numeric6,
      unit6: data.unit6.present ? data.unit6.value : this.unit6,
      numeric7: data.numeric7.present ? data.numeric7.value : this.numeric7,
      unit7: data.unit7.present ? data.unit7.value : this.unit7,
      numeric8: data.numeric8.present ? data.numeric8.value : this.numeric8,
      unit8: data.unit8.present ? data.unit8.value : this.unit8,
      numeric9: data.numeric9.present ? data.numeric9.value : this.numeric9,
      unit9: data.unit9.present ? data.unit9.value : this.unit9,
      numeric10: data.numeric10.present ? data.numeric10.value : this.numeric10,
      unit10: data.unit10.present ? data.unit10.value : this.unit10,
      childCount: data.childCount.present
          ? data.childCount.value
          : this.childCount,
      string1: data.string1.present ? data.string1.value : this.string1,
      string2: data.string2.present ? data.string2.value : this.string2,
      string3: data.string3.present ? data.string3.value : this.string3,
      tag1: data.tag1.present ? data.tag1.value : this.tag1,
      tag2: data.tag2.present ? data.tag2.value : this.tag2,
      tag3: data.tag3.present ? data.tag3.value : this.tag3,
      tag4: data.tag4.present ? data.tag4.value : this.tag4,
      tag5: data.tag5.present ? data.tag5.value : this.tag5,
      tag6: data.tag6.present ? data.tag6.value : this.tag6,
      tag7: data.tag7.present ? data.tag7.value : this.tag7,
      tag8: data.tag8.present ? data.tag8.value : this.tag8,
      tag9: data.tag9.present ? data.tag9.value : this.tag9,
      tag10: data.tag10.present ? data.tag10.value : this.tag10,
      metadataJson: data.metadataJson.present
          ? data.metadataJson.value
          : this.metadataJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScheduledLog(')
          ..write('id: $id, ')
          ..write('templateId: $templateId, ')
          ..write('repetitiveLogId: $repetitiveLogId, ')
          ..write('parentLogId: $parentLogId, ')
          ..write('installmentIndex: $installmentIndex, ')
          ..write('scheduledDate: $scheduledDate, ')
          ..write('name: $name, ')
          ..write('numeric1: $numeric1, ')
          ..write('unit1: $unit1, ')
          ..write('numeric2: $numeric2, ')
          ..write('unit2: $unit2, ')
          ..write('numeric3: $numeric3, ')
          ..write('unit3: $unit3, ')
          ..write('numeric4: $numeric4, ')
          ..write('unit4: $unit4, ')
          ..write('numeric5: $numeric5, ')
          ..write('unit5: $unit5, ')
          ..write('numeric6: $numeric6, ')
          ..write('unit6: $unit6, ')
          ..write('numeric7: $numeric7, ')
          ..write('unit7: $unit7, ')
          ..write('numeric8: $numeric8, ')
          ..write('unit8: $unit8, ')
          ..write('numeric9: $numeric9, ')
          ..write('unit9: $unit9, ')
          ..write('numeric10: $numeric10, ')
          ..write('unit10: $unit10, ')
          ..write('childCount: $childCount, ')
          ..write('string1: $string1, ')
          ..write('string2: $string2, ')
          ..write('string3: $string3, ')
          ..write('tag1: $tag1, ')
          ..write('tag2: $tag2, ')
          ..write('tag3: $tag3, ')
          ..write('tag4: $tag4, ')
          ..write('tag5: $tag5, ')
          ..write('tag6: $tag6, ')
          ..write('tag7: $tag7, ')
          ..write('tag8: $tag8, ')
          ..write('tag9: $tag9, ')
          ..write('tag10: $tag10, ')
          ..write('metadataJson: $metadataJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    templateId,
    repetitiveLogId,
    parentLogId,
    installmentIndex,
    scheduledDate,
    name,
    numeric1,
    unit1,
    numeric2,
    unit2,
    numeric3,
    unit3,
    numeric4,
    unit4,
    numeric5,
    unit5,
    numeric6,
    unit6,
    numeric7,
    unit7,
    numeric8,
    unit8,
    numeric9,
    unit9,
    numeric10,
    unit10,
    childCount,
    string1,
    string2,
    string3,
    tag1,
    tag2,
    tag3,
    tag4,
    tag5,
    tag6,
    tag7,
    tag8,
    tag9,
    tag10,
    metadataJson,
    createdAt,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduledLog &&
          other.id == this.id &&
          other.templateId == this.templateId &&
          other.repetitiveLogId == this.repetitiveLogId &&
          other.parentLogId == this.parentLogId &&
          other.installmentIndex == this.installmentIndex &&
          other.scheduledDate == this.scheduledDate &&
          other.name == this.name &&
          other.numeric1 == this.numeric1 &&
          other.unit1 == this.unit1 &&
          other.numeric2 == this.numeric2 &&
          other.unit2 == this.unit2 &&
          other.numeric3 == this.numeric3 &&
          other.unit3 == this.unit3 &&
          other.numeric4 == this.numeric4 &&
          other.unit4 == this.unit4 &&
          other.numeric5 == this.numeric5 &&
          other.unit5 == this.unit5 &&
          other.numeric6 == this.numeric6 &&
          other.unit6 == this.unit6 &&
          other.numeric7 == this.numeric7 &&
          other.unit7 == this.unit7 &&
          other.numeric8 == this.numeric8 &&
          other.unit8 == this.unit8 &&
          other.numeric9 == this.numeric9 &&
          other.unit9 == this.unit9 &&
          other.numeric10 == this.numeric10 &&
          other.unit10 == this.unit10 &&
          other.childCount == this.childCount &&
          other.string1 == this.string1 &&
          other.string2 == this.string2 &&
          other.string3 == this.string3 &&
          other.tag1 == this.tag1 &&
          other.tag2 == this.tag2 &&
          other.tag3 == this.tag3 &&
          other.tag4 == this.tag4 &&
          other.tag5 == this.tag5 &&
          other.tag6 == this.tag6 &&
          other.tag7 == this.tag7 &&
          other.tag8 == this.tag8 &&
          other.tag9 == this.tag9 &&
          other.tag10 == this.tag10 &&
          other.metadataJson == this.metadataJson &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ScheduledLogsCompanion extends UpdateCompanion<ScheduledLog> {
  final Value<String> id;
  final Value<String> templateId;
  final Value<String?> repetitiveLogId;
  final Value<String?> parentLogId;
  final Value<int?> installmentIndex;
  final Value<DateTime> scheduledDate;
  final Value<String?> name;
  final Value<double?> numeric1;
  final Value<String?> unit1;
  final Value<double?> numeric2;
  final Value<String?> unit2;
  final Value<double?> numeric3;
  final Value<String?> unit3;
  final Value<double?> numeric4;
  final Value<String?> unit4;
  final Value<double?> numeric5;
  final Value<String?> unit5;
  final Value<double?> numeric6;
  final Value<String?> unit6;
  final Value<double?> numeric7;
  final Value<String?> unit7;
  final Value<double?> numeric8;
  final Value<String?> unit8;
  final Value<double?> numeric9;
  final Value<String?> unit9;
  final Value<double?> numeric10;
  final Value<String?> unit10;
  final Value<int?> childCount;
  final Value<String?> string1;
  final Value<String?> string2;
  final Value<String?> string3;
  final Value<String?> tag1;
  final Value<String?> tag2;
  final Value<String?> tag3;
  final Value<String?> tag4;
  final Value<String?> tag5;
  final Value<String?> tag6;
  final Value<String?> tag7;
  final Value<String?> tag8;
  final Value<String?> tag9;
  final Value<String?> tag10;
  final Value<String?> metadataJson;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ScheduledLogsCompanion({
    this.id = const Value.absent(),
    this.templateId = const Value.absent(),
    this.repetitiveLogId = const Value.absent(),
    this.parentLogId = const Value.absent(),
    this.installmentIndex = const Value.absent(),
    this.scheduledDate = const Value.absent(),
    this.name = const Value.absent(),
    this.numeric1 = const Value.absent(),
    this.unit1 = const Value.absent(),
    this.numeric2 = const Value.absent(),
    this.unit2 = const Value.absent(),
    this.numeric3 = const Value.absent(),
    this.unit3 = const Value.absent(),
    this.numeric4 = const Value.absent(),
    this.unit4 = const Value.absent(),
    this.numeric5 = const Value.absent(),
    this.unit5 = const Value.absent(),
    this.numeric6 = const Value.absent(),
    this.unit6 = const Value.absent(),
    this.numeric7 = const Value.absent(),
    this.unit7 = const Value.absent(),
    this.numeric8 = const Value.absent(),
    this.unit8 = const Value.absent(),
    this.numeric9 = const Value.absent(),
    this.unit9 = const Value.absent(),
    this.numeric10 = const Value.absent(),
    this.unit10 = const Value.absent(),
    this.childCount = const Value.absent(),
    this.string1 = const Value.absent(),
    this.string2 = const Value.absent(),
    this.string3 = const Value.absent(),
    this.tag1 = const Value.absent(),
    this.tag2 = const Value.absent(),
    this.tag3 = const Value.absent(),
    this.tag4 = const Value.absent(),
    this.tag5 = const Value.absent(),
    this.tag6 = const Value.absent(),
    this.tag7 = const Value.absent(),
    this.tag8 = const Value.absent(),
    this.tag9 = const Value.absent(),
    this.tag10 = const Value.absent(),
    this.metadataJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ScheduledLogsCompanion.insert({
    this.id = const Value.absent(),
    required String templateId,
    this.repetitiveLogId = const Value.absent(),
    this.parentLogId = const Value.absent(),
    this.installmentIndex = const Value.absent(),
    required DateTime scheduledDate,
    this.name = const Value.absent(),
    this.numeric1 = const Value.absent(),
    this.unit1 = const Value.absent(),
    this.numeric2 = const Value.absent(),
    this.unit2 = const Value.absent(),
    this.numeric3 = const Value.absent(),
    this.unit3 = const Value.absent(),
    this.numeric4 = const Value.absent(),
    this.unit4 = const Value.absent(),
    this.numeric5 = const Value.absent(),
    this.unit5 = const Value.absent(),
    this.numeric6 = const Value.absent(),
    this.unit6 = const Value.absent(),
    this.numeric7 = const Value.absent(),
    this.unit7 = const Value.absent(),
    this.numeric8 = const Value.absent(),
    this.unit8 = const Value.absent(),
    this.numeric9 = const Value.absent(),
    this.unit9 = const Value.absent(),
    this.numeric10 = const Value.absent(),
    this.unit10 = const Value.absent(),
    this.childCount = const Value.absent(),
    this.string1 = const Value.absent(),
    this.string2 = const Value.absent(),
    this.string3 = const Value.absent(),
    this.tag1 = const Value.absent(),
    this.tag2 = const Value.absent(),
    this.tag3 = const Value.absent(),
    this.tag4 = const Value.absent(),
    this.tag5 = const Value.absent(),
    this.tag6 = const Value.absent(),
    this.tag7 = const Value.absent(),
    this.tag8 = const Value.absent(),
    this.tag9 = const Value.absent(),
    this.tag10 = const Value.absent(),
    this.metadataJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : templateId = Value(templateId),
       scheduledDate = Value(scheduledDate);
  static Insertable<ScheduledLog> custom({
    Expression<String>? id,
    Expression<String>? templateId,
    Expression<String>? repetitiveLogId,
    Expression<String>? parentLogId,
    Expression<int>? installmentIndex,
    Expression<DateTime>? scheduledDate,
    Expression<String>? name,
    Expression<double>? numeric1,
    Expression<String>? unit1,
    Expression<double>? numeric2,
    Expression<String>? unit2,
    Expression<double>? numeric3,
    Expression<String>? unit3,
    Expression<double>? numeric4,
    Expression<String>? unit4,
    Expression<double>? numeric5,
    Expression<String>? unit5,
    Expression<double>? numeric6,
    Expression<String>? unit6,
    Expression<double>? numeric7,
    Expression<String>? unit7,
    Expression<double>? numeric8,
    Expression<String>? unit8,
    Expression<double>? numeric9,
    Expression<String>? unit9,
    Expression<double>? numeric10,
    Expression<String>? unit10,
    Expression<int>? childCount,
    Expression<String>? string1,
    Expression<String>? string2,
    Expression<String>? string3,
    Expression<String>? tag1,
    Expression<String>? tag2,
    Expression<String>? tag3,
    Expression<String>? tag4,
    Expression<String>? tag5,
    Expression<String>? tag6,
    Expression<String>? tag7,
    Expression<String>? tag8,
    Expression<String>? tag9,
    Expression<String>? tag10,
    Expression<String>? metadataJson,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (templateId != null) 'template_id': templateId,
      if (repetitiveLogId != null) 'repetitive_log_id': repetitiveLogId,
      if (parentLogId != null) 'parent_log_id': parentLogId,
      if (installmentIndex != null) 'installment_index': installmentIndex,
      if (scheduledDate != null) 'scheduled_date': scheduledDate,
      if (name != null) 'name': name,
      if (numeric1 != null) 'numeric1': numeric1,
      if (unit1 != null) 'unit1': unit1,
      if (numeric2 != null) 'numeric2': numeric2,
      if (unit2 != null) 'unit2': unit2,
      if (numeric3 != null) 'numeric3': numeric3,
      if (unit3 != null) 'unit3': unit3,
      if (numeric4 != null) 'numeric4': numeric4,
      if (unit4 != null) 'unit4': unit4,
      if (numeric5 != null) 'numeric5': numeric5,
      if (unit5 != null) 'unit5': unit5,
      if (numeric6 != null) 'numeric6': numeric6,
      if (unit6 != null) 'unit6': unit6,
      if (numeric7 != null) 'numeric7': numeric7,
      if (unit7 != null) 'unit7': unit7,
      if (numeric8 != null) 'numeric8': numeric8,
      if (unit8 != null) 'unit8': unit8,
      if (numeric9 != null) 'numeric9': numeric9,
      if (unit9 != null) 'unit9': unit9,
      if (numeric10 != null) 'numeric10': numeric10,
      if (unit10 != null) 'unit10': unit10,
      if (childCount != null) 'child_count': childCount,
      if (string1 != null) 'string1': string1,
      if (string2 != null) 'string2': string2,
      if (string3 != null) 'string3': string3,
      if (tag1 != null) 'tag1': tag1,
      if (tag2 != null) 'tag2': tag2,
      if (tag3 != null) 'tag3': tag3,
      if (tag4 != null) 'tag4': tag4,
      if (tag5 != null) 'tag5': tag5,
      if (tag6 != null) 'tag6': tag6,
      if (tag7 != null) 'tag7': tag7,
      if (tag8 != null) 'tag8': tag8,
      if (tag9 != null) 'tag9': tag9,
      if (tag10 != null) 'tag10': tag10,
      if (metadataJson != null) 'metadata_json': metadataJson,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ScheduledLogsCompanion copyWith({
    Value<String>? id,
    Value<String>? templateId,
    Value<String?>? repetitiveLogId,
    Value<String?>? parentLogId,
    Value<int?>? installmentIndex,
    Value<DateTime>? scheduledDate,
    Value<String?>? name,
    Value<double?>? numeric1,
    Value<String?>? unit1,
    Value<double?>? numeric2,
    Value<String?>? unit2,
    Value<double?>? numeric3,
    Value<String?>? unit3,
    Value<double?>? numeric4,
    Value<String?>? unit4,
    Value<double?>? numeric5,
    Value<String?>? unit5,
    Value<double?>? numeric6,
    Value<String?>? unit6,
    Value<double?>? numeric7,
    Value<String?>? unit7,
    Value<double?>? numeric8,
    Value<String?>? unit8,
    Value<double?>? numeric9,
    Value<String?>? unit9,
    Value<double?>? numeric10,
    Value<String?>? unit10,
    Value<int?>? childCount,
    Value<String?>? string1,
    Value<String?>? string2,
    Value<String?>? string3,
    Value<String?>? tag1,
    Value<String?>? tag2,
    Value<String?>? tag3,
    Value<String?>? tag4,
    Value<String?>? tag5,
    Value<String?>? tag6,
    Value<String?>? tag7,
    Value<String?>? tag8,
    Value<String?>? tag9,
    Value<String?>? tag10,
    Value<String?>? metadataJson,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ScheduledLogsCompanion(
      id: id ?? this.id,
      templateId: templateId ?? this.templateId,
      repetitiveLogId: repetitiveLogId ?? this.repetitiveLogId,
      parentLogId: parentLogId ?? this.parentLogId,
      installmentIndex: installmentIndex ?? this.installmentIndex,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      name: name ?? this.name,
      numeric1: numeric1 ?? this.numeric1,
      unit1: unit1 ?? this.unit1,
      numeric2: numeric2 ?? this.numeric2,
      unit2: unit2 ?? this.unit2,
      numeric3: numeric3 ?? this.numeric3,
      unit3: unit3 ?? this.unit3,
      numeric4: numeric4 ?? this.numeric4,
      unit4: unit4 ?? this.unit4,
      numeric5: numeric5 ?? this.numeric5,
      unit5: unit5 ?? this.unit5,
      numeric6: numeric6 ?? this.numeric6,
      unit6: unit6 ?? this.unit6,
      numeric7: numeric7 ?? this.numeric7,
      unit7: unit7 ?? this.unit7,
      numeric8: numeric8 ?? this.numeric8,
      unit8: unit8 ?? this.unit8,
      numeric9: numeric9 ?? this.numeric9,
      unit9: unit9 ?? this.unit9,
      numeric10: numeric10 ?? this.numeric10,
      unit10: unit10 ?? this.unit10,
      childCount: childCount ?? this.childCount,
      string1: string1 ?? this.string1,
      string2: string2 ?? this.string2,
      string3: string3 ?? this.string3,
      tag1: tag1 ?? this.tag1,
      tag2: tag2 ?? this.tag2,
      tag3: tag3 ?? this.tag3,
      tag4: tag4 ?? this.tag4,
      tag5: tag5 ?? this.tag5,
      tag6: tag6 ?? this.tag6,
      tag7: tag7 ?? this.tag7,
      tag8: tag8 ?? this.tag8,
      tag9: tag9 ?? this.tag9,
      tag10: tag10 ?? this.tag10,
      metadataJson: metadataJson ?? this.metadataJson,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (repetitiveLogId.present) {
      map['repetitive_log_id'] = Variable<String>(repetitiveLogId.value);
    }
    if (parentLogId.present) {
      map['parent_log_id'] = Variable<String>(parentLogId.value);
    }
    if (installmentIndex.present) {
      map['installment_index'] = Variable<int>(installmentIndex.value);
    }
    if (scheduledDate.present) {
      map['scheduled_date'] = Variable<DateTime>(scheduledDate.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (numeric1.present) {
      map['numeric1'] = Variable<double>(numeric1.value);
    }
    if (unit1.present) {
      map['unit1'] = Variable<String>(unit1.value);
    }
    if (numeric2.present) {
      map['numeric2'] = Variable<double>(numeric2.value);
    }
    if (unit2.present) {
      map['unit2'] = Variable<String>(unit2.value);
    }
    if (numeric3.present) {
      map['numeric3'] = Variable<double>(numeric3.value);
    }
    if (unit3.present) {
      map['unit3'] = Variable<String>(unit3.value);
    }
    if (numeric4.present) {
      map['numeric4'] = Variable<double>(numeric4.value);
    }
    if (unit4.present) {
      map['unit4'] = Variable<String>(unit4.value);
    }
    if (numeric5.present) {
      map['numeric5'] = Variable<double>(numeric5.value);
    }
    if (unit5.present) {
      map['unit5'] = Variable<String>(unit5.value);
    }
    if (numeric6.present) {
      map['numeric6'] = Variable<double>(numeric6.value);
    }
    if (unit6.present) {
      map['unit6'] = Variable<String>(unit6.value);
    }
    if (numeric7.present) {
      map['numeric7'] = Variable<double>(numeric7.value);
    }
    if (unit7.present) {
      map['unit7'] = Variable<String>(unit7.value);
    }
    if (numeric8.present) {
      map['numeric8'] = Variable<double>(numeric8.value);
    }
    if (unit8.present) {
      map['unit8'] = Variable<String>(unit8.value);
    }
    if (numeric9.present) {
      map['numeric9'] = Variable<double>(numeric9.value);
    }
    if (unit9.present) {
      map['unit9'] = Variable<String>(unit9.value);
    }
    if (numeric10.present) {
      map['numeric10'] = Variable<double>(numeric10.value);
    }
    if (unit10.present) {
      map['unit10'] = Variable<String>(unit10.value);
    }
    if (childCount.present) {
      map['child_count'] = Variable<int>(childCount.value);
    }
    if (string1.present) {
      map['string1'] = Variable<String>(string1.value);
    }
    if (string2.present) {
      map['string2'] = Variable<String>(string2.value);
    }
    if (string3.present) {
      map['string3'] = Variable<String>(string3.value);
    }
    if (tag1.present) {
      map['tag1'] = Variable<String>(tag1.value);
    }
    if (tag2.present) {
      map['tag2'] = Variable<String>(tag2.value);
    }
    if (tag3.present) {
      map['tag3'] = Variable<String>(tag3.value);
    }
    if (tag4.present) {
      map['tag4'] = Variable<String>(tag4.value);
    }
    if (tag5.present) {
      map['tag5'] = Variable<String>(tag5.value);
    }
    if (tag6.present) {
      map['tag6'] = Variable<String>(tag6.value);
    }
    if (tag7.present) {
      map['tag7'] = Variable<String>(tag7.value);
    }
    if (tag8.present) {
      map['tag8'] = Variable<String>(tag8.value);
    }
    if (tag9.present) {
      map['tag9'] = Variable<String>(tag9.value);
    }
    if (tag10.present) {
      map['tag10'] = Variable<String>(tag10.value);
    }
    if (metadataJson.present) {
      map['metadata_json'] = Variable<String>(metadataJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScheduledLogsCompanion(')
          ..write('id: $id, ')
          ..write('templateId: $templateId, ')
          ..write('repetitiveLogId: $repetitiveLogId, ')
          ..write('parentLogId: $parentLogId, ')
          ..write('installmentIndex: $installmentIndex, ')
          ..write('scheduledDate: $scheduledDate, ')
          ..write('name: $name, ')
          ..write('numeric1: $numeric1, ')
          ..write('unit1: $unit1, ')
          ..write('numeric2: $numeric2, ')
          ..write('unit2: $unit2, ')
          ..write('numeric3: $numeric3, ')
          ..write('unit3: $unit3, ')
          ..write('numeric4: $numeric4, ')
          ..write('unit4: $unit4, ')
          ..write('numeric5: $numeric5, ')
          ..write('unit5: $unit5, ')
          ..write('numeric6: $numeric6, ')
          ..write('unit6: $unit6, ')
          ..write('numeric7: $numeric7, ')
          ..write('unit7: $unit7, ')
          ..write('numeric8: $numeric8, ')
          ..write('unit8: $unit8, ')
          ..write('numeric9: $numeric9, ')
          ..write('unit9: $unit9, ')
          ..write('numeric10: $numeric10, ')
          ..write('unit10: $unit10, ')
          ..write('childCount: $childCount, ')
          ..write('string1: $string1, ')
          ..write('string2: $string2, ')
          ..write('string3: $string3, ')
          ..write('tag1: $tag1, ')
          ..write('tag2: $tag2, ')
          ..write('tag3: $tag3, ')
          ..write('tag4: $tag4, ')
          ..write('tag5: $tag5, ')
          ..write('tag6: $tag6, ')
          ..write('tag7: $tag7, ')
          ..write('tag8: $tag8, ')
          ..write('tag9: $tag9, ')
          ..write('tag10: $tag10, ')
          ..write('metadataJson: $metadataJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $TemplatesTable templates = $TemplatesTable(this);
  late final $LogsTable logs = $LogsTable(this);
  late final $TagsTable tags = $TagsTable(this);
  late final $LogRelationsTable logRelations = $LogRelationsTable(this);
  late final $RepetitiveLogsTable repetitiveLogs = $RepetitiveLogsTable(this);
  late final $ScheduledLogsTable scheduledLogs = $ScheduledLogsTable(this);
  late final Index idxTemplatesName = Index(
    'idx_templates_name',
    'CREATE INDEX idx_templates_name ON templates (name)',
  );
  late final Index idxLogsTemplateId = Index(
    'idx_logs_template_id',
    'CREATE INDEX idx_logs_template_id ON logs (template_id)',
  );
  late final Index idxLogsTime = Index(
    'idx_logs_time',
    'CREATE INDEX idx_logs_time ON logs (log_time)',
  );
  late final Index idxLogRelationsParent = Index(
    'idx_log_relations_parent',
    'CREATE INDEX idx_log_relations_parent ON log_relations (parent_log_id)',
  );
  late final Index idxLogRelationsChild = Index(
    'idx_log_relations_child',
    'CREATE INDEX idx_log_relations_child ON log_relations (child_log_id)',
  );
  late final Index idxRepetitiveLogsTemplate = Index(
    'idx_repetitive_logs_template',
    'CREATE INDEX idx_repetitive_logs_template ON repetitive_logs (template_id)',
  );
  late final Index idxRepetitiveLogsDue = Index(
    'idx_repetitive_logs_due',
    'CREATE INDEX idx_repetitive_logs_due ON repetitive_logs (next_due_date)',
  );
  late final Index idxScheduledLogsTemplate = Index(
    'idx_scheduled_logs_template',
    'CREATE INDEX idx_scheduled_logs_template ON scheduled_logs (template_id)',
  );
  late final Index idxScheduledLogsDate = Index(
    'idx_scheduled_logs_date',
    'CREATE INDEX idx_scheduled_logs_date ON scheduled_logs (scheduled_date)',
  );
  late final Index idxScheduledLogsRepetitive = Index(
    'idx_scheduled_logs_repetitive',
    'CREATE INDEX idx_scheduled_logs_repetitive ON scheduled_logs (repetitive_log_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    templates,
    logs,
    tags,
    logRelations,
    repetitiveLogs,
    scheduledLogs,
    idxTemplatesName,
    idxLogsTemplateId,
    idxLogsTime,
    idxLogRelationsParent,
    idxLogRelationsChild,
    idxRepetitiveLogsTemplate,
    idxRepetitiveLogsDue,
    idxScheduledLogsTemplate,
    idxScheduledLogsDate,
    idxScheduledLogsRepetitive,
  ];
}

typedef $$TemplatesTableCreateCompanionBuilder = TemplatesCompanion Function({
  Value<String> id,
  required String name,
  Value<String?> description,
  Value<String> templateType,
  Value<bool> allowsSelfGrouping,
  Value<String?> icon,
  Value<int?> colorSeed,
  Value<bool> isPinnedToDashboard,
  Value<String?> numeric1Label,
  Value<String?> numeric2Label,
  Value<String?> numeric3Label,
  Value<String?> numeric4Label,
  Value<String?> numeric5Label,
  Value<String?> numeric6Label,
  Value<String?> numeric7Label,
  Value<String?> numeric8Label,
  Value<String?> numeric9Label,
  Value<String?> numeric10Label,
  Value<String?> unit1Label,
  Value<String?> unit2Label,
  Value<String?> unit3Label,
  Value<String?> unit4Label,
  Value<String?> unit5Label,
  Value<String?> unit6Label,
  Value<String?> unit7Label,
  Value<String?> unit8Label,
  Value<String?> unit9Label,
  Value<String?> unit10Label,
  Value<String?> string1Label,
  Value<String?> string2Label,
  Value<String?> string3Label,
  Value<String?> fieldsConfigJson,
  Value<String?> displayFormat,
  Value<int> rowid,
});
typedef $$TemplatesTableUpdateCompanionBuilder = TemplatesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String?> description,
  Value<String> templateType,
  Value<bool> allowsSelfGrouping,
  Value<String?> icon,
  Value<int?> colorSeed,
  Value<bool> isPinnedToDashboard,
  Value<String?> numeric1Label,
  Value<String?> numeric2Label,
  Value<String?> numeric3Label,
  Value<String?> numeric4Label,
  Value<String?> numeric5Label,
  Value<String?> numeric6Label,
  Value<String?> numeric7Label,
  Value<String?> numeric8Label,
  Value<String?> numeric9Label,
  Value<String?> numeric10Label,
  Value<String?> unit1Label,
  Value<String?> unit2Label,
  Value<String?> unit3Label,
  Value<String?> unit4Label,
  Value<String?> unit5Label,
  Value<String?> unit6Label,
  Value<String?> unit7Label,
  Value<String?> unit8Label,
  Value<String?> unit9Label,
  Value<String?> unit10Label,
  Value<String?> string1Label,
  Value<String?> string2Label,
  Value<String?> string3Label,
  Value<String?> fieldsConfigJson,
  Value<String?> displayFormat,
  Value<int> rowid,
});

final class $$TemplatesTableReferences
    extends BaseReferences<_$AppDatabase, $TemplatesTable, Template> {
  $$TemplatesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$LogsTable, List<Log>> _logsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.logs,
    aliasName: 'templates__id__logs__template_id',
  );

  $$LogsTableProcessedTableManager get logsRefs {
    final manager = $$LogsTableTableManager(
      $_db,
      $_db.logs,
    ).filter((f) => f.templateId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_logsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TagsTable, List<Tag>> _tagsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.tags,
    aliasName: 'templates__id__tags__template_id',
  );

  $$TagsTableProcessedTableManager get tagsRefs {
    final manager = $$TagsTableTableManager(
      $_db,
      $_db.tags,
    ).filter((f) => f.templateId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_tagsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$RepetitiveLogsTable, List<RepetitiveLog>>
  _repetitiveLogsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.repetitiveLogs,
    aliasName: 'templates__id__repetitive_logs__template_id',
  );

  $$RepetitiveLogsTableProcessedTableManager get repetitiveLogsRefs {
    final manager = $$RepetitiveLogsTableTableManager(
      $_db,
      $_db.repetitiveLogs,
    ).filter((f) => f.templateId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_repetitiveLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ScheduledLogsTable, List<ScheduledLog>>
  _scheduledLogsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.scheduledLogs,
    aliasName: 'templates__id__scheduled_logs__template_id',
  );

  $$ScheduledLogsTableProcessedTableManager get scheduledLogsRefs {
    final manager = $$ScheduledLogsTableTableManager(
      $_db,
      $_db.scheduledLogs,
    ).filter((f) => f.templateId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_scheduledLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TemplatesTableFilterComposer
    extends Composer<_$AppDatabase, $TemplatesTable> {
  $$TemplatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateType => $composableBuilder(
    column: $table.templateType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get allowsSelfGrouping => $composableBuilder(
    column: $table.allowsSelfGrouping,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get colorSeed => $composableBuilder(
    column: $table.colorSeed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPinnedToDashboard => $composableBuilder(
    column: $table.isPinnedToDashboard,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get numeric1Label => $composableBuilder(
    column: $table.numeric1Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get numeric2Label => $composableBuilder(
    column: $table.numeric2Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get numeric3Label => $composableBuilder(
    column: $table.numeric3Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get numeric4Label => $composableBuilder(
    column: $table.numeric4Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get numeric5Label => $composableBuilder(
    column: $table.numeric5Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get numeric6Label => $composableBuilder(
    column: $table.numeric6Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get numeric7Label => $composableBuilder(
    column: $table.numeric7Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get numeric8Label => $composableBuilder(
    column: $table.numeric8Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get numeric9Label => $composableBuilder(
    column: $table.numeric9Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get numeric10Label => $composableBuilder(
    column: $table.numeric10Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit1Label => $composableBuilder(
    column: $table.unit1Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit2Label => $composableBuilder(
    column: $table.unit2Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit3Label => $composableBuilder(
    column: $table.unit3Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit4Label => $composableBuilder(
    column: $table.unit4Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit5Label => $composableBuilder(
    column: $table.unit5Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit6Label => $composableBuilder(
    column: $table.unit6Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit7Label => $composableBuilder(
    column: $table.unit7Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit8Label => $composableBuilder(
    column: $table.unit8Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit9Label => $composableBuilder(
    column: $table.unit9Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit10Label => $composableBuilder(
    column: $table.unit10Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get string1Label => $composableBuilder(
    column: $table.string1Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get string2Label => $composableBuilder(
    column: $table.string2Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get string3Label => $composableBuilder(
    column: $table.string3Label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fieldsConfigJson => $composableBuilder(
    column: $table.fieldsConfigJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayFormat => $composableBuilder(
    column: $table.displayFormat,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> logsRefs(
    Expression<bool> Function($$LogsTableFilterComposer f) f,
  ) {
    final $$LogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.logs,
      getReferencedColumn: (t) => t.templateId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LogsTableFilterComposer(
            $db: $db,
            $table: $db.logs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> tagsRefs(
    Expression<bool> Function($$TagsTableFilterComposer f) f,
  ) {
    final $$TagsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.templateId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagsTableFilterComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> repetitiveLogsRefs(
    Expression<bool> Function($$RepetitiveLogsTableFilterComposer f) f,
  ) {
    final $$RepetitiveLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.repetitiveLogs,
      getReferencedColumn: (t) => t.templateId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RepetitiveLogsTableFilterComposer(
            $db: $db,
            $table: $db.repetitiveLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> scheduledLogsRefs(
    Expression<bool> Function($$ScheduledLogsTableFilterComposer f) f,
  ) {
    final $$ScheduledLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.scheduledLogs,
      getReferencedColumn: (t) => t.templateId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduledLogsTableFilterComposer(
            $db: $db,
            $table: $db.scheduledLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TemplatesTableOrderingComposer
    extends Composer<_$AppDatabase, $TemplatesTable> {
  $$TemplatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateType => $composableBuilder(
    column: $table.templateType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get allowsSelfGrouping => $composableBuilder(
    column: $table.allowsSelfGrouping,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get colorSeed => $composableBuilder(
    column: $table.colorSeed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPinnedToDashboard => $composableBuilder(
    column: $table.isPinnedToDashboard,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get numeric1Label => $composableBuilder(
    column: $table.numeric1Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get numeric2Label => $composableBuilder(
    column: $table.numeric2Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get numeric3Label => $composableBuilder(
    column: $table.numeric3Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get numeric4Label => $composableBuilder(
    column: $table.numeric4Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get numeric5Label => $composableBuilder(
    column: $table.numeric5Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get numeric6Label => $composableBuilder(
    column: $table.numeric6Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get numeric7Label => $composableBuilder(
    column: $table.numeric7Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get numeric8Label => $composableBuilder(
    column: $table.numeric8Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get numeric9Label => $composableBuilder(
    column: $table.numeric9Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get numeric10Label => $composableBuilder(
    column: $table.numeric10Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit1Label => $composableBuilder(
    column: $table.unit1Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit2Label => $composableBuilder(
    column: $table.unit2Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit3Label => $composableBuilder(
    column: $table.unit3Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit4Label => $composableBuilder(
    column: $table.unit4Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit5Label => $composableBuilder(
    column: $table.unit5Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit6Label => $composableBuilder(
    column: $table.unit6Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit7Label => $composableBuilder(
    column: $table.unit7Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit8Label => $composableBuilder(
    column: $table.unit8Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit9Label => $composableBuilder(
    column: $table.unit9Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit10Label => $composableBuilder(
    column: $table.unit10Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get string1Label => $composableBuilder(
    column: $table.string1Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get string2Label => $composableBuilder(
    column: $table.string2Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get string3Label => $composableBuilder(
    column: $table.string3Label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fieldsConfigJson => $composableBuilder(
    column: $table.fieldsConfigJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayFormat => $composableBuilder(
    column: $table.displayFormat,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TemplatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $TemplatesTable> {
  $$TemplatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get templateType => $composableBuilder(
    column: $table.templateType,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get allowsSelfGrouping => $composableBuilder(
    column: $table.allowsSelfGrouping,
    builder: (column) => column,
  );

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<int> get colorSeed =>
      $composableBuilder(column: $table.colorSeed, builder: (column) => column);

  GeneratedColumn<bool> get isPinnedToDashboard => $composableBuilder(
    column: $table.isPinnedToDashboard,
    builder: (column) => column,
  );

  GeneratedColumn<String> get numeric1Label => $composableBuilder(
    column: $table.numeric1Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get numeric2Label => $composableBuilder(
    column: $table.numeric2Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get numeric3Label => $composableBuilder(
    column: $table.numeric3Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get numeric4Label => $composableBuilder(
    column: $table.numeric4Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get numeric5Label => $composableBuilder(
    column: $table.numeric5Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get numeric6Label => $composableBuilder(
    column: $table.numeric6Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get numeric7Label => $composableBuilder(
    column: $table.numeric7Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get numeric8Label => $composableBuilder(
    column: $table.numeric8Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get numeric9Label => $composableBuilder(
    column: $table.numeric9Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get numeric10Label => $composableBuilder(
    column: $table.numeric10Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unit1Label => $composableBuilder(
    column: $table.unit1Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unit2Label => $composableBuilder(
    column: $table.unit2Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unit3Label => $composableBuilder(
    column: $table.unit3Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unit4Label => $composableBuilder(
    column: $table.unit4Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unit5Label => $composableBuilder(
    column: $table.unit5Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unit6Label => $composableBuilder(
    column: $table.unit6Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unit7Label => $composableBuilder(
    column: $table.unit7Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unit8Label => $composableBuilder(
    column: $table.unit8Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unit9Label => $composableBuilder(
    column: $table.unit9Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unit10Label => $composableBuilder(
    column: $table.unit10Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get string1Label => $composableBuilder(
    column: $table.string1Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get string2Label => $composableBuilder(
    column: $table.string2Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get string3Label => $composableBuilder(
    column: $table.string3Label,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fieldsConfigJson => $composableBuilder(
    column: $table.fieldsConfigJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get displayFormat => $composableBuilder(
    column: $table.displayFormat,
    builder: (column) => column,
  );

  Expression<T> logsRefs<T extends Object>(
    Expression<T> Function($$LogsTableAnnotationComposer a) f,
  ) {
    final $$LogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.logs,
      getReferencedColumn: (t) => t.templateId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LogsTableAnnotationComposer(
            $db: $db,
            $table: $db.logs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> tagsRefs<T extends Object>(
    Expression<T> Function($$TagsTableAnnotationComposer a) f,
  ) {
    final $$TagsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.templateId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagsTableAnnotationComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> repetitiveLogsRefs<T extends Object>(
    Expression<T> Function($$RepetitiveLogsTableAnnotationComposer a) f,
  ) {
    final $$RepetitiveLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.repetitiveLogs,
      getReferencedColumn: (t) => t.templateId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RepetitiveLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.repetitiveLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> scheduledLogsRefs<T extends Object>(
    Expression<T> Function($$ScheduledLogsTableAnnotationComposer a) f,
  ) {
    final $$ScheduledLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.scheduledLogs,
      getReferencedColumn: (t) => t.templateId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduledLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.scheduledLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TemplatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TemplatesTable,
          Template,
          $$TemplatesTableFilterComposer,
          $$TemplatesTableOrderingComposer,
          $$TemplatesTableAnnotationComposer,
          $$TemplatesTableCreateCompanionBuilder,
          $$TemplatesTableUpdateCompanionBuilder,
          (Template, $$TemplatesTableReferences),
          Template,
          PrefetchHooks Function({
            bool logsRefs,
            bool tagsRefs,
            bool repetitiveLogsRefs,
            bool scheduledLogsRefs,
          })
        > {
  $$TemplatesTableTableManager(_$AppDatabase db, $TemplatesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TemplatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TemplatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TemplatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String> templateType = const Value.absent(),
                Value<bool> allowsSelfGrouping = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<int?> colorSeed = const Value.absent(),
                Value<bool> isPinnedToDashboard = const Value.absent(),
                Value<String?> numeric1Label = const Value.absent(),
                Value<String?> numeric2Label = const Value.absent(),
                Value<String?> numeric3Label = const Value.absent(),
                Value<String?> numeric4Label = const Value.absent(),
                Value<String?> numeric5Label = const Value.absent(),
                Value<String?> numeric6Label = const Value.absent(),
                Value<String?> numeric7Label = const Value.absent(),
                Value<String?> numeric8Label = const Value.absent(),
                Value<String?> numeric9Label = const Value.absent(),
                Value<String?> numeric10Label = const Value.absent(),
                Value<String?> unit1Label = const Value.absent(),
                Value<String?> unit2Label = const Value.absent(),
                Value<String?> unit3Label = const Value.absent(),
                Value<String?> unit4Label = const Value.absent(),
                Value<String?> unit5Label = const Value.absent(),
                Value<String?> unit6Label = const Value.absent(),
                Value<String?> unit7Label = const Value.absent(),
                Value<String?> unit8Label = const Value.absent(),
                Value<String?> unit9Label = const Value.absent(),
                Value<String?> unit10Label = const Value.absent(),
                Value<String?> string1Label = const Value.absent(),
                Value<String?> string2Label = const Value.absent(),
                Value<String?> string3Label = const Value.absent(),
                Value<String?> fieldsConfigJson = const Value.absent(),
                Value<String?> displayFormat = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TemplatesCompanion(
                id: id,
                name: name,
                description: description,
                templateType: templateType,
                allowsSelfGrouping: allowsSelfGrouping,
                icon: icon,
                colorSeed: colorSeed,
                isPinnedToDashboard: isPinnedToDashboard,
                numeric1Label: numeric1Label,
                numeric2Label: numeric2Label,
                numeric3Label: numeric3Label,
                numeric4Label: numeric4Label,
                numeric5Label: numeric5Label,
                numeric6Label: numeric6Label,
                numeric7Label: numeric7Label,
                numeric8Label: numeric8Label,
                numeric9Label: numeric9Label,
                numeric10Label: numeric10Label,
                unit1Label: unit1Label,
                unit2Label: unit2Label,
                unit3Label: unit3Label,
                unit4Label: unit4Label,
                unit5Label: unit5Label,
                unit6Label: unit6Label,
                unit7Label: unit7Label,
                unit8Label: unit8Label,
                unit9Label: unit9Label,
                unit10Label: unit10Label,
                string1Label: string1Label,
                string2Label: string2Label,
                string3Label: string3Label,
                fieldsConfigJson: fieldsConfigJson,
                displayFormat: displayFormat,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                required String name,
                Value<String?> description = const Value.absent(),
                Value<String> templateType = const Value.absent(),
                Value<bool> allowsSelfGrouping = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<int?> colorSeed = const Value.absent(),
                Value<bool> isPinnedToDashboard = const Value.absent(),
                Value<String?> numeric1Label = const Value.absent(),
                Value<String?> numeric2Label = const Value.absent(),
                Value<String?> numeric3Label = const Value.absent(),
                Value<String?> numeric4Label = const Value.absent(),
                Value<String?> numeric5Label = const Value.absent(),
                Value<String?> numeric6Label = const Value.absent(),
                Value<String?> numeric7Label = const Value.absent(),
                Value<String?> numeric8Label = const Value.absent(),
                Value<String?> numeric9Label = const Value.absent(),
                Value<String?> numeric10Label = const Value.absent(),
                Value<String?> unit1Label = const Value.absent(),
                Value<String?> unit2Label = const Value.absent(),
                Value<String?> unit3Label = const Value.absent(),
                Value<String?> unit4Label = const Value.absent(),
                Value<String?> unit5Label = const Value.absent(),
                Value<String?> unit6Label = const Value.absent(),
                Value<String?> unit7Label = const Value.absent(),
                Value<String?> unit8Label = const Value.absent(),
                Value<String?> unit9Label = const Value.absent(),
                Value<String?> unit10Label = const Value.absent(),
                Value<String?> string1Label = const Value.absent(),
                Value<String?> string2Label = const Value.absent(),
                Value<String?> string3Label = const Value.absent(),
                Value<String?> fieldsConfigJson = const Value.absent(),
                Value<String?> displayFormat = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TemplatesCompanion.insert(
                id: id,
                name: name,
                description: description,
                templateType: templateType,
                allowsSelfGrouping: allowsSelfGrouping,
                icon: icon,
                colorSeed: colorSeed,
                isPinnedToDashboard: isPinnedToDashboard,
                numeric1Label: numeric1Label,
                numeric2Label: numeric2Label,
                numeric3Label: numeric3Label,
                numeric4Label: numeric4Label,
                numeric5Label: numeric5Label,
                numeric6Label: numeric6Label,
                numeric7Label: numeric7Label,
                numeric8Label: numeric8Label,
                numeric9Label: numeric9Label,
                numeric10Label: numeric10Label,
                unit1Label: unit1Label,
                unit2Label: unit2Label,
                unit3Label: unit3Label,
                unit4Label: unit4Label,
                unit5Label: unit5Label,
                unit6Label: unit6Label,
                unit7Label: unit7Label,
                unit8Label: unit8Label,
                unit9Label: unit9Label,
                unit10Label: unit10Label,
                string1Label: string1Label,
                string2Label: string2Label,
                string3Label: string3Label,
                fieldsConfigJson: fieldsConfigJson,
                displayFormat: displayFormat,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TemplatesTable, Template>(table),
                  $$TemplatesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                logsRefs = false,
                tagsRefs = false,
                repetitiveLogsRefs = false,
                scheduledLogsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (logsRefs) db.logs,
                    if (tagsRefs) db.tags,
                    if (repetitiveLogsRefs) db.repetitiveLogs,
                    if (scheduledLogsRefs) db.scheduledLogs,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (logsRefs)
                        await $_getPrefetchedData<
                          Template,
                          $TemplatesTable,
                          Log
                        >(
                          currentTable: table,
                          referencedTable: $$TemplatesTableReferences
                              ._logsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TemplatesTableReferences(
                                db,
                                table,
                                p0,
                              ).logsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.templateId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (tagsRefs)
                        await $_getPrefetchedData<
                          Template,
                          $TemplatesTable,
                          Tag
                        >(
                          currentTable: table,
                          referencedTable: $$TemplatesTableReferences
                              ._tagsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TemplatesTableReferences(
                                db,
                                table,
                                p0,
                              ).tagsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.templateId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (repetitiveLogsRefs)
                        await $_getPrefetchedData<
                          Template,
                          $TemplatesTable,
                          RepetitiveLog
                        >(
                          currentTable: table,
                          referencedTable: $$TemplatesTableReferences
                              ._repetitiveLogsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TemplatesTableReferences(
                                db,
                                table,
                                p0,
                              ).repetitiveLogsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.templateId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (scheduledLogsRefs)
                        await $_getPrefetchedData<
                          Template,
                          $TemplatesTable,
                          ScheduledLog
                        >(
                          currentTable: table,
                          referencedTable: $$TemplatesTableReferences
                              ._scheduledLogsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TemplatesTableReferences(
                                db,
                                table,
                                p0,
                              ).scheduledLogsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.templateId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$TemplatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TemplatesTable,
      Template,
      $$TemplatesTableFilterComposer,
      $$TemplatesTableOrderingComposer,
      $$TemplatesTableAnnotationComposer,
      $$TemplatesTableCreateCompanionBuilder,
      $$TemplatesTableUpdateCompanionBuilder,
      (Template, $$TemplatesTableReferences),
      Template,
      PrefetchHooks Function({
        bool logsRefs,
        bool tagsRefs,
        bool repetitiveLogsRefs,
        bool scheduledLogsRefs,
      })
    >;
typedef $$LogsTableCreateCompanionBuilder = LogsCompanion Function({
  Value<String> id,
  required String templateId,
  Value<String?> parentLogId,
  Value<String?> repetitiveLogId,
  Value<int?> installmentIndex,
  required DateTime logTime,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<String?> tag1,
  Value<String?> tag2,
  Value<String?> tag3,
  Value<String?> tag4,
  Value<String?> tag5,
  Value<String?> tag6,
  Value<String?> tag7,
  Value<String?> tag8,
  Value<String?> tag9,
  Value<String?> tag10,
  Value<String?> name,
  Value<double?> numeric1,
  Value<String?> unit1,
  Value<double?> numeric2,
  Value<String?> unit2,
  Value<double?> numeric3,
  Value<String?> unit3,
  Value<double?> numeric4,
  Value<String?> unit4,
  Value<double?> numeric5,
  Value<String?> unit5,
  Value<double?> numeric6,
  Value<String?> unit6,
  Value<double?> numeric7,
  Value<String?> unit7,
  Value<double?> numeric8,
  Value<String?> unit8,
  Value<double?> numeric9,
  Value<String?> unit9,
  Value<double?> numeric10,
  Value<String?> unit10,
  Value<int?> childCount,
  Value<String?> string1,
  Value<String?> string2,
  Value<String?> string3,
  Value<String?> metadataJson,
  Value<int> rowid,
});
typedef $$LogsTableUpdateCompanionBuilder = LogsCompanion Function({
  Value<String> id,
  Value<String> templateId,
  Value<String?> parentLogId,
  Value<String?> repetitiveLogId,
  Value<int?> installmentIndex,
  Value<DateTime> logTime,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<String?> tag1,
  Value<String?> tag2,
  Value<String?> tag3,
  Value<String?> tag4,
  Value<String?> tag5,
  Value<String?> tag6,
  Value<String?> tag7,
  Value<String?> tag8,
  Value<String?> tag9,
  Value<String?> tag10,
  Value<String?> name,
  Value<double?> numeric1,
  Value<String?> unit1,
  Value<double?> numeric2,
  Value<String?> unit2,
  Value<double?> numeric3,
  Value<String?> unit3,
  Value<double?> numeric4,
  Value<String?> unit4,
  Value<double?> numeric5,
  Value<String?> unit5,
  Value<double?> numeric6,
  Value<String?> unit6,
  Value<double?> numeric7,
  Value<String?> unit7,
  Value<double?> numeric8,
  Value<String?> unit8,
  Value<double?> numeric9,
  Value<String?> unit9,
  Value<double?> numeric10,
  Value<String?> unit10,
  Value<int?> childCount,
  Value<String?> string1,
  Value<String?> string2,
  Value<String?> string3,
  Value<String?> metadataJson,
  Value<int> rowid,
});

final class $$LogsTableReferences
    extends BaseReferences<_$AppDatabase, $LogsTable, Log> {
  $$LogsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TemplatesTable _templateIdTable(_$AppDatabase db) =>
      db.templates.createAlias('logs__template_id__templates__id');

  $$TemplatesTableProcessedTableManager get templateId {
    final $_column = $_itemColumn<String>('template_id')!;

    final manager = $$TemplatesTableTableManager(
      $_db,
      $_db.templates,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_templateIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$LogRelationsTable, List<LogRelation>>
  _childRelationsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.logRelations,
    aliasName: 'logs__id__log_relations__parent_log_id',
  );

  $$LogRelationsTableProcessedTableManager get childRelations {
    final manager = $$LogRelationsTableTableManager(
      $_db,
      $_db.logRelations,
    ).filter((f) => f.parentLogId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_childRelationsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$LogRelationsTable, List<LogRelation>>
  _parentRelationsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.logRelations,
    aliasName: 'logs__id__log_relations__child_log_id',
  );

  $$LogRelationsTableProcessedTableManager get parentRelations {
    final manager = $$LogRelationsTableTableManager(
      $_db,
      $_db.logRelations,
    ).filter((f) => f.childLogId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_parentRelationsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$LogsTableFilterComposer extends Composer<_$AppDatabase, $LogsTable> {
  $$LogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentLogId => $composableBuilder(
    column: $table.parentLogId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get repetitiveLogId => $composableBuilder(
    column: $table.repetitiveLogId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get installmentIndex => $composableBuilder(
    column: $table.installmentIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get logTime => $composableBuilder(
    column: $table.logTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag1 => $composableBuilder(
    column: $table.tag1,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag2 => $composableBuilder(
    column: $table.tag2,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag3 => $composableBuilder(
    column: $table.tag3,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag4 => $composableBuilder(
    column: $table.tag4,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag5 => $composableBuilder(
    column: $table.tag5,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag6 => $composableBuilder(
    column: $table.tag6,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag7 => $composableBuilder(
    column: $table.tag7,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag8 => $composableBuilder(
    column: $table.tag8,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag9 => $composableBuilder(
    column: $table.tag9,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag10 => $composableBuilder(
    column: $table.tag10,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric1 => $composableBuilder(
    column: $table.numeric1,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit1 => $composableBuilder(
    column: $table.unit1,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric2 => $composableBuilder(
    column: $table.numeric2,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit2 => $composableBuilder(
    column: $table.unit2,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric3 => $composableBuilder(
    column: $table.numeric3,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit3 => $composableBuilder(
    column: $table.unit3,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric4 => $composableBuilder(
    column: $table.numeric4,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit4 => $composableBuilder(
    column: $table.unit4,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric5 => $composableBuilder(
    column: $table.numeric5,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit5 => $composableBuilder(
    column: $table.unit5,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric6 => $composableBuilder(
    column: $table.numeric6,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit6 => $composableBuilder(
    column: $table.unit6,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric7 => $composableBuilder(
    column: $table.numeric7,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit7 => $composableBuilder(
    column: $table.unit7,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric8 => $composableBuilder(
    column: $table.numeric8,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit8 => $composableBuilder(
    column: $table.unit8,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric9 => $composableBuilder(
    column: $table.numeric9,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit9 => $composableBuilder(
    column: $table.unit9,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric10 => $composableBuilder(
    column: $table.numeric10,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit10 => $composableBuilder(
    column: $table.unit10,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get childCount => $composableBuilder(
    column: $table.childCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get string1 => $composableBuilder(
    column: $table.string1,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get string2 => $composableBuilder(
    column: $table.string2,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get string3 => $composableBuilder(
    column: $table.string3,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => ColumnFilters(column),
  );

  $$TemplatesTableFilterComposer get templateId {
    final $$TemplatesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.templates,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TemplatesTableFilterComposer(
            $db: $db,
            $table: $db.templates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> childRelations(
    Expression<bool> Function($$LogRelationsTableFilterComposer f) f,
  ) {
    final $$LogRelationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.logRelations,
      getReferencedColumn: (t) => t.parentLogId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LogRelationsTableFilterComposer(
            $db: $db,
            $table: $db.logRelations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> parentRelations(
    Expression<bool> Function($$LogRelationsTableFilterComposer f) f,
  ) {
    final $$LogRelationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.logRelations,
      getReferencedColumn: (t) => t.childLogId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LogRelationsTableFilterComposer(
            $db: $db,
            $table: $db.logRelations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LogsTableOrderingComposer extends Composer<_$AppDatabase, $LogsTable> {
  $$LogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentLogId => $composableBuilder(
    column: $table.parentLogId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get repetitiveLogId => $composableBuilder(
    column: $table.repetitiveLogId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get installmentIndex => $composableBuilder(
    column: $table.installmentIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get logTime => $composableBuilder(
    column: $table.logTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag1 => $composableBuilder(
    column: $table.tag1,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag2 => $composableBuilder(
    column: $table.tag2,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag3 => $composableBuilder(
    column: $table.tag3,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag4 => $composableBuilder(
    column: $table.tag4,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag5 => $composableBuilder(
    column: $table.tag5,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag6 => $composableBuilder(
    column: $table.tag6,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag7 => $composableBuilder(
    column: $table.tag7,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag8 => $composableBuilder(
    column: $table.tag8,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag9 => $composableBuilder(
    column: $table.tag9,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag10 => $composableBuilder(
    column: $table.tag10,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric1 => $composableBuilder(
    column: $table.numeric1,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit1 => $composableBuilder(
    column: $table.unit1,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric2 => $composableBuilder(
    column: $table.numeric2,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit2 => $composableBuilder(
    column: $table.unit2,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric3 => $composableBuilder(
    column: $table.numeric3,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit3 => $composableBuilder(
    column: $table.unit3,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric4 => $composableBuilder(
    column: $table.numeric4,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit4 => $composableBuilder(
    column: $table.unit4,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric5 => $composableBuilder(
    column: $table.numeric5,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit5 => $composableBuilder(
    column: $table.unit5,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric6 => $composableBuilder(
    column: $table.numeric6,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit6 => $composableBuilder(
    column: $table.unit6,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric7 => $composableBuilder(
    column: $table.numeric7,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit7 => $composableBuilder(
    column: $table.unit7,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric8 => $composableBuilder(
    column: $table.numeric8,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit8 => $composableBuilder(
    column: $table.unit8,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric9 => $composableBuilder(
    column: $table.numeric9,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit9 => $composableBuilder(
    column: $table.unit9,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric10 => $composableBuilder(
    column: $table.numeric10,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit10 => $composableBuilder(
    column: $table.unit10,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get childCount => $composableBuilder(
    column: $table.childCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get string1 => $composableBuilder(
    column: $table.string1,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get string2 => $composableBuilder(
    column: $table.string2,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get string3 => $composableBuilder(
    column: $table.string3,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => ColumnOrderings(column),
  );

  $$TemplatesTableOrderingComposer get templateId {
    final $$TemplatesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.templates,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TemplatesTableOrderingComposer(
            $db: $db,
            $table: $db.templates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LogsTable> {
  $$LogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get parentLogId => $composableBuilder(
    column: $table.parentLogId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get repetitiveLogId => $composableBuilder(
    column: $table.repetitiveLogId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get installmentIndex => $composableBuilder(
    column: $table.installmentIndex,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get logTime =>
      $composableBuilder(column: $table.logTime, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get tag1 =>
      $composableBuilder(column: $table.tag1, builder: (column) => column);

  GeneratedColumn<String> get tag2 =>
      $composableBuilder(column: $table.tag2, builder: (column) => column);

  GeneratedColumn<String> get tag3 =>
      $composableBuilder(column: $table.tag3, builder: (column) => column);

  GeneratedColumn<String> get tag4 =>
      $composableBuilder(column: $table.tag4, builder: (column) => column);

  GeneratedColumn<String> get tag5 =>
      $composableBuilder(column: $table.tag5, builder: (column) => column);

  GeneratedColumn<String> get tag6 =>
      $composableBuilder(column: $table.tag6, builder: (column) => column);

  GeneratedColumn<String> get tag7 =>
      $composableBuilder(column: $table.tag7, builder: (column) => column);

  GeneratedColumn<String> get tag8 =>
      $composableBuilder(column: $table.tag8, builder: (column) => column);

  GeneratedColumn<String> get tag9 =>
      $composableBuilder(column: $table.tag9, builder: (column) => column);

  GeneratedColumn<String> get tag10 =>
      $composableBuilder(column: $table.tag10, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<double> get numeric1 =>
      $composableBuilder(column: $table.numeric1, builder: (column) => column);

  GeneratedColumn<String> get unit1 =>
      $composableBuilder(column: $table.unit1, builder: (column) => column);

  GeneratedColumn<double> get numeric2 =>
      $composableBuilder(column: $table.numeric2, builder: (column) => column);

  GeneratedColumn<String> get unit2 =>
      $composableBuilder(column: $table.unit2, builder: (column) => column);

  GeneratedColumn<double> get numeric3 =>
      $composableBuilder(column: $table.numeric3, builder: (column) => column);

  GeneratedColumn<String> get unit3 =>
      $composableBuilder(column: $table.unit3, builder: (column) => column);

  GeneratedColumn<double> get numeric4 =>
      $composableBuilder(column: $table.numeric4, builder: (column) => column);

  GeneratedColumn<String> get unit4 =>
      $composableBuilder(column: $table.unit4, builder: (column) => column);

  GeneratedColumn<double> get numeric5 =>
      $composableBuilder(column: $table.numeric5, builder: (column) => column);

  GeneratedColumn<String> get unit5 =>
      $composableBuilder(column: $table.unit5, builder: (column) => column);

  GeneratedColumn<double> get numeric6 =>
      $composableBuilder(column: $table.numeric6, builder: (column) => column);

  GeneratedColumn<String> get unit6 =>
      $composableBuilder(column: $table.unit6, builder: (column) => column);

  GeneratedColumn<double> get numeric7 =>
      $composableBuilder(column: $table.numeric7, builder: (column) => column);

  GeneratedColumn<String> get unit7 =>
      $composableBuilder(column: $table.unit7, builder: (column) => column);

  GeneratedColumn<double> get numeric8 =>
      $composableBuilder(column: $table.numeric8, builder: (column) => column);

  GeneratedColumn<String> get unit8 =>
      $composableBuilder(column: $table.unit8, builder: (column) => column);

  GeneratedColumn<double> get numeric9 =>
      $composableBuilder(column: $table.numeric9, builder: (column) => column);

  GeneratedColumn<String> get unit9 =>
      $composableBuilder(column: $table.unit9, builder: (column) => column);

  GeneratedColumn<double> get numeric10 =>
      $composableBuilder(column: $table.numeric10, builder: (column) => column);

  GeneratedColumn<String> get unit10 =>
      $composableBuilder(column: $table.unit10, builder: (column) => column);

  GeneratedColumn<int> get childCount => $composableBuilder(
    column: $table.childCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get string1 =>
      $composableBuilder(column: $table.string1, builder: (column) => column);

  GeneratedColumn<String> get string2 =>
      $composableBuilder(column: $table.string2, builder: (column) => column);

  GeneratedColumn<String> get string3 =>
      $composableBuilder(column: $table.string3, builder: (column) => column);

  GeneratedColumn<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => column,
  );

  $$TemplatesTableAnnotationComposer get templateId {
    final $$TemplatesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.templates,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TemplatesTableAnnotationComposer(
            $db: $db,
            $table: $db.templates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> childRelations<T extends Object>(
    Expression<T> Function($$LogRelationsTableAnnotationComposer a) f,
  ) {
    final $$LogRelationsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.logRelations,
      getReferencedColumn: (t) => t.parentLogId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LogRelationsTableAnnotationComposer(
            $db: $db,
            $table: $db.logRelations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> parentRelations<T extends Object>(
    Expression<T> Function($$LogRelationsTableAnnotationComposer a) f,
  ) {
    final $$LogRelationsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.logRelations,
      getReferencedColumn: (t) => t.childLogId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LogRelationsTableAnnotationComposer(
            $db: $db,
            $table: $db.logRelations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LogsTable,
          Log,
          $$LogsTableFilterComposer,
          $$LogsTableOrderingComposer,
          $$LogsTableAnnotationComposer,
          $$LogsTableCreateCompanionBuilder,
          $$LogsTableUpdateCompanionBuilder,
          (Log, $$LogsTableReferences),
          Log,
          PrefetchHooks Function({
            bool templateId,
            bool childRelations,
            bool parentRelations,
          })
        > {
  $$LogsTableTableManager(_$AppDatabase db, $LogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> templateId = const Value.absent(),
                Value<String?> parentLogId = const Value.absent(),
                Value<String?> repetitiveLogId = const Value.absent(),
                Value<int?> installmentIndex = const Value.absent(),
                Value<DateTime> logTime = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> tag1 = const Value.absent(),
                Value<String?> tag2 = const Value.absent(),
                Value<String?> tag3 = const Value.absent(),
                Value<String?> tag4 = const Value.absent(),
                Value<String?> tag5 = const Value.absent(),
                Value<String?> tag6 = const Value.absent(),
                Value<String?> tag7 = const Value.absent(),
                Value<String?> tag8 = const Value.absent(),
                Value<String?> tag9 = const Value.absent(),
                Value<String?> tag10 = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<double?> numeric1 = const Value.absent(),
                Value<String?> unit1 = const Value.absent(),
                Value<double?> numeric2 = const Value.absent(),
                Value<String?> unit2 = const Value.absent(),
                Value<double?> numeric3 = const Value.absent(),
                Value<String?> unit3 = const Value.absent(),
                Value<double?> numeric4 = const Value.absent(),
                Value<String?> unit4 = const Value.absent(),
                Value<double?> numeric5 = const Value.absent(),
                Value<String?> unit5 = const Value.absent(),
                Value<double?> numeric6 = const Value.absent(),
                Value<String?> unit6 = const Value.absent(),
                Value<double?> numeric7 = const Value.absent(),
                Value<String?> unit7 = const Value.absent(),
                Value<double?> numeric8 = const Value.absent(),
                Value<String?> unit8 = const Value.absent(),
                Value<double?> numeric9 = const Value.absent(),
                Value<String?> unit9 = const Value.absent(),
                Value<double?> numeric10 = const Value.absent(),
                Value<String?> unit10 = const Value.absent(),
                Value<int?> childCount = const Value.absent(),
                Value<String?> string1 = const Value.absent(),
                Value<String?> string2 = const Value.absent(),
                Value<String?> string3 = const Value.absent(),
                Value<String?> metadataJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LogsCompanion(
                id: id,
                templateId: templateId,
                parentLogId: parentLogId,
                repetitiveLogId: repetitiveLogId,
                installmentIndex: installmentIndex,
                logTime: logTime,
                createdAt: createdAt,
                updatedAt: updatedAt,
                tag1: tag1,
                tag2: tag2,
                tag3: tag3,
                tag4: tag4,
                tag5: tag5,
                tag6: tag6,
                tag7: tag7,
                tag8: tag8,
                tag9: tag9,
                tag10: tag10,
                name: name,
                numeric1: numeric1,
                unit1: unit1,
                numeric2: numeric2,
                unit2: unit2,
                numeric3: numeric3,
                unit3: unit3,
                numeric4: numeric4,
                unit4: unit4,
                numeric5: numeric5,
                unit5: unit5,
                numeric6: numeric6,
                unit6: unit6,
                numeric7: numeric7,
                unit7: unit7,
                numeric8: numeric8,
                unit8: unit8,
                numeric9: numeric9,
                unit9: unit9,
                numeric10: numeric10,
                unit10: unit10,
                childCount: childCount,
                string1: string1,
                string2: string2,
                string3: string3,
                metadataJson: metadataJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                required String templateId,
                Value<String?> parentLogId = const Value.absent(),
                Value<String?> repetitiveLogId = const Value.absent(),
                Value<int?> installmentIndex = const Value.absent(),
                required DateTime logTime,
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> tag1 = const Value.absent(),
                Value<String?> tag2 = const Value.absent(),
                Value<String?> tag3 = const Value.absent(),
                Value<String?> tag4 = const Value.absent(),
                Value<String?> tag5 = const Value.absent(),
                Value<String?> tag6 = const Value.absent(),
                Value<String?> tag7 = const Value.absent(),
                Value<String?> tag8 = const Value.absent(),
                Value<String?> tag9 = const Value.absent(),
                Value<String?> tag10 = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<double?> numeric1 = const Value.absent(),
                Value<String?> unit1 = const Value.absent(),
                Value<double?> numeric2 = const Value.absent(),
                Value<String?> unit2 = const Value.absent(),
                Value<double?> numeric3 = const Value.absent(),
                Value<String?> unit3 = const Value.absent(),
                Value<double?> numeric4 = const Value.absent(),
                Value<String?> unit4 = const Value.absent(),
                Value<double?> numeric5 = const Value.absent(),
                Value<String?> unit5 = const Value.absent(),
                Value<double?> numeric6 = const Value.absent(),
                Value<String?> unit6 = const Value.absent(),
                Value<double?> numeric7 = const Value.absent(),
                Value<String?> unit7 = const Value.absent(),
                Value<double?> numeric8 = const Value.absent(),
                Value<String?> unit8 = const Value.absent(),
                Value<double?> numeric9 = const Value.absent(),
                Value<String?> unit9 = const Value.absent(),
                Value<double?> numeric10 = const Value.absent(),
                Value<String?> unit10 = const Value.absent(),
                Value<int?> childCount = const Value.absent(),
                Value<String?> string1 = const Value.absent(),
                Value<String?> string2 = const Value.absent(),
                Value<String?> string3 = const Value.absent(),
                Value<String?> metadataJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LogsCompanion.insert(
                id: id,
                templateId: templateId,
                parentLogId: parentLogId,
                repetitiveLogId: repetitiveLogId,
                installmentIndex: installmentIndex,
                logTime: logTime,
                createdAt: createdAt,
                updatedAt: updatedAt,
                tag1: tag1,
                tag2: tag2,
                tag3: tag3,
                tag4: tag4,
                tag5: tag5,
                tag6: tag6,
                tag7: tag7,
                tag8: tag8,
                tag9: tag9,
                tag10: tag10,
                name: name,
                numeric1: numeric1,
                unit1: unit1,
                numeric2: numeric2,
                unit2: unit2,
                numeric3: numeric3,
                unit3: unit3,
                numeric4: numeric4,
                unit4: unit4,
                numeric5: numeric5,
                unit5: unit5,
                numeric6: numeric6,
                unit6: unit6,
                numeric7: numeric7,
                unit7: unit7,
                numeric8: numeric8,
                unit8: unit8,
                numeric9: numeric9,
                unit9: unit9,
                numeric10: numeric10,
                unit10: unit10,
                childCount: childCount,
                string1: string1,
                string2: string2,
                string3: string3,
                metadataJson: metadataJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LogsTable, Log>(table),
                  $$LogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                templateId = false,
                childRelations = false,
                parentRelations = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (childRelations) db.logRelations,
                    if (parentRelations) db.logRelations,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (templateId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.templateId,
                            referencedTable: $$LogsTableReferences
                                ._templateIdTable(db),
                            referencedColumn: $$LogsTableReferences
                                ._templateIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (childRelations)
                        await $_getPrefetchedData<Log, $LogsTable, LogRelation>(
                          currentTable: table,
                          referencedTable: $$LogsTableReferences
                              ._childRelationsTable(db),
                          managerFromTypedResult: (p0) => $$LogsTableReferences(
                            db,
                            table,
                            p0,
                          ).childRelations,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.parentLogId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (parentRelations)
                        await $_getPrefetchedData<Log, $LogsTable, LogRelation>(
                          currentTable: table,
                          referencedTable: $$LogsTableReferences
                              ._parentRelationsTable(db),
                          managerFromTypedResult: (p0) => $$LogsTableReferences(
                            db,
                            table,
                            p0,
                          ).parentRelations,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.childLogId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$LogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LogsTable,
      Log,
      $$LogsTableFilterComposer,
      $$LogsTableOrderingComposer,
      $$LogsTableAnnotationComposer,
      $$LogsTableCreateCompanionBuilder,
      $$LogsTableUpdateCompanionBuilder,
      (Log, $$LogsTableReferences),
      Log,
      PrefetchHooks Function({
        bool templateId,
        bool childRelations,
        bool parentRelations,
      })
    >;
typedef $$TagsTableCreateCompanionBuilder = TagsCompanion Function({
  Value<String> id,
  required String templateId,
  required String name,
  Value<String?> icon,
  Value<int?> colorSeed,
  Value<int> rowid,
});
typedef $$TagsTableUpdateCompanionBuilder = TagsCompanion Function({
  Value<String> id,
  Value<String> templateId,
  Value<String> name,
  Value<String?> icon,
  Value<int?> colorSeed,
  Value<int> rowid,
});

final class $$TagsTableReferences
    extends BaseReferences<_$AppDatabase, $TagsTable, Tag> {
  $$TagsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TemplatesTable _templateIdTable(_$AppDatabase db) =>
      db.templates.createAlias('tags__template_id__templates__id');

  $$TemplatesTableProcessedTableManager get templateId {
    final $_column = $_itemColumn<String>('template_id')!;

    final manager = $$TemplatesTableTableManager(
      $_db,
      $_db.templates,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_templateIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TagsTableFilterComposer extends Composer<_$AppDatabase, $TagsTable> {
  $$TagsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get colorSeed => $composableBuilder(
    column: $table.colorSeed,
    builder: (column) => ColumnFilters(column),
  );

  $$TemplatesTableFilterComposer get templateId {
    final $$TemplatesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.templates,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TemplatesTableFilterComposer(
            $db: $db,
            $table: $db.templates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TagsTableOrderingComposer extends Composer<_$AppDatabase, $TagsTable> {
  $$TagsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get colorSeed => $composableBuilder(
    column: $table.colorSeed,
    builder: (column) => ColumnOrderings(column),
  );

  $$TemplatesTableOrderingComposer get templateId {
    final $$TemplatesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.templates,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TemplatesTableOrderingComposer(
            $db: $db,
            $table: $db.templates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TagsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TagsTable> {
  $$TagsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<int> get colorSeed =>
      $composableBuilder(column: $table.colorSeed, builder: (column) => column);

  $$TemplatesTableAnnotationComposer get templateId {
    final $$TemplatesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.templates,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TemplatesTableAnnotationComposer(
            $db: $db,
            $table: $db.templates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TagsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TagsTable,
          Tag,
          $$TagsTableFilterComposer,
          $$TagsTableOrderingComposer,
          $$TagsTableAnnotationComposer,
          $$TagsTableCreateCompanionBuilder,
          $$TagsTableUpdateCompanionBuilder,
          (Tag, $$TagsTableReferences),
          Tag,
          PrefetchHooks Function({bool templateId})
        > {
  $$TagsTableTableManager(_$AppDatabase db, $TagsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TagsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TagsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TagsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> templateId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<int?> colorSeed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TagsCompanion(
                id: id,
                templateId: templateId,
                name: name,
                icon: icon,
                colorSeed: colorSeed,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                required String templateId,
                required String name,
                Value<String?> icon = const Value.absent(),
                Value<int?> colorSeed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TagsCompanion.insert(
                id: id,
                templateId: templateId,
                name: name,
                icon: icon,
                colorSeed: colorSeed,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TagsTable, Tag>(table),
                  $$TagsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({templateId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (templateId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.templateId,
                        referencedTable: $$TagsTableReferences._templateIdTable(
                          db,
                        ),
                        referencedColumn: $$TagsTableReferences
                            ._templateIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$TagsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TagsTable,
      Tag,
      $$TagsTableFilterComposer,
      $$TagsTableOrderingComposer,
      $$TagsTableAnnotationComposer,
      $$TagsTableCreateCompanionBuilder,
      $$TagsTableUpdateCompanionBuilder,
      (Tag, $$TagsTableReferences),
      Tag,
      PrefetchHooks Function({bool templateId})
    >;
typedef $$LogRelationsTableCreateCompanionBuilder =
    LogRelationsCompanion Function({
      Value<String> id,
      required String parentLogId,
      required String childLogId,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });
typedef $$LogRelationsTableUpdateCompanionBuilder =
    LogRelationsCompanion Function({
      Value<String> id,
      Value<String> parentLogId,
      Value<String> childLogId,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$LogRelationsTableReferences
    extends BaseReferences<_$AppDatabase, $LogRelationsTable, LogRelation> {
  $$LogRelationsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LogsTable _parentLogIdTable(_$AppDatabase db) =>
      db.logs.createAlias('log_relations__parent_log_id__logs__id');

  $$LogsTableProcessedTableManager get parentLogId {
    final $_column = $_itemColumn<String>('parent_log_id')!;

    final manager = $$LogsTableTableManager(
      $_db,
      $_db.logs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_parentLogIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $LogsTable _childLogIdTable(_$AppDatabase db) =>
      db.logs.createAlias('log_relations__child_log_id__logs__id');

  $$LogsTableProcessedTableManager get childLogId {
    final $_column = $_itemColumn<String>('child_log_id')!;

    final manager = $$LogsTableTableManager(
      $_db,
      $_db.logs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_childLogIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LogRelationsTableFilterComposer
    extends Composer<_$AppDatabase, $LogRelationsTable> {
  $$LogRelationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$LogsTableFilterComposer get parentLogId {
    final $$LogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentLogId,
      referencedTable: $db.logs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LogsTableFilterComposer(
            $db: $db,
            $table: $db.logs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LogsTableFilterComposer get childLogId {
    final $$LogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.childLogId,
      referencedTable: $db.logs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LogsTableFilterComposer(
            $db: $db,
            $table: $db.logs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LogRelationsTableOrderingComposer
    extends Composer<_$AppDatabase, $LogRelationsTable> {
  $$LogRelationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$LogsTableOrderingComposer get parentLogId {
    final $$LogsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentLogId,
      referencedTable: $db.logs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LogsTableOrderingComposer(
            $db: $db,
            $table: $db.logs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LogsTableOrderingComposer get childLogId {
    final $$LogsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.childLogId,
      referencedTable: $db.logs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LogsTableOrderingComposer(
            $db: $db,
            $table: $db.logs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LogRelationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LogRelationsTable> {
  $$LogRelationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$LogsTableAnnotationComposer get parentLogId {
    final $$LogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentLogId,
      referencedTable: $db.logs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LogsTableAnnotationComposer(
            $db: $db,
            $table: $db.logs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LogsTableAnnotationComposer get childLogId {
    final $$LogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.childLogId,
      referencedTable: $db.logs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LogsTableAnnotationComposer(
            $db: $db,
            $table: $db.logs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LogRelationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LogRelationsTable,
          LogRelation,
          $$LogRelationsTableFilterComposer,
          $$LogRelationsTableOrderingComposer,
          $$LogRelationsTableAnnotationComposer,
          $$LogRelationsTableCreateCompanionBuilder,
          $$LogRelationsTableUpdateCompanionBuilder,
          (LogRelation, $$LogRelationsTableReferences),
          LogRelation,
          PrefetchHooks Function({bool parentLogId, bool childLogId})
        > {
  $$LogRelationsTableTableManager(_$AppDatabase db, $LogRelationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LogRelationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LogRelationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LogRelationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> parentLogId = const Value.absent(),
                Value<String> childLogId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LogRelationsCompanion(
                id: id,
                parentLogId: parentLogId,
                childLogId: childLogId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                required String parentLogId,
                required String childLogId,
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LogRelationsCompanion.insert(
                id: id,
                parentLogId: parentLogId,
                childLogId: childLogId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LogRelationsTable, LogRelation>(table),
                  $$LogRelationsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({parentLogId = false, childLogId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (parentLogId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.parentLogId,
                        referencedTable: $$LogRelationsTableReferences
                            ._parentLogIdTable(db),
                        referencedColumn: $$LogRelationsTableReferences
                            ._parentLogIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (childLogId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.childLogId,
                        referencedTable: $$LogRelationsTableReferences
                            ._childLogIdTable(db),
                        referencedColumn: $$LogRelationsTableReferences
                            ._childLogIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LogRelationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LogRelationsTable,
      LogRelation,
      $$LogRelationsTableFilterComposer,
      $$LogRelationsTableOrderingComposer,
      $$LogRelationsTableAnnotationComposer,
      $$LogRelationsTableCreateCompanionBuilder,
      $$LogRelationsTableUpdateCompanionBuilder,
      (LogRelation, $$LogRelationsTableReferences),
      LogRelation,
      PrefetchHooks Function({bool parentLogId, bool childLogId})
    >;
typedef $$RepetitiveLogsTableCreateCompanionBuilder =
    RepetitiveLogsCompanion Function({
      Value<String> id,
      required String templateId,
      Value<String?> name,
      required String frequency,
      Value<int?> dayOfWeek,
      Value<int?> dayOfMonth,
      Value<int?> monthOfYear,
      Value<String?> scheduledTime,
      required DateTime startDate,
      Value<DateTime?> endDate,
      Value<int?> totalCount,
      Value<int> completedCount,
      required DateTime nextDueDate,
      Value<bool> isActive,
      Value<double?> numeric1,
      Value<double?> numeric2,
      Value<double?> numeric3,
      Value<double?> numeric4,
      Value<double?> numeric5,
      Value<double?> numeric6,
      Value<double?> numeric7,
      Value<double?> numeric8,
      Value<double?> numeric9,
      Value<double?> numeric10,
      Value<String?> string1,
      Value<String?> string2,
      Value<String?> string3,
      Value<String?> tag1,
      Value<String?> tag2,
      Value<String?> tag3,
      Value<String?> tag4,
      Value<String?> tag5,
      Value<String?> tag6,
      Value<String?> tag7,
      Value<String?> tag8,
      Value<String?> tag9,
      Value<String?> tag10,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$RepetitiveLogsTableUpdateCompanionBuilder =
    RepetitiveLogsCompanion Function({
      Value<String> id,
      Value<String> templateId,
      Value<String?> name,
      Value<String> frequency,
      Value<int?> dayOfWeek,
      Value<int?> dayOfMonth,
      Value<int?> monthOfYear,
      Value<String?> scheduledTime,
      Value<DateTime> startDate,
      Value<DateTime?> endDate,
      Value<int?> totalCount,
      Value<int> completedCount,
      Value<DateTime> nextDueDate,
      Value<bool> isActive,
      Value<double?> numeric1,
      Value<double?> numeric2,
      Value<double?> numeric3,
      Value<double?> numeric4,
      Value<double?> numeric5,
      Value<double?> numeric6,
      Value<double?> numeric7,
      Value<double?> numeric8,
      Value<double?> numeric9,
      Value<double?> numeric10,
      Value<String?> string1,
      Value<String?> string2,
      Value<String?> string3,
      Value<String?> tag1,
      Value<String?> tag2,
      Value<String?> tag3,
      Value<String?> tag4,
      Value<String?> tag5,
      Value<String?> tag6,
      Value<String?> tag7,
      Value<String?> tag8,
      Value<String?> tag9,
      Value<String?> tag10,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$RepetitiveLogsTableReferences
    extends BaseReferences<_$AppDatabase, $RepetitiveLogsTable, RepetitiveLog> {
  $$RepetitiveLogsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TemplatesTable _templateIdTable(_$AppDatabase db) =>
      db.templates.createAlias('repetitive_logs__template_id__templates__id');

  $$TemplatesTableProcessedTableManager get templateId {
    final $_column = $_itemColumn<String>('template_id')!;

    final manager = $$TemplatesTableTableManager(
      $_db,
      $_db.templates,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_templateIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$RepetitiveLogsTableFilterComposer
    extends Composer<_$AppDatabase, $RepetitiveLogsTable> {
  $$RepetitiveLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get frequency => $composableBuilder(
    column: $table.frequency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dayOfWeek => $composableBuilder(
    column: $table.dayOfWeek,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dayOfMonth => $composableBuilder(
    column: $table.dayOfMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get monthOfYear => $composableBuilder(
    column: $table.monthOfYear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scheduledTime => $composableBuilder(
    column: $table.scheduledTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endDate => $composableBuilder(
    column: $table.endDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalCount => $composableBuilder(
    column: $table.totalCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get completedCount => $composableBuilder(
    column: $table.completedCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextDueDate => $composableBuilder(
    column: $table.nextDueDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric1 => $composableBuilder(
    column: $table.numeric1,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric2 => $composableBuilder(
    column: $table.numeric2,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric3 => $composableBuilder(
    column: $table.numeric3,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric4 => $composableBuilder(
    column: $table.numeric4,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric5 => $composableBuilder(
    column: $table.numeric5,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric6 => $composableBuilder(
    column: $table.numeric6,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric7 => $composableBuilder(
    column: $table.numeric7,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric8 => $composableBuilder(
    column: $table.numeric8,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric9 => $composableBuilder(
    column: $table.numeric9,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric10 => $composableBuilder(
    column: $table.numeric10,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get string1 => $composableBuilder(
    column: $table.string1,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get string2 => $composableBuilder(
    column: $table.string2,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get string3 => $composableBuilder(
    column: $table.string3,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag1 => $composableBuilder(
    column: $table.tag1,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag2 => $composableBuilder(
    column: $table.tag2,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag3 => $composableBuilder(
    column: $table.tag3,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag4 => $composableBuilder(
    column: $table.tag4,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag5 => $composableBuilder(
    column: $table.tag5,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag6 => $composableBuilder(
    column: $table.tag6,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag7 => $composableBuilder(
    column: $table.tag7,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag8 => $composableBuilder(
    column: $table.tag8,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag9 => $composableBuilder(
    column: $table.tag9,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag10 => $composableBuilder(
    column: $table.tag10,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$TemplatesTableFilterComposer get templateId {
    final $$TemplatesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.templates,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TemplatesTableFilterComposer(
            $db: $db,
            $table: $db.templates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RepetitiveLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $RepetitiveLogsTable> {
  $$RepetitiveLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get frequency => $composableBuilder(
    column: $table.frequency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dayOfWeek => $composableBuilder(
    column: $table.dayOfWeek,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dayOfMonth => $composableBuilder(
    column: $table.dayOfMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get monthOfYear => $composableBuilder(
    column: $table.monthOfYear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scheduledTime => $composableBuilder(
    column: $table.scheduledTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endDate => $composableBuilder(
    column: $table.endDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalCount => $composableBuilder(
    column: $table.totalCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get completedCount => $composableBuilder(
    column: $table.completedCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextDueDate => $composableBuilder(
    column: $table.nextDueDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric1 => $composableBuilder(
    column: $table.numeric1,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric2 => $composableBuilder(
    column: $table.numeric2,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric3 => $composableBuilder(
    column: $table.numeric3,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric4 => $composableBuilder(
    column: $table.numeric4,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric5 => $composableBuilder(
    column: $table.numeric5,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric6 => $composableBuilder(
    column: $table.numeric6,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric7 => $composableBuilder(
    column: $table.numeric7,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric8 => $composableBuilder(
    column: $table.numeric8,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric9 => $composableBuilder(
    column: $table.numeric9,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric10 => $composableBuilder(
    column: $table.numeric10,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get string1 => $composableBuilder(
    column: $table.string1,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get string2 => $composableBuilder(
    column: $table.string2,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get string3 => $composableBuilder(
    column: $table.string3,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag1 => $composableBuilder(
    column: $table.tag1,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag2 => $composableBuilder(
    column: $table.tag2,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag3 => $composableBuilder(
    column: $table.tag3,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag4 => $composableBuilder(
    column: $table.tag4,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag5 => $composableBuilder(
    column: $table.tag5,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag6 => $composableBuilder(
    column: $table.tag6,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag7 => $composableBuilder(
    column: $table.tag7,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag8 => $composableBuilder(
    column: $table.tag8,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag9 => $composableBuilder(
    column: $table.tag9,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag10 => $composableBuilder(
    column: $table.tag10,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$TemplatesTableOrderingComposer get templateId {
    final $$TemplatesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.templates,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TemplatesTableOrderingComposer(
            $db: $db,
            $table: $db.templates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RepetitiveLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RepetitiveLogsTable> {
  $$RepetitiveLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get frequency =>
      $composableBuilder(column: $table.frequency, builder: (column) => column);

  GeneratedColumn<int> get dayOfWeek =>
      $composableBuilder(column: $table.dayOfWeek, builder: (column) => column);

  GeneratedColumn<int> get dayOfMonth => $composableBuilder(
    column: $table.dayOfMonth,
    builder: (column) => column,
  );

  GeneratedColumn<int> get monthOfYear => $composableBuilder(
    column: $table.monthOfYear,
    builder: (column) => column,
  );

  GeneratedColumn<String> get scheduledTime => $composableBuilder(
    column: $table.scheduledTime,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumn<DateTime> get endDate =>
      $composableBuilder(column: $table.endDate, builder: (column) => column);

  GeneratedColumn<int> get totalCount => $composableBuilder(
    column: $table.totalCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get completedCount => $composableBuilder(
    column: $table.completedCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get nextDueDate => $composableBuilder(
    column: $table.nextDueDate,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<double> get numeric1 =>
      $composableBuilder(column: $table.numeric1, builder: (column) => column);

  GeneratedColumn<double> get numeric2 =>
      $composableBuilder(column: $table.numeric2, builder: (column) => column);

  GeneratedColumn<double> get numeric3 =>
      $composableBuilder(column: $table.numeric3, builder: (column) => column);

  GeneratedColumn<double> get numeric4 =>
      $composableBuilder(column: $table.numeric4, builder: (column) => column);

  GeneratedColumn<double> get numeric5 =>
      $composableBuilder(column: $table.numeric5, builder: (column) => column);

  GeneratedColumn<double> get numeric6 =>
      $composableBuilder(column: $table.numeric6, builder: (column) => column);

  GeneratedColumn<double> get numeric7 =>
      $composableBuilder(column: $table.numeric7, builder: (column) => column);

  GeneratedColumn<double> get numeric8 =>
      $composableBuilder(column: $table.numeric8, builder: (column) => column);

  GeneratedColumn<double> get numeric9 =>
      $composableBuilder(column: $table.numeric9, builder: (column) => column);

  GeneratedColumn<double> get numeric10 =>
      $composableBuilder(column: $table.numeric10, builder: (column) => column);

  GeneratedColumn<String> get string1 =>
      $composableBuilder(column: $table.string1, builder: (column) => column);

  GeneratedColumn<String> get string2 =>
      $composableBuilder(column: $table.string2, builder: (column) => column);

  GeneratedColumn<String> get string3 =>
      $composableBuilder(column: $table.string3, builder: (column) => column);

  GeneratedColumn<String> get tag1 =>
      $composableBuilder(column: $table.tag1, builder: (column) => column);

  GeneratedColumn<String> get tag2 =>
      $composableBuilder(column: $table.tag2, builder: (column) => column);

  GeneratedColumn<String> get tag3 =>
      $composableBuilder(column: $table.tag3, builder: (column) => column);

  GeneratedColumn<String> get tag4 =>
      $composableBuilder(column: $table.tag4, builder: (column) => column);

  GeneratedColumn<String> get tag5 =>
      $composableBuilder(column: $table.tag5, builder: (column) => column);

  GeneratedColumn<String> get tag6 =>
      $composableBuilder(column: $table.tag6, builder: (column) => column);

  GeneratedColumn<String> get tag7 =>
      $composableBuilder(column: $table.tag7, builder: (column) => column);

  GeneratedColumn<String> get tag8 =>
      $composableBuilder(column: $table.tag8, builder: (column) => column);

  GeneratedColumn<String> get tag9 =>
      $composableBuilder(column: $table.tag9, builder: (column) => column);

  GeneratedColumn<String> get tag10 =>
      $composableBuilder(column: $table.tag10, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$TemplatesTableAnnotationComposer get templateId {
    final $$TemplatesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.templates,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TemplatesTableAnnotationComposer(
            $db: $db,
            $table: $db.templates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RepetitiveLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RepetitiveLogsTable,
          RepetitiveLog,
          $$RepetitiveLogsTableFilterComposer,
          $$RepetitiveLogsTableOrderingComposer,
          $$RepetitiveLogsTableAnnotationComposer,
          $$RepetitiveLogsTableCreateCompanionBuilder,
          $$RepetitiveLogsTableUpdateCompanionBuilder,
          (RepetitiveLog, $$RepetitiveLogsTableReferences),
          RepetitiveLog,
          PrefetchHooks Function({bool templateId})
        > {
  $$RepetitiveLogsTableTableManager(
    _$AppDatabase db,
    $RepetitiveLogsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RepetitiveLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RepetitiveLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RepetitiveLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> templateId = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<String> frequency = const Value.absent(),
                Value<int?> dayOfWeek = const Value.absent(),
                Value<int?> dayOfMonth = const Value.absent(),
                Value<int?> monthOfYear = const Value.absent(),
                Value<String?> scheduledTime = const Value.absent(),
                Value<DateTime> startDate = const Value.absent(),
                Value<DateTime?> endDate = const Value.absent(),
                Value<int?> totalCount = const Value.absent(),
                Value<int> completedCount = const Value.absent(),
                Value<DateTime> nextDueDate = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<double?> numeric1 = const Value.absent(),
                Value<double?> numeric2 = const Value.absent(),
                Value<double?> numeric3 = const Value.absent(),
                Value<double?> numeric4 = const Value.absent(),
                Value<double?> numeric5 = const Value.absent(),
                Value<double?> numeric6 = const Value.absent(),
                Value<double?> numeric7 = const Value.absent(),
                Value<double?> numeric8 = const Value.absent(),
                Value<double?> numeric9 = const Value.absent(),
                Value<double?> numeric10 = const Value.absent(),
                Value<String?> string1 = const Value.absent(),
                Value<String?> string2 = const Value.absent(),
                Value<String?> string3 = const Value.absent(),
                Value<String?> tag1 = const Value.absent(),
                Value<String?> tag2 = const Value.absent(),
                Value<String?> tag3 = const Value.absent(),
                Value<String?> tag4 = const Value.absent(),
                Value<String?> tag5 = const Value.absent(),
                Value<String?> tag6 = const Value.absent(),
                Value<String?> tag7 = const Value.absent(),
                Value<String?> tag8 = const Value.absent(),
                Value<String?> tag9 = const Value.absent(),
                Value<String?> tag10 = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RepetitiveLogsCompanion(
                id: id,
                templateId: templateId,
                name: name,
                frequency: frequency,
                dayOfWeek: dayOfWeek,
                dayOfMonth: dayOfMonth,
                monthOfYear: monthOfYear,
                scheduledTime: scheduledTime,
                startDate: startDate,
                endDate: endDate,
                totalCount: totalCount,
                completedCount: completedCount,
                nextDueDate: nextDueDate,
                isActive: isActive,
                numeric1: numeric1,
                numeric2: numeric2,
                numeric3: numeric3,
                numeric4: numeric4,
                numeric5: numeric5,
                numeric6: numeric6,
                numeric7: numeric7,
                numeric8: numeric8,
                numeric9: numeric9,
                numeric10: numeric10,
                string1: string1,
                string2: string2,
                string3: string3,
                tag1: tag1,
                tag2: tag2,
                tag3: tag3,
                tag4: tag4,
                tag5: tag5,
                tag6: tag6,
                tag7: tag7,
                tag8: tag8,
                tag9: tag9,
                tag10: tag10,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                required String templateId,
                Value<String?> name = const Value.absent(),
                required String frequency,
                Value<int?> dayOfWeek = const Value.absent(),
                Value<int?> dayOfMonth = const Value.absent(),
                Value<int?> monthOfYear = const Value.absent(),
                Value<String?> scheduledTime = const Value.absent(),
                required DateTime startDate,
                Value<DateTime?> endDate = const Value.absent(),
                Value<int?> totalCount = const Value.absent(),
                Value<int> completedCount = const Value.absent(),
                required DateTime nextDueDate,
                Value<bool> isActive = const Value.absent(),
                Value<double?> numeric1 = const Value.absent(),
                Value<double?> numeric2 = const Value.absent(),
                Value<double?> numeric3 = const Value.absent(),
                Value<double?> numeric4 = const Value.absent(),
                Value<double?> numeric5 = const Value.absent(),
                Value<double?> numeric6 = const Value.absent(),
                Value<double?> numeric7 = const Value.absent(),
                Value<double?> numeric8 = const Value.absent(),
                Value<double?> numeric9 = const Value.absent(),
                Value<double?> numeric10 = const Value.absent(),
                Value<String?> string1 = const Value.absent(),
                Value<String?> string2 = const Value.absent(),
                Value<String?> string3 = const Value.absent(),
                Value<String?> tag1 = const Value.absent(),
                Value<String?> tag2 = const Value.absent(),
                Value<String?> tag3 = const Value.absent(),
                Value<String?> tag4 = const Value.absent(),
                Value<String?> tag5 = const Value.absent(),
                Value<String?> tag6 = const Value.absent(),
                Value<String?> tag7 = const Value.absent(),
                Value<String?> tag8 = const Value.absent(),
                Value<String?> tag9 = const Value.absent(),
                Value<String?> tag10 = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RepetitiveLogsCompanion.insert(
                id: id,
                templateId: templateId,
                name: name,
                frequency: frequency,
                dayOfWeek: dayOfWeek,
                dayOfMonth: dayOfMonth,
                monthOfYear: monthOfYear,
                scheduledTime: scheduledTime,
                startDate: startDate,
                endDate: endDate,
                totalCount: totalCount,
                completedCount: completedCount,
                nextDueDate: nextDueDate,
                isActive: isActive,
                numeric1: numeric1,
                numeric2: numeric2,
                numeric3: numeric3,
                numeric4: numeric4,
                numeric5: numeric5,
                numeric6: numeric6,
                numeric7: numeric7,
                numeric8: numeric8,
                numeric9: numeric9,
                numeric10: numeric10,
                string1: string1,
                string2: string2,
                string3: string3,
                tag1: tag1,
                tag2: tag2,
                tag3: tag3,
                tag4: tag4,
                tag5: tag5,
                tag6: tag6,
                tag7: tag7,
                tag8: tag8,
                tag9: tag9,
                tag10: tag10,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RepetitiveLogsTable, RepetitiveLog>(table),
                  $$RepetitiveLogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({templateId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (templateId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.templateId,
                        referencedTable: $$RepetitiveLogsTableReferences
                            ._templateIdTable(db),
                        referencedColumn: $$RepetitiveLogsTableReferences
                            ._templateIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$RepetitiveLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RepetitiveLogsTable,
      RepetitiveLog,
      $$RepetitiveLogsTableFilterComposer,
      $$RepetitiveLogsTableOrderingComposer,
      $$RepetitiveLogsTableAnnotationComposer,
      $$RepetitiveLogsTableCreateCompanionBuilder,
      $$RepetitiveLogsTableUpdateCompanionBuilder,
      (RepetitiveLog, $$RepetitiveLogsTableReferences),
      RepetitiveLog,
      PrefetchHooks Function({bool templateId})
    >;
typedef $$ScheduledLogsTableCreateCompanionBuilder =
    ScheduledLogsCompanion Function({
      Value<String> id,
      required String templateId,
      Value<String?> repetitiveLogId,
      Value<String?> parentLogId,
      Value<int?> installmentIndex,
      required DateTime scheduledDate,
      Value<String?> name,
      Value<double?> numeric1,
      Value<String?> unit1,
      Value<double?> numeric2,
      Value<String?> unit2,
      Value<double?> numeric3,
      Value<String?> unit3,
      Value<double?> numeric4,
      Value<String?> unit4,
      Value<double?> numeric5,
      Value<String?> unit5,
      Value<double?> numeric6,
      Value<String?> unit6,
      Value<double?> numeric7,
      Value<String?> unit7,
      Value<double?> numeric8,
      Value<String?> unit8,
      Value<double?> numeric9,
      Value<String?> unit9,
      Value<double?> numeric10,
      Value<String?> unit10,
      Value<int?> childCount,
      Value<String?> string1,
      Value<String?> string2,
      Value<String?> string3,
      Value<String?> tag1,
      Value<String?> tag2,
      Value<String?> tag3,
      Value<String?> tag4,
      Value<String?> tag5,
      Value<String?> tag6,
      Value<String?> tag7,
      Value<String?> tag8,
      Value<String?> tag9,
      Value<String?> tag10,
      Value<String?> metadataJson,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$ScheduledLogsTableUpdateCompanionBuilder =
    ScheduledLogsCompanion Function({
      Value<String> id,
      Value<String> templateId,
      Value<String?> repetitiveLogId,
      Value<String?> parentLogId,
      Value<int?> installmentIndex,
      Value<DateTime> scheduledDate,
      Value<String?> name,
      Value<double?> numeric1,
      Value<String?> unit1,
      Value<double?> numeric2,
      Value<String?> unit2,
      Value<double?> numeric3,
      Value<String?> unit3,
      Value<double?> numeric4,
      Value<String?> unit4,
      Value<double?> numeric5,
      Value<String?> unit5,
      Value<double?> numeric6,
      Value<String?> unit6,
      Value<double?> numeric7,
      Value<String?> unit7,
      Value<double?> numeric8,
      Value<String?> unit8,
      Value<double?> numeric9,
      Value<String?> unit9,
      Value<double?> numeric10,
      Value<String?> unit10,
      Value<int?> childCount,
      Value<String?> string1,
      Value<String?> string2,
      Value<String?> string3,
      Value<String?> tag1,
      Value<String?> tag2,
      Value<String?> tag3,
      Value<String?> tag4,
      Value<String?> tag5,
      Value<String?> tag6,
      Value<String?> tag7,
      Value<String?> tag8,
      Value<String?> tag9,
      Value<String?> tag10,
      Value<String?> metadataJson,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$ScheduledLogsTableReferences
    extends BaseReferences<_$AppDatabase, $ScheduledLogsTable, ScheduledLog> {
  $$ScheduledLogsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TemplatesTable _templateIdTable(_$AppDatabase db) =>
      db.templates.createAlias('scheduled_logs__template_id__templates__id');

  $$TemplatesTableProcessedTableManager get templateId {
    final $_column = $_itemColumn<String>('template_id')!;

    final manager = $$TemplatesTableTableManager(
      $_db,
      $_db.templates,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_templateIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ScheduledLogsTableFilterComposer
    extends Composer<_$AppDatabase, $ScheduledLogsTable> {
  $$ScheduledLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get repetitiveLogId => $composableBuilder(
    column: $table.repetitiveLogId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentLogId => $composableBuilder(
    column: $table.parentLogId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get installmentIndex => $composableBuilder(
    column: $table.installmentIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get scheduledDate => $composableBuilder(
    column: $table.scheduledDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric1 => $composableBuilder(
    column: $table.numeric1,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit1 => $composableBuilder(
    column: $table.unit1,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric2 => $composableBuilder(
    column: $table.numeric2,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit2 => $composableBuilder(
    column: $table.unit2,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric3 => $composableBuilder(
    column: $table.numeric3,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit3 => $composableBuilder(
    column: $table.unit3,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric4 => $composableBuilder(
    column: $table.numeric4,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit4 => $composableBuilder(
    column: $table.unit4,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric5 => $composableBuilder(
    column: $table.numeric5,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit5 => $composableBuilder(
    column: $table.unit5,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric6 => $composableBuilder(
    column: $table.numeric6,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit6 => $composableBuilder(
    column: $table.unit6,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric7 => $composableBuilder(
    column: $table.numeric7,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit7 => $composableBuilder(
    column: $table.unit7,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric8 => $composableBuilder(
    column: $table.numeric8,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit8 => $composableBuilder(
    column: $table.unit8,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric9 => $composableBuilder(
    column: $table.numeric9,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit9 => $composableBuilder(
    column: $table.unit9,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get numeric10 => $composableBuilder(
    column: $table.numeric10,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit10 => $composableBuilder(
    column: $table.unit10,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get childCount => $composableBuilder(
    column: $table.childCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get string1 => $composableBuilder(
    column: $table.string1,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get string2 => $composableBuilder(
    column: $table.string2,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get string3 => $composableBuilder(
    column: $table.string3,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag1 => $composableBuilder(
    column: $table.tag1,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag2 => $composableBuilder(
    column: $table.tag2,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag3 => $composableBuilder(
    column: $table.tag3,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag4 => $composableBuilder(
    column: $table.tag4,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag5 => $composableBuilder(
    column: $table.tag5,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag6 => $composableBuilder(
    column: $table.tag6,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag7 => $composableBuilder(
    column: $table.tag7,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag8 => $composableBuilder(
    column: $table.tag8,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag9 => $composableBuilder(
    column: $table.tag9,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag10 => $composableBuilder(
    column: $table.tag10,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$TemplatesTableFilterComposer get templateId {
    final $$TemplatesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.templates,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TemplatesTableFilterComposer(
            $db: $db,
            $table: $db.templates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScheduledLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $ScheduledLogsTable> {
  $$ScheduledLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get repetitiveLogId => $composableBuilder(
    column: $table.repetitiveLogId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentLogId => $composableBuilder(
    column: $table.parentLogId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get installmentIndex => $composableBuilder(
    column: $table.installmentIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get scheduledDate => $composableBuilder(
    column: $table.scheduledDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric1 => $composableBuilder(
    column: $table.numeric1,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit1 => $composableBuilder(
    column: $table.unit1,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric2 => $composableBuilder(
    column: $table.numeric2,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit2 => $composableBuilder(
    column: $table.unit2,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric3 => $composableBuilder(
    column: $table.numeric3,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit3 => $composableBuilder(
    column: $table.unit3,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric4 => $composableBuilder(
    column: $table.numeric4,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit4 => $composableBuilder(
    column: $table.unit4,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric5 => $composableBuilder(
    column: $table.numeric5,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit5 => $composableBuilder(
    column: $table.unit5,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric6 => $composableBuilder(
    column: $table.numeric6,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit6 => $composableBuilder(
    column: $table.unit6,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric7 => $composableBuilder(
    column: $table.numeric7,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit7 => $composableBuilder(
    column: $table.unit7,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric8 => $composableBuilder(
    column: $table.numeric8,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit8 => $composableBuilder(
    column: $table.unit8,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric9 => $composableBuilder(
    column: $table.numeric9,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit9 => $composableBuilder(
    column: $table.unit9,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get numeric10 => $composableBuilder(
    column: $table.numeric10,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit10 => $composableBuilder(
    column: $table.unit10,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get childCount => $composableBuilder(
    column: $table.childCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get string1 => $composableBuilder(
    column: $table.string1,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get string2 => $composableBuilder(
    column: $table.string2,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get string3 => $composableBuilder(
    column: $table.string3,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag1 => $composableBuilder(
    column: $table.tag1,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag2 => $composableBuilder(
    column: $table.tag2,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag3 => $composableBuilder(
    column: $table.tag3,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag4 => $composableBuilder(
    column: $table.tag4,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag5 => $composableBuilder(
    column: $table.tag5,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag6 => $composableBuilder(
    column: $table.tag6,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag7 => $composableBuilder(
    column: $table.tag7,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag8 => $composableBuilder(
    column: $table.tag8,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag9 => $composableBuilder(
    column: $table.tag9,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag10 => $composableBuilder(
    column: $table.tag10,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$TemplatesTableOrderingComposer get templateId {
    final $$TemplatesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.templates,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TemplatesTableOrderingComposer(
            $db: $db,
            $table: $db.templates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScheduledLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ScheduledLogsTable> {
  $$ScheduledLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get repetitiveLogId => $composableBuilder(
    column: $table.repetitiveLogId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get parentLogId => $composableBuilder(
    column: $table.parentLogId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get installmentIndex => $composableBuilder(
    column: $table.installmentIndex,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get scheduledDate => $composableBuilder(
    column: $table.scheduledDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<double> get numeric1 =>
      $composableBuilder(column: $table.numeric1, builder: (column) => column);

  GeneratedColumn<String> get unit1 =>
      $composableBuilder(column: $table.unit1, builder: (column) => column);

  GeneratedColumn<double> get numeric2 =>
      $composableBuilder(column: $table.numeric2, builder: (column) => column);

  GeneratedColumn<String> get unit2 =>
      $composableBuilder(column: $table.unit2, builder: (column) => column);

  GeneratedColumn<double> get numeric3 =>
      $composableBuilder(column: $table.numeric3, builder: (column) => column);

  GeneratedColumn<String> get unit3 =>
      $composableBuilder(column: $table.unit3, builder: (column) => column);

  GeneratedColumn<double> get numeric4 =>
      $composableBuilder(column: $table.numeric4, builder: (column) => column);

  GeneratedColumn<String> get unit4 =>
      $composableBuilder(column: $table.unit4, builder: (column) => column);

  GeneratedColumn<double> get numeric5 =>
      $composableBuilder(column: $table.numeric5, builder: (column) => column);

  GeneratedColumn<String> get unit5 =>
      $composableBuilder(column: $table.unit5, builder: (column) => column);

  GeneratedColumn<double> get numeric6 =>
      $composableBuilder(column: $table.numeric6, builder: (column) => column);

  GeneratedColumn<String> get unit6 =>
      $composableBuilder(column: $table.unit6, builder: (column) => column);

  GeneratedColumn<double> get numeric7 =>
      $composableBuilder(column: $table.numeric7, builder: (column) => column);

  GeneratedColumn<String> get unit7 =>
      $composableBuilder(column: $table.unit7, builder: (column) => column);

  GeneratedColumn<double> get numeric8 =>
      $composableBuilder(column: $table.numeric8, builder: (column) => column);

  GeneratedColumn<String> get unit8 =>
      $composableBuilder(column: $table.unit8, builder: (column) => column);

  GeneratedColumn<double> get numeric9 =>
      $composableBuilder(column: $table.numeric9, builder: (column) => column);

  GeneratedColumn<String> get unit9 =>
      $composableBuilder(column: $table.unit9, builder: (column) => column);

  GeneratedColumn<double> get numeric10 =>
      $composableBuilder(column: $table.numeric10, builder: (column) => column);

  GeneratedColumn<String> get unit10 =>
      $composableBuilder(column: $table.unit10, builder: (column) => column);

  GeneratedColumn<int> get childCount => $composableBuilder(
    column: $table.childCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get string1 =>
      $composableBuilder(column: $table.string1, builder: (column) => column);

  GeneratedColumn<String> get string2 =>
      $composableBuilder(column: $table.string2, builder: (column) => column);

  GeneratedColumn<String> get string3 =>
      $composableBuilder(column: $table.string3, builder: (column) => column);

  GeneratedColumn<String> get tag1 =>
      $composableBuilder(column: $table.tag1, builder: (column) => column);

  GeneratedColumn<String> get tag2 =>
      $composableBuilder(column: $table.tag2, builder: (column) => column);

  GeneratedColumn<String> get tag3 =>
      $composableBuilder(column: $table.tag3, builder: (column) => column);

  GeneratedColumn<String> get tag4 =>
      $composableBuilder(column: $table.tag4, builder: (column) => column);

  GeneratedColumn<String> get tag5 =>
      $composableBuilder(column: $table.tag5, builder: (column) => column);

  GeneratedColumn<String> get tag6 =>
      $composableBuilder(column: $table.tag6, builder: (column) => column);

  GeneratedColumn<String> get tag7 =>
      $composableBuilder(column: $table.tag7, builder: (column) => column);

  GeneratedColumn<String> get tag8 =>
      $composableBuilder(column: $table.tag8, builder: (column) => column);

  GeneratedColumn<String> get tag9 =>
      $composableBuilder(column: $table.tag9, builder: (column) => column);

  GeneratedColumn<String> get tag10 =>
      $composableBuilder(column: $table.tag10, builder: (column) => column);

  GeneratedColumn<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$TemplatesTableAnnotationComposer get templateId {
    final $$TemplatesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.templates,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TemplatesTableAnnotationComposer(
            $db: $db,
            $table: $db.templates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScheduledLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ScheduledLogsTable,
          ScheduledLog,
          $$ScheduledLogsTableFilterComposer,
          $$ScheduledLogsTableOrderingComposer,
          $$ScheduledLogsTableAnnotationComposer,
          $$ScheduledLogsTableCreateCompanionBuilder,
          $$ScheduledLogsTableUpdateCompanionBuilder,
          (ScheduledLog, $$ScheduledLogsTableReferences),
          ScheduledLog,
          PrefetchHooks Function({bool templateId})
        > {
  $$ScheduledLogsTableTableManager(_$AppDatabase db, $ScheduledLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ScheduledLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ScheduledLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ScheduledLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> templateId = const Value.absent(),
                Value<String?> repetitiveLogId = const Value.absent(),
                Value<String?> parentLogId = const Value.absent(),
                Value<int?> installmentIndex = const Value.absent(),
                Value<DateTime> scheduledDate = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<double?> numeric1 = const Value.absent(),
                Value<String?> unit1 = const Value.absent(),
                Value<double?> numeric2 = const Value.absent(),
                Value<String?> unit2 = const Value.absent(),
                Value<double?> numeric3 = const Value.absent(),
                Value<String?> unit3 = const Value.absent(),
                Value<double?> numeric4 = const Value.absent(),
                Value<String?> unit4 = const Value.absent(),
                Value<double?> numeric5 = const Value.absent(),
                Value<String?> unit5 = const Value.absent(),
                Value<double?> numeric6 = const Value.absent(),
                Value<String?> unit6 = const Value.absent(),
                Value<double?> numeric7 = const Value.absent(),
                Value<String?> unit7 = const Value.absent(),
                Value<double?> numeric8 = const Value.absent(),
                Value<String?> unit8 = const Value.absent(),
                Value<double?> numeric9 = const Value.absent(),
                Value<String?> unit9 = const Value.absent(),
                Value<double?> numeric10 = const Value.absent(),
                Value<String?> unit10 = const Value.absent(),
                Value<int?> childCount = const Value.absent(),
                Value<String?> string1 = const Value.absent(),
                Value<String?> string2 = const Value.absent(),
                Value<String?> string3 = const Value.absent(),
                Value<String?> tag1 = const Value.absent(),
                Value<String?> tag2 = const Value.absent(),
                Value<String?> tag3 = const Value.absent(),
                Value<String?> tag4 = const Value.absent(),
                Value<String?> tag5 = const Value.absent(),
                Value<String?> tag6 = const Value.absent(),
                Value<String?> tag7 = const Value.absent(),
                Value<String?> tag8 = const Value.absent(),
                Value<String?> tag9 = const Value.absent(),
                Value<String?> tag10 = const Value.absent(),
                Value<String?> metadataJson = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScheduledLogsCompanion(
                id: id,
                templateId: templateId,
                repetitiveLogId: repetitiveLogId,
                parentLogId: parentLogId,
                installmentIndex: installmentIndex,
                scheduledDate: scheduledDate,
                name: name,
                numeric1: numeric1,
                unit1: unit1,
                numeric2: numeric2,
                unit2: unit2,
                numeric3: numeric3,
                unit3: unit3,
                numeric4: numeric4,
                unit4: unit4,
                numeric5: numeric5,
                unit5: unit5,
                numeric6: numeric6,
                unit6: unit6,
                numeric7: numeric7,
                unit7: unit7,
                numeric8: numeric8,
                unit8: unit8,
                numeric9: numeric9,
                unit9: unit9,
                numeric10: numeric10,
                unit10: unit10,
                childCount: childCount,
                string1: string1,
                string2: string2,
                string3: string3,
                tag1: tag1,
                tag2: tag2,
                tag3: tag3,
                tag4: tag4,
                tag5: tag5,
                tag6: tag6,
                tag7: tag7,
                tag8: tag8,
                tag9: tag9,
                tag10: tag10,
                metadataJson: metadataJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                required String templateId,
                Value<String?> repetitiveLogId = const Value.absent(),
                Value<String?> parentLogId = const Value.absent(),
                Value<int?> installmentIndex = const Value.absent(),
                required DateTime scheduledDate,
                Value<String?> name = const Value.absent(),
                Value<double?> numeric1 = const Value.absent(),
                Value<String?> unit1 = const Value.absent(),
                Value<double?> numeric2 = const Value.absent(),
                Value<String?> unit2 = const Value.absent(),
                Value<double?> numeric3 = const Value.absent(),
                Value<String?> unit3 = const Value.absent(),
                Value<double?> numeric4 = const Value.absent(),
                Value<String?> unit4 = const Value.absent(),
                Value<double?> numeric5 = const Value.absent(),
                Value<String?> unit5 = const Value.absent(),
                Value<double?> numeric6 = const Value.absent(),
                Value<String?> unit6 = const Value.absent(),
                Value<double?> numeric7 = const Value.absent(),
                Value<String?> unit7 = const Value.absent(),
                Value<double?> numeric8 = const Value.absent(),
                Value<String?> unit8 = const Value.absent(),
                Value<double?> numeric9 = const Value.absent(),
                Value<String?> unit9 = const Value.absent(),
                Value<double?> numeric10 = const Value.absent(),
                Value<String?> unit10 = const Value.absent(),
                Value<int?> childCount = const Value.absent(),
                Value<String?> string1 = const Value.absent(),
                Value<String?> string2 = const Value.absent(),
                Value<String?> string3 = const Value.absent(),
                Value<String?> tag1 = const Value.absent(),
                Value<String?> tag2 = const Value.absent(),
                Value<String?> tag3 = const Value.absent(),
                Value<String?> tag4 = const Value.absent(),
                Value<String?> tag5 = const Value.absent(),
                Value<String?> tag6 = const Value.absent(),
                Value<String?> tag7 = const Value.absent(),
                Value<String?> tag8 = const Value.absent(),
                Value<String?> tag9 = const Value.absent(),
                Value<String?> tag10 = const Value.absent(),
                Value<String?> metadataJson = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScheduledLogsCompanion.insert(
                id: id,
                templateId: templateId,
                repetitiveLogId: repetitiveLogId,
                parentLogId: parentLogId,
                installmentIndex: installmentIndex,
                scheduledDate: scheduledDate,
                name: name,
                numeric1: numeric1,
                unit1: unit1,
                numeric2: numeric2,
                unit2: unit2,
                numeric3: numeric3,
                unit3: unit3,
                numeric4: numeric4,
                unit4: unit4,
                numeric5: numeric5,
                unit5: unit5,
                numeric6: numeric6,
                unit6: unit6,
                numeric7: numeric7,
                unit7: unit7,
                numeric8: numeric8,
                unit8: unit8,
                numeric9: numeric9,
                unit9: unit9,
                numeric10: numeric10,
                unit10: unit10,
                childCount: childCount,
                string1: string1,
                string2: string2,
                string3: string3,
                tag1: tag1,
                tag2: tag2,
                tag3: tag3,
                tag4: tag4,
                tag5: tag5,
                tag6: tag6,
                tag7: tag7,
                tag8: tag8,
                tag9: tag9,
                tag10: tag10,
                metadataJson: metadataJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ScheduledLogsTable, ScheduledLog>(table),
                  $$ScheduledLogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({templateId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (templateId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.templateId,
                        referencedTable: $$ScheduledLogsTableReferences
                            ._templateIdTable(db),
                        referencedColumn: $$ScheduledLogsTableReferences
                            ._templateIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ScheduledLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ScheduledLogsTable,
      ScheduledLog,
      $$ScheduledLogsTableFilterComposer,
      $$ScheduledLogsTableOrderingComposer,
      $$ScheduledLogsTableAnnotationComposer,
      $$ScheduledLogsTableCreateCompanionBuilder,
      $$ScheduledLogsTableUpdateCompanionBuilder,
      (ScheduledLog, $$ScheduledLogsTableReferences),
      ScheduledLog,
      PrefetchHooks Function({bool templateId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$TemplatesTableTableManager get templates =>
      $$TemplatesTableTableManager(_db, _db.templates);
  $$LogsTableTableManager get logs => $$LogsTableTableManager(_db, _db.logs);
  $$TagsTableTableManager get tags => $$TagsTableTableManager(_db, _db.tags);
  $$LogRelationsTableTableManager get logRelations =>
      $$LogRelationsTableTableManager(_db, _db.logRelations);
  $$RepetitiveLogsTableTableManager get repetitiveLogs =>
      $$RepetitiveLogsTableTableManager(_db, _db.repetitiveLogs);
  $$ScheduledLogsTableTableManager get scheduledLogs =>
      $$ScheduledLogsTableTableManager(_db, _db.scheduledLogs);
}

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
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _usesParentMeta = const VerificationMeta(
    'usesParent',
  );
  @override
  late final GeneratedColumn<bool> usesParent = GeneratedColumn<bool>(
    'uses_parent',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("uses_parent" IN (0, 1))',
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    category,
    usesParent,
    numeric1Label,
    numeric2Label,
    numeric3Label,
    numeric4Label,
    string1Label,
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
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('uses_parent')) {
      context.handle(
        _usesParentMeta,
        usesParent.isAcceptableOrUnknown(data['uses_parent']!, _usesParentMeta),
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
    if (data.containsKey('string1_label')) {
      context.handle(
        _string1LabelMeta,
        string1Label.isAcceptableOrUnknown(
          data['string1_label']!,
          _string1LabelMeta,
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
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      usesParent: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}uses_parent'],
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
      string1Label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}string1_label'],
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

  /// A human-readable name identifying this template, such as "Expense" or "Gym Set".
  final String name;

  /// Groups related templates together.
  final String category;

  /// Determines if instances of this template can act as children to another log.
  final bool usesParent;
  final String? numeric1Label;
  final String? numeric2Label;
  final String? numeric3Label;
  final String? numeric4Label;
  final String? string1Label;
  const Template({
    required this.id,
    required this.name,
    required this.category,
    required this.usesParent,
    this.numeric1Label,
    this.numeric2Label,
    this.numeric3Label,
    this.numeric4Label,
    this.string1Label,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['category'] = Variable<String>(category);
    map['uses_parent'] = Variable<bool>(usesParent);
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
    if (!nullToAbsent || string1Label != null) {
      map['string1_label'] = Variable<String>(string1Label);
    }
    return map;
  }

  TemplatesCompanion toCompanion(bool nullToAbsent) {
    return TemplatesCompanion(
      id: Value(id),
      name: Value(name),
      category: Value(category),
      usesParent: Value(usesParent),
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
      string1Label: string1Label == null && nullToAbsent
          ? const Value.absent()
          : Value(string1Label),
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
      category: serializer.fromJson<String>(json['category']),
      usesParent: serializer.fromJson<bool>(json['usesParent']),
      numeric1Label: serializer.fromJson<String?>(json['numeric1Label']),
      numeric2Label: serializer.fromJson<String?>(json['numeric2Label']),
      numeric3Label: serializer.fromJson<String?>(json['numeric3Label']),
      numeric4Label: serializer.fromJson<String?>(json['numeric4Label']),
      string1Label: serializer.fromJson<String?>(json['string1Label']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'category': serializer.toJson<String>(category),
      'usesParent': serializer.toJson<bool>(usesParent),
      'numeric1Label': serializer.toJson<String?>(numeric1Label),
      'numeric2Label': serializer.toJson<String?>(numeric2Label),
      'numeric3Label': serializer.toJson<String?>(numeric3Label),
      'numeric4Label': serializer.toJson<String?>(numeric4Label),
      'string1Label': serializer.toJson<String?>(string1Label),
    };
  }

  Template copyWith({
    String? id,
    String? name,
    String? category,
    bool? usesParent,
    Value<String?> numeric1Label = const Value.absent(),
    Value<String?> numeric2Label = const Value.absent(),
    Value<String?> numeric3Label = const Value.absent(),
    Value<String?> numeric4Label = const Value.absent(),
    Value<String?> string1Label = const Value.absent(),
  }) => Template(
    id: id ?? this.id,
    name: name ?? this.name,
    category: category ?? this.category,
    usesParent: usesParent ?? this.usesParent,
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
    string1Label: string1Label.present ? string1Label.value : this.string1Label,
  );
  Template copyWithCompanion(TemplatesCompanion data) {
    return Template(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      category: data.category.present ? data.category.value : this.category,
      usesParent: data.usesParent.present
          ? data.usesParent.value
          : this.usesParent,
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
      string1Label: data.string1Label.present
          ? data.string1Label.value
          : this.string1Label,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Template(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('usesParent: $usesParent, ')
          ..write('numeric1Label: $numeric1Label, ')
          ..write('numeric2Label: $numeric2Label, ')
          ..write('numeric3Label: $numeric3Label, ')
          ..write('numeric4Label: $numeric4Label, ')
          ..write('string1Label: $string1Label')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    category,
    usesParent,
    numeric1Label,
    numeric2Label,
    numeric3Label,
    numeric4Label,
    string1Label,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Template &&
          other.id == this.id &&
          other.name == this.name &&
          other.category == this.category &&
          other.usesParent == this.usesParent &&
          other.numeric1Label == this.numeric1Label &&
          other.numeric2Label == this.numeric2Label &&
          other.numeric3Label == this.numeric3Label &&
          other.numeric4Label == this.numeric4Label &&
          other.string1Label == this.string1Label);
}

class TemplatesCompanion extends UpdateCompanion<Template> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> category;
  final Value<bool> usesParent;
  final Value<String?> numeric1Label;
  final Value<String?> numeric2Label;
  final Value<String?> numeric3Label;
  final Value<String?> numeric4Label;
  final Value<String?> string1Label;
  final Value<int> rowid;
  const TemplatesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.category = const Value.absent(),
    this.usesParent = const Value.absent(),
    this.numeric1Label = const Value.absent(),
    this.numeric2Label = const Value.absent(),
    this.numeric3Label = const Value.absent(),
    this.numeric4Label = const Value.absent(),
    this.string1Label = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TemplatesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String category,
    this.usesParent = const Value.absent(),
    this.numeric1Label = const Value.absent(),
    this.numeric2Label = const Value.absent(),
    this.numeric3Label = const Value.absent(),
    this.numeric4Label = const Value.absent(),
    this.string1Label = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : name = Value(name),
       category = Value(category);
  static Insertable<Template> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? category,
    Expression<bool>? usesParent,
    Expression<String>? numeric1Label,
    Expression<String>? numeric2Label,
    Expression<String>? numeric3Label,
    Expression<String>? numeric4Label,
    Expression<String>? string1Label,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (usesParent != null) 'uses_parent': usesParent,
      if (numeric1Label != null) 'numeric1_label': numeric1Label,
      if (numeric2Label != null) 'numeric2_label': numeric2Label,
      if (numeric3Label != null) 'numeric3_label': numeric3Label,
      if (numeric4Label != null) 'numeric4_label': numeric4Label,
      if (string1Label != null) 'string1_label': string1Label,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TemplatesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? category,
    Value<bool>? usesParent,
    Value<String?>? numeric1Label,
    Value<String?>? numeric2Label,
    Value<String?>? numeric3Label,
    Value<String?>? numeric4Label,
    Value<String?>? string1Label,
    Value<int>? rowid,
  }) {
    return TemplatesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      usesParent: usesParent ?? this.usesParent,
      numeric1Label: numeric1Label ?? this.numeric1Label,
      numeric2Label: numeric2Label ?? this.numeric2Label,
      numeric3Label: numeric3Label ?? this.numeric3Label,
      numeric4Label: numeric4Label ?? this.numeric4Label,
      string1Label: string1Label ?? this.string1Label,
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
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (usesParent.present) {
      map['uses_parent'] = Variable<bool>(usesParent.value);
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
    if (string1Label.present) {
      map['string1_label'] = Variable<String>(string1Label.value);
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
          ..write('category: $category, ')
          ..write('usesParent: $usesParent, ')
          ..write('numeric1Label: $numeric1Label, ')
          ..write('numeric2Label: $numeric2Label, ')
          ..write('numeric3Label: $numeric3Label, ')
          ..write('numeric4Label: $numeric4Label, ')
          ..write('string1Label: $string1Label, ')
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
  static const VerificationMeta _logTagMeta = const VerificationMeta('logTag');
  @override
  late final GeneratedColumn<String> logTag = GeneratedColumn<String>(
    'log_tag',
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
    logTime,
    createdAt,
    updatedAt,
    logTag,
    name,
    numeric1,
    numeric2,
    numeric3,
    numeric4,
    string1,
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
    if (data.containsKey('log_tag')) {
      context.handle(
        _logTagMeta,
        logTag.isAcceptableOrUnknown(data['log_tag']!, _logTagMeta),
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
    if (data.containsKey('string1')) {
      context.handle(
        _string1Meta,
        string1.isAcceptableOrUnknown(data['string1']!, _string1Meta),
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
      logTag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}log_tag'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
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
      string1: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}string1'],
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

  /// Links this log to a parent event for hierarchical tracking.
  final String? parentLogId;

  /// Records when the event actually occurred from the user's perspective.
  final DateTime logTime;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Allows loose categorization, such as tagging a location or sub-type.
  final String? logTag;

  /// Provides an optional specific note or title for the individual log.
  final String? name;
  final double? numeric1;
  final double? numeric2;
  final double? numeric3;
  final double? numeric4;
  final String? string1;

  /// Strictly reserved as an unindexed escape hatch for future group-sharing features.
  final String? metadataJson;
  const Log({
    required this.id,
    required this.templateId,
    this.parentLogId,
    required this.logTime,
    required this.createdAt,
    required this.updatedAt,
    this.logTag,
    this.name,
    this.numeric1,
    this.numeric2,
    this.numeric3,
    this.numeric4,
    this.string1,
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
    map['log_time'] = Variable<DateTime>(logTime);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || logTag != null) {
      map['log_tag'] = Variable<String>(logTag);
    }
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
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
    if (!nullToAbsent || string1 != null) {
      map['string1'] = Variable<String>(string1);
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
      logTime: Value(logTime),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      logTag: logTag == null && nullToAbsent
          ? const Value.absent()
          : Value(logTag),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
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
      string1: string1 == null && nullToAbsent
          ? const Value.absent()
          : Value(string1),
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
      logTime: serializer.fromJson<DateTime>(json['logTime']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      logTag: serializer.fromJson<String?>(json['logTag']),
      name: serializer.fromJson<String?>(json['name']),
      numeric1: serializer.fromJson<double?>(json['numeric1']),
      numeric2: serializer.fromJson<double?>(json['numeric2']),
      numeric3: serializer.fromJson<double?>(json['numeric3']),
      numeric4: serializer.fromJson<double?>(json['numeric4']),
      string1: serializer.fromJson<String?>(json['string1']),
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
      'logTime': serializer.toJson<DateTime>(logTime),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'logTag': serializer.toJson<String?>(logTag),
      'name': serializer.toJson<String?>(name),
      'numeric1': serializer.toJson<double?>(numeric1),
      'numeric2': serializer.toJson<double?>(numeric2),
      'numeric3': serializer.toJson<double?>(numeric3),
      'numeric4': serializer.toJson<double?>(numeric4),
      'string1': serializer.toJson<String?>(string1),
      'metadataJson': serializer.toJson<String?>(metadataJson),
    };
  }

  Log copyWith({
    String? id,
    String? templateId,
    Value<String?> parentLogId = const Value.absent(),
    DateTime? logTime,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<String?> logTag = const Value.absent(),
    Value<String?> name = const Value.absent(),
    Value<double?> numeric1 = const Value.absent(),
    Value<double?> numeric2 = const Value.absent(),
    Value<double?> numeric3 = const Value.absent(),
    Value<double?> numeric4 = const Value.absent(),
    Value<String?> string1 = const Value.absent(),
    Value<String?> metadataJson = const Value.absent(),
  }) => Log(
    id: id ?? this.id,
    templateId: templateId ?? this.templateId,
    parentLogId: parentLogId.present ? parentLogId.value : this.parentLogId,
    logTime: logTime ?? this.logTime,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    logTag: logTag.present ? logTag.value : this.logTag,
    name: name.present ? name.value : this.name,
    numeric1: numeric1.present ? numeric1.value : this.numeric1,
    numeric2: numeric2.present ? numeric2.value : this.numeric2,
    numeric3: numeric3.present ? numeric3.value : this.numeric3,
    numeric4: numeric4.present ? numeric4.value : this.numeric4,
    string1: string1.present ? string1.value : this.string1,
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
      logTime: data.logTime.present ? data.logTime.value : this.logTime,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      logTag: data.logTag.present ? data.logTag.value : this.logTag,
      name: data.name.present ? data.name.value : this.name,
      numeric1: data.numeric1.present ? data.numeric1.value : this.numeric1,
      numeric2: data.numeric2.present ? data.numeric2.value : this.numeric2,
      numeric3: data.numeric3.present ? data.numeric3.value : this.numeric3,
      numeric4: data.numeric4.present ? data.numeric4.value : this.numeric4,
      string1: data.string1.present ? data.string1.value : this.string1,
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
          ..write('logTime: $logTime, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('logTag: $logTag, ')
          ..write('name: $name, ')
          ..write('numeric1: $numeric1, ')
          ..write('numeric2: $numeric2, ')
          ..write('numeric3: $numeric3, ')
          ..write('numeric4: $numeric4, ')
          ..write('string1: $string1, ')
          ..write('metadataJson: $metadataJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    templateId,
    parentLogId,
    logTime,
    createdAt,
    updatedAt,
    logTag,
    name,
    numeric1,
    numeric2,
    numeric3,
    numeric4,
    string1,
    metadataJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Log &&
          other.id == this.id &&
          other.templateId == this.templateId &&
          other.parentLogId == this.parentLogId &&
          other.logTime == this.logTime &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.logTag == this.logTag &&
          other.name == this.name &&
          other.numeric1 == this.numeric1 &&
          other.numeric2 == this.numeric2 &&
          other.numeric3 == this.numeric3 &&
          other.numeric4 == this.numeric4 &&
          other.string1 == this.string1 &&
          other.metadataJson == this.metadataJson);
}

class LogsCompanion extends UpdateCompanion<Log> {
  final Value<String> id;
  final Value<String> templateId;
  final Value<String?> parentLogId;
  final Value<DateTime> logTime;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<String?> logTag;
  final Value<String?> name;
  final Value<double?> numeric1;
  final Value<double?> numeric2;
  final Value<double?> numeric3;
  final Value<double?> numeric4;
  final Value<String?> string1;
  final Value<String?> metadataJson;
  final Value<int> rowid;
  const LogsCompanion({
    this.id = const Value.absent(),
    this.templateId = const Value.absent(),
    this.parentLogId = const Value.absent(),
    this.logTime = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.logTag = const Value.absent(),
    this.name = const Value.absent(),
    this.numeric1 = const Value.absent(),
    this.numeric2 = const Value.absent(),
    this.numeric3 = const Value.absent(),
    this.numeric4 = const Value.absent(),
    this.string1 = const Value.absent(),
    this.metadataJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LogsCompanion.insert({
    this.id = const Value.absent(),
    required String templateId,
    this.parentLogId = const Value.absent(),
    required DateTime logTime,
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.logTag = const Value.absent(),
    this.name = const Value.absent(),
    this.numeric1 = const Value.absent(),
    this.numeric2 = const Value.absent(),
    this.numeric3 = const Value.absent(),
    this.numeric4 = const Value.absent(),
    this.string1 = const Value.absent(),
    this.metadataJson = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : templateId = Value(templateId),
       logTime = Value(logTime);
  static Insertable<Log> custom({
    Expression<String>? id,
    Expression<String>? templateId,
    Expression<String>? parentLogId,
    Expression<DateTime>? logTime,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<String>? logTag,
    Expression<String>? name,
    Expression<double>? numeric1,
    Expression<double>? numeric2,
    Expression<double>? numeric3,
    Expression<double>? numeric4,
    Expression<String>? string1,
    Expression<String>? metadataJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (templateId != null) 'template_id': templateId,
      if (parentLogId != null) 'parent_log_id': parentLogId,
      if (logTime != null) 'log_time': logTime,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (logTag != null) 'log_tag': logTag,
      if (name != null) 'name': name,
      if (numeric1 != null) 'numeric1': numeric1,
      if (numeric2 != null) 'numeric2': numeric2,
      if (numeric3 != null) 'numeric3': numeric3,
      if (numeric4 != null) 'numeric4': numeric4,
      if (string1 != null) 'string1': string1,
      if (metadataJson != null) 'metadata_json': metadataJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LogsCompanion copyWith({
    Value<String>? id,
    Value<String>? templateId,
    Value<String?>? parentLogId,
    Value<DateTime>? logTime,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<String?>? logTag,
    Value<String?>? name,
    Value<double?>? numeric1,
    Value<double?>? numeric2,
    Value<double?>? numeric3,
    Value<double?>? numeric4,
    Value<String?>? string1,
    Value<String?>? metadataJson,
    Value<int>? rowid,
  }) {
    return LogsCompanion(
      id: id ?? this.id,
      templateId: templateId ?? this.templateId,
      parentLogId: parentLogId ?? this.parentLogId,
      logTime: logTime ?? this.logTime,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      logTag: logTag ?? this.logTag,
      name: name ?? this.name,
      numeric1: numeric1 ?? this.numeric1,
      numeric2: numeric2 ?? this.numeric2,
      numeric3: numeric3 ?? this.numeric3,
      numeric4: numeric4 ?? this.numeric4,
      string1: string1 ?? this.string1,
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
    if (logTime.present) {
      map['log_time'] = Variable<DateTime>(logTime.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (logTag.present) {
      map['log_tag'] = Variable<String>(logTag.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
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
    if (string1.present) {
      map['string1'] = Variable<String>(string1.value);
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
          ..write('logTime: $logTime, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('logTag: $logTag, ')
          ..write('name: $name, ')
          ..write('numeric1: $numeric1, ')
          ..write('numeric2: $numeric2, ')
          ..write('numeric3: $numeric3, ')
          ..write('numeric4: $numeric4, ')
          ..write('string1: $string1, ')
          ..write('metadataJson: $metadataJson, ')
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
  late final Index idxTemplatesCategory = Index(
    'idx_templates_category',
    'CREATE INDEX idx_templates_category ON templates (category)',
  );
  late final Index idxLogsTemplateId = Index(
    'idx_logs_template_id',
    'CREATE INDEX idx_logs_template_id ON logs (template_id)',
  );
  late final Index idxLogsTime = Index(
    'idx_logs_time',
    'CREATE INDEX idx_logs_time ON logs (log_time)',
  );
  late final Index idxLogsTag = Index(
    'idx_logs_tag',
    'CREATE INDEX idx_logs_tag ON logs (log_tag)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    templates,
    logs,
    idxTemplatesCategory,
    idxLogsTemplateId,
    idxLogsTime,
    idxLogsTag,
  ];
}

typedef $$TemplatesTableCreateCompanionBuilder = TemplatesCompanion Function({
  Value<String> id,
  required String name,
  required String category,
  Value<bool> usesParent,
  Value<String?> numeric1Label,
  Value<String?> numeric2Label,
  Value<String?> numeric3Label,
  Value<String?> numeric4Label,
  Value<String?> string1Label,
  Value<int> rowid,
});
typedef $$TemplatesTableUpdateCompanionBuilder = TemplatesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> category,
  Value<bool> usesParent,
  Value<String?> numeric1Label,
  Value<String?> numeric2Label,
  Value<String?> numeric3Label,
  Value<String?> numeric4Label,
  Value<String?> string1Label,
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

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get usesParent => $composableBuilder(
    column: $table.usesParent,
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

  ColumnFilters<String> get string1Label => $composableBuilder(
    column: $table.string1Label,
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

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get usesParent => $composableBuilder(
    column: $table.usesParent,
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

  ColumnOrderings<String> get string1Label => $composableBuilder(
    column: $table.string1Label,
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

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<bool> get usesParent => $composableBuilder(
    column: $table.usesParent,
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

  GeneratedColumn<String> get string1Label => $composableBuilder(
    column: $table.string1Label,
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
          PrefetchHooks Function({bool logsRefs})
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
                Value<String> category = const Value.absent(),
                Value<bool> usesParent = const Value.absent(),
                Value<String?> numeric1Label = const Value.absent(),
                Value<String?> numeric2Label = const Value.absent(),
                Value<String?> numeric3Label = const Value.absent(),
                Value<String?> numeric4Label = const Value.absent(),
                Value<String?> string1Label = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TemplatesCompanion(
                id: id,
                name: name,
                category: category,
                usesParent: usesParent,
                numeric1Label: numeric1Label,
                numeric2Label: numeric2Label,
                numeric3Label: numeric3Label,
                numeric4Label: numeric4Label,
                string1Label: string1Label,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                required String name,
                required String category,
                Value<bool> usesParent = const Value.absent(),
                Value<String?> numeric1Label = const Value.absent(),
                Value<String?> numeric2Label = const Value.absent(),
                Value<String?> numeric3Label = const Value.absent(),
                Value<String?> numeric4Label = const Value.absent(),
                Value<String?> string1Label = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TemplatesCompanion.insert(
                id: id,
                name: name,
                category: category,
                usesParent: usesParent,
                numeric1Label: numeric1Label,
                numeric2Label: numeric2Label,
                numeric3Label: numeric3Label,
                numeric4Label: numeric4Label,
                string1Label: string1Label,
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
          prefetchHooksCallback: ({logsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (logsRefs) db.logs],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (logsRefs)
                    await $_getPrefetchedData<Template, $TemplatesTable, Log>(
                      currentTable: table,
                      referencedTable: $$TemplatesTableReferences
                          ._logsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$TemplatesTableReferences(db, table, p0).logsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.templateId == item.id),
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
      PrefetchHooks Function({bool logsRefs})
    >;
typedef $$LogsTableCreateCompanionBuilder = LogsCompanion Function({
  Value<String> id,
  required String templateId,
  Value<String?> parentLogId,
  required DateTime logTime,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<String?> logTag,
  Value<String?> name,
  Value<double?> numeric1,
  Value<double?> numeric2,
  Value<double?> numeric3,
  Value<double?> numeric4,
  Value<String?> string1,
  Value<String?> metadataJson,
  Value<int> rowid,
});
typedef $$LogsTableUpdateCompanionBuilder = LogsCompanion Function({
  Value<String> id,
  Value<String> templateId,
  Value<String?> parentLogId,
  Value<DateTime> logTime,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<String?> logTag,
  Value<String?> name,
  Value<double?> numeric1,
  Value<double?> numeric2,
  Value<double?> numeric3,
  Value<double?> numeric4,
  Value<String?> string1,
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

  ColumnFilters<String> get logTag => $composableBuilder(
    column: $table.logTag,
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

  ColumnFilters<String> get string1 => $composableBuilder(
    column: $table.string1,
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

  ColumnOrderings<String> get logTag => $composableBuilder(
    column: $table.logTag,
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

  ColumnOrderings<String> get string1 => $composableBuilder(
    column: $table.string1,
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

  GeneratedColumn<DateTime> get logTime =>
      $composableBuilder(column: $table.logTime, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get logTag =>
      $composableBuilder(column: $table.logTag, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<double> get numeric1 =>
      $composableBuilder(column: $table.numeric1, builder: (column) => column);

  GeneratedColumn<double> get numeric2 =>
      $composableBuilder(column: $table.numeric2, builder: (column) => column);

  GeneratedColumn<double> get numeric3 =>
      $composableBuilder(column: $table.numeric3, builder: (column) => column);

  GeneratedColumn<double> get numeric4 =>
      $composableBuilder(column: $table.numeric4, builder: (column) => column);

  GeneratedColumn<String> get string1 =>
      $composableBuilder(column: $table.string1, builder: (column) => column);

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
          PrefetchHooks Function({bool templateId})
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
                Value<DateTime> logTime = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> logTag = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<double?> numeric1 = const Value.absent(),
                Value<double?> numeric2 = const Value.absent(),
                Value<double?> numeric3 = const Value.absent(),
                Value<double?> numeric4 = const Value.absent(),
                Value<String?> string1 = const Value.absent(),
                Value<String?> metadataJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LogsCompanion(
                id: id,
                templateId: templateId,
                parentLogId: parentLogId,
                logTime: logTime,
                createdAt: createdAt,
                updatedAt: updatedAt,
                logTag: logTag,
                name: name,
                numeric1: numeric1,
                numeric2: numeric2,
                numeric3: numeric3,
                numeric4: numeric4,
                string1: string1,
                metadataJson: metadataJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                required String templateId,
                Value<String?> parentLogId = const Value.absent(),
                required DateTime logTime,
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> logTag = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<double?> numeric1 = const Value.absent(),
                Value<double?> numeric2 = const Value.absent(),
                Value<double?> numeric3 = const Value.absent(),
                Value<double?> numeric4 = const Value.absent(),
                Value<String?> string1 = const Value.absent(),
                Value<String?> metadataJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LogsCompanion.insert(
                id: id,
                templateId: templateId,
                parentLogId: parentLogId,
                logTime: logTime,
                createdAt: createdAt,
                updatedAt: updatedAt,
                logTag: logTag,
                name: name,
                numeric1: numeric1,
                numeric2: numeric2,
                numeric3: numeric3,
                numeric4: numeric4,
                string1: string1,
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
                        referencedTable: $$LogsTableReferences._templateIdTable(
                          db,
                        ),
                        referencedColumn: $$LogsTableReferences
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
      PrefetchHooks Function({bool templateId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$TemplatesTableTableManager get templates =>
      $$TemplatesTableTableManager(_db, _db.templates);
  $$LogsTableTableManager get logs => $$LogsTableTableManager(_db, _db.logs);
}

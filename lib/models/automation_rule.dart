/// Represents an automation rule configured for a parent category.
/// When a parent log is created and confirmed, this rule triggers the automatic
/// creation of a child log belonging to [targetTemplateId], linked to the parent log,
/// with tags and derived numerics computed from parent values.
class AutomationRule {
  final String id;
  final String name;
  final String targetTemplateId;
  final List<String> tags;
  final Map<int, String> numericFormulas;
  final String? note;
  final bool isEnabled;

  const AutomationRule({
    required this.id,
    required this.name,
    required this.targetTemplateId,
    this.tags = const [],
    this.numericFormulas = const {},
    this.note,
    this.isEnabled = true,
  });

  AutomationRule copyWith({
    String? id,
    String? name,
    String? targetTemplateId,
    List<String>? tags,
    Map<int, String>? numericFormulas,
    String? note,
    bool? isEnabled,
  }) {
    return AutomationRule(
      id: id ?? this.id,
      name: name ?? this.name,
      targetTemplateId: targetTemplateId ?? this.targetTemplateId,
      tags: tags ?? this.tags,
      numericFormulas: numericFormulas ?? this.numericFormulas,
      note: note ?? this.note,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'targetTemplateId': targetTemplateId,
      'tags': tags,
      'numericFormulas': numericFormulas.map((k, v) => MapEntry(k.toString(), v)),
      if (note != null && note!.isNotEmpty) 'note': note,
      'isEnabled': isEnabled,
    };
  }

  factory AutomationRule.fromJson(Map<String, dynamic> json) {
    final formulasMap = <int, String>{};
    if (json['numericFormulas'] is Map) {
      (json['numericFormulas'] as Map).forEach((k, v) {
        final idx = int.tryParse(k.toString());
        if (idx != null && v is String && v.isNotEmpty) {
          formulasMap[idx] = v;
        }
      });
    }

    final tagsList = <String>[];
    if (json['tags'] is List) {
      for (final t in json['tags'] as List) {
        if (t != null && t.toString().isNotEmpty) {
          tagsList.add(t.toString());
        }
      }
    }

    return AutomationRule(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      targetTemplateId: json['targetTemplateId'] as String? ?? '',
      tags: tagsList,
      numericFormulas: formulasMap,
      note: json['note'] as String?,
      isEnabled: json['isEnabled'] as bool? ?? true,
    );
  }
}

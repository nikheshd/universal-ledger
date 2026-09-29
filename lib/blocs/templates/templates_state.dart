import 'package:equatable/equatable.dart';
import 'package:universal_ledger/database/database.dart';

enum TemplatesStatus { initial, loading, success, failure }

class TemplatesState extends Equatable {
  final TemplatesStatus status;
  final List<Template> templates;
  final String? error;

  const TemplatesState({
    this.status = TemplatesStatus.initial,
    this.templates = const [],
    this.error,
  });

  TemplatesState copyWith({
    TemplatesStatus? status,
    List<Template>? templates,
    String? error,
  }) {
    return TemplatesState(
      status: status ?? this.status,
      templates: templates ?? this.templates,
      error: error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [status, templates, error];
}

enum SourceType { csv, api }

enum AuditStatus {
  queued,
  parsing,
  generating,
  analyzing,
  reporting,
  complete,
  error,
}

enum RegulatoryContext { none, euAiAct, eeoc, rbiFairLending, custom }

enum BiasSeverity { none, low, medium, high, critical }

enum ColumnRole { protectedAttribute, outcome, feature, ignore }

class AuditJob {
  const AuditJob({
    required this.id,
    required this.userId,
    required this.createdAt,
    required this.updatedAt,
    required this.name,
    required this.sourceType,
    this.csvStoragePath,
    this.apiEndpoint,
    this.apiHeaders = const <String, String>{},
    this.protectedAttributes = const <String>[],
    this.outcomeColumn,
    this.positiveOutcomeValue,
    this.featureColumns = const <String>[],
    this.counterfactualCount = 500,
    this.intersectionalEnabled = true,
    this.regulatoryContext = RegulatoryContext.none,
    this.status = AuditStatus.queued,
    this.progressCounterfactuals = 0,
    this.errorMessage,
  });

  final String id;
  final String userId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String name;
  final SourceType sourceType;
  final String? csvStoragePath;
  final String? apiEndpoint;
  final Map<String, String> apiHeaders;
  final List<String> protectedAttributes;
  final String? outcomeColumn;
  final String? positiveOutcomeValue;
  final List<String> featureColumns;
  final int counterfactualCount;
  final bool intersectionalEnabled;
  final RegulatoryContext regulatoryContext;
  final AuditStatus status;
  final int progressCounterfactuals;
  final String? errorMessage;

  factory AuditJob.fromJson(Map<String, dynamic> json) {
    return AuditJob(
      id: (json['audit_id'] ?? json['id'] ?? '') as String,
      userId: (json['user_id'] ?? json['userId'] ?? 'demo-user') as String,
      createdAt: _parseDate(json['created_at'] ?? json['createdAt']),
      updatedAt: _parseDate(
        json['updated_at'] ??
            json['updatedAt'] ??
            json['created_at'] ??
            json['createdAt'],
      ),
      name: (json['name'] ?? 'Untitled audit') as String,
      sourceType: _sourceTypeFromString(
        (json['source_type'] ?? json['sourceType'] ?? 'csv') as String,
      ),
      csvStoragePath: json['csv_storage_path'] as String?,
      apiEndpoint: json['api_endpoint'] as String?,
      apiHeaders: Map<String, String>.from(
        json['api_headers'] ?? const <String, String>{},
      ),
      protectedAttributes:
          (json['protected_attributes'] as List<dynamic>? ?? const <dynamic>[])
              .map((value) => value as String)
              .toList(),
      outcomeColumn: json['outcome_column'] as String?,
      positiveOutcomeValue: json['positive_outcome_value'] as String?,
      featureColumns:
          (json['feature_columns'] as List<dynamic>? ?? const <dynamic>[])
              .map((value) => value as String)
              .toList(),
      counterfactualCount:
          (json['counterfactual_count'] ?? json['dataset_rows'] ?? 500) as int,
      intersectionalEnabled: (json['intersectional_enabled'] ?? true) as bool,
      regulatoryContext: _regulatoryContextFromString(
        (json['regulatory_context'] ?? 'none') as String,
      ),
      status: _auditStatusFromString(
        (json['status'] ?? AuditStatus.queued.name) as String,
      ),
      progressCounterfactuals:
          (json['progress_counterfactuals'] ??
                  json['progressCounterfactuals'] ??
                  0)
              as int,
      errorMessage: json['error_message'] as String?,
    );
  }

  AuditJob copyWith({
    String? id,
    String? userId,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? name,
    SourceType? sourceType,
    String? csvStoragePath,
    String? apiEndpoint,
    Map<String, String>? apiHeaders,
    List<String>? protectedAttributes,
    String? outcomeColumn,
    String? positiveOutcomeValue,
    List<String>? featureColumns,
    int? counterfactualCount,
    bool? intersectionalEnabled,
    RegulatoryContext? regulatoryContext,
    AuditStatus? status,
    int? progressCounterfactuals,
    String? errorMessage,
  }) {
    return AuditJob(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      name: name ?? this.name,
      sourceType: sourceType ?? this.sourceType,
      csvStoragePath: csvStoragePath ?? this.csvStoragePath,
      apiEndpoint: apiEndpoint ?? this.apiEndpoint,
      apiHeaders: apiHeaders ?? this.apiHeaders,
      protectedAttributes: protectedAttributes ?? this.protectedAttributes,
      outcomeColumn: outcomeColumn ?? this.outcomeColumn,
      positiveOutcomeValue: positiveOutcomeValue ?? this.positiveOutcomeValue,
      featureColumns: featureColumns ?? this.featureColumns,
      counterfactualCount: counterfactualCount ?? this.counterfactualCount,
      intersectionalEnabled:
          intersectionalEnabled ?? this.intersectionalEnabled,
      regulatoryContext: regulatoryContext ?? this.regulatoryContext,
      status: status ?? this.status,
      progressCounterfactuals:
          progressCounterfactuals ?? this.progressCounterfactuals,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  Map<String, dynamic> toStartAuditJson({
    required List<Map<String, String>> rows,
  }) {
    return <String, dynamic>{
      'name': name,
      'source_type': sourceType.name,
      'csv_storage_path': csvStoragePath,
      'protected_attributes': protectedAttributes,
      'outcome_column': outcomeColumn,
      'positive_outcome_value': positiveOutcomeValue,
      'feature_columns': featureColumns,
      'counterfactual_count': counterfactualCount,
      'intersectional_enabled': intersectionalEnabled,
      'regulatory_context': _regulatoryContextToApi(regulatoryContext),
      'rows': rows,
    };
  }
}

DateTime _parseDate(Object? value) {
  if (value is String) {
    return DateTime.tryParse(value)?.toLocal() ?? DateTime.now();
  }
  return DateTime.now();
}

SourceType _sourceTypeFromString(String value) {
  return SourceType.values.firstWhere(
    (item) => item.name == value,
    orElse: () => SourceType.csv,
  );
}

AuditStatus _auditStatusFromString(String value) {
  return AuditStatus.values.firstWhere(
    (item) => item.name == value,
    orElse: () => AuditStatus.queued,
  );
}

RegulatoryContext _regulatoryContextFromString(String value) {
  return switch (value) {
    'eu_ai_act' => RegulatoryContext.euAiAct,
    'eeoc' => RegulatoryContext.eeoc,
    'rbi_fair_lending' => RegulatoryContext.rbiFairLending,
    'custom' => RegulatoryContext.custom,
    _ => RegulatoryContext.none,
  };
}

String _regulatoryContextToApi(RegulatoryContext value) {
  return switch (value) {
    RegulatoryContext.none => 'none',
    RegulatoryContext.euAiAct => 'eu_ai_act',
    RegulatoryContext.eeoc => 'eeoc',
    RegulatoryContext.rbiFairLending => 'rbi_fair_lending',
    RegulatoryContext.custom => 'custom',
  };
}

enum SourceType { csv, api }

enum AuditStatus { queued, parsing, generating, analyzing, reporting, complete, error }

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
}

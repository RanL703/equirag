import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/audit_job.dart';
import '../utils/csv_parser.dart';

class ColumnSchema {
  const ColumnSchema({
    required this.name,
    required this.type,
    required this.uniqueValues,
    required this.nullCount,
    required this.role,
  });

  final String name;
  final CsvColumnType type;
  final List<String> uniqueValues;
  final int nullCount;
  final ColumnRole role;

  ColumnSchema copyWith({ColumnRole? role}) {
    return ColumnSchema(
      name: name,
      type: type,
      uniqueValues: uniqueValues,
      nullCount: nullCount,
      role: role ?? this.role,
    );
  }
}

class SchemaConfigState {
  const SchemaConfigState({
    this.fileName = '',
    this.rowCount = 0,
    this.rows = const <Map<String, String>>[],
    this.columns = const <ColumnSchema>[],
    this.auditName = '',
    this.counterfactualCount = 500,
    this.intersectionalEnabled = true,
    this.regulatoryContext = RegulatoryContext.none,
    this.positiveOutcomeValue,
    this.errorMessage,
  });

  final String fileName;
  final int rowCount;
  final List<Map<String, String>> rows;
  final List<ColumnSchema> columns;
  final String auditName;
  final int counterfactualCount;
  final bool intersectionalEnabled;
  final RegulatoryContext regulatoryContext;
  final String? positiveOutcomeValue;
  final String? errorMessage;

  List<ColumnSchema> get protectedColumns => columns
      .where((column) => column.role == ColumnRole.protectedAttribute)
      .toList();

  ColumnSchema? get outcomeColumn {
    final matches =
        columns.where((column) => column.role == ColumnRole.outcome).toList();
    return matches.isEmpty ? null : matches.first;
  }

  List<String> get featureColumns => columns
      .where((column) => column.role == ColumnRole.feature)
      .map((column) => column.name)
      .toList();

  List<String> get availableOutcomeValues =>
      outcomeColumn?.uniqueValues.take(2).toList() ?? const <String>[];

  SchemaConfigState copyWith({
    String? fileName,
    int? rowCount,
    List<Map<String, String>>? rows,
    List<ColumnSchema>? columns,
    String? auditName,
    int? counterfactualCount,
    bool? intersectionalEnabled,
    RegulatoryContext? regulatoryContext,
    String? positiveOutcomeValue,
    String? errorMessage,
  }) {
    return SchemaConfigState(
      fileName: fileName ?? this.fileName,
      rowCount: rowCount ?? this.rowCount,
      rows: rows ?? this.rows,
      columns: columns ?? this.columns,
      auditName: auditName ?? this.auditName,
      counterfactualCount: counterfactualCount ?? this.counterfactualCount,
      intersectionalEnabled:
          intersectionalEnabled ?? this.intersectionalEnabled,
      regulatoryContext: regulatoryContext ?? this.regulatoryContext,
      positiveOutcomeValue: positiveOutcomeValue ?? this.positiveOutcomeValue,
      errorMessage: errorMessage,
    );
  }
}

class SchemaConfigNotifier extends StateNotifier<SchemaConfigState> {
  SchemaConfigNotifier() : super(const SchemaConfigState());

  void setParsedCsv(ParsedCsvFile parsedFile) {
    final columns = parsedFile.columns.map((column) {
      final lowerName = column.name.toLowerCase();
      final defaultRole = lowerName.contains('decision') || lowerName.contains('outcome')
          ? ColumnRole.outcome
          : lowerName.contains('gender') ||
                  lowerName.contains('region') ||
                  lowerName.contains('caste') ||
                  lowerName.contains('age')
              ? ColumnRole.protectedAttribute
              : lowerName.contains('id') || lowerName.contains('name')
                  ? ColumnRole.ignore
                  : ColumnRole.feature;
      return ColumnSchema(
        name: column.name,
        type: column.type,
        uniqueValues: column.uniqueValues,
        nullCount: column.nullCount,
        role: defaultRole,
      );
    }).toList();

    final positiveOutcomeValue = columns
        .where((column) => column.role == ColumnRole.outcome)
        .expand((column) => column.uniqueValues.take(1))
        .cast<String?>()
        .firstOrNull;

    state = SchemaConfigState(
      fileName: parsedFile.fileName,
      rowCount: parsedFile.rowCount,
      rows: parsedFile.rows,
      columns: columns,
      auditName: '${parsedFile.fileName} audit',
      positiveOutcomeValue: positiveOutcomeValue,
    );
  }

  void updateColumnRole(String columnName, ColumnRole role) {
    state = state.copyWith(
      columns: state.columns
          .map(
            (column) => column.name == columnName
                ? column.copyWith(role: role)
                : column,
          )
          .toList(),
      errorMessage: null,
    );
  }

  void setAuditName(String value) {
    state = state.copyWith(auditName: value, errorMessage: null);
  }

  void setCounterfactualCount(int value) {
    state = state.copyWith(counterfactualCount: value);
  }

  void setIntersectionalEnabled(bool value) {
    state = state.copyWith(intersectionalEnabled: value);
  }

  void setRegulatoryContext(RegulatoryContext context) {
    state = state.copyWith(regulatoryContext: context);
  }

  void setPositiveOutcomeValue(String value) {
    state = state.copyWith(positiveOutcomeValue: value);
  }

  bool validate() {
    final outcomeColumns = state.columns
        .where((column) => column.role == ColumnRole.outcome)
        .toList();
    final protectedColumns = state.protectedColumns;

    if (outcomeColumns.length != 1) {
      state = state.copyWith(
        errorMessage:
            'Select exactly one outcome column before continuing to audit configuration.',
      );
      return false;
    }

    if (protectedColumns.isEmpty) {
      state = state.copyWith(
        errorMessage:
            'Tag at least one protected attribute so EquiRAG can compare subgroup outcomes.',
      );
      return false;
    }

    final outcome = outcomeColumns.first;
    if (outcome.uniqueValues.length != 2) {
      state = state.copyWith(
        errorMessage:
            "The '${outcome.name}' column needs exactly 2 unique outcome values for a valid audit.",
      );
      return false;
    }

    if (outcome.nullCount > 0) {
      state = state.copyWith(
        errorMessage:
            "The '${outcome.name}' outcome column contains ${outcome.nullCount} empty rows. Clean those rows before continuing.",
      );
      return false;
    }

    state = state.copyWith(errorMessage: null);
    return true;
  }

  void reset() {
    state = const SchemaConfigState();
  }
}

final schemaConfigProvider =
    StateNotifierProvider<SchemaConfigNotifier, SchemaConfigState>(
  (ref) => SchemaConfigNotifier(),
);

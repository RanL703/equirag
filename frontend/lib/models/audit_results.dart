import 'audit_job.dart';

class AuditResults {
  const AuditResults({
    required this.completedAt,
    required this.totalCounterfactuals,
    required this.overallSeverity,
    required this.totalViolations,
    required this.perAttributeMetrics,
    required this.intersectionalCells,
    required this.reportCard,
    this.metricsSummaryUrl,
  });

  final DateTime completedAt;
  final int totalCounterfactuals;
  final BiasSeverity overallSeverity;
  final int totalViolations;
  final List<PerAttributeMetrics> perAttributeMetrics;
  final List<IntersectionalCell> intersectionalCells;
  final String reportCard;
  final String? metricsSummaryUrl;

  factory AuditResults.fromJson(Map<String, dynamic> json) {
    return AuditResults(
      completedAt:
          DateTime.tryParse(json['completed_at'] as String? ?? '') ??
          DateTime.now(),
      totalCounterfactuals: (json['total_counterfactuals'] ?? 0) as int,
      overallSeverity: _severityFromString(
        (json['overall_severity'] ?? 'none') as String,
      ),
      totalViolations: (json['total_violations'] ?? 0) as int,
      perAttributeMetrics:
          (json['per_attribute_metrics'] as List<dynamic>? ?? const <dynamic>[])
              .map(
                (item) =>
                    PerAttributeMetrics.fromJson(item as Map<String, dynamic>),
              )
              .toList(),
      intersectionalCells:
          (json['intersectional_cells'] as List<dynamic>? ?? const <dynamic>[])
              .map(
                (item) =>
                    IntersectionalCell.fromJson(item as Map<String, dynamic>),
              )
              .toList(),
      reportCard: (json['report_card'] ?? '') as String,
      metricsSummaryUrl: json['metrics_summary_url'] as String?,
    );
  }
}

class PerAttributeMetrics {
  const PerAttributeMetrics({
    required this.attribute,
    required this.groups,
    required this.disparateImpactRatio,
    required this.demographicParityDifference,
    required this.equalizedOddsGap,
    required this.predictiveParityDifference,
    required this.positiveRatePerGroup,
    required this.nPerGroup,
    required this.violations,
  });

  final String attribute;
  final List<String> groups;
  final double disparateImpactRatio;
  final double demographicParityDifference;
  final double equalizedOddsGap;
  final double predictiveParityDifference;
  final Map<String, double> positiveRatePerGroup;
  final Map<String, int> nPerGroup;
  final List<BiasViolation> violations;

  factory PerAttributeMetrics.fromJson(Map<String, dynamic> json) {
    return PerAttributeMetrics(
      attribute: (json['attribute'] ?? '') as String,
      groups: (json['groups'] as List<dynamic>? ?? const <dynamic>[])
          .map((item) => item as String)
          .toList(),
      disparateImpactRatio: (json['disparate_impact_ratio'] as num? ?? 0)
          .toDouble(),
      demographicParityDifference:
          (json['demographic_parity_difference'] as num? ?? 0).toDouble(),
      equalizedOddsGap: (json['equalized_odds_gap'] as num? ?? 0).toDouble(),
      predictiveParityDifference:
          (json['predictive_parity_difference'] as num? ?? 0).toDouble(),
      positiveRatePerGroup: Map<String, double>.from(
        (json['positive_rate_per_group'] as Map<dynamic, dynamic>? ??
                const <dynamic, dynamic>{})
            .map((key, value) => MapEntry('$key', (value as num).toDouble())),
      ),
      nPerGroup: Map<String, int>.from(
        (json['n_per_group'] as Map<dynamic, dynamic>? ??
                const <dynamic, dynamic>{})
            .map((key, value) => MapEntry('$key', (value as num).toInt())),
      ),
      violations: (json['violations'] as List<dynamic>? ?? const <dynamic>[])
          .map((item) => BiasViolation.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

class BiasViolation {
  const BiasViolation({
    required this.metric,
    required this.value,
    required this.threshold,
    required this.severity,
    required this.affectedGroups,
    required this.regulatoryRelevance,
  });

  final String metric;
  final double value;
  final double threshold;
  final BiasSeverity severity;
  final List<String> affectedGroups;
  final String regulatoryRelevance;

  factory BiasViolation.fromJson(Map<String, dynamic> json) {
    return BiasViolation(
      metric: (json['metric'] ?? '') as String,
      value: (json['value'] as num? ?? 0).toDouble(),
      threshold: (json['threshold'] as num? ?? 0).toDouble(),
      severity: _severityFromString((json['severity'] ?? 'none') as String),
      affectedGroups:
          (json['affected_groups'] as List<dynamic>? ?? const <dynamic>[])
              .map((item) => item as String)
              .toList(),
      regulatoryRelevance: (json['regulatory_relevance'] ?? '') as String,
    );
  }
}

class IntersectionalCell {
  const IntersectionalCell({
    required this.attributes,
    required this.n,
    required this.positiveRate,
    required this.comparisonToOverall,
    required this.pValue,
    required this.isStatisticallySignificant,
    required this.severity,
  });

  final Map<String, String> attributes;
  final int n;
  final double positiveRate;
  final double comparisonToOverall;
  final double pValue;
  final bool isStatisticallySignificant;
  final BiasSeverity severity;

  factory IntersectionalCell.fromJson(Map<String, dynamic> json) {
    return IntersectionalCell(
      attributes: Map<String, String>.from(
        json['attributes'] as Map<dynamic, dynamic>? ??
            const <dynamic, dynamic>{},
      ),
      n: (json['n'] ?? 0) as int,
      positiveRate: (json['positive_rate'] as num? ?? 0).toDouble(),
      comparisonToOverall: (json['comparison_to_overall'] as num? ?? 0)
          .toDouble(),
      pValue: (json['p_value'] as num? ?? 1).toDouble(),
      isStatisticallySignificant:
          (json['is_statistically_significant'] ?? false) as bool,
      severity: _severityFromString((json['severity'] ?? 'none') as String),
    );
  }

  String get subgroupKey => attributes.entries
      .map((entry) => '${entry.key}=${entry.value}')
      .join(' • ');
}

BiasSeverity _severityFromString(String value) {
  return BiasSeverity.values.firstWhere(
    (item) => item.name == value,
    orElse: () => BiasSeverity.none,
  );
}

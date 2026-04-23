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

  String get subgroupKey => attributes.entries
      .map((entry) => '${entry.key}=${entry.value}')
      .join(' • ');
}

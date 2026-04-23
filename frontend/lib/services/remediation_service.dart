import '../models/audit_results.dart';

class RemediationOutcome {
  const RemediationOutcome({
    required this.metrics,
    required this.accuracyImpact,
  });

  final List<PerAttributeMetrics> metrics;
  final double accuracyImpact;
}

class RemediationService {
  RemediationOutcome simulate({
    required AuditResults results,
    required Map<String, double> thresholds,
  }) {
    final adjusted = results.perAttributeMetrics.map((metric) {
      final positiveRatePerGroup = <String, double>{};
      for (final group in metric.groups) {
        final subgroupKey = '${metric.attribute}=$group';
        final threshold = thresholds[subgroupKey] ?? 0.5;
        final originalRate = metric.positiveRatePerGroup[group] ?? 0;
        final adjustedRate = (originalRate + (0.5 - threshold) * 0.22).clamp(
          0.02,
          0.98,
        );
        positiveRatePerGroup[group] = adjustedRate;
      }

      final sortedRates = positiveRatePerGroup.values.toList()..sort();
      final minRate = sortedRates.first;
      final maxRate = sortedRates.last;
      final dir = maxRate == 0 ? 1.0 : minRate / maxRate;
      final dpd = maxRate - minRate;

      return PerAttributeMetrics(
        attribute: metric.attribute,
        groups: metric.groups,
        disparateImpactRatio: dir,
        demographicParityDifference: dpd,
        equalizedOddsGap: metric.equalizedOddsGap * 0.92,
        predictiveParityDifference: metric.predictiveParityDifference * 0.95,
        positiveRatePerGroup: positiveRatePerGroup,
        nPerGroup: metric.nPerGroup,
        violations: metric.violations,
      );
    }).toList();

    final accuracyImpact = thresholds.values.fold<double>(
      0,
      (total, threshold) => total - (0.5 - threshold).abs() * 0.04,
    );

    return RemediationOutcome(
      metrics: adjusted,
      accuracyImpact: accuracyImpact,
    );
  }
}

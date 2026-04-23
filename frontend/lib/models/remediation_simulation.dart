import 'audit_results.dart';

class RemediationSimulation {
  const RemediationSimulation({
    required this.id,
    required this.auditId,
    required this.createdAt,
    required this.thresholdAdjustments,
    required this.resultingMetrics,
    required this.accuracyImpact,
  });

  final String id;
  final String auditId;
  final DateTime createdAt;
  final Map<String, double> thresholdAdjustments;
  final List<PerAttributeMetrics> resultingMetrics;
  final double accuracyImpact;
}

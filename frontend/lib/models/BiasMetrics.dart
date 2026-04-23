/// Data model for bias metrics and audit results
class BiasMetrics {
  final String id;
  final String auditRunId;
  final String biasType; // demographic, representation, performance, etc.
  final double severity; // 0.0 to 1.0
  final String description;
  final List<String> affectedGroups;
  final Map<String, dynamic> recommendations;

  BiasMetrics({
    required this.id,
    required this.auditRunId,
    required this.biasType,
    required this.severity,
    required this.description,
    required this.affectedGroups,
    required this.recommendations,
  });

  factory BiasMetrics.fromJson(Map<String, dynamic> json) {
    return BiasMetrics(
      id: json['id'] as String,
      auditRunId: json['auditRunId'] as String,
      biasType: json['biasType'] as String,
      severity: (json['severity'] as num).toDouble(),
      description: json['description'] as String,
      affectedGroups: List<String>.from(json['affectedGroups'] as List),
      recommendations: json['recommendations'] as Map<String, dynamic>,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'auditRunId': auditRunId,
      'biasType': biasType,
      'severity': severity,
      'description': description,
      'affectedGroups': affectedGroups,
      'recommendations': recommendations,
    };
  }
}

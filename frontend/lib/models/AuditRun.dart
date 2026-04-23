/// Data model for an audit run
class AuditRun {
  final String id;
  final String datasetName;
  final DateTime createdAt;
  final String status; // pending, running, completed, failed

  AuditRun({
    required this.id,
    required this.datasetName,
    required this.createdAt,
    required this.status,
  });

  factory AuditRun.fromJson(Map<String, dynamic> json) {
    return AuditRun(
      id: json['id'] as String,
      datasetName: json['datasetName'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      status: json['status'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'datasetName': datasetName,
      'createdAt': createdAt.toIso8601String(),
      'status': status,
    };
  }
}

/// Data model for dataset profiling information
class DatasetProfile {
  final String id;
  final String name;
  final int recordCount;
  final List<String> features;
  final Map<String, dynamic> statistics;

  DatasetProfile({
    required this.id,
    required this.name,
    required this.recordCount,
    required this.features,
    required this.statistics,
  });

  factory DatasetProfile.fromJson(Map<String, dynamic> json) {
    return DatasetProfile(
      id: json['id'] as String,
      name: json['name'] as String,
      recordCount: json['recordCount'] as int,
      features: List<String>.from(json['features'] as List),
      statistics: json['statistics'] as Map<String, dynamic>,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'recordCount': recordCount,
      'features': features,
      'statistics': statistics,
    };
  }
}

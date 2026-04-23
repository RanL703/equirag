import 'package:dio/dio.dart';

import '../models/audit_job.dart';
import '../utils/constants.dart';

class ApiService {
  ApiService([Dio? dio])
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: kApiBaseUrl,
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 10),
              ),
            );

  final Dio _dio;

  Future<Map<String, dynamic>> healthCheck() async {
    final response = await _dio.get<Map<String, dynamic>>('/health');
    return response.data ?? const <String, dynamic>{};
  }

  Future<Map<String, dynamic>> startAudit(AuditJob auditJob) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/audit/start',
      data: <String, dynamic>{
        'name': auditJob.name,
        'source_type': auditJob.sourceType.name,
        'csv_storage_path': auditJob.csvStoragePath,
        'protected_attributes': auditJob.protectedAttributes,
        'outcome_column': auditJob.outcomeColumn,
        'positive_outcome_value': auditJob.positiveOutcomeValue,
        'feature_columns': auditJob.featureColumns,
        'counterfactual_count': auditJob.counterfactualCount,
        'intersectional_enabled': auditJob.intersectionalEnabled,
        'regulatory_context': auditJob.regulatoryContext.name,
      },
    );
    return response.data ?? const <String, dynamic>{};
  }
}

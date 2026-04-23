import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/audit_job.dart';
import '../models/audit_results.dart';
import '../utils/constants.dart';

class ApiService {
  ApiService([Dio? dio])
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: kApiBaseUrl,
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 20),
              contentType: Headers.jsonContentType,
            ),
          );

  final Dio _dio;

  Future<Map<String, dynamic>> healthCheck() async {
    final response = await _dio.get<Map<String, dynamic>>('/health');
    return response.data ?? const <String, dynamic>{};
  }

  Future<AuditJob> startAudit(
    AuditJob auditJob, {
    required List<Map<String, String>> rows,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/audit/start',
      data: auditJob.toStartAuditJson(rows: rows),
    );
    final data = response.data ?? const <String, dynamic>{};
    return auditJob.copyWith(
      id: (data['audit_id'] ?? auditJob.id) as String,
      status: _statusFromString((data['status'] ?? 'queued') as String),
    );
  }

  Future<AuditJob> getAuditStatus(AuditJob auditJob) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/audit/${auditJob.id}/status',
    );
    final data = response.data ?? const <String, dynamic>{};
    return auditJob.copyWith(
      status: _statusFromString(
        (data['status'] ?? auditJob.status.name) as String,
      ),
      progressCounterfactuals: (data['progress_counterfactuals'] ?? 0) as int,
      errorMessage: data['error_message'] as String?,
      updatedAt: DateTime.now(),
    );
  }

  Future<AuditResults> getAuditResults(String auditId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/audit/$auditId/results',
    );
    return AuditResults.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<List<AuditJob>> listAudits() async {
    final response = await _dio.get<Map<String, dynamic>>('/audit/list');
    final audits =
        response.data?['audits'] as List<dynamic>? ?? const <dynamic>[];
    return audits
        .map((item) => AuditJob.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> deleteAudit(String auditId) async {
    await _dio.delete<void>('/audit/$auditId');
  }

  Future<Map<String, dynamic>> runRemediationSimulation({
    required String auditId,
    required Map<String, double> thresholdAdjustments,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/audit/$auditId/remediate',
      data: <String, dynamic>{'threshold_adjustments': thresholdAdjustments},
    );
    return response.data ?? const <String, dynamic>{};
  }
}

AuditStatus _statusFromString(String value) {
  return AuditStatus.values.firstWhere(
    (item) => item.name == value,
    orElse: () => AuditStatus.queued,
  );
}

final apiServiceProvider = Provider<ApiService>((ref) => ApiService());

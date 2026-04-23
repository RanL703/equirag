import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/audit_job.dart';
import '../models/audit_results.dart';
import '../providers/schema_config_provider.dart';
import '../services/api_service.dart';
import 'user_audits_provider.dart';

class AuditState {
  const AuditState({
    this.currentAudit,
    this.results,
    this.isLoading = false,
    this.errorMessage,
  });

  final AuditJob? currentAudit;
  final AuditResults? results;
  final bool isLoading;
  final String? errorMessage;

  AuditState copyWith({
    AuditJob? currentAudit,
    AuditResults? results,
    bool? isLoading,
    String? errorMessage,
  }) {
    return AuditState(
      currentAudit: currentAudit ?? this.currentAudit,
      results: results ?? this.results,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class AuditNotifier extends StateNotifier<AuditState> {
  AuditNotifier(this._ref) : super(const AuditState());

  final Ref _ref;

  Future<void> startAudit(SchemaConfigState schema) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final now = DateTime.now();
      final draft = AuditJob(
        id: '',
        userId: 'demo-user',
        createdAt: now,
        updatedAt: now,
        name: schema.auditName,
        sourceType: SourceType.csv,
        protectedAttributes: schema.protectedColumns
            .map((column) => column.name)
            .toList(),
        outcomeColumn: schema.outcomeColumn?.name,
        positiveOutcomeValue: schema.positiveOutcomeValue,
        featureColumns: schema.featureColumns,
        counterfactualCount: schema.counterfactualCount,
        intersectionalEnabled: schema.intersectionalEnabled,
        regulatoryContext: schema.regulatoryContext,
        status: AuditStatus.queued,
      );
      final started = await _ref
          .read(apiServiceProvider)
          .startAudit(draft, rows: schema.rows);
      _ref.read(userAuditsProvider.notifier).upsert(started);
      state = AuditState(currentAudit: started, isLoading: false);
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to start the audit. $error',
      );
    }
  }

  Future<void> pollCurrentAudit() async {
    final audit = state.currentAudit;
    if (audit == null || audit.status == AuditStatus.complete) {
      return;
    }

    try {
      final updated = await _ref.read(apiServiceProvider).getAuditStatus(audit);
      _ref.read(userAuditsProvider.notifier).upsert(updated);
      state = state.copyWith(currentAudit: updated, errorMessage: null);

      if (updated.status == AuditStatus.complete) {
        final results = await _ref
            .read(apiServiceProvider)
            .getAuditResults(updated.id);
        state = state.copyWith(results: results);
      }
    } catch (error) {
      state = state.copyWith(
        errorMessage: 'Unable to refresh audit progress. $error',
      );
    }
  }

  Future<void> loadAudit(String auditId) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      var audits =
          _ref.read(userAuditsProvider).valueOrNull ?? const <AuditJob>[];
      var selected = _findAudit(audits, auditId);
      if (selected == null) {
        await _ref.read(userAuditsProvider.notifier).load();
        audits =
            _ref.read(userAuditsProvider).valueOrNull ?? const <AuditJob>[];
        selected = _findAudit(audits, auditId);
      }
      if (selected == null) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Audit not found.',
        );
        return;
      }

      AuditResults? results;
      if (selected.status == AuditStatus.complete) {
        results = await _ref
            .read(apiServiceProvider)
            .getAuditResults(selected.id);
      }
      state = AuditState(
        currentAudit: selected,
        results: results,
        isLoading: false,
      );
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to load audit details. $error',
      );
    }
  }

  Future<Map<String, dynamic>> runRemediationSimulation(
    Map<String, double> thresholdAdjustments,
  ) async {
    final audit = state.currentAudit;
    if (audit == null) {
      throw StateError('No audit selected.');
    }
    return _ref
        .read(apiServiceProvider)
        .runRemediationSimulation(
          auditId: audit.id,
          thresholdAdjustments: thresholdAdjustments,
        );
  }

  Future<void> deleteCurrentAudit() async {
    final audit = state.currentAudit;
    if (audit == null) {
      return;
    }
    await _ref.read(apiServiceProvider).deleteAudit(audit.id);
    _ref.read(userAuditsProvider.notifier).remove(audit.id);
    state = const AuditState();
  }
}

AuditJob? _findAudit(List<AuditJob> audits, String auditId) {
  for (final audit in audits) {
    if (audit.id == auditId) {
      return audit;
    }
  }
  return null;
}

final auditProvider = StateNotifierProvider<AuditNotifier, AuditState>(
  (ref) => AuditNotifier(ref),
);

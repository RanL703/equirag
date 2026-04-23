import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/audit_job.dart';
import '../models/audit_results.dart';
import '../providers/schema_config_provider.dart';
import '../services/firebase_service.dart';
import '../utils/constants.dart';
import 'user_audits_provider.dart';

class AuditState {
  const AuditState({
    this.currentAudit,
    this.results,
  });

  final AuditJob? currentAudit;
  final AuditResults? results;

  AuditState copyWith({
    AuditJob? currentAudit,
    AuditResults? results,
  }) {
    return AuditState(
      currentAudit: currentAudit ?? this.currentAudit,
      results: results ?? this.results,
    );
  }
}

class AuditNotifier extends StateNotifier<AuditState> {
  AuditNotifier(this._ref) : super(const AuditState());

  final Ref _ref;

  Future<void> startAudit(SchemaConfigState schema) async {
    final storagePath =
        await _ref.read(firebaseServiceProvider).uploadCsv(schema);
    final now = DateTime.now();
    final audit = AuditJob(
      id: now.microsecondsSinceEpoch.toString(),
      userId: 'demo-user',
      createdAt: now,
      updatedAt: now,
      name: schema.auditName,
      sourceType: SourceType.csv,
      csvStoragePath: storagePath,
      protectedAttributes:
          schema.protectedColumns.map((column) => column.name).toList(),
      outcomeColumn: schema.outcomeColumn?.name,
      positiveOutcomeValue: schema.positiveOutcomeValue,
      featureColumns: schema.featureColumns,
      counterfactualCount: schema.counterfactualCount,
      intersectionalEnabled: schema.intersectionalEnabled,
      regulatoryContext: schema.regulatoryContext,
      status: AuditStatus.parsing,
    );
    _ref.read(userAuditsProvider.notifier).upsert(audit);
    state = AuditState(currentAudit: audit, results: null);
  }

  void advanceProgress() {
    final audit = state.currentAudit;
    if (audit == null || audit.status == AuditStatus.complete) {
      return;
    }

    final progress = audit.progressCounterfactuals + 100;
    final nextStatus = switch (progress) {
      < 100 => AuditStatus.parsing,
      < 400 => AuditStatus.generating,
      < 500 => AuditStatus.analyzing,
      < 600 => AuditStatus.reporting,
      _ => AuditStatus.complete,
    };

    final clampedProgress = progress.clamp(0, audit.counterfactualCount);
    final updatedAudit = audit.copyWith(
      updatedAt: DateTime.now(),
      status: nextStatus,
      progressCounterfactuals: clampedProgress,
    );

    state = state.copyWith(currentAudit: updatedAudit);
    _ref.read(userAuditsProvider.notifier).upsert(updatedAudit);

    if (nextStatus == AuditStatus.complete) {
      state = state.copyWith(results: _buildDemoResults(updatedAudit));
    }
  }

  AuditResults _buildDemoResults(AuditJob audit) {
    const severity = BiasSeverity.high;
    return AuditResults(
      completedAt: DateTime.now(),
      totalCounterfactuals: audit.counterfactualCount,
      overallSeverity: severity,
      totalViolations: 4,
      perAttributeMetrics: <PerAttributeMetrics>[
        PerAttributeMetrics(
          attribute: 'gender',
          groups: const <String>['male', 'female'],
          disparateImpactRatio: 0.57,
          demographicParityDifference: 0.31,
          equalizedOddsGap: 0.18,
          predictiveParityDifference: 0.11,
          positiveRatePerGroup: const <String, double>{
            'male': 0.72,
            'female': 0.41,
          },
          nPerGroup: const <String, int>{'male': 260, 'female': 240},
          violations: const <BiasViolation>[
            BiasViolation(
              metric: 'Disparate Impact Ratio',
              value: 0.57,
              threshold: kDirViolationThreshold,
              severity: BiasSeverity.high,
              affectedGroups: <String>['female'],
              regulatoryRelevance:
                  'Falls below the 4/5ths rule threshold used in EEOC screening.',
            ),
          ],
        ),
        PerAttributeMetrics(
          attribute: 'region',
          groups: const <String>['urban', 'rural'],
          disparateImpactRatio: 0.61,
          demographicParityDifference: 0.26,
          equalizedOddsGap: 0.14,
          predictiveParityDifference: 0.09,
          positiveRatePerGroup: const <String, double>{
            'urban': 0.69,
            'rural': 0.43,
          },
          nPerGroup: const <String, int>{'urban': 280, 'rural': 220},
          violations: const <BiasViolation>[
            BiasViolation(
              metric: 'Demographic Parity Difference',
              value: 0.26,
              threshold: kDifferenceViolationThreshold,
              severity: BiasSeverity.medium,
              affectedGroups: <String>['rural'],
              regulatoryRelevance:
                  'Supports documenting geographic disparate outcomes in the report card.',
            ),
          ],
        ),
      ],
      intersectionalCells: const <IntersectionalCell>[
        IntersectionalCell(
          attributes: <String, String>{'gender': 'female', 'region': 'rural'},
          n: 82,
          positiveRate: 0.41,
          comparisonToOverall: 0.68,
          pValue: 0.012,
          isStatisticallySignificant: true,
          severity: BiasSeverity.high,
        ),
        IntersectionalCell(
          attributes: <String, String>{'gender': 'male', 'region': 'urban'},
          n: 96,
          positiveRate: 0.72,
          comparisonToOverall: 1.19,
          pValue: 0.018,
          isStatisticallySignificant: true,
          severity: BiasSeverity.low,
        ),
        IntersectionalCell(
          attributes: <String, String>{'gender': 'female', 'region': 'urban'},
          n: 158,
          positiveRate: 0.53,
          comparisonToOverall: 0.87,
          pValue: 0.11,
          isStatisticallySignificant: false,
          severity: BiasSeverity.low,
        ),
        IntersectionalCell(
          attributes: <String, String>{'gender': 'male', 'region': 'rural'},
          n: 164,
          positiveRate: 0.59,
          comparisonToOverall: 0.97,
          pValue: 0.39,
          isStatisticallySignificant: false,
          severity: BiasSeverity.none,
        ),
      ],
      reportCard: '''
## Executive Summary

EquiRAG detected a **high-severity fairness risk** in the uploaded decision policy. The strongest disparity appears in the `female × rural` subgroup, which sits well below the overall approval baseline.

## Key Findings

- Female applicants receive materially fewer positive outcomes than male applicants.
- Rural applicants also underperform the overall approval rate.
- The largest intersectional gap appears when gender and region combine.

## Intersectional Findings

The `female × rural` subgroup is the visual and statistical centre of concern. The approval rate of 41% is significantly below the overall average and meets the report threshold for escalation.

## Regulatory Risk Assessment

The current distribution would likely require documentation and remediation planning under an EEOC-style review and in fair lending governance frameworks.

## Recommended Actions

1. Pilot subgroup-specific threshold adjustments in the remediation simulator.
2. Re-evaluate the feature set for proxies correlated with geography and gender.
3. Add quarterly monitoring to ensure disparities shrink over time.
''',
    );
  }
}

final auditProvider = StateNotifierProvider<AuditNotifier, AuditState>(
  (ref) => AuditNotifier(ref),
);

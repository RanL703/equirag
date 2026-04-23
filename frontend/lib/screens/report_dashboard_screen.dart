import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/audit_job.dart';
import '../providers/audit_provider.dart';
import '../widgets/bias_metric_card.dart';
import '../widgets/intersectional_heatmap.dart';
import '../widgets/report_card_renderer.dart';
import '../widgets/severity_badge.dart';

class ReportDashboardScreen extends ConsumerStatefulWidget {
  const ReportDashboardScreen({super.key, required this.auditId});

  final String auditId;

  @override
  ConsumerState<ReportDashboardScreen> createState() =>
      _ReportDashboardScreenState();
}

class _ReportDashboardScreenState extends ConsumerState<ReportDashboardScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(
      () => ref.read(auditProvider.notifier).loadAudit(widget.auditId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auditState = ref.watch(auditProvider);
    final audit = auditState.currentAudit;
    final results = auditState.results;

    if (auditState.isLoading && results == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (auditState.errorMessage != null) {
      return Scaffold(body: Center(child: Text(auditState.errorMessage!)));
    }

    if (audit == null || results == null) {
      return const Scaffold(
        body: Center(
          child: Text('Run an audit to unlock the report dashboard.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Report dashboard'),
        actions: <Widget>[
          TextButton(
            onPressed: () => context.go('/report/${widget.auditId}/remediate'),
            child: const Text('Run remediation simulator'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Wrap(
                      spacing: 20,
                      runSpacing: 20,
                      children: <Widget>[
                        SizedBox(
                          width: 520,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                audit.name,
                                style: Theme.of(
                                  context,
                                ).textTheme.displayMedium,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                '${results.totalCounterfactuals} counterfactuals • ${audit.protectedAttributes.length} protected attributes • ${results.totalViolations} violations',
                              ),
                            ],
                          ),
                        ),
                        SeverityBadge(severity: results.overallSeverity),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                ...results.perAttributeMetrics.map((metric) {
                  final severity = metric.violations.isEmpty
                      ? BiasSeverity.none
                      : metric.violations.first.severity;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: <Widget>[
                        SizedBox(
                          width: 360,
                          child: BiasMetricCard(
                            title: '${metric.attribute} • DIR',
                            value: metric.disparateImpactRatio,
                            threshold: 0.8,
                            severity: severity,
                            caption:
                                'Positive-rate ratio across ${metric.groups.join(' / ')}.',
                          ),
                        ),
                        SizedBox(
                          width: 360,
                          child: BiasMetricCard(
                            title: '${metric.attribute} • DPD',
                            value: metric.demographicParityDifference,
                            threshold: 0.1,
                            severity: severity,
                            caption:
                                'Absolute approval-rate spread across groups.',
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 12),
                Text(
                  'Intersectional heatmap',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                IntersectionalHeatmap(cells: results.intersectionalCells),
                const SizedBox(height: 24),
                Text(
                  'Report card',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                ReportCardRenderer(markdown: results.reportCard),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

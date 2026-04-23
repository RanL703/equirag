import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/audit_provider.dart';
import '../services/remediation_service.dart';
import '../widgets/bias_metric_card.dart';
import '../widgets/threshold_slider.dart';

class RemediationSimulatorScreen extends ConsumerStatefulWidget {
  const RemediationSimulatorScreen({
    super.key,
    required this.auditId,
  });

  final String auditId;

  @override
  ConsumerState<RemediationSimulatorScreen> createState() =>
      _RemediationSimulatorScreenState();
}

class _RemediationSimulatorScreenState
    extends ConsumerState<RemediationSimulatorScreen> {
  final Map<String, double> _thresholds = <String, double>{};
  final RemediationService _service = RemediationService();

  @override
  Widget build(BuildContext context) {
    final auditState = ref.watch(auditProvider);
    final results = auditState.results;

    if (results == null) {
      return const Scaffold(
        body: Center(child: Text('No report data available for simulation.')),
      );
    }

    final outcome = _service.simulate(
      results: results,
      thresholds: _thresholds,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Remediation simulator')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Threshold adjustment workspace',
                  style: Theme.of(context).textTheme.displayMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  'This first simulator pass recalculates projected subgroup rates client-side so we can iterate quickly before wiring the backend remediation endpoint.',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 20),
                ...results.perAttributeMetrics.expand((metric) {
                  return metric.groups.map((group) {
                    final key = '${metric.attribute}=$group';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ThresholdSlider(
                        label: 'Decision threshold for $key',
                        value: _thresholds[key] ?? 0.5,
                        onChanged: (value) {
                          setState(() {
                            _thresholds[key] = value;
                          });
                        },
                      ),
                    );
                  });
                }),
                const SizedBox(height: 16),
                Text(
                  'Projected metrics',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: outcome.metrics.map((metric) {
                    return SizedBox(
                      width: 340,
                      child: BiasMetricCard(
                        title: '${metric.attribute} • DIR',
                        value: metric.disparateImpactRatio,
                        threshold: 0.8,
                        severity: metric.violations.isEmpty
                            ? results.overallSeverity
                            : metric.violations.first.severity,
                        caption:
                            'Accuracy impact ${(outcome.accuracyImpact * 100).toStringAsFixed(1)}%',
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

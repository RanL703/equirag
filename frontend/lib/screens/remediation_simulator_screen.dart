import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/audit_results.dart';
import '../providers/audit_provider.dart';
import '../widgets/bias_metric_card.dart';
import '../widgets/threshold_slider.dart';

class RemediationSimulatorScreen extends ConsumerStatefulWidget {
  const RemediationSimulatorScreen({super.key, required this.auditId});

  final String auditId;

  @override
  ConsumerState<RemediationSimulatorScreen> createState() =>
      _RemediationSimulatorScreenState();
}

class _RemediationSimulatorScreenState
    extends ConsumerState<RemediationSimulatorScreen> {
  final Map<String, double> _thresholds = <String, double>{};
  List<PerAttributeMetrics> _resultingMetrics = const <PerAttributeMetrics>[];
  double? _accuracyImpact;
  String? _errorMessage;
  bool _isRunning = false;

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
    final results = auditState.results;

    if (auditState.isLoading && results == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (results == null) {
      return const Scaffold(
        body: Center(child: Text('No report data available for simulation.')),
      );
    }

    final metricsToRender = _resultingMetrics.isEmpty
        ? results.perAttributeMetrics
        : _resultingMetrics;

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
                  'Use subgroup thresholds to test how much the fairness metrics improve before you change the real serving pipeline.',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 20),
                ..._sliderGroups(results),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _isRunning ? null : _runSimulation,
                  child: Text(_isRunning ? 'Running…' : 'Recalculate metrics'),
                ),
                if (_errorMessage != null) ...<Widget>[
                  const SizedBox(height: 12),
                  Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  'Projected metrics',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                if (_accuracyImpact != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    'Estimated accuracy impact ${(100 * _accuracyImpact!).toStringAsFixed(1)}%',
                  ),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: metricsToRender.map((metric) {
                    final severity = metric.violations.isEmpty
                        ? auditState.results!.overallSeverity
                        : metric.violations.first.severity;
                    return SizedBox(
                      width: 340,
                      child: BiasMetricCard(
                        title: '${metric.attribute} • DIR',
                        value: metric.disparateImpactRatio,
                        threshold: 0.8,
                        severity: severity,
                        caption:
                            'DPD ${metric.demographicParityDifference.toStringAsFixed(2)}',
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

  List<Widget> _sliderGroups(AuditResults results) {
    return results.perAttributeMetrics.expand((metric) {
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
    }).toList();
  }

  Future<void> _runSimulation() async {
    setState(() {
      _isRunning = true;
      _errorMessage = null;
    });
    try {
      final response = await ref
          .read(auditProvider.notifier)
          .runRemediationSimulation(_thresholds);
      final metrics =
          (response['resulting_metrics'] as List<dynamic>? ?? const <dynamic>[])
              .map(
                (item) =>
                    PerAttributeMetrics.fromJson(item as Map<String, dynamic>),
              )
              .toList();
      setState(() {
        _resultingMetrics = metrics;
        _accuracyImpact = (response['accuracy_impact'] as num?)?.toDouble();
        _isRunning = false;
      });
    } catch (error) {
      setState(() {
        _isRunning = false;
        _errorMessage = 'Unable to run remediation simulation. $error';
      });
    }
  }
}

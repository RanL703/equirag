import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../utils/constants.dart';
import '../utils/theme.dart';

class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[Color(0xFFF4EFE6), Color(0xFFE5D7BE)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Wrap(
                spacing: 24,
                runSpacing: 24,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  SizedBox(
                    width: 560,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.75),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'SDG 10 • Bias auditing for real decisions',
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'EquiRAG turns model decisions into a compliance-ready fairness narrative.',
                          style: Theme.of(context).textTheme.displayLarge,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Upload a CSV, tag protected attributes, and watch the audit flow turn raw outcomes into metrics, heatmaps, and a report card your team can act on.',
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 32),
                        FilledButton(
                          onPressed: () => context.go(kRouteHome),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.ink,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 28,
                              vertical: 18,
                            ),
                          ),
                          child: const Text('Enter the workspace'),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 420,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const <Widget>[
                            _MetricCallout(
                              title: 'Counterfactual-ready',
                              body:
                                  'Audit configurations are structured for synthetic fairness probes and live progress tracking.',
                            ),
                            SizedBox(height: 18),
                            _MetricCallout(
                              title: 'Regulation-aware',
                              body:
                                  'EEOC, EU AI Act, and RBI framing stay visible from configuration through final report card.',
                            ),
                            SizedBox(height: 18),
                            _MetricCallout(
                              title: 'Remediation-first',
                              body:
                                  'Threshold simulation is built into the experience, so the dashboard leads naturally into action.',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricCallout extends StatelessWidget {
  const _MetricCallout({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(body, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../models/audit_job.dart';
import 'severity_badge.dart';

class BiasMetricCard extends StatelessWidget {
  const BiasMetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.threshold,
    required this.severity,
    this.caption,
  });

  final String title;
  final double value;
  final double threshold;
  final String? caption;
  final BiasSeverity severity;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                SeverityBadge(severity: severity),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              value.toStringAsFixed(2),
              style: Theme.of(context).textTheme.displayMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Threshold ${threshold.toStringAsFixed(2)}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (caption != null) ...<Widget>[
              const SizedBox(height: 14),
              Text(caption!, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ],
        ),
      ),
    );
  }
}

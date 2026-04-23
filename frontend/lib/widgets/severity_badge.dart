import 'package:flutter/material.dart';

import '../models/audit_job.dart';
import '../utils/constants.dart';
import '../utils/theme.dart';

class SeverityBadge extends StatelessWidget {
  const SeverityBadge({
    super.key,
    required this.severity,
  });

  final BiasSeverity severity;

  @override
  Widget build(BuildContext context) {
    final color = switch (severity) {
      BiasSeverity.none => AppTheme.moss,
      BiasSeverity.low => AppTheme.sky,
      BiasSeverity.medium => AppTheme.sun,
      BiasSeverity.high => AppTheme.rust,
      BiasSeverity.critical => Colors.black,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        kSeverityLabels[severity.name] ?? severity.name.toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

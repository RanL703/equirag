import 'package:flutter/material.dart';

import '../models/audit_job.dart';

class AuditHistoryRow extends StatelessWidget {
  const AuditHistoryRow({
    super.key,
    required this.audit,
    required this.onTap,
  });

  final AuditJob audit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      audit.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${audit.protectedAttributes.length} protected attributes • ${audit.counterfactualCount} counterfactuals',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              Text(audit.status.name.toUpperCase()),
            ],
          ),
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/audit_job.dart';
import '../../providers/audit_provider.dart';
import '../../widgets/progress_stepper.dart';

class AuditProgressScreen extends ConsumerStatefulWidget {
  const AuditProgressScreen({super.key});

  @override
  ConsumerState<AuditProgressScreen> createState() =>
      _AuditProgressScreenState();
}

class _AuditProgressScreenState extends ConsumerState<AuditProgressScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      ref.read(auditProvider.notifier).pollCurrentAudit();
      final audit = ref.read(auditProvider).currentAudit;
      if (audit?.status == AuditStatus.complete ||
          audit?.status == AuditStatus.error) {
        _timer?.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auditState = ref.watch(auditProvider);
    final audit = auditState.currentAudit;
    if (audit == null) {
      return const Scaffold(
        body: Center(child: Text('No active audit found.')),
      );
    }

    final activeIndex = switch (audit.status) {
      AuditStatus.parsing => 0,
      AuditStatus.generating => 1,
      AuditStatus.analyzing => 2,
      AuditStatus.reporting => 3,
      AuditStatus.complete => 4,
      _ => 0,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Audit in progress')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  audit.name,
                  style: Theme.of(context).textTheme.displayMedium,
                ),
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value:
                      (audit.progressCounterfactuals /
                              audit.counterfactualCount)
                          .clamp(0, 1),
                  minHeight: 14,
                ),
                const SizedBox(height: 12),
                Text(
                  '${audit.progressCounterfactuals}/${audit.counterfactualCount} counterfactuals processed',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                if (auditState.errorMessage != null) ...<Widget>[
                  const SizedBox(height: 12),
                  Text(
                    auditState.errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 28),
                ProgressStepper(
                  activeIndex: activeIndex,
                  labels: const <String>[
                    'Schema parsed',
                    'Generating counterfactuals',
                    'Running bias analysis',
                    'Computing intersectional metrics',
                    'Generating report card',
                  ],
                ),
                const Spacer(),
                if (audit.status == AuditStatus.complete)
                  FilledButton(
                    onPressed: () => context.go('/report/${audit.id}'),
                    child: const Text('Open report dashboard'),
                  ),
                if (audit.status == AuditStatus.error)
                  OutlinedButton(
                    onPressed: () => context.go('/home'),
                    child: const Text('Return home'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

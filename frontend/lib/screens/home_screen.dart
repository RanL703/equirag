import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/schema_config_provider.dart';
import '../providers/user_audits_provider.dart';
import '../utils/constants.dart';
import '../widgets/audit_history_row.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audits = ref.watch(userAuditsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('EquiRAG')),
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
                    padding: const EdgeInsets.all(28),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Bias audits with visible progress and visible tradeoffs.',
                                style: Theme.of(
                                  context,
                                ).textTheme.displayMedium,
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'Start with a CSV upload, move through schema tagging, then review the report dashboard and remediation simulator.',
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 20),
                        FilledButton(
                          onPressed: () {
                            ref.read(schemaConfigProvider.notifier).reset();
                            context.go(kRouteSourceSelection);
                          },
                          child: const Text('New audit'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Audit history',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                audits.when(
                  data: (items) => Column(
                    children: items
                        .map(
                          (audit) => Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: AuditHistoryRow(
                              audit: audit,
                              onTap: () => context.go('/report/${audit.id}'),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: CircularProgressIndicator(),
                  ),
                  error: (error, _) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text('Unable to load audit history: $error'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

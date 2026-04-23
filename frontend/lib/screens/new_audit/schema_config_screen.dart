import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/schema_config_provider.dart';
import '../../utils/constants.dart';
import '../../widgets/column_tagging_table.dart';

class SchemaConfigScreen extends ConsumerWidget {
  const SchemaConfigScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(schemaConfigProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('New audit • Schema')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Step 2: tag columns with intent',
                  style: Theme.of(context).textTheme.displayMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  'Mark one outcome column, at least one protected attribute, and keep the rest as features or ignored fields.',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 20),
                ColumnTaggingTable(
                  columns: state.columns,
                  onRoleChanged: (name, role) {
                    ref
                        .read(schemaConfigProvider.notifier)
                        .updateColumnRole(name, role);
                  },
                ),
                if (state.errorMessage != null) ...<Widget>[
                  const SizedBox(height: 16),
                  Text(
                    state.errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () {
                    final isValid = ref
                        .read(schemaConfigProvider.notifier)
                        .validate();
                    if (isValid) {
                      context.go(kRouteAuditConfig);
                    }
                  },
                  child: const Text('Continue to audit configuration'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

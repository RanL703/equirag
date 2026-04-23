import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/audit_job.dart';
import '../../providers/audit_provider.dart';
import '../../providers/schema_config_provider.dart';
import '../../utils/constants.dart';

class AuditConfigScreen extends ConsumerWidget {
  const AuditConfigScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(schemaConfigProvider);
    final notifier = ref.read(schemaConfigProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('New audit • Configuration')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 940),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Step 3: configure how deep the audit should go',
                  style: Theme.of(context).textTheme.displayMedium,
                ),
                const SizedBox(height: 18),
                TextFormField(
                  initialValue: state.auditName,
                  onChanged: notifier.setAuditName,
                  decoration: const InputDecoration(labelText: 'Audit name'),
                ),
                const SizedBox(height: 20),
                Text(
                  'Counterfactual count',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  children: kCounterfactualOptions.map((option) {
                    final selected = option == state.counterfactualCount;
                    return ChoiceChip(
                      label: Text('$option'),
                      selected: selected,
                      onSelected: (_) =>
                          notifier.setCounterfactualCount(option),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                SwitchListTile(
                  title: const Text('Enable intersectional analysis'),
                  value: state.intersectionalEnabled,
                  onChanged: notifier.setIntersectionalEnabled,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<RegulatoryContext>(
                  initialValue: state.regulatoryContext,
                  decoration: const InputDecoration(
                    labelText: 'Regulatory context',
                  ),
                  items: RegulatoryContext.values.map((contextValue) {
                    return DropdownMenuItem<RegulatoryContext>(
                      value: contextValue,
                      child: Text(_regulatoryLabel(contextValue)),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      notifier.setRegulatoryContext(value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: state.positiveOutcomeValue,
                  decoration: const InputDecoration(
                    labelText: 'Positive outcome value',
                  ),
                  items: state.availableOutcomeValues.map((value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      notifier.setPositiveOutcomeValue(value);
                    }
                  },
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () async {
                    await ref.read(auditProvider.notifier).startAudit(state);
                    final auditState = ref.read(auditProvider);
                    if (context.mounted && auditState.currentAudit != null) {
                      context.go(kRouteAuditProgress);
                    }
                  },
                  child: const Text('Launch audit run'),
                ),
                if (ref.watch(auditProvider).errorMessage != null) ...<Widget>[
                  const SizedBox(height: 12),
                  Text(
                    ref.watch(auditProvider).errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _regulatoryLabel(RegulatoryContext context) {
    return switch (context) {
      RegulatoryContext.none => 'None',
      RegulatoryContext.euAiAct => 'EU AI Act',
      RegulatoryContext.eeoc => 'EEOC (US)',
      RegulatoryContext.rbiFairLending => 'RBI Fair Lending (India)',
      RegulatoryContext.custom => 'Custom',
    };
  }
}

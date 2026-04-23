import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/schema_config_provider.dart';
import '../../utils/constants.dart';
import '../../utils/csv_parser.dart';

class SourceSelectionScreen extends ConsumerWidget {
  const SourceSelectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(schemaConfigProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('New audit • Source')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Step 1: upload the decision dataset',
                  style: Theme.of(context).textTheme.displayMedium,
                ),
                const SizedBox(height: 14),
                Text(
                  'This first slice supports CSV uploads. API probing stays on deck for the next backend section.',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text('CSV upload'),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () => _pickCsv(context, ref),
                          child: const Text('Choose CSV file'),
                        ),
                        if (state.fileName.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 18),
                          Text(
                            '${state.fileName} • ${state.rowCount} rows • ${state.columns.length} columns',
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () => context.go(kRouteSchemaConfig),
                            child: const Text('Continue to schema setup'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickCsv(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>['csv'],
      withData: true,
    );
    final file = result?.files.singleOrNull;
    if (file == null || file.bytes == null) {
      return;
    }

    try {
      final parsed = parseCsvBytes(
        fileName: file.name,
        bytes: file.bytes!,
      );
      ref.read(schemaConfigProvider.notifier).setParsedCsv(parsed);
    } on FormatException catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

class ReportCardRenderer extends StatelessWidget {
  const ReportCardRenderer({
    super.key,
    required this.markdown,
  });

  final String markdown;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: MarkdownBody(
          data: markdown,
          selectable: true,
          styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
            h2: Theme.of(context).textTheme.headlineMedium,
            p: Theme.of(context).textTheme.bodyLarge,
            listBullet: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      ),
    );
  }
}

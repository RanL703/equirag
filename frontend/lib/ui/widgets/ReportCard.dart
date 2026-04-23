import 'package:flutter/material.dart';

/// Widget for displaying individual bias audit report cards
class ReportCard extends StatelessWidget {
  final String title;
  final String description;
  final double severity;
  final List<String> affectedGroups;
  final VoidCallback onTap;

  const ReportCard({
    Key? key,
    required this.title,
    required this.description,
    required this.severity,
    required this.affectedGroups,
    required this.onTap,
  }) : super(key: key);

  Color _getSeverityColor(double severity) {
    if (severity >= 0.7) return Colors.red;
    if (severity >= 0.4) return Colors.orange;
    return Colors.yellow;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(8.0),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: _getSeverityColor(severity),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '${(severity * 100).toInt()}%',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(description),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: affectedGroups
                    .map((group) => Chip(label: Text(group)))
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

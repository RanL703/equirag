import 'package:flutter/material.dart';

import '../models/audit_job.dart';
import '../models/audit_results.dart';
import '../utils/theme.dart';

class IntersectionalHeatmap extends StatelessWidget {
  const IntersectionalHeatmap({
    super.key,
    required this.cells,
  });

  final List<IntersectionalCell> cells;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 900 ? 4 : 2;
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: cells.map((cell) {
            return SizedBox(
              width: constraints.maxWidth / columns - 14,
              child: _HeatmapCell(cell: cell),
            );
          }).toList(),
        );
      },
    );
  }
}

class _HeatmapCell extends StatelessWidget {
  const _HeatmapCell({required this.cell});

  final IntersectionalCell cell;

  @override
  Widget build(BuildContext context) {
    final tone = switch (cell.severity) {
      BiasSeverity.none => AppTheme.moss,
      BiasSeverity.low => AppTheme.sky,
      BiasSeverity.medium => AppTheme.sun,
      BiasSeverity.high => AppTheme.rust,
      BiasSeverity.critical => Colors.black,
    };

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () {
        showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(cell.subgroupKey),
            content: Text(
              'n = ${cell.n}\n'
              'Approval rate = ${(cell.positiveRate * 100).toStringAsFixed(1)}%\n'
              'Comparison to overall = ${(cell.comparisonToOverall * 100).toStringAsFixed(0)}%\n'
              'p-value = ${cell.pValue.toStringAsFixed(3)}',
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: tone.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              cell.subgroupKey,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '${(cell.positiveRate * 100).toStringAsFixed(0)}%',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 34,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              cell.isStatisticallySignificant
                  ? 'Statistically significant'
                  : 'Monitor this subgroup',
              style: const TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}

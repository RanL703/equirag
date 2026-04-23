import 'package:flutter/material.dart';

import '../models/audit_job.dart';
import '../providers/schema_config_provider.dart';
import '../utils/csv_parser.dart';

class ColumnTaggingTable extends StatelessWidget {
  const ColumnTaggingTable({
    super.key,
    required this.columns,
    required this.onRoleChanged,
  });

  final List<ColumnSchema> columns;
  final void Function(String name, ColumnRole role) onRoleChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: const <DataColumn>[
              DataColumn(label: Text('Column')),
              DataColumn(label: Text('Type')),
              DataColumn(label: Text('Preview')),
              DataColumn(label: Text('Nulls')),
              DataColumn(label: Text('Role')),
            ],
            rows: columns.map((column) {
              return DataRow(
                cells: <DataCell>[
                  DataCell(Text(column.name)),
                  DataCell(Text(_typeLabel(column.type))),
                  DataCell(Text(column.uniqueValues.take(3).join(', '))),
                  DataCell(Text('${column.nullCount}')),
                  DataCell(
                    DropdownButton<ColumnRole>(
                      value: column.role,
                      onChanged: (value) {
                        if (value != null) {
                          onRoleChanged(column.name, value);
                        }
                      },
                      items: ColumnRole.values.map((role) {
                        return DropdownMenuItem<ColumnRole>(
                          value: role,
                          child: Text(_roleLabel(role)),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  String _typeLabel(CsvColumnType type) {
    return switch (type) {
      CsvColumnType.numeric => 'numeric',
      CsvColumnType.categorical => 'categorical',
      CsvColumnType.booleanType => 'boolean',
    };
  }

  String _roleLabel(ColumnRole role) {
    return switch (role) {
      ColumnRole.protectedAttribute => 'protected_attribute',
      ColumnRole.outcome => 'outcome',
      ColumnRole.feature => 'feature',
      ColumnRole.ignore => 'ignore',
    };
  }
}

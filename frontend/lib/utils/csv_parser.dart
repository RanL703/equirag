import 'dart:convert';

import 'package:csv/csv.dart';

enum CsvColumnType { numeric, categorical, booleanType }

class ParsedCsvColumn {
  const ParsedCsvColumn({
    required this.name,
    required this.type,
    required this.uniqueValues,
    required this.nullCount,
    required this.sampleValues,
  });

  final String name;
  final CsvColumnType type;
  final List<String> uniqueValues;
  final int nullCount;
  final List<String> sampleValues;
}

class ParsedCsvFile {
  const ParsedCsvFile({
    required this.fileName,
    required this.rowCount,
    required this.columns,
    required this.rows,
  });

  final String fileName;
  final int rowCount;
  final List<ParsedCsvColumn> columns;
  final List<Map<String, String>> rows;
}

ParsedCsvFile parseCsvBytes({
  required String fileName,
  required List<int> bytes,
}) {
  final source = utf8
      .decode(bytes, allowMalformed: true)
      .replaceFirst('\ufeff', '');
  final table = const CsvDecoder(
    dynamicTyping: false,
    skipEmptyLines: true,
  ).convert(source);
  if (table.isEmpty) {
    throw const FormatException('The CSV file is empty.');
  }

  final headers = table.first.map((value) => '$value'.trim()).toList();
  final dataRows = table
      .skip(1)
      .where((row) => row.any((cell) => '$cell'.trim().isNotEmpty))
      .map(
        (row) => <String, String>{
          for (var index = 0; index < headers.length; index++)
            headers[index]: index < row.length ? '${row[index]}'.trim() : '',
        },
      )
      .toList();

  final columns = <ParsedCsvColumn>[];
  for (final header in headers) {
    final values = dataRows.map((row) => row[header] ?? '').toList();
    final nonEmpty = values.where((value) => value.isNotEmpty).toList();
    final unique = nonEmpty.toSet().toList()..sort();
    final inferredType = _inferType(unique);

    columns.add(
      ParsedCsvColumn(
        name: header,
        type: inferredType,
        uniqueValues: unique.take(12).toList(),
        nullCount: values.where((value) => value.isEmpty).length,
        sampleValues: unique.take(3).toList(),
      ),
    );
  }

  return ParsedCsvFile(
    fileName: fileName,
    rowCount: dataRows.length,
    columns: columns,
    rows: dataRows,
  );
}

CsvColumnType _inferType(List<String> uniqueValues) {
  if (uniqueValues.isNotEmpty &&
      uniqueValues.every(
        (value) => const [
          'true',
          'false',
          '0',
          '1',
          'yes',
          'no',
        ].contains(value.toLowerCase()),
      )) {
    return CsvColumnType.booleanType;
  }

  if (uniqueValues.isNotEmpty &&
      uniqueValues.every((value) => double.tryParse(value) != null)) {
    return CsvColumnType.numeric;
  }

  return CsvColumnType.categorical;
}

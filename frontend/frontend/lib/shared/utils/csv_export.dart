import 'csv_export_io.dart'
    if (dart.library.js_interop) 'csv_export_web.dart' as impl;

String escapeCsvCell(Object? value) {
  if (value == null) return '';
  final text = value.toString();
  if (RegExp('[",\n\r]').hasMatch(text)) {
    return '"${text.replaceAll('"', '""')}"';
  }
  return text;
}

String buildCsvContent(List<String> headers, List<List<Object?>> rows) {
  final lines = <String>[
    headers.map(escapeCsvCell).join(','),
    ...rows.map((row) => row.map(escapeCsvCell).join(',')),
  ];
  return '\uFEFF${lines.join('\r\n')}';
}

Future<String> downloadCsvFile(
  String filename,
  List<String> headers,
  List<List<Object?>> rows,
) {
  final resolvedName = filename.endsWith('.csv') ? filename : '$filename.csv';
  final content = buildCsvContent(headers, rows);
  return impl.saveCsvFile(resolvedName, content);
}

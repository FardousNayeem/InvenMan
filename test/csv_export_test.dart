import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:invenman/services/export/csv_export_service.dart';

void main() {
  test('quotes commas, quotes and newlines', () {
    expect(CsvExportService.cell('Rahim, Uttara'), '"Rahim, Uttara"');
    expect(CsvExportService.cell('5" screen'), '"5"" screen"');
    expect(CsvExportService.cell('line\nbreak'), '"line\nbreak"');
  });

  test('neutralises spreadsheet formulas', () {
    expect(CsvExportService.cell('=HYPERLINK("x")'), '"\'=HYPERLINK(""x"")"');
    expect(CsvExportService.cell('+8801711'), "'+8801711");
    expect(CsvExportService.cell('@SUM(A1)'), "'@SUM(A1)");
  });

  test('numbers stay numeric', () {
    expect(CsvExportService.cell(-250.0), '-250');
    expect(CsvExportService.cell(12.5), '12.5');
    expect(CsvExportService.cell(null), '');
  });

  test('output starts with a UTF-8 BOM and uses CRLF', () {
    final bytes = CsvExportService.encode([
      ['Name', 'Qty'],
      ['Café crème', 2],
    ]);
    expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
    expect(utf8.decode(bytes.skip(3).toList()), 'Name,Qty\r\nCafé crème,2\r\n');
  });
}

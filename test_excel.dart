import 'dart:io';
import 'package:excel_plus/excel_plus.dart';

void main() {
  final file = File('/home/efrail/.local/share/pdfsorucozum/workspaces/pdfsorucozum/test.xlsx');
  if (file.existsSync()) {
    var bytes = file.readAsBytesSync();
    var excel = Excel.decodeBytes(bytes);
    print('Tables: ${excel.tables.keys}');
    for (var table in excel.tables.keys) {
      print('Table: $table');
      print('Max rows: ${excel.tables[table]?.maxRows}');
      print('Rows:');
      for (var row in excel.tables[table]!.rows) {
        print(row.map((e) => e?.value).toList());
      }
    }
  } else {
    print('File not found');
  }
}

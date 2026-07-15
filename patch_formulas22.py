import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# Add imports
imports_old = """import 'package:math_expressions/math_expressions.dart';"""
imports_new = """import 'package:math_expressions/math_expressions.dart';
import 'package:excel_plus/excel_plus.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';"""
if "import 'package:excel_plus/excel_plus.dart';" not in content:
    content = content.replace(imports_old, imports_new)

# Add export methods
methods_old = """  void _updateFormulaBar() {"""
methods_new = """
  Future<void> _exportToExcel() async {
    if (stateManager == null) return;
    try {
      var excel = Excel.createExcel();
      Sheet sheetObject = excel['Sheet1'];
      
      int rowCount = stateManager!.refRows.length;
      int colCount = stateManager!.columns.length;
      
      for (int r = 0; r < rowCount; r++) {
         int excelCol = 0;
         for (int c = 0; c < colCount; c++) {
            String field = stateManager!.columns[c].field;
            if (field == '_row_indicator') continue; // Sütun başlıklarını atla
            
            String val = stateManager!.refRows[r].cells[field]?.value?.toString() ?? '';
            bool isFormula = val.startsWith('=');
            String displayVal = isFormula ? _evaluateFormula(val) : val;
            
            sheetObject.updateCell(CellIndex.indexByColumnRow(columnIndex: excelCol, rowIndex: r), TextCellValue(displayVal));
            excelCol++;
         }
      }
      
      final directory = await getApplicationDocumentsDirectory();
      final String filePath = '${directory.path}/Tablo_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      final fileBytes = excel.save();
      if (fileBytes != null) {
         File(filePath).writeAsBytesSync(fileBytes);
         ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Excel kaydedildi: $filePath')));
      }
    } catch(e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Hata: $e')));
    }
  }

  Future<void> _exportToPdf({bool printMode = false}) async {
    if (stateManager == null) return;
    try {
       final pdf = pw.Document();
       
       int rowCount = stateManager!.refRows.length;
       int colCount = stateManager!.columns.length;
       
       List<List<String>> data = [];
       for (int r = 0; r < rowCount; r++) {
          List<String> rowData = [];
          for (int c = 0; c < colCount; c++) {
             String field = stateManager!.columns[c].field;
             if (field == '_row_indicator') continue;
             String val = stateManager!.refRows[r].cells[field]?.value?.toString() ?? '';
             bool isFormula = val.startsWith('=');
             String displayVal = isFormula ? _evaluateFormula(val) : val;
             rowData.add(displayVal);
          }
          data.add(rowData);
       }
       
       pdf.addPage(
          pw.MultiPage(
             pageFormat: PdfPageFormat.a4,
             build: (context) {
                return [
                   pw.TableHelper.fromTextArray(
                      data: data,
                      border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
                      cellAlignment: pw.Alignment.centerLeft,
                   )
                ];
             }
          )
       );
       
       if (printMode) {
          await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
       } else {
          final directory = await getApplicationDocumentsDirectory();
          final String filePath = '${directory.path}/Tablo_${DateTime.now().millisecondsSinceEpoch}.pdf';
          final file = File(filePath);
          await file.writeAsBytes(await pdf.save());
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF kaydedildi: $filePath')));
       }
    } catch(e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Hata: $e')));
    }
  }

  void _updateFormulaBar() {"""
if "Future<void> _exportToExcel() async {" not in content:
    content = content.replace(methods_old, methods_new)


# Add UI Buttons
buttons_old = """                  IconButton(
                    icon: const Icon(Icons.add_column_left),
                    onPressed: _addColumn,
                    tooltip: 'Sütun Ekle',
                  ),
                  const SizedBox(width: 8),"""
buttons_new = """                  IconButton(
                    icon: const Icon(Icons.add_column_left),
                    onPressed: _addColumn,
                    tooltip: 'Sütun Ekle',
                  ),
                  const SizedBox(width: 8),
                  Container(width: 1, height: 24, color: Colors.grey, margin: const EdgeInsets.symmetric(horizontal: 4)),
                  IconButton(
                    icon: const Icon(Icons.file_download, color: Colors.green),
                    onPressed: _exportToExcel,
                    tooltip: 'Excel Olarak İndir',
                  ),
                  IconButton(
                    icon: const Icon(Icons.picture_as_pdf, color: Colors.red),
                    onPressed: () => _exportToPdf(printMode: false),
                    tooltip: 'PDF Olarak Kaydet',
                  ),
                  IconButton(
                    icon: const Icon(Icons.print, color: Colors.blue),
                    onPressed: () => _exportToPdf(printMode: true),
                    tooltip: 'Yazdır',
                  ),
                  Container(width: 1, height: 24, color: Colors.grey, margin: const EdgeInsets.symmetric(horizontal: 4)),
                  const SizedBox(width: 8),"""
content = content.replace(buttons_old, buttons_new)

with open(file_path, 'w') as f:
    f.write(content)

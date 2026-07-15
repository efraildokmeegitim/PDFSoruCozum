import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# Insert new formulas
text_formulas_old = """          final ifMatch = RegExp(r'^IF\\(([^><=!]+)([><=!]+)([^,]+),\\s*([^,]+),\\s*([^\\)]+)\\)$').firstMatch(expression);"""

text_formulas_new = """          final charMatch = RegExp(r'^CHAR\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (charMatch != null) {
            int? v = int.tryParse(_getStringValue(charMatch.group(1)!));
            if (v != null && v > 0 && v <= 1114111) {
               stateManager!.changeCellValue(cell, String.fromCharCode(v));
            }
            continue;
          }

          final codeMatch = RegExp(r'^CODE\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (codeMatch != null) {
            String v = _getStringValue(codeMatch.group(1)!);
            if (v.isNotEmpty) {
               stateManager!.changeCellValue(cell, v.codeUnitAt(0).toString());
            }
            continue;
          }

          final cleanMatch = RegExp(r'^CLEAN\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (cleanMatch != null) {
            String v = _getStringValue(cleanMatch.group(1)!);
            stateManager!.changeCellValue(cell, v.replaceAll(RegExp(r'[\\x00-\\x1F]'), ''));
            continue;
          }

          final tMatch = RegExp(r'^T\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (tMatch != null) {
            String v = _getStringValue(tMatch.group(1)!);
            if (double.tryParse(v) != null) {
               stateManager!.changeCellValue(cell, '');
            } else {
               stateManager!.changeCellValue(cell, v);
            }
            continue;
          }

          final nMatch = RegExp(r'^N\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (nMatch != null) {
            String v = _getStringValue(nMatch.group(1)!);
            double? d = double.tryParse(v);
            stateManager!.changeCellValue(cell, d != null ? d.toString() : '0');
            continue;
          }

          final fixedMatch = RegExp(r'^FIXED\\(([A-Z]+\\d+),\\s*(\\d+)\\)$').firstMatch(expression);
          if (fixedMatch != null) {
            double? v = double.tryParse(_getStringValue(fixedMatch.group(1)!));
            int? dec = int.tryParse(fixedMatch.group(2)!);
            if (v != null && dec != null) {
               stateManager!.changeCellValue(cell, v.toStringAsFixed(dec));
            }
            continue;
          }

          final isErrMatch = RegExp(r'^ISERROR\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (isErrMatch != null) {
            String v = _getStringValue(isErrMatch.group(1)!);
            stateManager!.changeCellValue(cell, (v == '#VALUE!' || v == '#ERROR!') ? 'TRUE' : 'FALSE');
            continue;
          }

          final ifMatch = RegExp(r'^IF\\(([^><=!]+)([><=!]+)([^,]+),\\s*([^,]+),\\s*([^\\)]+)\\)$').firstMatch(expression);"""

content = content.replace(text_formulas_old, text_formulas_new)

with open(file_path, 'w') as f:
    f.write(content)

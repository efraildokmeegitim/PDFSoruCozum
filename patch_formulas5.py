import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# Insert new text formulas and functions
text_formulas_old = """          final ifMatch = RegExp(r'^IF\\(([^><=!]+)([><=!]+)([^,]+),\\s*([^,]+),\\s*([^\\)]+)\\)$').firstMatch(expression);"""

text_formulas_new = """          final modMatch = RegExp(r'^MOD\\(([A-Z]+\\d+),\\s*([^,]+)\\)$').firstMatch(expression);
          if (modMatch != null) {
            double? v1 = double.tryParse(_getStringValue(modMatch.group(1)!));
            double? v2 = double.tryParse(modMatch.group(2)!) ?? double.tryParse(_getStringValue(modMatch.group(2)!));
            if (v1 != null && v2 != null && v2 != 0) {
              stateManager!.changeCellValue(cell, (v1 % v2).toString());
            }
            continue;
          }

          final powerMatch = RegExp(r'^POWER\\(([A-Z]+\\d+),\\s*([^,]+)\\)$').firstMatch(expression);
          if (powerMatch != null) {
            double? v1 = double.tryParse(_getStringValue(powerMatch.group(1)!));
            double? v2 = double.tryParse(powerMatch.group(2)!) ?? double.tryParse(_getStringValue(powerMatch.group(2)!));
            if (v1 != null && v2 != null) {
              stateManager!.changeCellValue(cell, math.pow(v1, v2).toString());
            }
            continue;
          }

          final isNumMatch = RegExp(r'^ISNUMBER\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (isNumMatch != null) {
            String val = _getStringValue(isNumMatch.group(1)!);
            bool isNum = double.tryParse(val) != null;
            stateManager!.changeCellValue(cell, isNum ? 'TRUE' : 'FALSE');
            continue;
          }

          final isTextMatch = RegExp(r'^ISTEXT\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (isTextMatch != null) {
            String val = _getStringValue(isTextMatch.group(1)!);
            bool isText = double.tryParse(val) == null && val.isNotEmpty;
            stateManager!.changeCellValue(cell, isText ? 'TRUE' : 'FALSE');
            continue;
          }

          final isBlankMatch = RegExp(r'^ISBLANK\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (isBlankMatch != null) {
            String val = _getStringValue(isBlankMatch.group(1)!);
            stateManager!.changeCellValue(cell, val.isEmpty ? 'TRUE' : 'FALSE');
            continue;
          }

          final findMatch = RegExp(r'^FIND\\(([^,]+),\\s*([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (findMatch != null) {
            String textToFind = findMatch.group(1)!.trim().replaceAll('"', '').replaceAll("'", "");
            String val = _getStringValue(findMatch.group(2)!);
            int idx = val.indexOf(textToFind);
            if (idx != -1) {
              stateManager!.changeCellValue(cell, (idx + 1).toString()); // 1-based index
            } else {
              stateManager!.changeCellValue(cell, '#VALUE!');
            }
            continue;
          }

          final ifMatch = RegExp(r'^IF\\(([^><=!]+)([><=!]+)([^,]+),\\s*([^,]+),\\s*([^\\)]+)\\)$').firstMatch(expression);"""

content = content.replace(text_formulas_old, text_formulas_new)

with open(file_path, 'w') as f:
    f.write(content)

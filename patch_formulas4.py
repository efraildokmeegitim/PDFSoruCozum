import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# Insert new text formulas and functions
text_formulas_old = """          final ifMatch = RegExp(r'^IF\\(([^><=!]+)([><=!]+)([^,]+),\\s*([^,]+),\\s*([^\\)]+)\\)$').firstMatch(expression);"""

text_formulas_new = """          final subMatch = RegExp(r'^SUBSTITUTE\\(([A-Z]+\\d+),\\s*([^,]+),\\s*([^\\)]+)\\)$').firstMatch(expression);
          if (subMatch != null) {
            String val = _getStringValue(subMatch.group(1)!);
            String oldT = subMatch.group(2)!.trim().replaceAll('"', '').replaceAll("'", "");
            String newT = subMatch.group(3)!.trim().replaceAll('"', '').replaceAll("'", "");
            stateManager!.changeCellValue(cell, val.replaceAll(oldT, newT));
            continue;
          }
          
          final exactMatch = RegExp(r'^EXACT\\(([A-Z]+\\d+),\\s*([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (exactMatch != null) {
            String val1 = _getStringValue(exactMatch.group(1)!);
            String val2 = _getStringValue(exactMatch.group(2)!);
            stateManager!.changeCellValue(cell, val1 == val2 ? 'TRUE' : 'FALSE');
            continue;
          }
          
          final ceilMatch = RegExp(r'^CEILING\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (ceilMatch != null) {
            double? v = double.tryParse(_getStringValue(ceilMatch.group(1)!));
            if (v != null) stateManager!.changeCellValue(cell, v.ceil().toString());
            continue;
          }

          final floorMatch = RegExp(r'^FLOOR\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (floorMatch != null) {
            double? v = double.tryParse(_getStringValue(floorMatch.group(1)!));
            if (v != null) stateManager!.changeCellValue(cell, v.floor().toString());
            continue;
          }

          final intMatch = RegExp(r'^INT\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (intMatch != null) {
            double? v = double.tryParse(_getStringValue(intMatch.group(1)!));
            if (v != null) stateManager!.changeCellValue(cell, v.truncate().toString());
            continue;
          }

          final isEvenMatch = RegExp(r'^ISEVEN\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (isEvenMatch != null) {
            int? v = int.tryParse(_getStringValue(isEvenMatch.group(1)!));
            if (v != null) stateManager!.changeCellValue(cell, (v % 2 == 0) ? 'TRUE' : 'FALSE');
            continue;
          }

          final isOddMatch = RegExp(r'^ISODD\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (isOddMatch != null) {
            int? v = int.tryParse(_getStringValue(isOddMatch.group(1)!));
            if (v != null) stateManager!.changeCellValue(cell, (v % 2 != 0) ? 'TRUE' : 'FALSE');
            continue;
          }

          final ifMatch = RegExp(r'^IF\\(([^><=!]+)([><=!]+)([^,]+),\\s*([^,]+),\\s*([^\\)]+)\\)$').firstMatch(expression);"""

content = content.replace(text_formulas_old, text_formulas_new)

# Insert COUNTA into the range function regex
range_regex_old = """final regex = RegExp(r'(SUM|AVG|MAX|MIN|COUNT|MEDIAN|STDEV|PRODUCT)\\(([A-Z]+\\d+:[A-Z]+\\d+)\\)');"""
range_regex_new = """final regex = RegExp(r'(SUM|AVG|MAX|MIN|COUNT|COUNTA|MEDIAN|STDEV|PRODUCT)\\(([A-Z]+\\d+:[A-Z]+\\d+)\\)');"""
content = content.replace(range_regex_old, range_regex_new)

counta_logic_old = """} else if (func == 'COUNT') {
              return vals.length.toString();"""
counta_logic_new = """} else if (func == 'COUNT') {
              return vals.length.toString();
            } else if (func == 'COUNTA') {
              final strVals = _getStringsInRange(range);
              return strVals.where((e) => e.trim().isNotEmpty).length.toString();"""
content = content.replace(counta_logic_old, counta_logic_new)

with open(file_path, 'w') as f:
    f.write(content)

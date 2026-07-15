import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# Insert new text formulas and functions
text_formulas_old = """          final ifMatch = RegExp(r'^IF\\(([^><=!]+)([><=!]+)([^,]+),\\s*([^,]+),\\s*([^\\)]+)\\)$').firstMatch(expression);"""

text_formulas_new = """          final signMatch = RegExp(r'^SIGN\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (signMatch != null) {
            double? v = double.tryParse(_getStringValue(signMatch.group(1)!));
            if (v != null) {
               stateManager!.changeCellValue(cell, v.sign.toString());
            }
            continue;
          }

          final reptMatch = RegExp(r'^REPT\\(([A-Z]+\\d+),\\s*(\\d+)\\)$').firstMatch(expression);
          if (reptMatch != null) {
            String v = _getStringValue(reptMatch.group(1)!);
            int? times = int.tryParse(reptMatch.group(2)!);
            if (times != null) {
               stateManager!.changeCellValue(cell, v * times);
            }
            continue;
          }

          final degMatch = RegExp(r'^DEGREES\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (degMatch != null) {
            double? v = double.tryParse(_getStringValue(degMatch.group(1)!));
            if (v != null) {
               stateManager!.changeCellValue(cell, (v * 180 / math.pi).toString());
            }
            continue;
          }

          final radMatch = RegExp(r'^RADIANS\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (radMatch != null) {
            double? v = double.tryParse(_getStringValue(radMatch.group(1)!));
            if (v != null) {
               stateManager!.changeCellValue(cell, (v * math.pi / 180).toString());
            }
            continue;
          }

          final romanMatch = RegExp(r'^ROMAN\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (romanMatch != null) {
            int? v = int.tryParse(_getStringValue(romanMatch.group(1)!));
            if (v != null && v > 0 && v < 4000) {
               const val = [1000, 900, 500, 400, 100, 90, 50, 40, 10, 9, 5, 4, 1];
               const rom = ["M", "CM", "D", "CD", "C", "XC", "L", "XL", "X", "IX", "V", "IV", "I"];
               String result = '';
               int num = v;
               for (int i = 0; i < val.length; i++) {
                 while (num >= val[i]) {
                   result += rom[i];
                   num -= val[i];
                 }
               }
               stateManager!.changeCellValue(cell, result);
            }
            continue;
          }

          final ifMatch = RegExp(r'^IF\\(([^><=!]+)([><=!]+)([^,]+),\\s*([^,]+),\\s*([^\\)]+)\\)$').firstMatch(expression);"""

content = content.replace(text_formulas_old, text_formulas_new)

with open(file_path, 'w') as f:
    f.write(content)

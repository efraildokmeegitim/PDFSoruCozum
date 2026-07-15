import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# Insert new formulas
text_formulas_old = """          final ifMatch = RegExp(r'^IF\\(([^><=!]+)([><=!]+)([^,]+),\\s*([^,]+),\\s*([^\\)]+)\\)$').firstMatch(expression);"""

text_formulas_new = """          final factMatch = RegExp(r'^FACT\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (factMatch != null) {
            int? v = int.tryParse(_getStringValue(factMatch.group(1)!));
            if (v != null && v >= 0) {
               int res = 1;
               for (int i = 2; i <= v; i++) res *= i;
               stateManager!.changeCellValue(cell, res.toString());
            }
            continue;
          }

          final log10Match = RegExp(r'^LOG10\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (log10Match != null) {
            double? v = double.tryParse(_getStringValue(log10Match.group(1)!));
            if (v != null && v > 0) {
               stateManager!.changeCellValue(cell, (math.log(v) / math.ln10).toString());
            }
            continue;
          }

          final lnMatch = RegExp(r'^LN\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (lnMatch != null) {
            double? v = double.tryParse(_getStringValue(lnMatch.group(1)!));
            if (v != null && v > 0) {
               stateManager!.changeCellValue(cell, math.log(v).toString());
            }
            continue;
          }

          final expMatch = RegExp(r'^EXP\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (expMatch != null) {
            double? v = double.tryParse(_getStringValue(expMatch.group(1)!));
            if (v != null) {
               stateManager!.changeCellValue(cell, math.exp(v).toString());
            }
            continue;
          }

          final yearMatch = RegExp(r'^YEAR\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (yearMatch != null) {
            DateTime? dt = DateTime.tryParse(_getStringValue(yearMatch.group(1)!));
            if (dt != null) {
               stateManager!.changeCellValue(cell, dt.year.toString());
            }
            continue;
          }

          final monthMatch = RegExp(r'^MONTH\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (monthMatch != null) {
            DateTime? dt = DateTime.tryParse(_getStringValue(monthMatch.group(1)!));
            if (dt != null) {
               stateManager!.changeCellValue(cell, dt.month.toString());
            }
            continue;
          }

          final dayMatch = RegExp(r'^DAY\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (dayMatch != null) {
            DateTime? dt = DateTime.tryParse(_getStringValue(dayMatch.group(1)!));
            if (dt != null) {
               stateManager!.changeCellValue(cell, dt.day.toString());
            }
            continue;
          }

          final ifMatch = RegExp(r'^IF\\(([^><=!]+)([><=!]+)([^,]+),\\s*([^,]+),\\s*([^\\)]+)\\)$').firstMatch(expression);"""

content = content.replace(text_formulas_old, text_formulas_new)

with open(file_path, 'w') as f:
    f.write(content)

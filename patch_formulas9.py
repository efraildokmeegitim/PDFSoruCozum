import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# Insert new formulas
text_formulas_old = """          final ifMatch = RegExp(r'^IF\\(([^><=!]+)([><=!]+)([^,]+),\\s*([^,]+),\\s*([^\\)]+)\\)$').firstMatch(expression);"""

text_formulas_new = """          final randBtwnMatch = RegExp(r'^RANDBETWEEN\\(([A-Z]+\\d+),\\s*([^,]+)\\)$').firstMatch(expression);
          if (randBtwnMatch != null) {
            int? v1 = int.tryParse(_getStringValue(randBtwnMatch.group(1)!));
            int? v2 = int.tryParse(randBtwnMatch.group(2)!) ?? int.tryParse(_getStringValue(randBtwnMatch.group(2)!));
            if (v1 != null && v2 != null) {
               int min = math.min(v1, v2);
               int max = math.max(v1, v2);
               stateManager!.changeCellValue(cell, (min + math.Random().nextInt(max - min + 1)).toString());
            }
            continue;
          }

          final evenMatch = RegExp(r'^EVEN\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (evenMatch != null) {
            double? v = double.tryParse(_getStringValue(evenMatch.group(1)!));
            if (v != null) {
               int ceilV = v.ceil();
               if (ceilV % 2 != 0) ceilV += (v > 0 ? 1 : -1);
               stateManager!.changeCellValue(cell, ceilV.toString());
            }
            continue;
          }

          final oddMatch = RegExp(r'^ODD\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (oddMatch != null) {
            double? v = double.tryParse(_getStringValue(oddMatch.group(1)!));
            if (v != null) {
               int ceilV = v.ceil();
               if (ceilV % 2 == 0) ceilV += (v > 0 ? 1 : -1);
               stateManager!.changeCellValue(cell, ceilV.toString());
            }
            continue;
          }

          final truncMatch = RegExp(r'^TRUNC\\(([A-Z]+\\d+)(?:,\\s*(\\d+))?\\)$').firstMatch(expression);
          if (truncMatch != null) {
            double? v = double.tryParse(_getStringValue(truncMatch.group(1)!));
            int decimals = truncMatch.group(2) != null ? int.parse(truncMatch.group(2)!) : 0;
            if (v != null) {
               double pow = math.pow(10, decimals).toDouble();
               stateManager!.changeCellValue(cell, ((v * pow).truncateToDouble() / pow).toString());
            }
            continue;
          }

          final combinMatch = RegExp(r'^COMBIN\\(([A-Z]+\\d+),\\s*([^,]+)\\)$').firstMatch(expression);
          if (combinMatch != null) {
            int? n = int.tryParse(_getStringValue(combinMatch.group(1)!));
            int? k = int.tryParse(combinMatch.group(2)!) ?? int.tryParse(_getStringValue(combinMatch.group(2)!));
            if (n != null && k != null && n >= k && k >= 0) {
               double res = 1;
               for (int i = 1; i <= k; i++) {
                 res = res * (n - i + 1) / i;
               }
               stateManager!.changeCellValue(cell, res.round().toString());
            }
            continue;
          }

          final ifMatch = RegExp(r'^IF\\(([^><=!]+)([><=!]+)([^,]+),\\s*([^,]+),\\s*([^\\)]+)\\)$').firstMatch(expression);"""

content = content.replace(text_formulas_old, text_formulas_new)

with open(file_path, 'w') as f:
    f.write(content)

import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# Insert new text formulas and IF
text_formulas_old = """          final lenMatch = RegExp(r'^LEN\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (lenMatch != null) {
            stateManager!.changeCellValue(cell, _getStringValue(lenMatch.group(1)!).length.toString());
            continue;
          }"""

text_formulas_new = """          final lenMatch = RegExp(r'^LEN\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (lenMatch != null) {
            stateManager!.changeCellValue(cell, _getStringValue(lenMatch.group(1)!).length.toString());
            continue;
          }
          
          final trimMatch = RegExp(r'^TRIM\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (trimMatch != null) {
            stateManager!.changeCellValue(cell, _getStringValue(trimMatch.group(1)!).trim());
            continue;
          }

          final properMatch = RegExp(r'^PROPER\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (properMatch != null) {
            String val = _getStringValue(properMatch.group(1)!);
            val = val.split(' ').map((w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}' : '').join(' ');
            stateManager!.changeCellValue(cell, val);
            continue;
          }

          final leftMatch = RegExp(r'^LEFT\\(([A-Z]+\\d+),\\s*(\\d+)\\)$').firstMatch(expression);
          if (leftMatch != null) {
            String val = _getStringValue(leftMatch.group(1)!);
            int n = int.tryParse(leftMatch.group(2)!) ?? 1;
            if (n > val.length) n = val.length;
            stateManager!.changeCellValue(cell, val.substring(0, n));
            continue;
          }
          
          final rightMatch = RegExp(r'^RIGHT\\(([A-Z]+\\d+),\\s*(\\d+)\\)$').firstMatch(expression);
          if (rightMatch != null) {
            String val = _getStringValue(rightMatch.group(1)!);
            int n = int.tryParse(rightMatch.group(2)!) ?? 1;
            if (n > val.length) n = val.length;
            stateManager!.changeCellValue(cell, val.substring(val.length - n));
            continue;
          }

          final ifMatch = RegExp(r'^IF\\(([^><=!]+)([><=!]+)([^,]+),\\s*([^,]+),\\s*([^\\)]+)\\)$').firstMatch(expression);
          if (ifMatch != null) {
            String op1Str = ifMatch.group(1)!.trim();
            String operator = ifMatch.group(2)!.trim();
            String op2Str = ifMatch.group(3)!.trim();
            String trueRes = ifMatch.group(4)!.trim().replaceAll('"', '').replaceAll("'", "");
            String falseRes = ifMatch.group(5)!.trim().replaceAll('"', '').replaceAll("'", "");

            double op1 = double.tryParse(op1Str) ?? (double.tryParse(_getStringValue(op1Str)) ?? 0.0);
            double op2 = double.tryParse(op2Str) ?? (double.tryParse(_getStringValue(op2Str)) ?? 0.0);

            bool condition = false;
            if (operator == '>') condition = op1 > op2;
            else if (operator == '<') condition = op1 < op2;
            else if (operator == '>=') condition = op1 >= op2;
            else if (operator == '<=') condition = op1 <= op2;
            else if (operator == '=') condition = op1 == op2;
            else if (operator == '!=') condition = op1 != op2;

            stateManager!.changeCellValue(cell, condition ? trueRes : falseRes);
            continue;
          }"""

content = content.replace(text_formulas_old, text_formulas_new)

# Insert PRODUCT into the range function regex
range_regex_old = """final regex = RegExp(r'(SUM|AVG|MAX|MIN|COUNT|MEDIAN|STDEV)\\(([A-Z]+\\d+:[A-Z]+\\d+)\\)');"""
range_regex_new = """final regex = RegExp(r'(SUM|AVG|MAX|MIN|COUNT|MEDIAN|STDEV|PRODUCT)\\(([A-Z]+\\d+:[A-Z]+\\d+)\\)');"""
content = content.replace(range_regex_old, range_regex_new)

product_logic_old = """} else if (func == 'STDEV') {"""
product_logic_new = """} else if (func == 'PRODUCT') {
              if (vals.isEmpty) return '0';
              return vals.fold(1.0, (a, b) => a * b).toString();
            } else if (func == 'STDEV') {"""
content = content.replace(product_logic_old, product_logic_new)

with open(file_path, 'w') as f:
    f.write(content)

import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# Insert new formulas
text_formulas_old = """          final ifMatch = RegExp(r'^IF\\(([^><=!]+)([><=!]+)([^,]+),\\s*([^,]+),\\s*([^\\)]+)\\)$').firstMatch(expression);"""

text_formulas_new = """          final trigMatch = RegExp(r'^(SIN|COS|TAN|ASIN|ACOS|ATAN)\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (trigMatch != null) {
            String func = trigMatch.group(1)!;
            double? v = double.tryParse(_getStringValue(trigMatch.group(2)!));
            if (v != null) {
               double res = 0;
               if (func == 'SIN') res = math.sin(v);
               else if (func == 'COS') res = math.cos(v);
               else if (func == 'TAN') res = math.tan(v);
               else if (func == 'ASIN') res = math.asin(v);
               else if (func == 'ACOS') res = math.acos(v);
               else if (func == 'ATAN') res = math.atan(v);
               stateManager!.changeCellValue(cell, res.toString());
            }
            continue;
          }

          final kMatch = RegExp(r'^(LARGE|SMALL)\\(([A-Z]+\\d+:[A-Z]+\\d+),\\s*(\\d+)\\)$').firstMatch(expression);
          if (kMatch != null) {
            String func = kMatch.group(1)!;
            String range = kMatch.group(2)!;
            int k = int.parse(kMatch.group(3)!);
            final vals = _getValuesInRange(range);
            if (vals.isNotEmpty && k > 0 && k <= vals.length) {
               vals.sort(); // ascending
               double res = func == 'LARGE' ? vals[vals.length - k] : vals[k - 1];
               stateManager!.changeCellValue(cell, res.toString());
            } else {
               stateManager!.changeCellValue(cell, '#NUM!');
            }
            continue;
          }

          final ifMatch = RegExp(r'^IF\\(([^><=!]+)([><=!]+)([^,]+),\\s*([^,]+),\\s*([^\\)]+)\\)$').firstMatch(expression);"""

content = content.replace(text_formulas_old, text_formulas_new)

# Insert VAR into the range function regex
range_regex_old = """final regex = RegExp(r'(SUM|AVG|MAX|MIN|COUNT|COUNTA|MEDIAN|STDEV|PRODUCT)\\(([A-Z]+\\d+:[A-Z]+\\d+)\\)');"""
range_regex_new = """final regex = RegExp(r'(SUM|AVG|MAX|MIN|COUNT|COUNTA|MEDIAN|STDEV|STDEVP|VAR|VARP|PRODUCT)\\(([A-Z]+\\d+:[A-Z]+\\d+)\\)');"""
content = content.replace(range_regex_old, range_regex_new)

stdev_logic_old = """} else if (func == 'STDEV') {
              if (vals.isEmpty) return '0';
              double avg = vals.reduce((a, b) => a + b) / vals.length;
              double sumSqr = vals.map((v) => math.pow(v - avg, 2)).reduce((a, b) => a + b) as double;
              return math.sqrt(vals.length > 1 ? sumSqr / (vals.length - 1) : 0).toString();"""
stdev_logic_new = """} else if (func == 'STDEV' || func == 'STDEVP' || func == 'VAR' || func == 'VARP') {
              if (vals.isEmpty) return '0';
              double avg = vals.reduce((a, b) => a + b) / vals.length;
              double sumSqr = vals.map((v) => math.pow(v - avg, 2).toDouble()).reduce((a, b) => a + b);
              double variance = (func == 'VARP' || func == 'STDEVP') 
                  ? (sumSqr / vals.length)
                  : (vals.length > 1 ? sumSqr / (vals.length - 1) : 0);
              
              if (func == 'STDEV' || func == 'STDEVP') {
                 return math.sqrt(variance).toString();
              } else {
                 return variance.toString();
              }"""
content = content.replace(stdev_logic_old, stdev_logic_new)

with open(file_path, 'w') as f:
    f.write(content)

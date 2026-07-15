import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

bad_logic = """          // Also handle ROUND and ABS for single numbers/references temporarily handled by replacing
          final absRegex = RegExp(r'ABS\\(([^\\)]+)\\)');
          expression = expression.replaceAllMapped(absRegex, (match) {
            double? v = double.tryParse(match.group(1) ?? '');
            if (v != null) return v.abs().toString();
            return match.group(0)!;
          });
          
          final roundRegex = RegExp(r'ROUND\\(([^\\)]+)\\)');
          expression = expression.replaceAllMapped(roundRegex, (match) {
            double? v = double.tryParse(match.group(1) ?? '');
            if (v != null) return v.round().toString();
            return match.group(0)!;
          });"""

content = content.replace(bad_logic, "")

cell_replace_loop = """          for (var r in stateManager!.rows) {
            int rIndex = stateManager!.rows.indexOf(r) + 1;
            for (var c in stateManager!.columns) {
              String cellRef = '${c.field}$rIndex';
              if (expression.contains(cellRef)) {
                String refVal = r.cells[c.field]?.value.toString() ?? '0';
                if (refVal.startsWith('=')) refVal = '0';
                if (refVal.isEmpty) refVal = '0';
                expression = expression.replaceAll(RegExp(r'\\b' + cellRef + r'\\b'), refVal);
              }
            }
          }"""

new_cell_replace_loop = cell_replace_loop + """

          // Also handle ROUND and ABS for single numbers after cell references are replaced
          final absRegex = RegExp(r'ABS\\(([^\\)]+)\\)');
          expression = expression.replaceAllMapped(absRegex, (match) {
            double? v = double.tryParse(match.group(1) ?? '');
            if (v != null) return v.abs().toString();
            return match.group(0)!;
          });
          
          final roundRegex = RegExp(r'ROUND\\(([^\\)]+)\\)');
          expression = expression.replaceAllMapped(roundRegex, (match) {
            double? v = double.tryParse(match.group(1) ?? '');
            if (v != null) return v.round().toString();
            return match.group(0)!;
          });
"""

content = content.replace(cell_replace_loop, new_cell_replace_loop)

with open(file_path, 'w') as f:
    f.write(content)

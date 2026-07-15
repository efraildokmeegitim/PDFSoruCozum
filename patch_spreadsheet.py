file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

old_eval = """  void _evaluateFormulas() {
    if (stateManager == null) return;
    final parser = Parser();
    
    for (var row in stateManager!.rows) {
      for (var col in stateManager!.columns) {
        var cell = row.cells[col.field];
        if (cell != null && cell.value.toString().startsWith('=')) {
          String expression = cell.value.toString().substring(1).toUpperCase();
          // Extremely basic cell ref replacement (A1, B2)
          for (var r in stateManager!.rows) {
            int rIndex = stateManager!.rows.indexOf(r) + 1;
            for (var c in stateManager!.columns) {
              String cellRef = '${c.field}$rIndex';
              if (expression.contains(cellRef)) {
                String refVal = r.cells[c.field]?.value.toString() ?? '0';
                if (refVal.startsWith('=')) refVal = '0'; // prevent infinite loop for now
                if (refVal.isEmpty) refVal = '0';
                expression = expression.replaceAll(cellRef, refVal);
              }
            }
          }
          try {
            Expression exp = parser.parse(expression);
            ContextModel cm = ContextModel();
            double eval = exp.evaluate(EvaluationType.REAL, cm);
            stateManager!.changeCellValue(cell, eval.toString());
          } catch (e) {
            // formula error
          }
        }
      }
    }
  }"""

new_evaluate = """  int _colLetterToIndex(String letter) {
    int index = 0;
    for (int i = 0; i < letter.length; i++) {
      index = index * 26 + (letter.codeUnitAt(i) - 64);
    }
    return index - 1;
  }

  List<double> _getValuesInRange(String rangeStr) {
    final parts = rangeStr.split(':');
    if (parts.length != 2) return [];
    
    final start = parts[0];
    final end = parts[1];
    
    final startCol = RegExp(r'[A-Z]+').firstMatch(start)?.group(0) ?? '';
    final startRow = int.tryParse(RegExp(r'\d+').firstMatch(start)?.group(0) ?? '') ?? 1;
    
    final endCol = RegExp(r'[A-Z]+').firstMatch(end)?.group(0) ?? '';
    final endRow = int.tryParse(RegExp(r'\d+').firstMatch(end)?.group(0) ?? '') ?? 1;
    
    int cStart = _colLetterToIndex(startCol);
    int cEnd = _colLetterToIndex(endCol);
    int rStart = startRow - 1;
    int rEnd = endRow - 1;
    
    if (cStart > cEnd) { final t = cStart; cStart = cEnd; cEnd = t; }
    if (rStart > rEnd) { final t = rStart; rStart = rEnd; rEnd = t; }
    
    List<double> values = [];
    for (int r = rStart; r <= rEnd; r++) {
      if (r < 0 || r >= stateManager!.rows.length) continue;
      for (int c = cStart; c <= cEnd; c++) {
        if (c < 0 || c >= columns.length) continue;
        final cell = stateManager!.rows[r].cells[columns[c].field];
        if (cell != null) {
          final valStr = cell.value.toString();
          if (!valStr.startsWith('=')) {
            final parsed = double.tryParse(valStr);
            if (parsed != null) values.add(parsed);
          }
        }
      }
    }
    return values;
  }

  void _evaluateFormulas() {
    if (stateManager == null) return;
    final parser = Parser();
    
    for (var row in stateManager!.rows) {
      for (var col in stateManager!.columns) {
        var cell = row.cells[col.field];
        if (cell != null && cell.value.toString().startsWith('=')) {
          String expression = cell.value.toString().substring(1).toUpperCase();
          
          final regex = RegExp(r'(SUM|AVG|MAX|MIN|COUNT)\(([A-Z]+\d+:[A-Z]+\d+)\)');
          expression = expression.replaceAllMapped(regex, (match) {
            final func = match.group(1);
            final range = match.group(2);
            if (range == null) return '0';
            
            final vals = _getValuesInRange(range);
            if (vals.isEmpty) return '0';
            
            if (func == 'SUM') {
              return vals.fold(0.0, (a, b) => a + b).toString();
            } else if (func == 'AVG') {
              return (vals.fold(0.0, (a, b) => a + b) / vals.length).toString();
            } else if (func == 'MAX') {
              return vals.reduce((a, b) => a > b ? a : b).toString();
            } else if (func == 'MIN') {
              return vals.reduce((a, b) => a < b ? a : b).toString();
            } else if (func == 'COUNT') {
              return vals.length.toString();
            }
            return '0';
          });
          
          for (var r in stateManager!.rows) {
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
          }
          try {
            Expression exp = parser.parse(expression);
            ContextModel cm = ContextModel();
            double eval = exp.evaluate(EvaluationType.REAL, cm);
            stateManager!.changeCellValue(cell, eval.toString());
          } catch (e) {
          }
        }
      }
    }
  }"""

if "void _evaluateFormulas() {" in content and "int _colLetterToIndex(String letter)" not in content:
    content = content.replace(old_eval, new_evaluate)

with open(file_path, 'w') as f:
    f.write(content)

import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# Add _getStringValue method
if "String _getStringValue(" not in content:
    get_vals_code = """  List<double> _getValuesInRange(String rangeStr) {"""
    get_str_val_code = """  String _getStringValue(String ref) {
    final colStr = RegExp(r'[A-Z]+').firstMatch(ref)?.group(0);
    final rowStr = RegExp(r'\\d+').firstMatch(ref)?.group(0);
    if (colStr == null || rowStr == null) return '';
    int cIdx = _colLetterToIndex(colStr);
    int rIdx = int.parse(rowStr) - 1;
    if (rIdx >= 0 && rIdx < stateManager!.rows.length && cIdx >= 0 && cIdx < columns.length) {
      return stateManager!.rows[rIdx].cells[columns[cIdx].field]?.value.toString() ?? '';
    }
    return '';
  }

  List<String> _getStringsInRange(String rangeStr) {
    final parts = rangeStr.split(':');
    if (parts.length != 2) return [];
    
    final start = parts[0];
    final end = parts[1];
    
    final startCol = RegExp(r'[A-Z]+').firstMatch(start)?.group(0) ?? '';
    final startRow = int.tryParse(RegExp(r'\\d+').firstMatch(start)?.group(0) ?? '') ?? 1;
    
    final endCol = RegExp(r'[A-Z]+').firstMatch(end)?.group(0) ?? '';
    final endRow = int.tryParse(RegExp(r'\\d+').firstMatch(end)?.group(0) ?? '') ?? 1;
    
    int cStart = _colLetterToIndex(startCol);
    int cEnd = _colLetterToIndex(endCol);
    int rStart = startRow - 1;
    int rEnd = endRow - 1;
    
    if (cStart > cEnd) { final t = cStart; cStart = cEnd; cEnd = t; }
    if (rStart > rEnd) { final t = rStart; rStart = rEnd; rEnd = t; }
    
    List<String> values = [];
    for (int r = rStart; r <= rEnd; r++) {
      if (r < 0 || r >= stateManager!.rows.length) continue;
      for (int c = cStart; c <= cEnd; c++) {
        if (c < 0 || c >= columns.length) continue;
        final cell = stateManager!.rows[r].cells[columns[c].field];
        if (cell != null) {
          final valStr = cell.value.toString();
          if (!valStr.startsWith('=')) {
            values.add(valStr);
          }
        }
      }
    }
    return values;
  }

  List<double> _getValuesInRange(String rangeStr) {"""
    content = content.replace(get_vals_code, get_str_val_code)

# Insert string logic and no-arg functions BEFORE regex for SUM etc.
if "expression == 'TODAY()'" not in content:
    old_loop_start = """        if (cell != null && cell.value.toString().startsWith('=')) {
          String expression = cell.value.toString().substring(1).toUpperCase();
          
          final regex = RegExp(r'(SUM|AVG|MAX|MIN|COUNT|MEDIAN|STDEV)\\(([A-Z]+\\d+:[A-Z]+\\d+)\\)');"""
    new_loop_start = """        if (cell != null && cell.value.toString().startsWith('=')) {
          String expression = cell.value.toString().substring(1).toUpperCase();
          
          // No-arg & Text Functions Bypass
          if (expression == 'TODAY()') {
            final now = DateTime.now();
            stateManager!.changeCellValue(cell, '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}');
            continue;
          }
          if (expression == 'NOW()') {
            final now = DateTime.now();
            stateManager!.changeCellValue(cell, '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}');
            continue;
          }
          
          final upperMatch = RegExp(r'^UPPER\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (upperMatch != null) {
            stateManager!.changeCellValue(cell, _getStringValue(upperMatch.group(1)!).toUpperCase());
            continue;
          }
          
          final lowerMatch = RegExp(r'^LOWER\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (lowerMatch != null) {
            stateManager!.changeCellValue(cell, _getStringValue(lowerMatch.group(1)!).toLowerCase());
            continue;
          }
          
          final lenMatch = RegExp(r'^LEN\\(([A-Z]+\\d+)\\)$').firstMatch(expression);
          if (lenMatch != null) {
            stateManager!.changeCellValue(cell, _getStringValue(lenMatch.group(1)!).length.toString());
            continue;
          }
          
          final concatMatch = RegExp(r'^CONCAT\\(([A-Z]+\\d+:[A-Z]+\\d+)\\)$').firstMatch(expression);
          if (concatMatch != null) {
            final vals = _getStringsInRange(concatMatch.group(1)!);
            stateManager!.changeCellValue(cell, vals.join(''));
            continue;
          }

          // Replace Excel math functions with math_expressions equivalents
          expression = expression.replaceAll('PI()', math.pi.toString());
          expression = expression.replaceAll('RAND()', math.Random().nextDouble().toString());
          expression = expression.replaceAll('SQRT', 'sqrt');
          
          final regex = RegExp(r'(SUM|AVG|MAX|MIN|COUNT|MEDIAN|STDEV)\\(([A-Z]+\\d+:[A-Z]+\\d+)\\)');"""
    content = content.replace(old_loop_start, new_loop_start)


with open(file_path, 'w') as f:
    f.write(content)

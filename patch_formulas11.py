import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# Insert new formulas
text_formulas_old = """          final ifMatch = RegExp(r'^IF\\(([^><=!]+)([><=!]+)([^,]+),\\s*([^,]+),\\s*([^\\)]+)\\)$').firstMatch(expression);"""

text_formulas_new = """          final vlookupMatch = RegExp(r'^VLOOKUP\\(([^,]+),\\s*([A-Z]+\\d+:[A-Z]+\\d+),\\s*(\\d+)(?:,\\s*(TRUE|FALSE))?\\)$').firstMatch(expression);
          if (vlookupMatch != null) {
            String searchKey = vlookupMatch.group(1)!.trim().replaceAll('"', '').replaceAll("'", "");
            searchKey = _getStringValue(searchKey);
            String range = vlookupMatch.group(2)!;
            int colIndex = int.parse(vlookupMatch.group(3)!);
            
            final parts = range.split(':');
            final startMatch = RegExp(r'^([A-Z]+)(\\d+)$').firstMatch(parts[0]);
            final endMatch = RegExp(r'^([A-Z]+)(\\d+)$').firstMatch(parts[1]);

            if (startMatch != null && endMatch != null && colIndex > 0) {
              String startCol = startMatch.group(1)!;
              int startRow = int.parse(startMatch.group(2)!) - 1;
              String endCol = endMatch.group(1)!;
              int endRow = int.parse(endMatch.group(2)!) - 1;

              int minRow = math.min(startRow, endRow);
              int maxRow = math.max(startRow, endRow);

              int minColIndex = stateManager!.columns.indexWhere((c) => c.title == startCol);
              int maxColIndex = stateManager!.columns.indexWhere((c) => c.title == endCol);

              if (minColIndex > maxColIndex) {
                int temp = minColIndex;
                minColIndex = maxColIndex;
                maxColIndex = temp;
              }

              if (minColIndex != -1 && maxColIndex != -1 && minRow >= 0 && maxRow < stateManager!.refRows.length) {
                if (colIndex <= (maxColIndex - minColIndex + 1)) {
                  int targetColIndex = minColIndex + colIndex - 1;
                  String targetColField = stateManager!.columns[targetColIndex].field;
                  String firstColField = stateManager!.columns[minColIndex].field;
                  
                  bool found = false;
                  for (int r = minRow; r <= maxRow; r++) {
                    final searchCell = stateManager!.refRows[r].cells[firstColField];
                    if (searchCell != null && searchCell.value.toString() == searchKey) {
                      final resultCell = stateManager!.refRows[r].cells[targetColField];
                      stateManager!.changeCellValue(cell, resultCell != null ? resultCell.value.toString() : '');
                      found = true;
                      break;
                    }
                  }
                  if (!found) stateManager!.changeCellValue(cell, '#N/A');
                } else {
                   stateManager!.changeCellValue(cell, '#REF!');
                }
              } else {
                 stateManager!.changeCellValue(cell, '#REF!');
              }
            }
            continue;
          }

          final hlookupMatch = RegExp(r'^HLOOKUP\\(([^,]+),\\s*([A-Z]+\\d+:[A-Z]+\\d+),\\s*(\\d+)(?:,\\s*(TRUE|FALSE))?\\)$').firstMatch(expression);
          if (hlookupMatch != null) {
            String searchKey = hlookupMatch.group(1)!.trim().replaceAll('"', '').replaceAll("'", "");
            searchKey = _getStringValue(searchKey);
            String range = hlookupMatch.group(2)!;
            int rowIndex = int.parse(hlookupMatch.group(3)!);
            
            final parts = range.split(':');
            final startMatch = RegExp(r'^([A-Z]+)(\\d+)$').firstMatch(parts[0]);
            final endMatch = RegExp(r'^([A-Z]+)(\\d+)$').firstMatch(parts[1]);

            if (startMatch != null && endMatch != null && rowIndex > 0) {
              String startCol = startMatch.group(1)!;
              int startRow = int.parse(startMatch.group(2)!) - 1;
              String endCol = endMatch.group(1)!;
              int endRow = int.parse(endMatch.group(2)!) - 1;

              int minRow = math.min(startRow, endRow);
              int maxRow = math.max(startRow, endRow);

              int minColIndex = stateManager!.columns.indexWhere((c) => c.title == startCol);
              int maxColIndex = stateManager!.columns.indexWhere((c) => c.title == endCol);

              if (minColIndex > maxColIndex) {
                int temp = minColIndex;
                minColIndex = maxColIndex;
                maxColIndex = temp;
              }

              if (minColIndex != -1 && maxColIndex != -1 && minRow >= 0 && maxRow < stateManager!.refRows.length) {
                if (rowIndex <= (maxRow - minRow + 1)) {
                  int targetRowIndex = minRow + rowIndex - 1;
                  
                  bool found = false;
                  for (int c = minColIndex; c <= maxColIndex; c++) {
                    String colField = stateManager!.columns[c].field;
                    final searchCell = stateManager!.refRows[minRow].cells[colField];
                    if (searchCell != null && searchCell.value.toString() == searchKey) {
                      final resultCell = stateManager!.refRows[targetRowIndex].cells[colField];
                      stateManager!.changeCellValue(cell, resultCell != null ? resultCell.value.toString() : '');
                      found = true;
                      break;
                    }
                  }
                  if (!found) stateManager!.changeCellValue(cell, '#N/A');
                } else {
                   stateManager!.changeCellValue(cell, '#REF!');
                }
              } else {
                 stateManager!.changeCellValue(cell, '#REF!');
              }
            }
            continue;
          }

          final lookupMatch = RegExp(r'^LOOKUP\\(([^,]+),\\s*([A-Z]+\\d+:[A-Z]+\\d+),\\s*([A-Z]+\\d+:[A-Z]+\\d+)\\)$').firstMatch(expression);
          if (lookupMatch != null) {
            String searchKey = lookupMatch.group(1)!.trim().replaceAll('"', '').replaceAll("'", "");
            searchKey = _getStringValue(searchKey);
            String searchRange = lookupMatch.group(2)!;
            String resultRange = lookupMatch.group(3)!;
            
            final sVals = _getStringsInRange(searchRange);
            final rVals = _getStringsInRange(resultRange);
            
            int idx = sVals.indexOf(searchKey);
            if (idx != -1 && idx < rVals.length) {
               stateManager!.changeCellValue(cell, rVals[idx]);
            } else {
               stateManager!.changeCellValue(cell, '#N/A');
            }
            continue;
          }

          final ifMatch = RegExp(r'^IF\\(([^><=!]+)([><=!]+)([^,]+),\\s*([^,]+),\\s*([^\\)]+)\\)$').firstMatch(expression);"""

content = content.replace(text_formulas_old, text_formulas_new)

with open(file_path, 'w') as f:
    f.write(content)

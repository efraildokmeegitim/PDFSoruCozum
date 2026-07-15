import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

state_old = """  void _onGridStateChanged() {
    if (stateManager == null) return;
    if (stateManager!.isEditing != _wasEditing) {"""
state_new = """  double? _fillHandleX;
  double? _fillHandleY;
  bool _isDraggingFill = false;
  int _dragEndRowIdx = -1;
  int _dragEndColIdx = -1;

  void _onGridStateChanged() {
    if (stateManager == null) return;
    
    _updateFillHandlePosition();

    if (stateManager!.isEditing != _wasEditing) {"""
content = content.replace(state_old, state_new)

# Add _updateFillHandlePosition method
methods_old = """  void _onTextChanged() {"""
methods_new = """  void _updateFillHandlePosition() {
    if (stateManager == null || stateManager!.currentCellPosition == null || stateManager!.isEditing || _isDraggingFill) {
      if (_fillHandleX != null) setState(() { _fillHandleX = null; _fillHandleY = null; });
      return;
    }

    final pos = stateManager!.currentCellPosition!;
    final col = stateManager!.columns[pos.columnIdx!];
    
    double x = 0;
    if (col.frozen.isLeft) {
      for (var c in stateManager!.leftFrozenColumns) {
        x += c.width;
        if (c.field == col.field) break;
      }
    } else if (col.frozen.isRight) {
      // Hard to calculate exactly from left without layout width, skip right frozen for now
      if (_fillHandleX != null) setState(() { _fillHandleX = null; _fillHandleY = null; });
      return;
    } else {
      for (var c in stateManager!.leftFrozenColumns) x += c.width;
      for (var c in stateManager!.bodyColumns) {
        x += c.width;
        if (c.field == col.field) break;
      }
      try {
         x -= stateManager!.scroll.horizontal?.offset ?? 0;
      } catch (e) {}
    }

    double y = stateManager!.configuration.style.columnHeight;
    y += stateManager!.configuration.style.rowHeight * (pos.rowIdx! + 1);
    try {
       y -= stateManager!.scroll.vertical?.offset ?? 0;
    } catch (e) {}
    
    // Add grid borders
    x += PlutoGridSettings.gridBorderWidth;
    y += PlutoGridSettings.gridBorderWidth;

    if (x != _fillHandleX || y != _fillHandleY) {
      setState(() {
        _fillHandleX = x;
        _fillHandleY = y;
      });
    }
  }

  void _handleFillPanUpdate(DragUpdateDetails details) {
    if (stateManager == null || stateManager!.currentCellPosition == null) return;
    
    setState(() {
       _isDraggingFill = true;
       _fillHandleX = (_fillHandleX ?? 0) + details.delta.dx;
       _fillHandleY = (_fillHandleY ?? 0) + details.delta.dy;
    });
    
    // Calculate which row/col we are hovering over
    double y = _fillHandleY! + (stateManager!.scroll.vertical?.offset ?? 0) - stateManager!.configuration.style.columnHeight;
    int rowIdx = (y / stateManager!.configuration.style.rowHeight).floor();
    
    if (rowIdx >= 0 && rowIdx < stateManager!.refRows.length) {
       _dragEndRowIdx = rowIdx;
    }
  }

  void _handleFillPanEnd(DragEndDetails details) {
    setState(() {
       _isDraggingFill = false;
    });
    
    if (stateManager == null || stateManager!.currentCellPosition == null || _dragEndRowIdx == -1) return;
    
    final startPos = stateManager!.currentCellPosition!;
    int startRow = startPos.rowIdx!;
    int colIdx = startPos.columnIdx!;
    int endRow = _dragEndRowIdx;
    
    if (startRow == endRow) {
       _updateFillHandlePosition();
       return;
    }
    
    final colField = stateManager!.columns[colIdx].field;
    final sourceCell = stateManager!.refRows[startRow].cells[colField]!;
    String sourceVal = sourceCell.value.toString();
    
    int minRow = startRow < endRow ? startRow + 1 : endRow;
    int maxRow = startRow < endRow ? endRow : startRow - 1;
    
    // Check if it's a formula
    bool isFormula = sourceVal.startsWith('=');
    
    for (int r = minRow; r <= maxRow; r++) {
       final targetCell = stateManager!.refRows[r].cells[colField]!;
       if (isFormula) {
          // Adjust cell references
          String newFormula = _adjustFormulaReferences(sourceVal, r - startRow, 0);
          stateManager!.changeCellValue(targetCell, newFormula);
       } else {
          // Check if it's a number to increment, or just copy
          double? numVal = double.tryParse(sourceVal);
          if (numVal != null) {
             stateManager!.changeCellValue(targetCell, (numVal + (r - startRow)).toString());
          } else {
             stateManager!.changeCellValue(targetCell, sourceVal);
          }
       }
    }
    
    _updateFillHandlePosition();
  }
  
  String _adjustFormulaReferences(String formula, int rowOffset, int colOffset) {
     final regex = RegExp(r'(\\$?)([A-Z]+)(\\$?)(\\d+)');
     return formula.replaceAllMapped(regex, (match) {
        String dollarCol = match.group(1)!;
        String col = match.group(2)!;
        String dollarRow = match.group(3)!;
        int row = int.parse(match.group(4)!);
        
        if (dollarRow != '\\$') {
           row += rowOffset;
        }
        if (row < 1) row = 1;
        
        return '$dollarCol$col$dollarRow$row';
     });
  }

  void _onTextChanged() {"""
content = content.replace(methods_old, methods_new)

# Add Stack and Fill Handle Widget
body_old = """        child: Column(
          children: [
            Expanded(
              child: PlutoGrid("""
body_new = """        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  PlutoGrid("""

end_grid_old = """                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );"""
end_grid_new = """                  },
                ),
                  if (_fillHandleX != null && _fillHandleY != null)
                    Positioned(
                      left: _fillHandleX! - 6,
                      top: _fillHandleY! - 6,
                      child: GestureDetector(
                        onPanUpdate: _handleFillPanUpdate,
                        onPanEnd: _handleFillPanEnd,
                        onDoubleTap: () {
                           // Double tap to fill down to end of contiguous data
                           if (stateManager == null || stateManager!.currentCellPosition == null) return;
                           int r = stateManager!.currentCellPosition!.rowIdx!;
                           String field = stateManager!.currentCellPosition!.column!.field;
                           String val = stateManager!.refRows[r].cells[field]!.value.toString();
                           bool isFormula = val.startsWith('=');
                           for (int i = r + 1; i < stateManager!.refRows.length; i++) {
                              if (isFormula) {
                                 stateManager!.changeCellValue(stateManager!.refRows[i].cells[field]!, _adjustFormulaReferences(val, i - r, 0));
                              } else {
                                 stateManager!.changeCellValue(stateManager!.refRows[i].cells[field]!, val);
                              }
                           }
                        },
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                             color: Colors.blue,
                             border: Border.all(color: Colors.white, width: 1),
                          ),
                          child: const Icon(Icons.add, size: 8, color: Colors.white),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );"""
content = content.replace(body_old, body_new)
content = content.replace(end_grid_old, end_grid_new)

with open(file_path, 'w') as f:
    f.write(content)

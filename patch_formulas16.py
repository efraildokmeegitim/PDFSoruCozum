import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# 1. Update Focus onKeyEvent to catch Ctrl+E
focus_old = """        onKeyEvent: (node, event) {
          if (event is KeyDownEvent) {
            if (event.logicalKey == LogicalKeyboardKey.f4) {"""
focus_new = """        onKeyEvent: (node, event) {
          if (event is KeyDownEvent) {
            if (event.logicalKey == LogicalKeyboardKey.keyE && HardwareKeyboard.instance.isControlPressed) {
               _executeFlashFill();
               return KeyEventResult.handled;
            }
            if (event.logicalKey == LogicalKeyboardKey.f4) {"""
content = content.replace(focus_old, focus_new)

# 2. Add FlashFill enums and methods
methods_old = """  void _handleF4() {"""
methods_new = """
  enum FlashFillPattern { firstWord, lastWord, nthWord, allExceptFirst, allExceptLast, splitAtBefore, splitAtAfter }
  enum CaseTransform { none, upper, lower, proper }

  CaseTransform _detectCase(String original, String example) {
    if (original == example) return CaseTransform.none;
    if (example == example.toUpperCase()) return CaseTransform.upper;
    if (example == example.toLowerCase()) return CaseTransform.lower;
    if (example.isNotEmpty && example[0] == example[0].toUpperCase() && example.substring(1) == example.substring(1).toLowerCase()) {
      return CaseTransform.proper;
    }
    return CaseTransform.none;
  }

  String _applyCase(String text, CaseTransform transform) {
    if (text.isEmpty) return text;
    if (transform == CaseTransform.upper) return text.toUpperCase();
    if (transform == CaseTransform.lower) return text.toLowerCase();
    if (transform == CaseTransform.proper) {
      return text[0].toUpperCase() + text.substring(1).toLowerCase();
    }
    return text;
  }

  void _executeFlashFill() {
    if (stateManager == null || stateManager!.currentCellPosition == null) return;
    
    int rowIdx = stateManager!.currentCellPosition!.rowIdx!;
    int colIdx = stateManager!.currentCellPosition!.columnIdx!;
    String targetColField = stateManager!.columns[colIdx].field;
    
    int exampleRowIdx = rowIdx;
    String exampleValue = stateManager!.refRows[exampleRowIdx].cells[targetColField]!.value.toString().trim();
    
    // If current cell is empty, look one row above
    if (exampleValue.isEmpty && rowIdx > 0) {
      exampleRowIdx = rowIdx - 1;
      exampleValue = stateManager!.refRows[exampleRowIdx].cells[targetColField]!.value.toString().trim();
    }
    
    if (exampleValue.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Flash Fill için bir örnek veri bulunamadı!')));
      return;
    }
    
    // Search for source column to the left
    int sourceColIdx = -1;
    String sourceValue = '';
    for (int c = colIdx - 1; c >= 0; c--) {
      String f = stateManager!.columns[c].field;
      String val = stateManager!.refRows[exampleRowIdx].cells[f]!.value.toString().trim();
      if (val.toLowerCase().contains(exampleValue.toLowerCase())) {
        sourceColIdx = c;
        sourceValue = val;
        break;
      }
    }
    
    if (sourceColIdx == -1) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Flash Fill kaynağı sol sütunlarda bulunamadı!')));
      return;
    }
    
    String sourceColField = stateManager!.columns[sourceColIdx].field;
    
    FlashFillPattern? pattern;
    int patternN = -1;
    CaseTransform caseTransform = CaseTransform.none;
    
    // Try word splitting
    List<String> words = sourceValue.split(RegExp(r'\\s+'));
    if (words.isNotEmpty && words.first.toLowerCase() == exampleValue.toLowerCase()) {
      pattern = FlashFillPattern.firstWord;
      caseTransform = _detectCase(words.first, exampleValue);
    } else if (words.isNotEmpty && words.last.toLowerCase() == exampleValue.toLowerCase()) {
      pattern = FlashFillPattern.lastWord;
      caseTransform = _detectCase(words.last, exampleValue);
    } else {
      for (int i = 0; i < words.length; i++) {
        if (words[i].toLowerCase() == exampleValue.toLowerCase()) {
          pattern = FlashFillPattern.nthWord;
          patternN = i;
          caseTransform = _detectCase(words[i], exampleValue);
          break;
        }
      }
    }
    
    if (pattern == null && words.length > 1) {
      String allExceptFirst = words.skip(1).join(' ');
      if (allExceptFirst.toLowerCase() == exampleValue.toLowerCase()) {
        pattern = FlashFillPattern.allExceptFirst;
        caseTransform = _detectCase(allExceptFirst, exampleValue);
      } else {
        String allExceptLast = words.take(words.length - 1).join(' ');
        if (allExceptLast.toLowerCase() == exampleValue.toLowerCase()) {
          pattern = FlashFillPattern.allExceptLast;
          caseTransform = _detectCase(allExceptLast, exampleValue);
        }
      }
    }
    
    // Try @ splitting (for emails)
    if (pattern == null && sourceValue.contains('@')) {
      List<String> parts = sourceValue.split('@');
      if (parts[0].toLowerCase() == exampleValue.toLowerCase()) {
        pattern = FlashFillPattern.splitAtBefore;
        caseTransform = _detectCase(parts[0], exampleValue);
      } else if (parts.length > 1 && parts[1].toLowerCase() == exampleValue.toLowerCase()) {
        pattern = FlashFillPattern.splitAtAfter;
        caseTransform = _detectCase(parts[1], exampleValue);
      }
    }
    
    if (pattern == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Flash Fill deseni algılanamadı!')));
      return;
    }
    
    // Apply pattern downwards starting from exampleRowIdx + 1
    int filledCount = 0;
    for (int r = exampleRowIdx + 1; r < stateManager!.refRows.length; r++) {
      String srcVal = stateManager!.refRows[r].cells[sourceColField]!.value.toString().trim();
      if (srcVal.isEmpty) continue; // Stop or skip empty rows? Let's just skip empty source.
      
      String result = '';
      if (pattern == FlashFillPattern.firstWord || pattern == FlashFillPattern.lastWord || pattern == FlashFillPattern.nthWord || pattern == FlashFillPattern.allExceptFirst || pattern == FlashFillPattern.allExceptLast) {
        List<String> srcWords = srcVal.split(RegExp(r'\\s+'));
        if (srcWords.isEmpty) continue;
        
        if (pattern == FlashFillPattern.firstWord) {
          result = srcWords.first;
        } else if (pattern == FlashFillPattern.lastWord) {
          result = srcWords.last;
        } else if (pattern == FlashFillPattern.nthWord) {
          if (patternN < srcWords.length) result = srcWords[patternN];
        } else if (pattern == FlashFillPattern.allExceptFirst) {
          if (srcWords.length > 1) result = srcWords.skip(1).join(' ');
        } else if (pattern == FlashFillPattern.allExceptLast) {
          if (srcWords.length > 1) result = srcWords.take(srcWords.length - 1).join(' ');
        }
      } else if (pattern == FlashFillPattern.splitAtBefore || pattern == FlashFillPattern.splitAtAfter) {
        if (srcVal.contains('@')) {
          List<String> parts = srcVal.split('@');
          if (pattern == FlashFillPattern.splitAtBefore) result = parts[0];
          else if (parts.length > 1) result = parts[1];
        }
      }
      
      if (result.isNotEmpty) {
        result = _applyCase(result, caseTransform);
        stateManager!.changeCellValue(stateManager!.refRows[r].cells[targetColField]!, result);
        filledCount++;
      }
    }
    
    if (filledCount > 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Flash Fill: $filledCount satır otomatik dolduruldu!')));
    }
  }

  void _handleF4() {"""
content = content.replace(methods_old, methods_new)

with open(file_path, 'w') as f:
    f.write(content)

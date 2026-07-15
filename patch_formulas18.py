import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# 1. Add Filter Toggle logic and Auto Suggestion logic
state_old = """  bool _isDraggingFill = false;
  int _dragEndRowIdx = -1;
  int _dragEndColIdx = -1;"""
state_new = """  bool _isDraggingFill = false;
  int _dragEndRowIdx = -1;
  int _dragEndColIdx = -1;
  
  bool _showFilters = false;
  
  OverlayEntry? _flashFillSuggestOverlay;
  FlashFillPattern? _suggestedPattern;
  CaseTransform _suggestedCaseTransform = CaseTransform.none;
  int _suggestedPatternN = -1;
  int _suggestedSourceColIdx = -1;
  int _suggestedTargetColIdx = -1;
  int _suggestedExampleRowIdx = -1;
  
  void _toggleFilters() {
    if (stateManager == null) return;
    setState(() {
      _showFilters = !_showFilters;
    });
    stateManager!.setShowColumnFilter(_showFilters);
  }"""
content = content.replace(state_old, state_new)

# 2. Update onChanged to trigger Auto Flash Fill Suggestion
on_changed_old = """              onChanged: (PlutoGridOnChangedEvent event) {
                _evaluateFormulas();
                _saveData();
              },"""
on_changed_new = """              onChanged: (PlutoGridOnChangedEvent event) {
                _evaluateFormulas();
                _saveData();
                _tryAutoFlashFill(event.rowIdx, event.columnIdx);
              },"""
content = content.replace(on_changed_old, on_changed_new)

# 3. Add _tryAutoFlashFill method
methods_old = """  void _executeFlashFill() {"""
methods_new = """
  void _removeFlashFillSuggestOverlay() {
    _flashFillSuggestOverlay?.remove();
    _flashFillSuggestOverlay = null;
    _suggestedPattern = null;
  }

  void _tryAutoFlashFill(int rowIdx, int colIdx) {
    if (stateManager == null) return;
    String targetColField = stateManager!.columns[colIdx].field;
    String exampleValue = stateManager!.refRows[rowIdx].cells[targetColField]!.value.toString().trim();
    if (exampleValue.isEmpty) {
       _removeFlashFillSuggestOverlay();
       return;
    }
    
    // Check if next row is empty, if not, maybe no need to suggest
    if (rowIdx + 1 < stateManager!.refRows.length) {
       String nextVal = stateManager!.refRows[rowIdx + 1].cells[targetColField]!.value.toString().trim();
       if (nextVal.isNotEmpty) {
          _removeFlashFillSuggestOverlay();
          return;
       }
    } else {
       _removeFlashFillSuggestOverlay();
       return;
    }

    int sourceColIdx = -1;
    String sourceValue = '';
    for (int c = colIdx - 1; c >= 0; c--) {
      String f = stateManager!.columns[c].field;
      String val = stateManager!.refRows[rowIdx].cells[f]!.value.toString().trim();
      if (val.toLowerCase().contains(exampleValue.toLowerCase())) {
        sourceColIdx = c;
        sourceValue = val;
        break;
      }
    }
    
    if (sourceColIdx == -1) {
       _removeFlashFillSuggestOverlay();
       return;
    }
    
    FlashFillPattern? pattern;
    int patternN = -1;
    CaseTransform caseTransform = CaseTransform.none;
    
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
    
    if (pattern != null) {
      _suggestedPattern = pattern;
      _suggestedCaseTransform = caseTransform;
      _suggestedPatternN = patternN;
      _suggestedSourceColIdx = sourceColIdx;
      _suggestedTargetColIdx = colIdx;
      _suggestedExampleRowIdx = rowIdx;
      
      _showFlashFillSuggestOverlay(rowIdx, colIdx);
    } else {
      _removeFlashFillSuggestOverlay();
    }
  }

  void _showFlashFillSuggestOverlay(int rowIdx, int colIdx) {
    if (_flashFillSuggestOverlay != null) {
      _flashFillSuggestOverlay!.markNeedsBuild();
      return;
    }
    
    _flashFillSuggestOverlay = OverlayEntry(
      builder: (context) {
        return Positioned(
          bottom: 40,
          right: 40,
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(12),
            color: Colors.blue.shade900,
            child: InkWell(
              onTap: _applySuggestedFlashFill,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.auto_awesome, color: Colors.amber, size: 20),
                    const SizedBox(width: 12),
                    const Text('Otomatik Doldurma Önerisi', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(4)),
                      child: const Text('Kabul Et (Ctrl+E)', style: TextStyle(color: Colors.white, fontSize: 12)),
                    )
                  ],
                )
              )
            )
          )
        );
      }
    );
    Overlay.of(context).insert(_flashFillSuggestOverlay!);
  }

  void _applySuggestedFlashFill() {
    if (_suggestedPattern == null || stateManager == null) return;
    
    String sourceColField = stateManager!.columns[_suggestedSourceColIdx].field;
    String targetColField = stateManager!.columns[_suggestedTargetColIdx].field;
    int filledCount = 0;
    
    for (int r = _suggestedExampleRowIdx + 1; r < stateManager!.refRows.length; r++) {
      String srcVal = stateManager!.refRows[r].cells[sourceColField]!.value.toString().trim();
      if (srcVal.isEmpty) continue;
      
      String result = '';
      if (_suggestedPattern == FlashFillPattern.firstWord || _suggestedPattern == FlashFillPattern.lastWord || _suggestedPattern == FlashFillPattern.nthWord || _suggestedPattern == FlashFillPattern.allExceptFirst || _suggestedPattern == FlashFillPattern.allExceptLast) {
        List<String> srcWords = srcVal.split(RegExp(r'\\s+'));
        if (srcWords.isEmpty) continue;
        
        if (_suggestedPattern == FlashFillPattern.firstWord) {
          result = srcWords.first;
        } else if (_suggestedPattern == FlashFillPattern.lastWord) {
          result = srcWords.last;
        } else if (_suggestedPattern == FlashFillPattern.nthWord) {
          if (_suggestedPatternN < srcWords.length) result = srcWords[_suggestedPatternN];
        } else if (_suggestedPattern == FlashFillPattern.allExceptFirst) {
          if (srcWords.length > 1) result = srcWords.skip(1).join(' ');
        } else if (_suggestedPattern == FlashFillPattern.allExceptLast) {
          if (srcWords.length > 1) result = srcWords.take(srcWords.length - 1).join(' ');
        }
      } else if (_suggestedPattern == FlashFillPattern.splitAtBefore || _suggestedPattern == FlashFillPattern.splitAtAfter) {
        if (srcVal.contains('@')) {
          List<String> parts = srcVal.split('@');
          if (_suggestedPattern == FlashFillPattern.splitAtBefore) result = parts[0];
          else if (parts.length > 1) result = parts[1];
        }
      }
      
      if (result.isNotEmpty) {
        result = _applyCase(result, _suggestedCaseTransform);
        stateManager!.changeCellValue(stateManager!.refRows[r].cells[targetColField]!, result);
        filledCount++;
      }
    }
    
    _removeFlashFillSuggestOverlay();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Akıllı Doldurma ile $filledCount satır tamamlandı!')));
  }

  void _executeFlashFill() {"""
content = content.replace(methods_old, methods_new)

# 4. Modify _executeFlashFill to use suggested if available
exec_old = """  void _executeFlashFill() {
    if (stateManager == null || stateManager!.currentCellPosition == null) return;"""
exec_new = """  void _executeFlashFill() {
    if (_suggestedPattern != null) {
       _applySuggestedFlashFill();
       return;
    }
    if (stateManager == null || stateManager!.currentCellPosition == null) return;"""
content = content.replace(exec_old, exec_new)

# 5. Add Filter Toggle Button to Toolbar
toolbar_old = """              const SizedBox(width: 8),
              FilledButton.tonalIcon(onPressed: _importExcel, icon: const Icon(Icons.upload_file), label: const Text('Excel İçe Aktar')),
              const Spacer(),"""
toolbar_new = """              const SizedBox(width: 8),
              FilledButton.tonalIcon(onPressed: _importExcel, icon: const Icon(Icons.upload_file), label: const Text('Excel İçe Aktar')),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                 onPressed: _toggleFilters,
                 icon: Icon(Icons.filter_alt, color: _showFilters ? Colors.blue : null),
                 label: Text('Filtrele'),
                 style: OutlinedButton.styleFrom(
                    backgroundColor: _showFilters ? Colors.blue.withOpacity(0.1) : null,
                 ),
              ),
              const Spacer(),"""
content = content.replace(toolbar_old, toolbar_new)

# 6. Change initial onLoaded to not show filters by default
loaded_old = """              onLoaded: (PlutoGridOnLoadedEvent event) {
                stateManager = event.stateManager;
                stateManager!.setShowColumnFilter(true);
                stateManager!.addListener(_onGridStateChanged);
              },"""
loaded_new = """              onLoaded: (PlutoGridOnLoadedEvent event) {
                stateManager = event.stateManager;
                stateManager!.setShowColumnFilter(false);
                stateManager!.addListener(_onGridStateChanged);
              },"""
content = content.replace(loaded_old, loaded_new)

# 7. Ensure _removeFlashFillSuggestOverlay is called on dispose
dispose_old = """  @override
  void dispose() {
    stateManager?.removeListener(_onGridStateChanged);
    _removeAutocompleteOverlay();
    super.dispose();
  }"""
dispose_new = """  @override
  void dispose() {
    stateManager?.removeListener(_onGridStateChanged);
    _removeAutocompleteOverlay();
    _removeFlashFillSuggestOverlay();
    super.dispose();
  }"""
content = content.replace(dispose_old, dispose_new)

with open(file_path, 'w') as f:
    f.write(content)

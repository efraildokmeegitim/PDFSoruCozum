import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# 1. Add imports
import_old = """import 'package:flutter/services.dart';"""
import_new = """import 'package:flutter/services.dart';\nimport 'package:flutter/src/services/hardware_keyboard.dart';"""
if "src/services/hardware_keyboard.dart" not in content:
    content = content.replace(import_old, import_new)


# 2. Update the class state
state_old = """  PlutoGridStateManager? stateManager;
  final TextEditingController _formulaController = TextEditingController();"""
state_new = """  PlutoGridStateManager? stateManager;
  final TextEditingController _formulaController = TextEditingController();
  
  bool _wasEditing = false;
  OverlayEntry? _overlayEntry;
  bool _isAutocompleteVisible = false;
  List<Map<String, String>> _currentSuggestions = [];

  final List<Map<String, String>> _allFormulas = [
    {'name': 'TOPLA(A1:A5)', 'desc': 'Sayıları toplar.'},
    {'name': 'ORTALAMA(A1:B5)', 'desc': 'Ortalamayı alır.'},
    {'name': 'DÜŞEYARA("X", A1:C10, 2)', 'desc': 'Düşey arama yapar.'},
    {'name': 'EĞER(A1>10, "A", "B")', 'desc': 'Mantıksal sınama yapar.'},
    {'name': 'BAĞ_DEĞ_SAY(A1:A5)', 'desc': 'Sayıları sayar.'},
    {'name': 'BAĞ_DEĞ_DOLU_SAY(A1:A5)', 'desc': 'Dolu hücreleri sayar.'},
    {'name': 'MAK(A1:A5)', 'desc': 'En büyük sayıyı bulur.'},
    {'name': 'MİN(A1:A5)', 'desc': 'En küçük sayıyı bulur.'},
    {'name': 'BUGÜN()', 'desc': 'Günün tarihini getirir.'},
    {'name': 'ŞİMDİ()', 'desc': 'Tarih ve saati getirir.'},
    {'name': 'BİRLEŞTİR(A1, B1)', 'desc': 'Metinleri birleştirir.'},
    {'name': 'YAZIM.DÜZENİ(A1)', 'desc': 'İlk harfleri büyütür.'},
    {'name': 'MUTLAK(A1)', 'desc': 'Mutlak değer alır.'},
    {'name': 'YUVARLA(A1)', 'desc': 'Sayıyı yuvarlar.'},
    {'name': 'RASTGELEARADA(1, 10)', 'desc': 'Rastgele sayı üretir.'},
  ];

  @override
  void dispose() {
    stateManager?.removeListener(_onGridStateChanged);
    _removeAutocompleteOverlay();
    super.dispose();
  }

  void _onGridStateChanged() {
    if (stateManager == null) return;
    if (stateManager!.isEditing != _wasEditing) {
      _wasEditing = stateManager!.isEditing;
      if (_wasEditing) {
        stateManager!.textEditingController?.addListener(_onTextChanged);
      } else {
        stateManager!.textEditingController?.removeListener(_onTextChanged);
        _removeAutocompleteOverlay();
      }
    }
  }

  void _onTextChanged() {
    if (stateManager?.textEditingController == null) return;
    String text = stateManager!.textEditingController!.text;
    if (text.startsWith('=')) {
      _showAutocompleteOverlay(text);
    } else {
      _removeAutocompleteOverlay();
    }
  }

  void _showAutocompleteOverlay(String text) {
    if (text.length < 2) {
       _removeAutocompleteOverlay();
       return;
    }
    
    final wordMatch = RegExp(r'([A-ZÇĞİÖŞÜ_a-zçğıöşü]+)$').firstMatch(text);
    if (wordMatch == null) {
      _removeAutocompleteOverlay();
      return;
    }
    
    String word = wordMatch.group(1)!.toUpperCase();
    
    _currentSuggestions = _allFormulas.where((f) => f['name']!.startsWith(word) || f['name']!.contains(word)).toList();
    if (_currentSuggestions.isEmpty) {
      _removeAutocompleteOverlay();
      return;
    }

    if (_overlayEntry == null) {
      _overlayEntry = OverlayEntry(
        builder: (context) {
          return Positioned(
            top: 150, // Fixed position near top for now
            right: 50,
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 300,
                height: 250,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      color: Colors.blue.shade100,
                      child: const Row(
                        children: [
                          Icon(Icons.info_outline, size: 16),
                          SizedBox(width: 8),
                          Text('TAB tuşu ile tamamlayın', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: _currentSuggestions.length,
                        itemBuilder: (context, index) {
                          final f = _currentSuggestions[index];
                          return ListTile(
                            title: Text(f['name']!, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text(f['desc']!, style: const TextStyle(fontSize: 11)),
                            onTap: () => _applyAutocompleteIndex(index),
                          );
                        }
                      ),
                    ),
                  ],
                )
              )
            )
          );
        }
      );
      Overlay.of(context).insert(_overlayEntry!);
      _isAutocompleteVisible = true;
    } else {
      _overlayEntry!.markNeedsBuild();
    }
  }

  void _applyAutocomplete() {
     if (_currentSuggestions.isNotEmpty) {
        _applyAutocompleteIndex(0);
     }
  }
  
  void _applyAutocompleteIndex(int index) {
     if (stateManager?.textEditingController == null) return;
     final ctrl = stateManager!.textEditingController!;
     String text = ctrl.text;
     final wordMatch = RegExp(r'([A-ZÇĞİÖŞÜ_a-zçğıöşü]+)$').firstMatch(text);
     if (wordMatch != null) {
        String formulaName = _currentSuggestions[index]['name']!.split('(').first;
        String newText = text.substring(0, wordMatch.start) + formulaName + '(';
        ctrl.value = TextEditingValue(
           text: newText,
           selection: TextSelection.collapsed(offset: newText.length)
        );
     }
     _removeAutocompleteOverlay();
  }

  void _removeAutocompleteOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    _isAutocompleteVisible = false;
  }

  void _handleF4() {
    if (stateManager?.textEditingController == null) return;
    final ctrl = stateManager!.textEditingController!;
    String text = ctrl.text;
    int cursor = ctrl.selection.baseOffset;
    if (cursor < 0) return;

    final regex = RegExp(r'(\\$?)([A-Z]+)(\\$?)(\\d+)');
    final matches = regex.allMatches(text);
    RegExpMatch? targetMatch;
    
    for (final match in matches) {
      if (cursor >= match.start && cursor <= match.end + 1) {
        targetMatch = match;
        break;
      }
    }
    
    if (targetMatch != null) {
      String dollarCol = targetMatch.group(1)!;
      String col = targetMatch.group(2)!;
      String dollarRow = targetMatch.group(3)!;
      String row = targetMatch.group(4)!;
      
      String newRef = '';
      if (dollarCol == '' && dollarRow == '') newRef = '\\$$col\\$$row';
      else if (dollarCol == '\\$' && dollarRow == '\\$') newRef = '$col\\$$row';
      else if (dollarCol == '' && dollarRow == '\\$') newRef = '\\$$col$row';
      else if (dollarCol == '\\$' && dollarRow == '') newRef = '$col$row';
      
      String newText = text.substring(0, targetMatch.start) + newRef + text.substring(targetMatch.end);
      ctrl.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: targetMatch.start + newRef.length),
      );
    }
  }
"""
content = content.replace(state_old, state_new)


# 3. Connect listener on loaded
loaded_old = """      onLoaded: (PlutoGridOnLoadedEvent event) {
        stateManager = event.stateManager;"""
loaded_new = """      onLoaded: (PlutoGridOnLoadedEvent event) {
        stateManager = event.stateManager;
        stateManager!.addListener(_onGridStateChanged);"""
content = content.replace(loaded_old, loaded_new)


# 4. Wrap body with Focus
body_old = """      body: Column(
        children: ["""
body_new = """      body: Focus(
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent) {
            if (event.logicalKey == LogicalKeyboardKey.f4) {
              if (stateManager?.isEditing == true) {
                _handleF4();
                return KeyEventResult.handled;
              }
            }
            if (event.logicalKey == LogicalKeyboardKey.tab) {
              if (stateManager?.isEditing == true && _isAutocompleteVisible) {
                _applyAutocomplete();
                return KeyEventResult.handled;
              }
            }
          }
          return KeyEventResult.ignored;
        },
        child: Column(
          children: ["""
content = content.replace(body_old, body_new)
# Since we added a Focus block, we need to add a closing parenthesis for Focus at the end of body.
# Let's find `      ), // End of Scaffold` and insert it.
# Actually, the body ends with `      ),` -> body: Column(...) -> Focus(child: Column(...))

scaffold_old = """          ),
        ],
      ),
    );
  }"""
scaffold_new = """          ),
        ],
      ),
      ),
    );
  }"""
content = content.replace(scaffold_old, scaffold_new)

with open(file_path, 'w') as f:
    f.write(content)

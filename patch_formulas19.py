import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# 1. Add CellStyle class
if "class CellStyle {" not in content:
    class_def = """
class CellStyle {
  bool isBold;
  bool isItalic;
  bool isUnderline;
  bool isStrikethrough;
  Color? textColor;
  Color? backgroundColor;
  TextAlign? alignment;
  double? fontSize;

  CellStyle({
    this.isBold = false,
    this.isItalic = false,
    this.isUnderline = false,
    this.isStrikethrough = false,
    this.textColor,
    this.backgroundColor,
    this.alignment,
    this.fontSize,
  });

  Map<String, dynamic> toJson() {
    return {
      'isBold': isBold,
      'isItalic': isItalic,
      'isUnderline': isUnderline,
      'isStrikethrough': isStrikethrough,
      'textColor': textColor?.value,
      'backgroundColor': backgroundColor?.value,
      'alignment': alignment?.index,
      'fontSize': fontSize,
    };
  }

  factory CellStyle.fromJson(Map<String, dynamic> json) {
    return CellStyle(
      isBold: json['isBold'] ?? false,
      isItalic: json['isItalic'] ?? false,
      isUnderline: json['isUnderline'] ?? false,
      isStrikethrough: json['isStrikethrough'] ?? false,
      textColor: json['textColor'] != null ? Color(json['textColor']) : null,
      backgroundColor: json['backgroundColor'] != null ? Color(json['backgroundColor']) : null,
      alignment: json['alignment'] != null ? TextAlign.values[json['alignment']] : null,
      fontSize: json['fontSize']?.toDouble(),
    );
  }
}

class SpreadsheetEditorPage extends StatefulWidget {"""
    content = content.replace("class SpreadsheetEditorPage extends StatefulWidget {", class_def)

# 2. Add _cellStyles map
state_old = """  bool _showFilters = false;"""
state_new = """  bool _showFilters = false;
  Map<String, CellStyle> _cellStyles = {};"""
content = content.replace(state_old, state_new)


# 3. Add _applyStyle and _pickColor methods
methods_old = """  void _executeFlashFill() {"""
methods_new = """
  void _applyStyle({
    bool? bold, bool? italic, bool? underline, bool? strikethrough,
    TextAlign? alignment, double? fontSizeDelta,
    Color? textColor, Color? backgroundColor, bool clear = false
  }) {
    if (stateManager == null) return;
    
    int startRow = stateManager!.currentCellPosition?.rowIdx ?? -1;
    int endRow = startRow;
    int startCol = stateManager!.currentCellPosition?.columnIdx ?? -1;
    int endCol = startCol;

    if (stateManager!.currentSelectingPosition != null) {
       endRow = stateManager!.currentSelectingPosition!.rowIdx ?? endRow;
       endCol = stateManager!.currentSelectingPosition!.columnIdx ?? endCol;
    }
    
    if (startRow == -1 || startCol == -1) return;
    
    int minRow = startRow < endRow ? startRow : endRow;
    int maxRow = startRow > endRow ? startRow : endRow;
    int minCol = startCol < endCol ? startCol : endCol;
    int maxCol = startCol > endCol ? startCol : endCol;
    
    setState(() {
      for (int r = minRow; r <= maxRow; r++) {
        for (int c = minCol; c <= maxCol; c++) {
           String field = stateManager!.columns[c].field;
           String cellKey = '${r}_$field';
           
           if (clear) {
              _cellStyles.remove(cellKey);
              continue;
           }
           
           CellStyle style = _cellStyles[cellKey] ?? CellStyle();
           if (bold != null) style.isBold = !style.isBold;
           if (italic != null) style.isItalic = !style.isItalic;
           if (underline != null) style.isUnderline = !style.isUnderline;
           if (strikethrough != null) style.isStrikethrough = !style.isStrikethrough;
           if (alignment != null) style.alignment = alignment;
           if (fontSizeDelta != null) style.fontSize = (style.fontSize ?? 14.0) + fontSizeDelta;
           if (textColor != null) style.textColor = textColor;
           if (backgroundColor != null) style.backgroundColor = backgroundColor;
           
           _cellStyles[cellKey] = style;
        }
      }
    });
    
    _saveData();
    stateManager!.notifyListeners();
  }

  void _pickColor(bool isText) {
    // A simple color palette for quick selection
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(isText ? 'Yazı Rengi' : 'Dolgu Rengi'),
          content: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Colors.red, Colors.pink, Colors.purple, Colors.deepPurple,
              Colors.indigo, Colors.blue, Colors.lightBlue, Colors.cyan,
              Colors.teal, Colors.green, Colors.lightGreen, Colors.lime,
              Colors.yellow, Colors.amber, Colors.orange, Colors.deepOrange,
              Colors.brown, Colors.grey, Colors.blueGrey, Colors.black, Colors.white,
            ].map((color) => InkWell(
              onTap: () {
                Navigator.pop(context);
                if (isText) {
                  _applyStyle(textColor: color);
                } else {
                  _applyStyle(backgroundColor: color);
                }
              },
              child: Container(
                width: 32, height: 32,
                decoration: BoxDecoration(color: color, border: Border.all(color: Colors.grey)),
              )
            )).toList()
          )
        );
      }
    );
  }

  AlignmentGeometry _getAlignment(TextAlign align) {
     switch (align) {
        case TextAlign.left: return Alignment.centerLeft;
        case TextAlign.right: return Alignment.centerRight;
        case TextAlign.center: return Alignment.center;
        default: return Alignment.centerLeft;
     }
  }
  
  TextDecoration? _getDecoration(CellStyle style) {
     if (style.isUnderline && style.isStrikethrough) return TextDecoration.combine([TextDecoration.underline, TextDecoration.lineThrough]);
     if (style.isUnderline) return TextDecoration.underline;
     if (style.isStrikethrough) return TextDecoration.lineThrough;
     return null;
  }

  void _executeFlashFill() {"""
content = content.replace(methods_old, methods_new)


# 4. Modify columns generation to include renderer
col_old = """      columns.add(
        PlutoColumn(
          title: colName,
          field: colName,
          type: PlutoColumnType.text(),
          width: 100,
        ),
      );"""
col_new = """      columns.add(
        PlutoColumn(
          title: colName,
          field: colName,
          type: PlutoColumnType.text(),
          width: 100,
          renderer: (rendererContext) {
            String cellKey = '${rendererContext.rowIdx}_${rendererContext.column.field}';
            CellStyle? style = _cellStyles[cellKey];

            String cellValue = rendererContext.cell.value.toString();
            bool isFormula = cellValue.startsWith('=');
            String displayValue = isFormula ? _evaluateFormula(cellValue) : cellValue;

            return Container(
              width: double.infinity,
              height: double.infinity,
              alignment: style?.alignment != null ? _getAlignment(style!.alignment!) : Alignment.centerLeft,
              color: style?.backgroundColor ?? Colors.transparent,
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: Text(
                displayValue,
                style: TextStyle(
                  fontWeight: (style?.isBold ?? false) ? FontWeight.bold : FontWeight.normal,
                  fontStyle: (style?.isItalic ?? false) ? FontStyle.italic : FontStyle.normal,
                  decoration: style != null ? _getDecoration(style) : null,
                  color: style?.textColor,
                  fontSize: style?.fontSize ?? 14.0,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            );
          }
        ),
      );"""
content = content.replace(col_old, col_new)


# 5. Save styles to JSON
save_old = """        jsonList.add(rowMap);
      }
    }
    
    // Notu kaydet"""
save_new = """        jsonList.add(rowMap);
      }
    }
    
    // Save styles
    Map<String, dynamic> stylesJson = {};
    _cellStyles.forEach((key, value) {
       stylesJson[key] = value.toJson();
    });
    
    // Note's content might need to hold both data and styles.
    // For now we can encode both into a single JSON object.
    Map<String, dynamic> finalData = {
       'data': jsonList,
       'styles': stylesJson,
    };
    
    // Notu kaydet"""
content = content.replace(save_old, save_new)

save_encode_old = """    final updatedNote = widget.note.copyWith(
      content: jsonEncode(jsonList),
      updatedAt: DateTime.now(),
    );"""
save_encode_new = """    final updatedNote = widget.note.copyWith(
      content: jsonEncode(finalData),
      updatedAt: DateTime.now(),
    );"""
content = content.replace(save_encode_old, save_encode_new)

# 6. Load styles from JSON
load_old = """      final decoded = jsonDecode(widget.note.content);
      if (decoded is List) {
        jsonList = List<Map<String, dynamic>>.from(decoded);
      }"""
load_new = """      final decoded = jsonDecode(widget.note.content);
      if (decoded is List) {
        jsonList = List<Map<String, dynamic>>.from(decoded);
      } else if (decoded is Map<String, dynamic>) {
        if (decoded.containsKey('data')) {
           jsonList = List<Map<String, dynamic>>.from(decoded['data']);
        }
        if (decoded.containsKey('styles')) {
           Map<String, dynamic> stylesJson = decoded['styles'];
           stylesJson.forEach((key, value) {
              _cellStyles[key] = CellStyle.fromJson(value);
           });
        }
      }"""
content = content.replace(load_old, load_new)

# 7. Add Formatting Toolbar UI
toolbar_ui_old = """        Expanded(
          child: TabBarView(
            controller: _tabController,"""
toolbar_ui_new = """        // Formatting Toolbar
        if (_tabController.index == 0)
          Container(
            color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.5),
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  IconButton(icon: const Icon(Icons.format_bold, size: 18), onPressed: () => _applyStyle(bold: true), tooltip: 'Kalın'),
                  IconButton(icon: const Icon(Icons.format_italic, size: 18), onPressed: () => _applyStyle(italic: true), tooltip: 'İtalik'),
                  IconButton(icon: const Icon(Icons.format_underline, size: 18), onPressed: () => _applyStyle(underline: true), tooltip: 'Altı Çizili'),
                  IconButton(icon: const Icon(Icons.format_strikethrough, size: 18), onPressed: () => _applyStyle(strikethrough: true), tooltip: 'Üstü Çizili'),
                  Container(width: 1, height: 24, color: Colors.grey, margin: const EdgeInsets.symmetric(horizontal: 4)),
                  IconButton(icon: const Icon(Icons.format_color_text, size: 18, color: Colors.blue), onPressed: () => _pickColor(true), tooltip: 'Yazı Rengi'),
                  IconButton(icon: const Icon(Icons.format_color_fill, size: 18, color: Colors.amber), onPressed: () => _pickColor(false), tooltip: 'Dolgu Rengi'),
                  Container(width: 1, height: 24, color: Colors.grey, margin: const EdgeInsets.symmetric(horizontal: 4)),
                  IconButton(icon: const Icon(Icons.format_align_left, size: 18), onPressed: () => _applyStyle(alignment: TextAlign.left), tooltip: 'Sola Hizala'),
                  IconButton(icon: const Icon(Icons.format_align_center, size: 18), onPressed: () => _applyStyle(alignment: TextAlign.center), tooltip: 'Ortala'),
                  IconButton(icon: const Icon(Icons.format_align_right, size: 18), onPressed: () => _applyStyle(alignment: TextAlign.right), tooltip: 'Sağa Hizala'),
                  Container(width: 1, height: 24, color: Colors.grey, margin: const EdgeInsets.symmetric(horizontal: 4)),
                  IconButton(icon: const Icon(Icons.text_decrease, size: 18), onPressed: () => _applyStyle(fontSizeDelta: -1.0), tooltip: 'Yazı Boyutunu Küçült'),
                  IconButton(icon: const Icon(Icons.text_increase, size: 18), onPressed: () => _applyStyle(fontSizeDelta: 1.0), tooltip: 'Yazı Boyutunu Büyüt'),
                  Container(width: 1, height: 24, color: Colors.grey, margin: const EdgeInsets.symmetric(horizontal: 4)),
                  IconButton(icon: const Icon(Icons.format_clear, size: 18), onPressed: () => _applyStyle(clear: true), tooltip: 'Biçimlendirmeyi Temizle'),
                ]
              )
            )
          ),
        Expanded(
          child: TabBarView(
            controller: _tabController,"""
content = content.replace(toolbar_ui_old, toolbar_ui_new)

with open(file_path, 'w') as f:
    f.write(content)

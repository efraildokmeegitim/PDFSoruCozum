import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# 1. Add _formulaBarController
controller_old = """  PlutoGridStateManager? stateManager;"""
controller_new = """  PlutoGridStateManager? stateManager;
  final TextEditingController _formulaBarController = TextEditingController();"""
if "final TextEditingController _formulaBarController" not in content:
    content = content.replace(controller_old, controller_new)

# 2. Add _updateFormulaBar and _onFormulaBarChanged methods
methods_old = """  void _applyStyle({"""
methods_new = """
  void _updateFormulaBar() {
     if (stateManager == null) return;
     if (stateManager!.currentCell != null) {
        String cellValue = stateManager!.currentCell!.value.toString();
        // Ignore if focus is in formula bar to prevent cursor jumping
        if (_formulaBarController.text != cellValue && !stateManager!.isEditing) {
           _formulaBarController.text = cellValue;
        }
     } else {
        if (_formulaBarController.text.isNotEmpty) {
           _formulaBarController.text = "";
        }
     }
  }

  void _onFormulaBarChanged(String value) {
     if (stateManager == null || stateManager!.currentCell == null) return;
     stateManager!.changeCellValue(stateManager!.currentCell!, value, callOnChangedEvent: true);
  }

  void _applyStyle({"""
if "void _updateFormulaBar()" not in content:
    content = content.replace(methods_old, methods_new)

# 3. stateManager listener
on_loaded_old = """        onLoaded: (PlutoGridOnLoadedEvent event) {
          stateManager = event.stateManager;
          stateManager!.setShowColumnFilter(_showFilters);
        },"""
on_loaded_new = """        onLoaded: (PlutoGridOnLoadedEvent event) {
          stateManager = event.stateManager;
          stateManager!.setShowColumnFilter(_showFilters);
          stateManager!.addListener(() {
            _updateFormulaBar();
          });
        },"""
content = content.replace(on_loaded_old, on_loaded_new)

# 4. Modify loadData to add _row_indicator and styles
load_data_old = """    final List<PlutoColumn> columns = [];
    final List<PlutoRow> rows = [];

    // Create 10 columns A-J
    for (int i = 0; i < 10; i++) {
      String colName = String.fromCharCode(65 + i);
      columns.add("""
load_data_new = """    final List<PlutoColumn> columns = [];
    final List<PlutoRow> rows = [];

    // Row Indicator Column
    columns.add(
        PlutoColumn(
          title: '',
          field: '_row_indicator',
          type: PlutoColumnType.text(),
          readOnly: true,
          enableColumnDrag: false,
          enableContextMenu: false,
          enableDropToResize: false,
          enableSorting: false,
          enableAutoEditing: false,
          enableEditingMode: false,
          frozen: PlutoColumnFrozen.start,
          width: 40,
          titleTextAlign: PlutoColumnTextAlign.center,
          textAlign: PlutoColumnTextAlign.center,
          renderer: (rendererContext) {
             return Container(
                alignment: Alignment.center,
                color: const Color(0xFFF4F5F8), // Excel light gray
                child: Text('${rendererContext.rowIdx + 1}', style: const TextStyle(color: Colors.black54, fontWeight: FontWeight.w600, fontSize: 13)),
             );
          }
        )
    );

    // Create 10 columns A-J
    for (int i = 0; i < 10; i++) {
      String colName = String.fromCharCode(65 + i);
      columns.add("""
if "field: '_row_indicator'" not in content:
    content = content.replace(load_data_old, load_data_new)

# When creating rows if data is empty, need to add _row_indicator
empty_rows_old = """        for (int i = 0; i < 10; i++) {
          String colName = String.fromCharCode(65 + i);
          cells[colName] = PlutoCell(value: '');
        }"""
empty_rows_new = """        cells['_row_indicator'] = PlutoCell(value: '');
        for (int i = 0; i < 10; i++) {
          String colName = String.fromCharCode(65 + i);
          cells[colName] = PlutoCell(value: '');
        }"""
if "cells['_row_indicator'] = PlutoCell" not in content:
    content = content.replace(empty_rows_old, empty_rows_new)

# When loading rows from JSON
json_rows_old = """      for (var rowMap in jsonList) {
        Map<String, PlutoCell> cells = {};
        for (var entry in rowMap.entries) {
          cells[entry.key] = PlutoCell(value: entry.value);
        }
        rows.add(PlutoRow(cells: cells));
      }"""
json_rows_new = """      for (var rowMap in jsonList) {
        Map<String, PlutoCell> cells = {};
        cells['_row_indicator'] = PlutoCell(value: '');
        for (var entry in rowMap.entries) {
          if (entry.key != '_row_indicator') {
             cells[entry.key] = PlutoCell(value: entry.value);
          }
        }
        rows.add(PlutoRow(cells: cells));
      }"""
if "cells['_row_indicator'] = PlutoCell(value: '');" not in content:
    content = content.replace(json_rows_old, json_rows_new)

# 5. UI Structure update: Add Formula Bar and Bottom Tabs
toolbar_end_old = """                  IconButton(icon: const Icon(Icons.format_clear, size: 18), onPressed: () => _applyStyle(clear: true), tooltip: 'Biçimlendirmeyi Temizle'),
                ]
              )
            )
          ),
        Expanded(
          child: TabBarView("""
toolbar_end_new = """                  IconButton(icon: const Icon(Icons.format_clear, size: 18), onPressed: () => _applyStyle(clear: true), tooltip: 'Biçimlendirmeyi Temizle'),
                ]
              )
            )
          ),
          
        // Formula Bar
        if (_tabController.index == 0)
          Container(
             decoration: BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: Colors.grey[300]!))
             ),
             padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.0),
             child: Row(
                children: [
                   Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                      decoration: BoxDecoration(
                         border: Border(right: BorderSide(color: Colors.grey[300]!))
                      ),
                      child: const Text('fx', style: TextStyle(fontStyle: FontStyle.italic, fontWeight: FontWeight.bold, color: Colors.black54, fontSize: 16)),
                   ),
                   const SizedBox(width: 8),
                   Expanded(
                      child: TextField(
                         controller: _formulaBarController,
                         onChanged: _onFormulaBarChanged,
                         decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(vertical: 8),
                            border: InputBorder.none,
                            hintText: 'Değer veya formül girin...',
                            hintStyle: TextStyle(color: Colors.black26)
                         ),
                         style: const TextStyle(fontSize: 14),
                      )
                   )
                ]
             )
          ),
          
        Expanded(
          child: TabBarView("""
if "TextField(\n                         controller: _formulaBarController," not in content:
    content = content.replace(toolbar_end_old, toolbar_end_new)

# 6. PlutoGrid Configuration (Spreadsheet Theme)
plutogrid_old = """              PlutoGrid(
                columns: columns,
                rows: rows,
                onLoaded: (PlutoGridOnLoadedEvent event) {
                  stateManager = event.stateManager;
                  stateManager!.setShowColumnFilter(_showFilters);
                  stateManager!.addListener(() {
                    _updateFormulaBar();
                  });
                },
                onChanged: (PlutoGridOnChangedEvent event) {
                  _tryAutoFlashFill(event);
                  _saveData();
                },
              ),"""
plutogrid_new = """              PlutoGrid(
                columns: columns,
                rows: rows,
                configuration: PlutoGridConfiguration(
                  style: PlutoGridStyleConfig(
                    gridBorderColor: Colors.grey[300]!,
                    borderColor: Colors.grey[300]!,
                    activatedBorderColor: const Color(0xFF107C41), // Excel Green
                    activatedColor: const Color(0xFF107C41).withValues(alpha: 0.1),
                    inactivatedBorderColor: Colors.grey[300]!,
                    enableColumnBorder: true,
                    enableGridBorderShadow: false,
                    columnHeight: 32,
                    rowHeight: 28,
                    columnTextStyle: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w500, fontSize: 13),
                    cellTextStyle: const TextStyle(color: Colors.black87, fontSize: 14),
                  ),
                  columnSize: const PlutoGridColumnSizeConfig(
                    autoSizeMode: PlutoAutoSizeMode.none,
                  ),
                ),
                onLoaded: (PlutoGridOnLoadedEvent event) {
                  stateManager = event.stateManager;
                  stateManager!.setShowColumnFilter(_showFilters);
                  stateManager!.addListener(() {
                    _updateFormulaBar();
                  });
                },
                onChanged: (PlutoGridOnChangedEvent event) {
                  _tryAutoFlashFill(event);
                  _saveData();
                },
              ),"""
if "gridBorderColor: Colors.grey[300]!," not in content:
    content = content.replace(plutogrid_old, plutogrid_new)

# 7. Bottom Tabs
bottom_tabs_old = """        ),
      ],
    );
  }
}"""
bottom_tabs_new = """        ),
        
        // Bottom Sheet Tabs
        if (_tabController.index == 0)
          Container(
             height: 36,
             decoration: BoxDecoration(
                color: const Color(0xFFF4F5F8),
                border: Border(top: BorderSide(color: Colors.grey[300]!))
             ),
             child: Row(
                children: [
                   const SizedBox(width: 8),
                   const Icon(Icons.menu, size: 18, color: Colors.black54),
                   const SizedBox(width: 16),
                   Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                         color: Colors.white,
                         border: Border(
                            top: BorderSide(color: const Color(0xFF107C41), width: 2), // Excel green top border
                            right: BorderSide(color: Colors.grey[300]!),
                            left: BorderSide(color: Colors.grey[300]!),
                         ),
                      ),
                      child: const Text('Sayfa 1', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF107C41), fontSize: 13)),
                   ),
                   const SizedBox(width: 8),
                   const Icon(Icons.add, size: 20, color: Colors.black54),
                ]
             )
          )
      ],
    );
  }
}"""
if "Bottom Sheet Tabs" not in content:
    content = content.replace(bottom_tabs_old, bottom_tabs_new)

with open(file_path, 'w') as f:
    f.write(content)

import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# Replace column type loading in _loadData()
load_data_old = """        for (var c in colsJson) {
          PlutoColumnType type = PlutoColumnType.text();
          if (c['type'] == 'date') type = PlutoColumnType.date();
          if (c['type'] == 'number') type = PlutoColumnType.number();
          if (c['type'] == 'select') {
            List<String> options = (c['options'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [];
            type = PlutoColumnType.select(options);
          }

          columns.add(PlutoColumn(
            title: c['title'],
            field: c['field'],
            type: type,
            enableRowDrag: c['field'] == 'col0',
            enableRowChecked: c['field'] == 'col0',
          ));
        }"""

load_data_new = """        for (var c in colsJson) {
          PlutoColumnType type = PlutoColumnType.text();
          if (c['type'] == 'date') type = PlutoColumnType.date();
          if (c['type'] == 'number') {
            type = PlutoColumnType.number(format: c['format'] ?? '#,###.##');
          }
          if (c['type'] == 'select') {
            List<String> options = (c['options'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [];
            type = PlutoColumnType.select(options);
          }

          columns.add(PlutoColumn(
            title: c['title'],
            field: c['field'],
            type: type,
            enableRowDrag: c['field'] == 'col0',
            enableRowChecked: c['field'] == 'col0',
            renderer: c['cond_format'] == 'heat' ? (rendererContext) {
              final val = double.tryParse(rendererContext.cell.value.toString());
              Color? color;
              if (val != null) {
                if (val < 50) color = Colors.red.withValues(alpha: 0.2);
                else if (val >= 50 && val < 80) color = Colors.orange.withValues(alpha: 0.2);
                else color = Colors.green.withValues(alpha: 0.2);
              }
              return Container(
                color: color,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  rendererContext.cell.value.toString(),
                  style: TextStyle(
                    color: color != null ? (val! < 50 ? Colors.red.shade900 : (val >= 80 ? Colors.green.shade900 : Colors.orange.shade900)) : null,
                    fontWeight: color != null ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              );
            } : null,
          ));
        }"""
content = content.replace(load_data_old, load_data_new)

# Replace saveData to include format and cond_format
save_data_old = """    final colsJson = columns.map((c) {
      String typeStr = 'text';
      List<String>? options;
      if (c.type.isDate) typeStr = 'date';
      if (c.type.isNumber) typeStr = 'number';
      if (c.type.isSelect) {
        typeStr = 'select';
        options = (c.type as PlutoColumnTypeSelect).items.cast<String>();
      }
      return {'title': c.title, 'field': c.field, 'type': typeStr, 'options': options};
    }).toList();"""

save_data_new = """    final colsJson = columns.map((c) {
      String typeStr = 'text';
      List<String>? options;
      String? format;
      String? condFormat;
      if (c.type.isDate) typeStr = 'date';
      if (c.type.isNumber) {
        typeStr = 'number';
        format = (c.type as PlutoColumnTypeNumber).format;
      }
      if (c.type.isSelect) {
        typeStr = 'select';
        options = (c.type as PlutoColumnTypeSelect).items.cast<String>();
      }
      if (c.renderer != null) condFormat = 'heat';
      
      return {'title': c.title, 'field': c.field, 'type': typeStr, 'options': options, 'format': format, 'cond_format': condFormat};
    }).toList();"""
content = content.replace(save_data_old, save_data_new)

# Replace addColumn dialog
add_col_old = """                  DropdownButtonFormField<String>(
                    value: colType,
                    decoration: const InputDecoration(labelText: 'Veri Tipi'),
                    items: const [
                      DropdownMenuItem(value: 'text', child: Text('Metin')),
                      DropdownMenuItem(value: 'number', child: Text('Sayı')),
                      DropdownMenuItem(value: 'date', child: Text('Tarih')),
                      DropdownMenuItem(value: 'select', child: Text('Seçim (Durum/Etiket)')),
                    ],
                    onChanged: (v) {
                      setDialogState(() {
                        colType = v!;
                      });
                    },
                  ),
                  if (colType == 'select')
                    TextField(
                      decoration: const InputDecoration(labelText: 'Seçenekler (Virgülle ayırın)'),
                      onChanged: (v) => selectOptions = v,
                    ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
                FilledButton(
                  onPressed: () {
                    final field = 'col_${DateTime.now().millisecondsSinceEpoch}';
                    PlutoColumnType type = PlutoColumnType.text();
                    if (colType == 'number') type = PlutoColumnType.number();
                    if (colType == 'date') type = PlutoColumnType.date();
                    if (colType == 'select') {
                      final opts = selectOptions.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                      type = PlutoColumnType.select(opts);
                    }

                    final newCol = PlutoColumn(title: colName, field: field, type: type);"""

add_col_new = """                  DropdownButtonFormField<String>(
                    value: colType,
                    decoration: const InputDecoration(labelText: 'Veri Tipi'),
                    items: const [
                      DropdownMenuItem(value: 'text', child: Text('Metin')),
                      DropdownMenuItem(value: 'number', child: Text('Sayı')),
                      DropdownMenuItem(value: 'currency', child: Text('Para Birimi (₺)')),
                      DropdownMenuItem(value: 'percent', child: Text('Yüzde (%)')),
                      DropdownMenuItem(value: 'date', child: Text('Tarih')),
                      DropdownMenuItem(value: 'select', child: Text('Seçim (Durum/Etiket)')),
                    ],
                    onChanged: (v) {
                      setDialogState(() {
                        colType = v!;
                      });
                    },
                  ),
                  if (colType == 'number')
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Row(
                        children: [
                          const Text('Koşullu Renk (Heatmap): '),
                          Switch(
                            value: selectOptions == 'heat',
                            onChanged: (v) {
                              setDialogState(() {
                                selectOptions = v ? 'heat' : '';
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  if (colType == 'select')
                    TextField(
                      decoration: const InputDecoration(labelText: 'Seçenekler (Virgülle ayırın)'),
                      onChanged: (v) => selectOptions = v,
                    ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
                FilledButton(
                  onPressed: () {
                    final field = 'col_${DateTime.now().millisecondsSinceEpoch}';
                    PlutoColumnType type = PlutoColumnType.text();
                    if (colType == 'number') type = PlutoColumnType.number();
                    if (colType == 'currency') type = PlutoColumnType.number(format: '#,###.00 ₺');
                    if (colType == 'percent') type = PlutoColumnType.number(format: '#,###.00 %');
                    if (colType == 'date') type = PlutoColumnType.date();
                    if (colType == 'select') {
                      final opts = selectOptions.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                      type = PlutoColumnType.select(opts);
                    }

                    final newCol = PlutoColumn(
                      title: colName, 
                      field: field, 
                      type: type,
                      renderer: selectOptions == 'heat' && colType == 'number' ? (rendererContext) {
                        final val = double.tryParse(rendererContext.cell.value.toString());
                        Color? color;
                        if (val != null) {
                          if (val < 50) color = Colors.red.withValues(alpha: 0.2);
                          else if (val >= 50 && val < 80) color = Colors.orange.withValues(alpha: 0.2);
                          else color = Colors.green.withValues(alpha: 0.2);
                        }
                        return Container(
                          color: color,
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            rendererContext.cell.value.toString(),
                            style: TextStyle(
                              color: color != null ? (val! < 50 ? Colors.red.shade900 : (val >= 80 ? Colors.green.shade900 : Colors.orange.shade900)) : null,
                              fontWeight: color != null ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        );
                      } : null,
                    );"""
content = content.replace(add_col_old, add_col_new)

# Add Find and Replace UI and Logic
find_replace_code = """
  void _showFindReplace() {
    String findStr = '';
    String replaceStr = '';
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Bul ve Değiştir'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(decoration: const InputDecoration(labelText: 'Aranacak Değer'), onChanged: (v) => findStr = v),
              TextField(decoration: const InputDecoration(labelText: 'Yeni Değer'), onChanged: (v) => replaceStr = v),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
            FilledButton(
              onPressed: () {
                if (stateManager == null || findStr.isEmpty) return;
                int count = 0;
                for (var row in stateManager!.rows) {
                  for (var col in stateManager!.columns) {
                    final cell = row.cells[col.field];
                    if (cell != null && cell.value.toString().contains(findStr)) {
                      final newVal = cell.value.toString().replaceAll(findStr, replaceStr);
                      stateManager!.changeCellValue(cell, newVal);
                      count++;
                    }
                  }
                }
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$count hücre değiştirildi.')));
                _saveData();
              },
              child: const Text('Değiştir'),
            )
          ]
        );
      }
    );
  }
"""

if "_showFindReplace" not in content:
    content = content.replace("  void _addColumn() {", find_replace_code + "  void _addColumn() {")

# Add button to table view
if "icon: const Icon(Icons.find_replace)" not in content:
    buttons_old = """              OutlinedButton.icon(onPressed: _addColumn, icon: const Icon(Icons.view_column), label: const Text('Sütun Ekle')),
              const SizedBox(width: 8),
              FilledButton.tonalIcon(onPressed: _importExcel, icon: const Icon(Icons.upload_file), label: const Text('İçe Aktar')),"""
    buttons_new = """              OutlinedButton.icon(onPressed: _addColumn, icon: const Icon(Icons.view_column), label: const Text('Sütun Ekle')),
              const SizedBox(width: 8),
              OutlinedButton.icon(onPressed: _showFindReplace, icon: const Icon(Icons.find_replace), label: const Text('Bul/Değiştir')),
              const SizedBox(width: 8),
              FilledButton.tonalIcon(onPressed: _importExcel, icon: const Icon(Icons.upload_file), label: const Text('İçe Aktar')),"""
    content = content.replace(buttons_old, buttons_new)

# Localization Config
locale_config_new = """              configuration: PlutoGridConfiguration(
                localeText: const PlutoGridLocaleText(
                  unfreezeColumn: 'Sütunu Çöz',
                  freezeColumnToStart: 'Başa Dondur',
                  freezeColumnToEnd: 'Sona Dondur',
                  autoFitColumn: 'Genişliği Ayarla',
                  hideColumn: 'Sütunu Gizle',
                  setColumns: 'Sütunları Ayarla',
                  setFilter: 'Filtrele',
                  resetFilter: 'Filtreyi Sıfırla',
                  setColumnsTitle: 'Sütun Başlığı',
                  filterColumn: 'Sütun',
                  filterType: 'Tip',
                  filterValue: 'Değer',
                  filterAllColumns: 'Tüm Sütunlar',
                  filterContains: 'İçerir',
                  filterEquals: 'Eşittir',
                  filterStartsWith: 'Başlar',
                  filterEndsWith: 'Biter',
                  filterGreaterThan: 'Büyüktür',
                  filterGreaterThanOrEqualTo: 'Büyük/Eşit',
                  filterLessThan: 'Küçüktür',
                  filterLessThanOrEqualTo: 'Küçük/Eşit',
                  sunday: 'Paz',
                  monday: 'Pzt',
                  tuesday: 'Sal',
                  wednesday: 'Çar',
                  thursday: 'Per',
                  friday: 'Cum',
                  saturday: 'Cmt',
                  hour: 'Saat',
                  minute: 'Dakika',
                  loadingText: 'Yükleniyor',
                ),
                enableMoveDownAfterSelecting: true,
                style: Theme.of(context).brightness == Brightness.dark
                    ? const PlutoGridStyleConfig.dark()
                    : const PlutoGridStyleConfig(),
              ),"""

content = re.sub(r'              configuration: PlutoGridConfiguration\(\n                enableMoveDownAfterSelecting: true,\n                style: Theme.of\(context\).brightness == Brightness.dark\n                    \? const PlutoGridStyleConfig.dark\(\)\n                    : const PlutoGridStyleConfig\(\),\n              \),', locale_config_new, content)

with open(file_path, 'w') as f:
    f.write(content)


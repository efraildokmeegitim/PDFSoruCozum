import re

file_path = 'lib/features/notes/presentation/pages/spreadsheet_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# 1. Add Search functionality
methods_old = """  void _addRow() {"""
methods_new = """
  void _onSearchChanged(String query) {
    if (stateManager == null) return;
    
    if (query.isEmpty) {
      stateManager!.refRows.setFilter(null);
    } else {
      stateManager!.refRows.setFilter((PlutoRow row) {
        for (var cell in row.cells.values) {
          if (cell.value.toString().toLowerCase().contains(query.toLowerCase())) {
            return true;
          }
        }
        return false;
      });
    }
    stateManager!.notifyListeners();
  }

  void _addRow() {"""
content = content.replace(methods_old, methods_new)


# 2. Add Search Bar to _buildTableView
tableview_old = """              FilledButton.tonalIcon(onPressed: _importExcel, icon: const Icon(Icons.upload_file), label: const Text('Excel İçe Aktar')),
            ],
          ),"""
tableview_new = """              FilledButton.tonalIcon(onPressed: _importExcel, icon: const Icon(Icons.upload_file), label: const Text('Excel İçe Aktar')),
              const Spacer(),
              SizedBox(
                width: 250,
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Tabloda ara...',
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onChanged: _onSearchChanged,
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: 'Sıralama yapmak için sütun başlıklarına tıklayabilirsiniz.\\nFiltreleme için sütun başlıklarındaki filtre ikonlarını kullanabilirsiniz.',
                child: Icon(Icons.info_outline, color: Colors.blue.shade300),
              ),
            ],
          ),"""
content = content.replace(tableview_old, tableview_new)

with open(file_path, 'w') as f:
    f.write(content)

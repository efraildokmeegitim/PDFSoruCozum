import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../notes/domain/models/workspace_item.dart';
import '../../../notes/presentation/providers/note_provider.dart';

class GlobalSearchDialog extends ConsumerStatefulWidget {
  const GlobalSearchDialog({super.key});

  @override
  ConsumerState<GlobalSearchDialog> createState() => _GlobalSearchDialogState();
}

class _GlobalSearchDialogState extends ConsumerState<GlobalSearchDialog> {
  final TextEditingController _searchController = TextEditingController();
  List<WorkspaceItem> _allResults = [];
  List<WorkspaceItem> _filteredResults = [];

  @override
  void initState() {
    super.initState();
    // Cache all items initially to avoid repeated reads inside build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {
        _allResults = ref.read(workspaceProvider);
        _filteredResults = _allResults;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (query.isEmpty) {
      setState(() {
        _filteredResults = _allResults;
      });
      return;
    }

    final lowerQuery = query.toLowerCase();
    
    final results = _allResults.where((item) {
      // 1. Check Name
      if (item.name.toLowerCase().contains(lowerQuery)) return true;

      // 2. Check Content if applicable
      if (item.content != null && item.content!.isNotEmpty) {
        if (item.type == ItemType.note) {
          // Extract text from Quill Delta JSON
          try {
            final data = jsonDecode(item.content!);
            if (data is Map && data.containsKey('delta')) {
              final ops = data['delta'];
              if (ops is List) {
                final buffer = StringBuffer();
                for (var op in ops) {
                  if (op is Map && op.containsKey('insert')) {
                    final insert = op['insert'];
                    if (insert is String) {
                      buffer.write(insert);
                    }
                  }
                }
                if (buffer.toString().toLowerCase().contains(lowerQuery)) return true;
              }
            }
          } catch (_) {}
        } else if (item.type == ItemType.spreadsheet) {
          // Extract text from Spreadsheet JSON
          try {
            final data = jsonDecode(item.content!);
            final rowsJson = data['rows'] as List<dynamic>?;
            if (rowsJson != null) {
              for (var row in rowsJson) {
                if (row is Map && row.containsKey('cells')) {
                  final cells = row['cells'] as Map<String, dynamic>;
                  for (var cell in cells.values) {
                    if (cell is Map && cell.containsKey('value')) {
                      final val = cell['value']?.toString() ?? '';
                      if (val.toLowerCase().contains(lowerQuery)) return true;
                    }
                  }
                }
              }
            }
          } catch (_) {}
        }
      }

      return false;
    }).toList();

    setState(() {
      _filteredResults = results;
    });
  }

  Widget _getIconWidget(ItemType type, Color color) {
    switch (type) {
      case ItemType.folder: return Icon(Icons.folder, color: color);
      case ItemType.note: return Icon(Icons.description, color: color);
      case ItemType.spreadsheet: return FaIcon(FontAwesomeIcons.fileExcel, color: color);
      case ItemType.pdf: return Icon(Icons.picture_as_pdf, color: color);
      case ItemType.canvas: return Icon(Icons.crop_free, color: color);
    }
  }

  Color _getColor(WorkspaceItem item) {
    if (item.color != null) {
      final hex = item.color!.replaceFirst('#', '');
      final str = hex.length == 6 || hex.length == 7 ? 'ff$hex' : hex;
      return Color(int.parse(str, radix: 16));
    }
    return item.type == ItemType.folder ? Colors.blueAccent : Colors.orangeAccent;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 600,
        height: 500,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Ara... (Not, Tablo, PDF)',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onChanged: _onSearchChanged,
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _filteredResults.isEmpty
                  ? const Center(child: Text('Sonuç bulunamadı.', style: TextStyle(color: Colors.grey)))
                  : ListView.builder(
                      itemCount: _filteredResults.length,
                      itemBuilder: (context, index) {
                        final item = _filteredResults[index];
                        return ListTile(
                          leading: _getIconWidget(item.type, _getColor(item)),
                          title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(
                            item.type == ItemType.folder ? 'Klasör' :
                            item.type == ItemType.note ? 'Not' :
                            item.type == ItemType.spreadsheet ? 'Tablo' : 'PDF',
                            style: const TextStyle(fontSize: 12),
                          ),
                          onTap: () {
                            ref.read(activeItemProvider.notifier).setItem(item);
                            Navigator.pop(context);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

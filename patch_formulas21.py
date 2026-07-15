import re

file_path = 'lib/features/home/presentation/widgets/premium_grid_items.dart'
with open(file_path, 'r') as f:
    content = f.read()

spreadsheet_widget = """
import 'dart:convert';
class PremiumSpreadsheetWidget extends StatefulWidget {
  final WorkspaceItem item;
  final Color color;
  final VoidCallback onTap;

  const PremiumSpreadsheetWidget({
    super.key,
    required this.item,
    required this.color,
    required this.onTap,
  });

  @override
  State<PremiumSpreadsheetWidget> createState() => _PremiumSpreadsheetWidgetState();
}

class _PremiumSpreadsheetWidgetState extends State<PremiumSpreadsheetWidget> {
  bool _isHovered = false;

  Widget _buildMiniGrid() {
     List<Map<String, dynamic>> data = [];
     if (widget.item.content != null && widget.item.content!.isNotEmpty) {
        try {
           final decoded = jsonDecode(widget.item.content!);
           if (decoded is List) {
              data = List<Map<String, dynamic>>.from(decoded);
           } else if (decoded is Map && decoded.containsKey('data')) {
              data = List<Map<String, dynamic>>.from(decoded['data']);
           }
        } catch(e) {}
     }
     
     if (data.isEmpty) {
        return Center(child: Icon(Icons.table_chart, color: widget.color.withValues(alpha: 0.5), size: 48));
     }

     int maxRows = data.length > 5 ? 5 : data.length;
     // Columns A, B, C, D
     List<String> columns = ['A', 'B', 'C', 'D'];
     
     return Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
           color: Colors.white,
           border: Border.all(color: Colors.grey[300]!),
        ),
        child: Column(
           children: List.generate(maxRows, (rIndex) {
              final row = data[rIndex];
              return Expanded(
                 child: Row(
                    children: List.generate(columns.length, (cIndex) {
                       String val = row[columns[cIndex]]?.toString() ?? '';
                       if (val.startsWith('=')) val = '...'; // skip formula eval for mini grid
                       return Expanded(
                          child: Container(
                             decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey[200]!, width: 0.5)
                             ),
                             padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                             child: Text(
                                val,
                                style: const TextStyle(fontSize: 8, color: Colors.black87),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                             )
                          )
                       );
                    })
                 )
              );
           })
        )
     );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: widget.onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: AnimatedScale(
          scale: _isHovered ? 1.05 : 1.0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            transform: Matrix4.translationValues(0, _isHovered ? -8.0 : 0, 0),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: widget.color.withValues(alpha: _isHovered ? 0.3 : 0.08),
                  blurRadius: _isHovered ? 25 : 15,
                  offset: Offset(0, _isHovered ? 12 : 8),
                ),
              ],
              border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.1)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                 Expanded(
                    flex: 3,
                    child: ClipRRect(
                       borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                       child: Container(
                          color: widget.color.withValues(alpha: 0.1),
                          padding: const EdgeInsets.all(8),
                          child: _buildMiniGrid(),
                       )
                    )
                 ),
                 Expanded(
                    flex: 2,
                    child: Padding(
                       padding: const EdgeInsets.all(12.0),
                       child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                             Text(
                                widget.item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                             ),
                             const Spacer(),
                             Row(
                                children: [
                                   Icon(Icons.table_chart, size: 14, color: widget.color),
                                   const SizedBox(width: 4),
                                   Text(
                                     'Tablo',
                                     style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                                   ),
                                ]
                             )
                          ]
                       )
                    )
                 )
              ]
            )
          ),
        ),
      ),
    );
  }
}
"""

if "PremiumSpreadsheetWidget" not in content:
    content = content.replace("class PremiumFolderWidget", spreadsheet_widget + "\nclass PremiumFolderWidget")
    content = content.replace("import 'package:flutter/material.dart';", "import 'package:flutter/material.dart';\nimport 'dart:convert';")

with open(file_path, 'w') as f:
    f.write(content)

# Now modify main_layout_page.dart
layout_path = 'lib/features/home/presentation/pages/main_layout_page.dart'
with open(layout_path, 'r') as f:
    l_content = f.read()

old_render = """                  if (isFolder) {
                    final folderChildren = items.where((e) => e.parentId == item.id).toList();
                    return PremiumFolderWidget(
                      name: item.name, 
                      color: color, 
                      onTap: () => ref.read(activeItemProvider.notifier).setItem(item),
                      childrenItems: folderChildren,
                    );
                  } else {
                    return PremiumNoteWidget(
                      name: item.name, 
                      color: color, 
                      onTap: () => ref.read(activeItemProvider.notifier).setItem(item),
                    );
                  }"""
new_render = """                  if (isFolder) {
                    final folderChildren = items.where((e) => e.parentId == item.id).toList();
                    return PremiumFolderWidget(
                      name: item.name, 
                      color: color, 
                      onTap: () => ref.read(activeItemProvider.notifier).setItem(item),
                      childrenItems: folderChildren,
                    );
                  } else if (item.type == ItemType.spreadsheet) {
                    return PremiumSpreadsheetWidget(
                      item: item,
                      color: Colors.green, // Excel color
                      onTap: () => ref.read(activeItemProvider.notifier).setItem(item),
                    );
                  } else {
                    return PremiumNoteWidget(
                      name: item.name, 
                      color: color, 
                      onTap: () => ref.read(activeItemProvider.notifier).setItem(item),
                    );
                  }"""
if "ItemType.spreadsheet" not in l_content:
    l_content = l_content.replace(old_render, new_render)

with open(layout_path, 'w') as f:
    f.write(l_content)

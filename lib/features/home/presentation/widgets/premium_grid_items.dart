import 'dart:ui';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:pdf_soru_cozum/features/notes/domain/models/workspace_item.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';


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
        return Center(child: FaIcon(FontAwesomeIcons.fileExcel, color: widget.color.withValues(alpha: 0.5), size: 48));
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
                                   FaIcon(FontAwesomeIcons.fileExcel, size: 14, color: widget.color),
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

class PremiumFolderWidget extends StatefulWidget {
  final String name;
  final Color color;
  final VoidCallback onTap;
  final List<WorkspaceItem> childrenItems;

  const PremiumFolderWidget({
    super.key,
    required this.name,
    required this.color,
    required this.onTap,
    this.childrenItems = const [],
  });

  @override
  State<PremiumFolderWidget> createState() => _PremiumFolderWidgetState();
}

class _PremiumFolderWidgetState extends State<PremiumFolderWidget> {
  bool _isHovered = false;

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
              boxShadow: [
                BoxShadow(
                  color: widget.color.withValues(alpha: _isHovered ? 0.5 : 0.3),
                  blurRadius: _isHovered ? 30 : 20,
                  offset: Offset(0, _isHovered ? 15 : 10),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Arka kapak (Back Flap)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  bottom: 20,
                  child: ClipPath(
                    clipper: _FolderBackClipper(),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            widget.color.withValues(alpha: 0.9),
                            widget.color.withValues(alpha: 0.7),
                          ],
                        ),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(16),
                          bottom: Radius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ),
                // İç kağıt (Peeking Paper)
                Positioned(
                  top: 5,
                  left: 15,
                  right: 15,
                  bottom: 35,
                  child: widget.childrenItems.isEmpty
                      ? const SizedBox.shrink()
                      : Stack(
                          children: List.generate(
                            widget.childrenItems.length > 3 ? 3 : widget.childrenItems.length,
                            (index) {
                              final item = widget.childrenItems[index];
                              final rotation = (index % 2 == 0 ? -1 : 1) * 0.05 * index;
                              final topOffset = index * 8.0;
                              final scale = 1.0 - (index * 0.05);

                              IconData getIconData() {
                                switch (item.type) {
                                  case ItemType.note: return Icons.description;
                                  case ItemType.pdf: return Icons.picture_as_pdf;
                                  case ItemType.folder: return Icons.folder;
                                  default: return Icons.insert_drive_file;
                                }
                              }
                              Color getIconColor() {
                                switch (item.type) {
                                  case ItemType.note: return Colors.blue;
                                  case ItemType.pdf: return Colors.red;
                                  case ItemType.folder: return Colors.amber;
                                  default: return Colors.grey;
                                }
                              }

                              return Positioned(
                                top: topOffset,
                                left: 0,
                                right: 0,
                                child: Transform.rotate(
                                  angle: rotation,
                                  child: Transform.scale(
                                    scale: scale,
                                    child: Container(
                                      height: 100,
                                      decoration: BoxDecoration(
                                        color: isDark ? const Color(0xFF2C2C2E) : Colors.white,
                                        borderRadius: BorderRadius.circular(8),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.1),
                                            blurRadius: 5,
                                          )
                                        ],
                                        border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.1)),
                                      ),
                                      child: Center(
                                        child: Icon(
                                          getIconData(),
                                          color: getIconColor().withValues(alpha: 0.8),
                                          size: 32,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ).reversed.toList(),
                        ),
                ),
                // Ön kapak (Front Glass Flap)
                Positioned(
                  top: 85,
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16), top: Radius.circular(8)),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 2.0, sigmaY: 2.0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: widget.color.withValues(alpha: 0.25),
                          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16), top: Radius.circular(8)),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 1.5),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withValues(alpha: 0.4),
                              Colors.white.withValues(alpha: 0.1),
                            ],
                          ),
                        ),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 12.0),
                            child: Text(
                              widget.name,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: isDark ? Colors.white : Colors.black87,
                                shadows: [
                                  Shadow(
                                    color: Colors.white.withValues(alpha: 0.5),
                                    blurRadius: 10,
                                  )
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FolderBackClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    final tabWidth = size.width * 0.4;
    final tabHeight = 15.0;
    final radius = 8.0;

    path.moveTo(0, tabHeight + radius);
    path.quadraticBezierTo(0, tabHeight, radius, tabHeight);
    
    // Tab
    path.lineTo(tabWidth - radius, tabHeight);
    path.quadraticBezierTo(tabWidth, tabHeight, tabWidth + radius * 0.5, tabHeight - radius * 0.5);
    path.quadraticBezierTo(tabWidth + radius, 0, tabWidth + radius * 2, 0);
    
    path.lineTo(size.width - radius, 0);
    path.quadraticBezierTo(size.width, 0, size.width, radius);
    
    path.lineTo(size.width, size.height - radius);
    path.quadraticBezierTo(size.width, size.height, size.width - radius, size.height);
    
    path.lineTo(radius, size.height);
    path.quadraticBezierTo(0, size.height, 0, size.height - radius);
    
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class PremiumNoteWidget extends StatefulWidget {
  final String name;
  final Color color;
  final VoidCallback onTap;

  const PremiumNoteWidget({
    super.key,
    required this.name,
    required this.color,
    required this.onTap,
  });

  @override
  State<PremiumNoteWidget> createState() => _PremiumNoteWidgetState();
}

class _PremiumNoteWidgetState extends State<PremiumNoteWidget> {
  bool _isHovered = false;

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
            child: Stack(
              children: [
                // Spiral Binder Rings
                Positioned(
                  left: 12,
                  top: 0,
                  bottom: 0,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(
                      6,
                      (index) => Container(
                        width: 14,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(2),
                          boxShadow: const [
                            BoxShadow(color: Colors.black12, blurRadius: 2, offset: Offset(1, 1))
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Content
                Positioned(
                  left: 35,
                  right: 12,
                  top: 16,
                  bottom: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: widget.color.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.description, color: widget.color, size: 28),
                      ),
                      const Spacer(),
                      Text(
                        widget.name,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Not',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

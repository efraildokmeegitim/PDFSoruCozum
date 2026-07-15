import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:excel_plus/excel_plus.dart' as ex;
import '../../domain/models/workspace_item.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../../core/utils/file_opener.dart';
import '../providers/note_provider.dart';
import 'resizable_embed_wrapper.dart';

class SpreadsheetEmbeddable extends Embeddable {
  SpreadsheetEmbeddable(
    String spreadsheetId, {
    double width = 500,
    double height = 300,
  }) : super(
          spreadsheetType,
          '{"id":"$spreadsheetId","width":$width,"height":$height}',
        );

  static const String spreadsheetType = 'spreadsheet';
}

class SpreadsheetEmbedBuilder extends EmbedBuilder {
  final WidgetRef ref;
  final VoidCallback? onSaveRequested;

  SpreadsheetEmbedBuilder(this.ref, {this.onSaveRequested});

  @override
  String get key => 'spreadsheet';

  @override
  String toPlainText(Embed node) {
    return '[Elektronik Tablo]';
  }

  @override
  Widget build(
    BuildContext context,
    EmbedContext embedContext,
  ) {
    String spreadsheetId = '';
    double width = 500;
    double height = 300;
    
    final data = embedContext.node.value.data;
    if (data is String) {
      if (data.startsWith('{')) {
        try {
          final map = jsonDecode(data);
          spreadsheetId = map['id'] as String;
          width = (map['width'] as num?)?.toDouble() ?? 500.0;
          height = (map['height'] as num?)?.toDouble() ?? 300.0;
        } catch (e) {
          spreadsheetId = data;
        }
      } else {
        spreadsheetId = data;
      }
    }

    final items = ref.read(workspaceProvider);
    final spreadsheet = items.firstWhere(
      (element) => element.id == spreadsheetId,
      orElse: () => items.first,
    );

    return ResizableEmbedWrapper(
      initialWidth: width,
      initialHeight: height,
      onResizeEnd: (newWidth, newHeight) {
        final newJson = jsonEncode({
          'id': spreadsheetId,
          'width': newWidth,
          'height': newHeight,
        });
        final offset = embedContext.node.documentOffset;
        final length = embedContext.node.length;
        
        embedContext.controller.replaceText(
          offset,
          length,
          BlockEmbed('spreadsheet', newJson),
          TextSelection.collapsed(offset: offset),
        );
        onSaveRequested?.call();
      },
      child: GestureDetector(
        onDoubleTap: () {
          FileOpener.openWorkspaceItem(spreadsheet);
        },
        child: InlineSpreadsheetViewer(spreadsheet: spreadsheet),
      ),
    );
  }
}

class InlineSpreadsheetViewer extends StatefulWidget {
  final WorkspaceItem spreadsheet;
  const InlineSpreadsheetViewer({Key? key, required this.spreadsheet}) : super(key: key);

  @override
  State<InlineSpreadsheetViewer> createState() => _InlineSpreadsheetViewerState();
}

class _InlineSpreadsheetViewerState extends State<InlineSpreadsheetViewer> {
  String? _filePath;
  List<List<dynamic>> _previewData = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _parseFilePath();
    _loadPreview();
  }

  @override
  void didUpdateWidget(covariant InlineSpreadsheetViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.spreadsheet.id != widget.spreadsheet.id || oldWidget.spreadsheet.content != widget.spreadsheet.content) {
      _parseFilePath();
      _loadPreview();
    }
  }

  void _parseFilePath() {
    if (widget.spreadsheet.content != null && widget.spreadsheet.content!.isNotEmpty) {
      try {
        final data = jsonDecode(widget.spreadsheet.content!);
        _filePath = data['filePath'];
      } catch (e) {
        debugPrint('JSON parse error: $e');
      }
    }
  }

  Future<void> _loadPreview() async {
    if (_filePath == null || !File(_filePath!).existsSync()) {
      setState(() {
        _previewData = [];
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final bytes = await File(_filePath!).readAsBytes();
      var excel = ex.Excel.decodeBytes(bytes);

      if (excel.tables.isNotEmpty) {
        List<List<dynamic>> data = [];
        
        // Find the first sheet that actually has some rows
        for (var tableKey in excel.tables.keys) {
          final sheet = excel.tables[tableKey]!;
          if (sheet.rows.isNotEmpty) {
            for (var row in sheet.rows.take(15)) {
              List<dynamic> rowData = [];
              for (var cell in row) {
                final val = cell?.value?.toString() ?? '';
                rowData.add(val);
              }
              data.add(rowData);
            }
            
            // Eğer bu tabloda hiç veri bulduysak, onu kullanıp çıkalım
            bool hasAnyData = data.any((r) => r.any((c) => c.toString().trim().isNotEmpty));
            if (hasAnyData) {
              break;
            } else {
              // Veri yoksa data'yı sıfırla, diğer sekmeye bak
              data = [];
            }
          }
        }

        setState(() {
          _previewData = data;
        });
      }
    } catch (e) {
      debugPrint('Excel okuma hatası: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade400),
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: Colors.green.shade700,
            child: Row(
              children: [
                const FaIcon(FontAwesomeIcons.fileExcel, color: Colors.white, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.spreadsheet.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh, color: Colors.white, size: 16),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: _loadPreview,
                  tooltip: 'Önizlemeyi Yenile',
                ),
              ],
            ),
          ),
          // Content
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(24.0),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_previewData.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24.0),
              child: Center(
                child: Text(
                  'Gösterilecek veri yok. Düzenlemek için çift tıklayın.',
                  style: TextStyle(fontStyle: FontStyle.italic),
                ),
              ),
            )
          else
            IgnorePointer(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Table(
                    border: TableBorder.all(color: Colors.grey.shade400),
                    defaultColumnWidth: const IntrinsicColumnWidth(),
                    children: _previewData.map((row) {
                      return TableRow(
                        children: row.map((cell) {
                          return Padding(
                            padding: const EdgeInsets.all(6.0),
                            child: Text(
                              cell.toString(),
                              style: const TextStyle(fontSize: 14),
                            ),
                          );
                        }).toList()
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

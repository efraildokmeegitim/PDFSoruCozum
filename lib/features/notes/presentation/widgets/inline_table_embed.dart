import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';

class InlineTableEmbeddable extends Embeddable {
  const InlineTableEmbeddable(
    String value,
  ) : super(inlineTableType, value);

  static const String inlineTableType = 'inline_table';
}

class InlineTableEmbedBuilder extends EmbedBuilder {
  final VoidCallback? onSaveRequested;

  InlineTableEmbedBuilder({this.onSaveRequested});

  @override
  String get key => 'inline_table';

  @override
  String toPlainText(Embed node) {
    return '[Tablo]';
  }

  @override
  Widget build(
    BuildContext context,
    EmbedContext embedContext,
  ) {
    final dataStr = embedContext.node.value.data as String;
    Map<String, dynamic> data = jsonDecode(dataStr);
    final String tableId = data['id'] ?? 'table_${DateTime.now().millisecondsSinceEpoch}';

    return _InlineTableWidget(
      key: GlobalObjectKey(tableId),
      initialData: dataStr,
      node: embedContext.node,
      controller: embedContext.controller,
      onSaveRequested: onSaveRequested,
    );
  }
}

class _InlineTableWidget extends StatefulWidget {
  final String initialData;
  final Embed node;
  final QuillController controller;
  final VoidCallback? onSaveRequested;

  const _InlineTableWidget({
    super.key,
    required this.initialData,
    required this.node,
    required this.controller,
    this.onSaveRequested,
  });

  @override
  State<_InlineTableWidget> createState() => _InlineTableWidgetState();
}

class _InlineTableWidgetState extends State<_InlineTableWidget> {
  late Map<String, dynamic> _data;
  late List<List<TextEditingController>> _controllers;

  @override
  void initState() {
    super.initState();
    _initData(widget.initialData);
  }

  void _initData(String dataStr) {
    _data = jsonDecode(dataStr);
    List<dynamic> rowsDynamic = _data['rows'] ?? [];
    
    _controllers = [];
    for (var r in rowsDynamic) {
      List<dynamic> rowDynamic = r as List<dynamic>;
      List<TextEditingController> rowControllers = [];
      for (var c in rowDynamic) {
        rowControllers.add(TextEditingController(text: c.toString()));
      }
      _controllers.add(rowControllers);
    }
  }

  @override
  void didUpdateWidget(covariant _InlineTableWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // We only re-init if the ID changes, otherwise we keep our local controllers
    final oldData = jsonDecode(oldWidget.initialData);
    final newData = jsonDecode(widget.initialData);
    if (oldData['id'] != newData['id']) {
      _initData(widget.initialData);
    }
  }

  @override
  void dispose() {
    for (var row in _controllers) {
      for (var ctrl in row) {
        ctrl.dispose();
      }
    }
    super.dispose();
  }

  void _updateQuillDocument() {
    // Serialize current state
    List<List<String>> newRows = [];
    for (var row in _controllers) {
      List<String> newRow = [];
      for (var ctrl in row) {
        newRow.add(ctrl.text);
      }
      newRows.add(newRow);
    }
    _data['rows'] = newRows;
    final newJson = jsonEncode(_data);

    // Only update if it actually changed
    if (newJson != widget.initialData) {
      final int offset = widget.node.documentOffset;
      // We read the length of the embed. Usually it is 1.
      final int length = widget.node.length;

      // Updating the controller document directly
      widget.controller.replaceText(
        offset,
        length,
        BlockEmbed('inline_table', newJson),
        TextSelection.collapsed(offset: offset),
      );

      // Trigger global save
      widget.onSaveRequested?.call();
    }
  }

  void _addRow() {
    if (_controllers.isEmpty) return;
    int colsCount = _controllers.first.length;
    List<TextEditingController> newRow = List.generate(
      colsCount,
      (_) => TextEditingController(),
    );
    setState(() {
      _controllers.add(newRow);
    });
    _updateQuillDocument();
  }

  void _removeRow() {
    if (_controllers.length <= 1) return;
    setState(() {
      final removed = _controllers.removeLast();
      for (var c in removed) {
        c.dispose();
      }
    });
    _updateQuillDocument();
  }

  void _addColumn() {
    setState(() {
      for (var row in _controllers) {
        row.add(TextEditingController());
      }
    });
    _updateQuillDocument();
  }

  void _removeColumn() {
    if (_controllers.isEmpty || _controllers.first.length <= 1) return;
    setState(() {
      for (var row in _controllers) {
        final removed = row.removeLast();
        removed.dispose();
      }
    });
    _updateQuillDocument();
  }

  @override
  Widget build(BuildContext context) {
    if (_controllers.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
        color: Theme.of(context).colorScheme.surface,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Toolbar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
              border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.table_chart, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                const Text('Tablo', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                const SizedBox(width: 16),
                IconButton(
                  icon: const Icon(Icons.playlist_add),
                  tooltip: 'Satır Ekle',
                  iconSize: 18,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  onPressed: _addRow,
                ),
                IconButton(
                  icon: const Icon(Icons.playlist_remove),
                  tooltip: 'Satır Sil',
                  iconSize: 18,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  onPressed: _removeRow,
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.view_column),
                  tooltip: 'Sütun Ekle',
                  iconSize: 18,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  onPressed: _addColumn,
                ),
                IconButton(
                  icon: const Icon(Icons.view_column_outlined),
                  tooltip: 'Sütun Sil',
                  iconSize: 18,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  onPressed: _removeColumn,
                ),
              ],
            ),
          ),
          
          // Table Content
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Table(
              defaultColumnWidth: const FixedColumnWidth(150),
              border: TableBorder.all(color: Colors.grey.shade300),
              children: _controllers.map((row) {
                return TableRow(
                  children: row.map((ctrl) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Focus(
                        onFocusChange: (hasFocus) {
                          if (!hasFocus) {
                            _updateQuillDocument();
                          }
                        },
                        child: TextField(
                          controller: ctrl,
                          maxLines: null, // allow multiline
                          keyboardType: TextInputType.multiline,
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    );
                  }).toList(),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

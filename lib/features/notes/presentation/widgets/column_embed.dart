import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';

class ColumnEmbeddable extends Embeddable {
  ColumnEmbeddable({
    String? leftData,
    String? rightData,
  }) : super(
          columnType,
          jsonEncode({
            'left': leftData ?? '[{"insert":"\\n"}]',
            'right': rightData ?? '[{"insert":"\\n"}]',
          }),
        );

  static const String columnType = 'columns';
}

class ColumnEmbedBuilder extends EmbedBuilder {
  final VoidCallback? onSaveRequested;

  ColumnEmbedBuilder({this.onSaveRequested});

  @override
  String get key => ColumnEmbeddable.columnType;

  @override
  String toPlainText(Embed node) {
    return '[Sütunlar]';
  }

  @override
  Widget build(
    BuildContext context,
    EmbedContext embedContext,
  ) {
    return _ColumnWidget(
      node: embedContext.node,
      controller: embedContext.controller,
      onSaveRequested: onSaveRequested,
    );
  }
}

class _ColumnWidget extends StatefulWidget {
  final Embed node;
  final QuillController controller;
  final VoidCallback? onSaveRequested;

  const _ColumnWidget({
    Key? key,
    required this.node,
    required this.controller,
    this.onSaveRequested,
  }) : super(key: key);

  @override
  State<_ColumnWidget> createState() => _ColumnWidgetState();
}

class _ColumnWidgetState extends State<_ColumnWidget> {
  late QuillController _leftController;
  late QuillController _rightController;
  late Map<String, dynamic> _data;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _initData(widget.node.value.data as String);
  }

  void _initData(String dataStr) {
    try {
      _data = jsonDecode(dataStr);
    } catch (e) {
      _data = {
        'left': '[{"insert":"\\n"}]',
        'right': '[{"insert":"\\n"}]'
      };
    }

    final leftDoc = Document.fromJson(jsonDecode(_data['left']));
    final rightDoc = Document.fromJson(jsonDecode(_data['right']));

    _leftController = QuillController(
      document: leftDoc,
      selection: const TextSelection.collapsed(offset: 0),
    );
    _rightController = QuillController(
      document: rightDoc,
      selection: const TextSelection.collapsed(offset: 0),
    );

    _leftController.document.changes.listen((_) => _onDocChanged());
    _rightController.document.changes.listen((_) => _onDocChanged());
  }

  void _onDocChanged() {
    if (_isUpdating) return;

    final leftJson = jsonEncode(_leftController.document.toDelta().toJson());
    final rightJson = jsonEncode(_rightController.document.toDelta().toJson());

    if (_data['left'] != leftJson || _data['right'] != rightJson) {
      _data['left'] = leftJson;
      _data['right'] = rightJson;

      final newJson = jsonEncode(_data);
      final int offset = widget.node.documentOffset;
      final int length = widget.node.length;

      _isUpdating = true;
      widget.controller.replaceText(
        offset,
        length,
        BlockEmbed(ColumnEmbeddable.columnType, newJson),
        TextSelection.collapsed(offset: offset),
      );
      _isUpdating = false;
      widget.onSaveRequested?.call();
    }
  }

  @override
  void dispose() {
    _leftController.dispose();
    _rightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
        borderRadius: BorderRadius.circular(8),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _buildEditor(_leftController, 'Sol Sütun...'),
            ),
            const VerticalDivider(width: 16),
            Expanded(
              child: _buildEditor(_rightController, 'Sağ Sütun...'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEditor(QuillController controller, String placeholder) {
    return QuillEditor.basic(
      controller: controller,
      config: QuillEditorConfig(
        placeholder: placeholder,
        padding: const EdgeInsets.all(4),
        autoFocus: false,
      ),
    );
  }
}

import re

file_path = 'lib/features/notes/presentation/pages/note_editor_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

import_statement = "import '../widgets/inline_table_embed.dart';\n"
if "import '../widgets/inline_table_embed.dart';" not in content:
    content = content.replace("import 'package:flutter/material.dart';", "import 'package:flutter/material.dart';\n" + import_statement)

# Add table button
table_button = """              QuillToolbarCustomButtonOptions(
                icon: const Icon(Icons.table_chart, color: Colors.blueGrey),
                tooltip: 'Tablo Ekle',
                onPressed: () {
                  int insertIndex = _controller.selection.baseOffset;
                  if (insertIndex < 0) insertIndex = _controller.document.length > 0 ? _controller.document.length - 1 : 0;
                  
                  final tableId = 'table_${DateTime.now().millisecondsSinceEpoch}';
                  final initialData = '{"id":"' + tableId + '","rows":[["","",""],["","",""],["","",""]]}';
                  
                  _controller.document.insert(insertIndex, BlockEmbed('inline_table', initialData));
                  _controller.updateSelection(TextSelection.collapsed(offset: insertIndex + 1), ChangeSource.local);
                  _saveNote();
                },
              ),
"""

if "icon: const Icon(Icons.table_chart, color: Colors.blueGrey)," not in content:
    content = content.replace("            customButtons: [\n", "            customButtons: [\n" + table_button)

# Add embed builder
embed_builder = "                            InlineTableEmbedBuilder(onSaveRequested: _saveNote),\n"
if "InlineTableEmbedBuilder(" not in content:
    content = content.replace("                          embedBuilders: [\n", "                          embedBuilders: [\n" + embed_builder)

with open(file_path, 'w') as f:
    f.write(content)

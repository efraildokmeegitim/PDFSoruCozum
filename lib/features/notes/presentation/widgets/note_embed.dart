import '../pages/note_editor_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/note_provider.dart';

import 'dart:convert';
import 'resizable_embed_wrapper.dart';

class NoteEmbeddable extends Embeddable {
  NoteEmbeddable(
    String noteId, {
    double width = 400,
    double height = 150,
  }) : super(
          noteType,
          '{"id":"$noteId","width":$width,"height":$height}',
        );

  static const String noteType = 'noteEmbed';
}

class NoteEmbedBuilder extends EmbedBuilder {
  final WidgetRef ref;
  final VoidCallback? onSaveRequested;

  NoteEmbedBuilder(this.ref, {this.onSaveRequested});

  @override
  String get key => 'noteEmbed';

  @override
  String toPlainText(Embed node) {
    return '[Not Bağlantısı]';
  }

  @override
  Widget build(
    BuildContext context,
    EmbedContext embedContext,
  ) {
    String noteId = '';
    double width = 400;
    double height = 150;
    
    final data = embedContext.node.value.data;
    if (data is String) {
      if (data.startsWith('{')) {
        try {
          final map = jsonDecode(data);
          noteId = map['id'] as String;
          width = (map['width'] as num?)?.toDouble() ?? 400.0;
          height = (map['height'] as num?)?.toDouble() ?? 150.0;
        } catch (e) {
          noteId = data;
        }
      } else {
        noteId = data;
      }
    }

    final items = ref.read(workspaceProvider);
    final targetNote = items.firstWhere(
      (element) => element.id == noteId,
      orElse: () => items.first,
    );

    return ResizableEmbedWrapper(
      initialWidth: width,
      initialHeight: height,
      onResizeEnd: (newWidth, newHeight) {
        final newJson = jsonEncode({
          'id': noteId,
          'width': newWidth,
          'height': newHeight,
        });
        final offset = embedContext.node.documentOffset;
        final length = embedContext.node.length;
        
        embedContext.controller.replaceText(
          offset,
          length,
          BlockEmbed(NoteEmbeddable.noteType, newJson),
          TextSelection.collapsed(offset: offset),
        );
        onSaveRequested?.call();
      },
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Row(
          children: [
            const Icon(Icons.description, color: Colors.orangeAccent, size: 32),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    targetNote.name,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const Text('İç içe not kartı', style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            FilledButton.tonal(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => Scaffold(
                      body: NoteEditorPage(
                        key: ValueKey(targetNote.id),
                        note: targetNote,
                      ),
                    ),
                  ),
                );
              },
              child: const Text('Aç'),
            ),
          ],
        ),
      ),
    );
  }
}

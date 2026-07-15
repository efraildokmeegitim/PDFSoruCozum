import 'resizable_embed_wrapper.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import '../../../library/domain/models/pdf_document.dart';
import '../../../pdf_reader/presentation/pages/pdf_reader_page.dart';

class PdfEmbeddable extends Embeddable {
  PdfEmbeddable(
    String pdfId, {
    double width = 400,
    double height = 150,
  }) : super(
          pdfType,
          '{"id":"$pdfId","width":$width,"height":$height}',
        );

  static const String pdfType = 'pdfEmbed';

  static PdfEmbeddable fromDocument(Document document) =>
      PdfEmbeddable(jsonEncode(document.toDelta().toJson()));
}


class PdfEmbedBuilder extends EmbedBuilder {
  final VoidCallback? onSaveRequested;

  PdfEmbedBuilder({this.onSaveRequested});

  @override
  String get key => 'pdfEmbed';

  @override
  String toPlainText(Embed node) {
    return '[PDF Document]';
  }

  @override
  Widget build(
    BuildContext context,
    EmbedContext embedContext,
  ) {
    String pdfId = '';
    double width = 400;
    double height = 150;
    
    final data = embedContext.node.value.data;
    if (data is String) {
      if (data.startsWith('{')) {
        try {
          final map = jsonDecode(data);
          pdfId = map['id'] as String;
          width = (map['width'] as num?)?.toDouble() ?? 400.0;
          height = (map['height'] as num?)?.toDouble() ?? 150.0;
        } catch (e) {
          pdfId = data;
        }
      } else {
        pdfId = data;
      }
    }
    
    final filePath = pdfId;
    final fileName = filePath.split('/').last;

    return ResizableEmbedWrapper(
      initialWidth: width,
      initialHeight: height,
      onResizeEnd: (newWidth, newHeight) {
        final newJson = jsonEncode({
          'id': pdfId,
          'width': newWidth,
          'height': newHeight,
        });
        final offset = embedContext.node.documentOffset;
        final length = embedContext.node.length;
        
        embedContext.controller.replaceText(
          offset,
          length,
          BlockEmbed(PdfEmbeddable.pdfType, newJson),
          TextSelection.collapsed(offset: offset),
        );
        onSaveRequested?.call();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Card(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: ListTile(
            leading: const Icon(Icons.picture_as_pdf, color: Colors.redAccent, size: 36),
            title: Text(fileName, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text('Görüntülemek veya üzerine çizim yapmak için tıklayın'),
            onTap: () {
              final doc = PdfDocument(
                id: filePath,
                name: fileName,
                filePath: filePath,
                addedAt: DateTime.now(),
              );

              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => PdfReaderPage(document: doc),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/workspace_item.dart';
import '../widgets/image_embed.dart';
import 'note_provider.dart';

class QuestionModel {
  final WorkspaceItem note;
  final ImageData imageData;
  final int blockIndex;

  QuestionModel({
    required this.note,
    required this.imageData,
    required this.blockIndex,
  });
}

final allQuestionsProvider = Provider<List<QuestionModel>>((ref) {
  final items = ref.watch(workspaceProvider);
  final List<QuestionModel> questions = [];

  for (final item in items) {
    if (item.type == ItemType.note && item.content != null) {
      try {
        final List<dynamic> ops = jsonDecode(item.content!);
        for (int i = 0; i < ops.length; i++) {
          final op = ops[i];
          if (op is Map<String, dynamic> && op['insert'] != null) {
            final insert = op['insert'];
            if (insert is Map<String, dynamic> && insert.containsKey('image')) {
              final rawData = insert['image'];
              ImageData data;
              if (rawData is String) {
                if (rawData.startsWith('{')) {
                  try {
                    data = ImageData.fromJson(jsonDecode(rawData));
                    questions.add(QuestionModel(
                      note: item,
                      imageData: data,
                      blockIndex: i,
                    ));
                  } catch (e) {
                    // Ignore malformed JSON or plain URLs
                  }
                }
              }
            }
          }
        }
      } catch (e) {
        // Parse error, ignore
      }
    }
  }

  return questions;
});

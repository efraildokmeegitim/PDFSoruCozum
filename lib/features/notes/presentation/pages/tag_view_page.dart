import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/workspace_item.dart';
import '../providers/note_provider.dart';

class TagViewPage extends ConsumerWidget {
  final String tag;

  const TagViewPage({super.key, required this.tag});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allItems = ref.watch(workspaceProvider);
    final taggedNotes = allItems.where((item) => item.type == ItemType.note && item.tags.contains(tag)).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('#$tag Etiketli Notlar'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: taggedNotes.isEmpty
          ? Center(
              child: Text(
                'Bu etikete sahip not bulunamadı.',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.grey),
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(24.0),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 250,
                childAspectRatio: 1.2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: taggedNotes.length,
              itemBuilder: (context, index) {
                final note = taggedNotes[index];
                return Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: InkWell(
                    onTap: () {
                      ref.read(activeItemProvider.notifier).state = note;
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.note, color: note.color != null ? Color(int.parse(note.color!.replaceAll('#', '0xFF'))) : Colors.blue),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  note.name,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            '${note.createdAt.day}.${note.createdAt.month}.${note.createdAt.year}',
                            style: const TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

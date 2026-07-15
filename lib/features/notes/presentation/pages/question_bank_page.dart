import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/question_provider.dart';
import '../providers/note_provider.dart';

class QuestionBankPage extends ConsumerStatefulWidget {
  const QuestionBankPage({super.key});

  @override
  ConsumerState<QuestionBankPage> createState() => _QuestionBankPageState();
}

class _QuestionBankPageState extends ConsumerState<QuestionBankPage> {
  String _selectedDifficulty = 'Tümü';

  @override
  Widget build(BuildContext context) {
    final questions = ref.watch(allQuestionsProvider);
    
    final filteredQuestions = questions.where((q) {
      if (_selectedDifficulty != 'Tümü' && q.imageData.difficulty != _selectedDifficulty) {
        return false;
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Soru Bankası & Yanlış Defteri'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: DropdownButton<String>(
              value: _selectedDifficulty,
              items: ['Tümü', 'Kolay', 'Normal', 'Zor']
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedDifficulty = val);
              },
            ),
          )
        ],
      ),
      body: filteredQuestions.isEmpty 
        ? const Center(child: Text('Kriterlere uygun soru bulunamadı.'))
        : GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 400,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 0.8,
            ),
            itemCount: filteredQuestions.length,
            itemBuilder: (context, index) {
              final q = filteredQuestions[index];
              return Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    // Navigate to the note
                    ref.read(activeItemProvider.notifier).setItem(q.note);
                    Navigator.of(context).pop();
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: Text(
                          q.note.name, 
                          style: const TextStyle(fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: q.imageData.url.startsWith('http') || q.imageData.url.startsWith('data:image') 
                              ? Image.network(q.imageData.url, fit: BoxFit.contain, errorBuilder: (_,__,___) => const Icon(Icons.broken_image))
                              : Image.file(File(q.imageData.url), fit: BoxFit.contain, errorBuilder: (_,__,___) => const Icon(Icons.broken_image)),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(8),
                        color: Theme.of(context).colorScheme.surfaceContainerHighest,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Zorluk: ${q.imageData.difficulty}'),
                            Text('Süre: ${q.imageData.elapsedSeconds}sn'),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
              );
            },
          ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/dictionary_provider.dart';
import '../../domain/models/dictionary_word.dart';

class DictionaryPage extends ConsumerWidget {
  const DictionaryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = ref.watch(dictionaryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sözlük'),
        elevation: 0,
      ),
      body: words.isEmpty
          ? const Center(
              child: Text(
                'Sözlüğünüz şu an boş.\nPDF dosyalarından kelime çıkararak başlayabilirsiniz.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: words.length,
              itemBuilder: (context, index) {
                final word = words[index];
                return _DictionaryWordCard(word: word);
              },
            ),
    );
  }
}

class _DictionaryWordCard extends ConsumerStatefulWidget {
  final DictionaryWord word;

  const _DictionaryWordCard({required this.word});

  @override
  ConsumerState<_DictionaryWordCard> createState() => _DictionaryWordCardState();
}

class _DictionaryWordCardState extends ConsumerState<_DictionaryWordCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          setState(() {
            _isExpanded = !_isExpanded;
          });
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      widget.word.word,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () {
                      ref.read(dictionaryProvider.notifier).deleteWord(widget.word.id);
                    },
                    tooltip: 'Sil',
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                widget.word.translation,
                style: TextStyle(
                  fontSize: 16,
                  color: Theme.of(context).primaryColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (_isExpanded) ...[
                const Divider(height: 24),
                if (widget.word.definition.isNotEmpty) ...[
                  const Text(
                    'İngilizce Açıklama:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey),
                  ),
                  const SizedBox(height: 4),
                  Text(widget.word.definition),
                  const SizedBox(height: 12),
                ],
                if (widget.word.exampleSentence.isNotEmpty) ...[
                  const Text(
                    'Örnek Cümle:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.word.exampleSentence,
                    style: const TextStyle(fontStyle: FontStyle.italic),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.word.exampleSentenceTranslation,
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 12),
                ],
                if (widget.word.synonyms.isNotEmpty) ...[
                  const Text(
                    'Eş Anlamlılar:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: widget.word.synonyms
                        .map((s) => Chip(
                              label: Text(s, style: const TextStyle(fontSize: 12)),
                              padding: EdgeInsets.zero,
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                ],
                if (widget.word.antonyms.isNotEmpty) ...[
                  const Text(
                    'Zıt Anlamlılar:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: widget.word.antonyms
                        .map((a) => Chip(
                              label: Text(a, style: const TextStyle(fontSize: 12)),
                              padding: EdgeInsets.zero,
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ))
                        .toList(),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

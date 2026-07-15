import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/flashcard_provider.dart';
import '../../domain/models/flashcard.dart';

class FlashcardReviewPage extends ConsumerStatefulWidget {
  const FlashcardReviewPage({super.key});

  @override
  ConsumerState<FlashcardReviewPage> createState() => _FlashcardReviewPageState();
}

class _FlashcardReviewPageState extends ConsumerState<FlashcardReviewPage> {
  bool _showAnswer = false;

  @override
  Widget build(BuildContext context) {
    final allCards = ref.watch(flashcardProvider);
    final now = DateTime.now();

    // Sadece vakti gelmiş kartları filtrele
    final dueCards = allCards.where((c) => c.nextReviewDate.isBefore(now) || c.nextReviewDate.isAtSameMomentAs(now)).toList();

    if (dueCards.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Bilgi Kartları (Flashcards)')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle, size: 64, color: Colors.green),
              const SizedBox(height: 16),
              Text('Harika! Bugünlük tekrar edilecek kart kalmadı.', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text('Toplam ${allCards.length} kartınız var.', style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      );
    }

    // İlk kartı al
    final currentCard = dueCards.first;

    return Scaffold(
      appBar: AppBar(
        title: Text('Tekrar: ${dueCards.length} kart kaldı'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          children: [
            Expanded(
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Soru',
                        style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        currentCard.front,
                        style: Theme.of(context).textTheme.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                      if (_showAnswer) ...[
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24.0),
                          child: Divider(thickness: 2),
                        ),
                        const Text(
                          'Cevap',
                          style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          currentCard.back,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.blueAccent),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
            if (!_showAnswer)
              SizedBox(
                width: 200,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _showAnswer = true;
                    });
                  },
                  child: const Text('Cevabı Göster', style: TextStyle(fontSize: 18)),
                ),
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildReviewButton(
                    context: context,
                    label: 'Zor (Tekrar et)',
                    color: Colors.redAccent,
                    onPressed: () => _rateCard(currentCard, 0),
                  ),
                  _buildReviewButton(
                    context: context,
                    label: 'İyi (Öğrendim)',
                    color: Colors.blue,
                    onPressed: () => _rateCard(currentCard, 1),
                  ),
                  _buildReviewButton(
                    context: context,
                    label: 'Kolay (Biliyorum)',
                    color: Colors.green,
                    onPressed: () => _rateCard(currentCard, 2),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewButton({required BuildContext context, required String label, required Color color, required VoidCallback onPressed}) {
    return SizedBox(
      height: 60,
      width: 150,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
        ),
        onPressed: onPressed,
        child: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      ),
    );
  }

  void _rateCard(Flashcard card, int quality) {
    ref.read(flashcardProvider.notifier).reviewFlashcard(card, quality);
    setState(() {
      _showAnswer = false; // Bir sonraki kart için cevabı gizle
    });
  }
}

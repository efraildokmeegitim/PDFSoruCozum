import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../domain/models/flashcard.dart';

final flashcardProvider = NotifierProvider<FlashcardNotifier, List<Flashcard>>(() {
  return FlashcardNotifier();
});

class FlashcardNotifier extends Notifier<List<Flashcard>> {
  late Box<Flashcard> _box;

  @override
  List<Flashcard> build() {
    _box = Hive.box<Flashcard>('flashcards');
    return _box.values.toList();
  }

  void addFlashcard(String front, String back) {
    final card = Flashcard(
      id: const Uuid().v4(),
      front: front,
      back: back,
      createdAt: DateTime.now(),
      nextReviewDate: DateTime.now(),
    );
    _box.put(card.id, card);
    state = _box.values.toList();
  }

  void updateFlashcard(Flashcard card) {
    _box.put(card.id, card);
    state = _box.values.toList();
  }

  void deleteFlashcard(String id) {
    _box.delete(id);
    state = _box.values.toList();
  }

  // Basic SM-2 algorithm step
  void reviewFlashcard(Flashcard card, int quality) {
    // quality: 0 (hard/fail), 1 (good), 2 (easy)
    int repetitions = card.repetitions;
    int interval = card.interval;
    double easeFactor = card.easeFactor;

    if (quality == 0) {
      repetitions = 0;
      interval = 1;
    } else {
      if (repetitions == 0) {
        interval = 1;
      } else if (repetitions == 1) {
        interval = 6;
      } else {
        interval = (interval * easeFactor).round();
      }
      repetitions++;
    }

    // Adjust ease factor
    double q = quality == 0 ? 0 : (quality == 1 ? 3 : 5); // map 0,1,2 to 0,3,5 for SM2 approx
    easeFactor = easeFactor + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02));
    if (easeFactor < 1.3) easeFactor = 1.3;

    final nextReviewDate = DateTime.now().add(Duration(days: interval));

    final updatedCard = card.copyWith(
      repetitions: repetitions,
      interval: interval,
      easeFactor: easeFactor,
      nextReviewDate: nextReviewDate,
    );

    updateFlashcard(updatedCard);
  }
}

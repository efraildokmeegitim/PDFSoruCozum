import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../domain/models/dictionary_word.dart';

final dictionaryProvider = NotifierProvider<DictionaryNotifier, List<DictionaryWord>>(() {
  return DictionaryNotifier();
});

class DictionaryNotifier extends Notifier<List<DictionaryWord>> {
  late Box<DictionaryWord> _box;

  @override
  List<DictionaryWord> build() {
    _box = Hive.box<DictionaryWord>('dictionary');
    return _box.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  void addWord(DictionaryWord word) {
    // Check if word already exists to avoid duplicates
    final exists = _box.values.any((w) => w.word.toLowerCase() == word.word.toLowerCase());
    if (!exists) {
      _box.put(word.id, word);
      state = _box.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
  }

  void addWords(List<DictionaryWord> words) {
    for (var word in words) {
      final exists = _box.values.any((w) => w.word.toLowerCase() == word.word.toLowerCase());
      if (!exists) {
        _box.put(word.id, word);
      }
    }
    state = _box.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  void deleteWord(String id) {
    _box.delete(id);
    state = _box.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  void updateWord(DictionaryWord word) {
    _box.put(word.id, word);
    state = _box.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }
}

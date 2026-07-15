import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/pdf_document.dart';
import '../../data/repositories/library_repository.dart';

final libraryProvider = NotifierProvider<LibraryNotifier, AsyncValue<List<PdfDocument>>>(LibraryNotifier.new);

class LibraryNotifier extends Notifier<AsyncValue<List<PdfDocument>>> {
  @override
  AsyncValue<List<PdfDocument>> build() {
    loadDocuments();
    return const AsyncValue.loading();
  }

  Future<void> loadDocuments() async {
    state = const AsyncValue.loading();
    try {
      final repository = ref.read(libraryRepositoryProvider);
      final docs = await repository.getDocuments();
      docs.sort((a, b) => b.addedAt.compareTo(a.addedAt));
      state = AsyncValue.data(docs);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> importDocument(String originalPath, String name) async {
    try {
      final repository = ref.read(libraryRepositoryProvider);
      await repository.importDocument(originalPath, name);
      await loadDocuments();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteDocument(String id) async {
    try {
      final repository = ref.read(libraryRepositoryProvider);
      await repository.deleteDocument(id);
      await loadDocuments();
    } catch (e) {
      rethrow;
    }
  }
}

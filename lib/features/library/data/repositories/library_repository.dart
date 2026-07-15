import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../domain/models/pdf_document.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final libraryRepositoryProvider = Provider<LibraryRepository>((ref) {
  return LibraryRepository();
});

class LibraryRepository {
  static const String _storageKey = 'library_documents';

  Future<List<PdfDocument>> getDocuments() async {
    final prefs = await SharedPreferences.getInstance();
    final String? docsJson = prefs.getString(_storageKey);
    
    if (docsJson == null) return [];

    final List<dynamic> decoded = jsonDecode(docsJson);
    return decoded.map((e) => PdfDocument.fromJson(e)).toList();
  }

  Future<void> saveDocuments(List<PdfDocument> docs) async {
    final prefs = await SharedPreferences.getInstance();
    final String docsJson = jsonEncode(docs.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey, docsJson);
  }

  Future<PdfDocument> importDocument(String originalPath, String name) async {
    final Directory appDir = await getApplicationDocumentsDirectory();
    final String libPath = '${appDir.path}/library';
    
    final Directory libDir = Directory(libPath);
    if (!await libDir.exists()) {
      await libDir.create(recursive: true);
    }

    final String uuid = const Uuid().v4();
    final String extension = originalPath.split('.').last;
    final String newFileName = '$uuid.$extension';
    final String newFilePath = '$libPath/$newFileName';

    final File originalFile = File(originalPath);
    await originalFile.copy(newFilePath);

    final PdfDocument doc = PdfDocument(
      id: uuid,
      name: name,
      filePath: newFilePath,
      addedAt: DateTime.now(),
    );

    final List<PdfDocument> currentDocs = await getDocuments();
    currentDocs.add(doc);
    await saveDocuments(currentDocs);

    return doc;
  }
  
  Future<void> deleteDocument(String id) async {
    final List<PdfDocument> currentDocs = await getDocuments();
    final int index = currentDocs.indexWhere((doc) => doc.id == id);
    
    if (index != -1) {
      final doc = currentDocs[index];
      final File file = File(doc.filePath);
      if (await file.exists()) {
        await file.delete();
      }
      currentDocs.removeAt(index);
      await saveDocuments(currentDocs);
    }
  }
}

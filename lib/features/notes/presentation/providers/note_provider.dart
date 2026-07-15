import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:excel_plus/excel_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../domain/models/workspace_item.dart';
import '../../data/repositories/note_repository.dart';

final noteRepositoryProvider = Provider((ref) => NoteRepository());

final workspaceProvider = NotifierProvider<WorkspaceNotifier, List<WorkspaceItem>>(() {
  return WorkspaceNotifier();
});

class WorkspaceNotifier extends Notifier<List<WorkspaceItem>> {
  late final NoteRepository _repository;

  @override
  List<WorkspaceItem> build() {
    _repository = ref.read(noteRepositoryProvider);
    return _repository.getAllItems();
  }

  void _loadItems() {
    state = _repository.getAllItems();
  }

  Future<WorkspaceItem> addItem(String name, ItemType type, {String parentId = 'root', String? content}) async {
    String? finalContent = content;
    final id = const Uuid().v4();

    if (type == ItemType.spreadsheet && (content == null || content == '{"columns":[],"rows":[]}')) {
      try {
        final directory = await getApplicationDocumentsDirectory();
        final dir = Directory('${directory.path}/pdf_soru_cozum/spreadsheets');
        if (!await dir.exists()) {
          await dir.create(recursive: true);
        }
        final filePath = '${dir.path}/$id.xlsx';
        
        var excel = Excel.createExcel();
        final fileBytes = excel.save();
        if (fileBytes != null) {
          File(filePath).writeAsBytesSync(fileBytes);
          finalContent = jsonEncode({"filePath": filePath});
        }
      } catch (e) {
        debugPrint('Excel dosyası oluşturulamadı: $e');
      }
    }

    final item = WorkspaceItem(
      id: id,
      parentId: parentId,
      name: name,
      type: type,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      content: finalContent,
    );
    await _repository.saveItem(item);
    _loadItems();
    return item;
  }

  Future<void> updateItemContent(String id, String content) async {
    final item = _repository.getItem(id);
    if (item != null) {
      final updated = item.copyWith(content: content, updatedAt: DateTime.now());
      await _repository.saveItem(updated);
      _loadItems();
    }
  }

  Future<void> updateCoverPhoto(String id, String? coverImagePath) async {
    final item = state.firstWhere((e) => e.id == id);
    final updatedItem = item.copyWith(
      coverImagePath: coverImagePath,
      updatedAt: DateTime.now(),
    );
    await _repository.saveItem(updatedItem);
    _loadItems();
  }

  Future<void> updateItem(WorkspaceItem item) async {
    final updated = item.copyWith(updatedAt: DateTime.now());
    await _repository.saveItem(updated);
    _loadItems();
  }

  Future<void> renameItem(String id, String newName) async {
    final item = _repository.getItem(id);
    if (item != null) {
      final updated = item.copyWith(name: newName, updatedAt: DateTime.now());
      await _repository.saveItem(updated);
      _loadItems();
    }
  }

  Future<void> updateItemColor(String id, String? color) async {
    final item = _repository.getItem(id);
    if (item != null) {
      final updated = item.copyWith(color: color, updatedAt: DateTime.now());
      await _repository.saveItem(updated);
      _loadItems();
    }
  }

  Future<void> deleteItem(String id) async {
    await _repository.deleteItem(id);
    _loadItems();
  }

  Future<void> moveItem(String id, String newParentId) async {
    final item = _repository.getItem(id);
    if (item != null) {
      final updated = item.copyWith(parentId: newParentId, updatedAt: DateTime.now());
      await _repository.saveItem(updated);
      _loadItems();
    }
  }

  Future<void> reorderItems(List<WorkspaceItem> orderedItems) async {
    for (int i = 0; i < orderedItems.length; i++) {
      final updated = orderedItems[i].copyWith(orderIndex: i);
      await _repository.saveItem(updated);
    }
    _loadItems();
  }
}

// Global active item (what is currently open in the right pane)
class ActiveItemNotifier extends Notifier<WorkspaceItem?> {
  @override
  WorkspaceItem? build() => null;
  void setItem(WorkspaceItem? item) => state = item;
}

final activeItemProvider = NotifierProvider<ActiveItemNotifier, WorkspaceItem?>(() => ActiveItemNotifier());

class ImageClipboardNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void setPath(String? path) => state = path;
}

final imageClipboardProvider = NotifierProvider<ImageClipboardNotifier, String?>(
  () => ImageClipboardNotifier(),
);

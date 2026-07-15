import 'package:hive_flutter/hive_flutter.dart';
import '../../domain/models/workspace_item.dart';

class NoteRepository {
  static const String boxName = 'workspace_items';
  late Box<WorkspaceItem> _box;

  Future<void> init() async {
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(WorkspaceItemAdapter());
    }
    _box = await Hive.openBox<WorkspaceItem>(boxName);
  }

  List<WorkspaceItem> getAllItems() {
    return _box.values.toList();
  }

  WorkspaceItem? getItem(String id) {
    return _box.get(id);
  }

  Future<void> renameItem(String id, String newName) async {
    final item = _box.get(id);
    if (item != null) {
      final updated = item.copyWith(name: newName, updatedAt: DateTime.now());
      await _box.put(id, updated);
    }
  }

  Future<void> moveItem(String id, String newParentId) async {
    final item = _box.get(id);
    if (item != null) {
      final updated = item.copyWith(parentId: newParentId, updatedAt: DateTime.now());
      await _box.put(id, updated);
    }
  }

  Future<void> saveItem(WorkspaceItem item) async {
    await _box.put(item.id, item);
  }

  Future<void> deleteItem(String id) async {
    // Recursively delete children
    final children = _box.values.where((e) => e.parentId == id).toList();
    for (var child in children) {
      await deleteItem(child.id);
    }
    await _box.delete(id);
  }
}

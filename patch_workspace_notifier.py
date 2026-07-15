import re

with open('lib/features/notes/presentation/providers/note_provider.dart', 'r') as f:
    content = f.read()

method = """  Future<void> updateCoverPhoto(String id, String? coverImagePath) async {
    final item = state.firstWhere((e) => e.id == id);
    final updatedItem = item.copyWith(
      coverImagePath: coverImagePath,
      updatedAt: DateTime.now(),
    );
    await _repository.updateItem(updatedItem);
    _loadItems();
  }

"""

content = content.replace('  Future<void> updateItem(WorkspaceItem item) async {', method + '  Future<void> updateItem(WorkspaceItem item) async {')

with open('lib/features/notes/presentation/providers/note_provider.dart', 'w') as f:
    f.write(content)

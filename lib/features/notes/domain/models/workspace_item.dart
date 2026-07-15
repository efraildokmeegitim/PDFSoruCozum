import 'package:hive/hive.dart';

enum ItemType { folder, note, pdf, spreadsheet, canvas }

class WorkspaceItem {
  final String id;
  final String parentId; // 'root' for top-level items
  final String name;
  final ItemType type;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? content; // For notes (JSON string) or pdf absolute path
  final String? color; // Hex string for custom color
  final int orderIndex; // Used for reordering items
  final List<String> linkedItemIds; // Zettelkasten links
  final List<String> tags;
  final String? coverImagePath;

  WorkspaceItem({
    required this.id,
    required this.parentId,
    required this.name,
    required this.type,
    required this.createdAt,
    required this.updatedAt,
    this.content,
    this.color,
    this.orderIndex = 0,
    this.linkedItemIds = const [],
    this.tags = const [],
    this.coverImagePath,
  });

  WorkspaceItem copyWith({
    String? id,
    String? parentId,
    String? name,
    ItemType? type,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? content,
    String? color,
    int? orderIndex,
    List<String>? linkedItemIds,
    List<String>? tags,
    String? coverImagePath,
  }) {
    return WorkspaceItem(
      id: id ?? this.id,
      parentId: parentId ?? this.parentId,
      name: name ?? this.name,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      content: content ?? this.content,
      color: color ?? this.color,
      orderIndex: orderIndex ?? this.orderIndex,
      linkedItemIds: linkedItemIds ?? this.linkedItemIds,
      tags: tags ?? this.tags,
      coverImagePath: coverImagePath ?? this.coverImagePath,
    );
  }
}

class WorkspaceItemAdapter extends TypeAdapter<WorkspaceItem> {
  @override
  final int typeId = 0;

  @override
  WorkspaceItem read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return WorkspaceItem(
      id: fields[0] as String,
      parentId: fields[1] as String,
      name: fields[2] as String,
      type: ItemType.values[fields[3] as int],
      createdAt: DateTime.fromMillisecondsSinceEpoch(fields[4] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(fields[5] as int),
      content: fields[6] as String?,
      color: fields[7] as String?,
      orderIndex: fields[8] as int? ?? 0,
      linkedItemIds: (fields[9] as List?)?.cast<String>() ?? [],
      tags: (fields[10] as List?)?.cast<String>() ?? [],
      coverImagePath: fields[11] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, WorkspaceItem obj) {
    writer.writeByte(12);
    writer.writeByte(0); writer.write(obj.id);
    writer.writeByte(1); writer.write(obj.parentId);
    writer.writeByte(2); writer.write(obj.name);
    writer.writeByte(3); writer.write(obj.type.index);
    writer.writeByte(4); writer.write(obj.createdAt.millisecondsSinceEpoch);
    writer.writeByte(5); writer.write(obj.updatedAt.millisecondsSinceEpoch);
    writer.writeByte(6); writer.write(obj.content);
    writer.writeByte(7); writer.write(obj.color);
    writer.writeByte(8); writer.write(obj.orderIndex);
    writer.writeByte(9); writer.write(obj.linkedItemIds);
    writer.writeByte(10); writer.write(obj.tags);
    writer.writeByte(11); writer.write(obj.coverImagePath);
  }
}

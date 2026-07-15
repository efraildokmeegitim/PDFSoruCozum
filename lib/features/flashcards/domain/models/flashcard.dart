import 'package:hive/hive.dart';

class Flashcard {
  final String id;
  final String front;
  final String back;
  final DateTime createdAt;
  final DateTime nextReviewDate;
  final double easeFactor;
  final int interval;
  final int repetitions;

  Flashcard({
    required this.id,
    required this.front,
    required this.back,
    required this.createdAt,
    required this.nextReviewDate,
    this.easeFactor = 2.5,
    this.interval = 0,
    this.repetitions = 0,
  });

  Flashcard copyWith({
    String? id,
    String? front,
    String? back,
    DateTime? createdAt,
    DateTime? nextReviewDate,
    double? easeFactor,
    int? interval,
    int? repetitions,
  }) {
    return Flashcard(
      id: id ?? this.id,
      front: front ?? this.front,
      back: back ?? this.back,
      createdAt: createdAt ?? this.createdAt,
      nextReviewDate: nextReviewDate ?? this.nextReviewDate,
      easeFactor: easeFactor ?? this.easeFactor,
      interval: interval ?? this.interval,
      repetitions: repetitions ?? this.repetitions,
    );
  }
}

class FlashcardAdapter extends TypeAdapter<Flashcard> {
  @override
  final int typeId = 1;

  @override
  Flashcard read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Flashcard(
      id: fields[0] as String,
      front: fields[1] as String,
      back: fields[2] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(fields[3] as int),
      nextReviewDate: DateTime.fromMillisecondsSinceEpoch(fields[4] as int),
      easeFactor: fields[5] as double,
      interval: fields[6] as int,
      repetitions: fields[7] as int,
    );
  }

  @override
  void write(BinaryWriter writer, Flashcard obj) {
    writer.writeByte(8);
    writer.writeByte(0); writer.write(obj.id);
    writer.writeByte(1); writer.write(obj.front);
    writer.writeByte(2); writer.write(obj.back);
    writer.writeByte(3); writer.write(obj.createdAt.millisecondsSinceEpoch);
    writer.writeByte(4); writer.write(obj.nextReviewDate.millisecondsSinceEpoch);
    writer.writeByte(5); writer.write(obj.easeFactor);
    writer.writeByte(6); writer.write(obj.interval);
    writer.writeByte(7); writer.write(obj.repetitions);
  }
}

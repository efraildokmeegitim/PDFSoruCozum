import 'package:hive/hive.dart';

class DictionaryWord {
  final String id;
  final String word;
  final String translation;
  final String definition;
  final String exampleSentence;
  final String exampleSentenceTranslation;
  final List<String> synonyms;
  final List<String> antonyms;
  final String sourcePdfId;
  final DateTime createdAt;

  DictionaryWord({
    required this.id,
    required this.word,
    required this.translation,
    required this.definition,
    required this.exampleSentence,
    required this.exampleSentenceTranslation,
    this.synonyms = const [],
    this.antonyms = const [],
    required this.sourcePdfId,
    required this.createdAt,
  });

  DictionaryWord copyWith({
    String? id,
    String? word,
    String? translation,
    String? definition,
    String? exampleSentence,
    String? exampleSentenceTranslation,
    List<String>? synonyms,
    List<String>? antonyms,
    String? sourcePdfId,
    DateTime? createdAt,
  }) {
    return DictionaryWord(
      id: id ?? this.id,
      word: word ?? this.word,
      translation: translation ?? this.translation,
      definition: definition ?? this.definition,
      exampleSentence: exampleSentence ?? this.exampleSentence,
      exampleSentenceTranslation: exampleSentenceTranslation ?? this.exampleSentenceTranslation,
      synonyms: synonyms ?? this.synonyms,
      antonyms: antonyms ?? this.antonyms,
      sourcePdfId: sourcePdfId ?? this.sourcePdfId,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class DictionaryWordAdapter extends TypeAdapter<DictionaryWord> {
  @override
  final int typeId = 2;

  @override
  DictionaryWord read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return DictionaryWord(
      id: fields[0] as String,
      word: fields[1] as String,
      translation: fields[2] as String,
      definition: fields[3] as String,
      exampleSentence: fields[4] as String,
      exampleSentenceTranslation: fields[5] as String,
      synonyms: (fields[6] as List?)?.cast<String>() ?? [],
      antonyms: (fields[7] as List?)?.cast<String>() ?? [],
      sourcePdfId: fields[8] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(fields[9] as int),
    );
  }

  @override
  void write(BinaryWriter writer, DictionaryWord obj) {
    writer.writeByte(10);
    writer.writeByte(0); writer.write(obj.id);
    writer.writeByte(1); writer.write(obj.word);
    writer.writeByte(2); writer.write(obj.translation);
    writer.writeByte(3); writer.write(obj.definition);
    writer.writeByte(4); writer.write(obj.exampleSentence);
    writer.writeByte(5); writer.write(obj.exampleSentenceTranslation);
    writer.writeByte(6); writer.write(obj.synonyms);
    writer.writeByte(7); writer.write(obj.antonyms);
    writer.writeByte(8); writer.write(obj.sourcePdfId);
    writer.writeByte(9); writer.write(obj.createdAt.millisecondsSinceEpoch);
  }
}

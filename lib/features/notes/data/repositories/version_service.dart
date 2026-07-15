import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';

class NoteVersion {
  final String id;
  final String noteId;
  final String content;
  final DateTime timestamp;

  NoteVersion({
    required this.id,
    required this.noteId,
    required this.content,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'noteId': noteId,
      'content': content,
      'timestamp': timestamp.millisecondsSinceEpoch,
    };
  }

  factory NoteVersion.fromJson(Map<String, dynamic> json) {
    return NoteVersion(
      id: json['id'],
      noteId: json['noteId'],
      content: json['content'],
      timestamp: DateTime.fromMillisecondsSinceEpoch(json['timestamp']),
    );
  }
}

class VersionService {
  final Box<String> _box = Hive.box<String>('note_versions');

  List<NoteVersion> getVersions(String noteId) {
    final data = _box.get(noteId);
    if (data == null) return [];
    
    try {
      final List<dynamic> jsonList = jsonDecode(data);
      return jsonList.map((e) => NoteVersion.fromJson(e)).toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp)); // En yeni en üstte
    } catch (e) {
      return [];
    }
  }

  void saveVersion(String noteId, String content) {
    if (content.trim().isEmpty) return;
    
    final versions = getVersions(noteId);
    final now = DateTime.now();

    // Bugün oluşturulan versiyon sayısı kontrolü
    final todaysVersions = versions.where((v) {
      return v.timestamp.year == now.year &&
             v.timestamp.month == now.month &&
             v.timestamp.day == now.day;
    }).toList();

    // Aynı gün içinde en fazla 5 otomatik kopya
    if (todaysVersions.length >= 5) {
      // Eğer bugünkü 5. kopyadan bu yana 4 saatten az geçmişse kaydetme
      final lastVersion = todaysVersions.first;
      if (now.difference(lastVersion.timestamp).inHours < 4) {
        return; 
      } else {
        // En eski bugünkü versiyonu sil, yerine bunu ekle
        versions.remove(todaysVersions.last);
      }
    } else {
      // Çok sık kaydetmemek için, son kayıttan en az 5 dakika geçmiş olmalı
      if (versions.isNotEmpty && now.difference(versions.first.timestamp).inMinutes < 5) {
        return;
      }
    }

    final newVersion = NoteVersion(
      id: const Uuid().v4(),
      noteId: noteId,
      content: content,
      timestamp: now,
    );

    versions.insert(0, newVersion);
    _box.put(noteId, jsonEncode(versions.map((e) => e.toJson()).toList()));
  }

  void deleteVersion(String noteId, String versionId) {
    final versions = getVersions(noteId);
    versions.removeWhere((v) => v.id == versionId);
    _box.put(noteId, jsonEncode(versions.map((e) => e.toJson()).toList()));
  }
}

final versionServiceProvider = Provider((ref) => VersionService());

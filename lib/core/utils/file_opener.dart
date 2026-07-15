import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../../features/notes/domain/models/workspace_item.dart';

class FileOpener {
  static Future<void> openWorkspaceItem(WorkspaceItem item) async {
    if (item.content == null || item.content!.isEmpty) return;
    
    try {
      final data = jsonDecode(item.content!);
      final filePath = data['filePath'];
      
      if (filePath == null || !File(filePath).existsSync()) {
        debugPrint('Dosya bulunamadı: $filePath');
        return;
      }

      await openFile(filePath);
    } catch (e) {
      debugPrint('Dosya açılırken hata: $e');
    }
  }

  static Future<void> openFile(String filePath) async {
    try {
      if (Platform.isLinux) {
        await Process.run('xdg-open', [filePath]);
      } else if (Platform.isWindows) {
        await Process.run('cmd', ['/c', 'start', '""', filePath]);
      } else if (Platform.isMacOS) {
        await Process.run('open', [filePath]);
      } else {
        // Fallback for others if needed, but we focus on desktop
        debugPrint('Desteklenmeyen işletim sistemi.');
      }
    } catch (e) {
      debugPrint('Sistem dosyayı açamadı: $e');
    }
  }
}

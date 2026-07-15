import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../providers/note_provider.dart';
import '../../domain/models/workspace_item.dart';

class CoverPhotoHeader extends ConsumerWidget {
  final WorkspaceItem item;

  const CoverPhotoHeader({super.key, required this.item});

  Future<void> _pickImage(BuildContext context, WidgetRef ref) async {
    final result = await FilePicker.pickFiles(
      type: FileType.image,
    );
    if (result != null && result.files.single.path != null) {
      final String originalPath = result.files.single.path!;
      
      // Copy to app dir
      final appDir = await getApplicationDocumentsDirectory();
      final coverDir = Directory('${appDir.path}/covers');
      if (!await coverDir.exists()) {
        await coverDir.create(recursive: true);
      }
      
      final ext = originalPath.split('.').last;
      final newPath = '${coverDir.path}/${const Uuid().v4()}.$ext';
      await File(originalPath).copy(newPath);
      
      ref.read(workspaceProvider.notifier).updateCoverPhoto(item.id, newPath);
    }
  }

  void _showCoverPicker(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        final templates = [
          'gradient:blue',
          'gradient:purple',
          'gradient:orange',
          'gradient:green',
          'gradient:pink',
          'color:black',
          'color:white',
        ];

        return Container(
          padding: const EdgeInsets.all(16),
          height: 400,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Kapak Şablonları', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 2,
                  ),
                  itemCount: templates.length + 1,
                  itemBuilder: (context, index) {
                    if (index == templates.length) {
                      return InkWell(
                        onTap: () {
                          Navigator.pop(context);
                          _pickImage(context, ref);
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.upload_file),
                              Text('Fotoğraf Yükle'),
                            ],
                          ),
                        ),
                      );
                    }

                    final template = templates[index];
                    return InkWell(
                      onTap: () {
                        ref.read(workspaceProvider.notifier).updateCoverPhoto(item.id, template);
                        Navigator.pop(context);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        decoration: _getDecorationForTemplate(template),
                      ),
                    );
                  },
                ),
              ),
              if (item.coverImagePath != null) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      ref.read(workspaceProvider.notifier).updateCoverPhoto(item.id, null);
                      Navigator.pop(context);
                    },
                    child: const Text('Kapağı Kaldır', style: TextStyle(color: Colors.red)),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  BoxDecoration _getDecorationForTemplate(String template) {
    if (template.startsWith('color:')) {
      final color = template.split(':')[1] == 'black' ? Colors.black : Colors.grey.shade300;
      return BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      );
    }
    
    // gradients
    final colorMap = {
      'blue': [Colors.blue.shade900, Colors.blue.shade400],
      'purple': [Colors.purple.shade900, Colors.purple.shade400],
      'orange': [Colors.deepOrange.shade900, Colors.orange.shade400],
      'green': [Colors.teal.shade900, Colors.green.shade400],
      'pink': [Colors.pink.shade900, Colors.pink.shade300],
    };
    
    final colorStr = template.split(':')[1];
    return BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colorMap[colorStr] ?? [Colors.grey, Colors.grey.shade400],
      ),
    );
  }

  Widget _buildCoverImage(String path) {
    if (path.startsWith('gradient:') || path.startsWith('color:')) {
      final dec = _getDecorationForTemplate(path);
      return Container(
        decoration: BoxDecoration(
          color: dec.color,
          gradient: dec.gradient,
        ),
      );
    }
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (item.coverImagePath == null) {
      return Padding(
        padding: const EdgeInsets.only(left: 32.0, top: 16.0),
        child: Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => _showCoverPicker(context, ref),
            icon: const Icon(Icons.image_outlined, size: 20),
            label: const Text('Kapak Ekle'),
            style: TextButton.styleFrom(
              foregroundColor: Colors.grey.shade600,
            ),
          ),
        ),
      );
    }

    return Stack(
      children: [
        SizedBox(
          height: 200,
          width: double.infinity,
          child: _buildCoverImage(item.coverImagePath!),
        ),
        Positioned(
          bottom: 16,
          right: 16,
          child: FilledButton.tonalIcon(
            onPressed: () => _showCoverPicker(context, ref),
            icon: const Icon(Icons.edit, size: 16),
            label: const Text('Kapağı Değiştir'),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.8),
              foregroundColor: Colors.black87,
            ),
          ),
        ),
      ],
    );
  }
}

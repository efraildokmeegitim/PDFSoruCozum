import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class NotebookGalleryPage extends StatefulWidget {
  const NotebookGalleryPage({super.key});

  @override
  State<NotebookGalleryPage> createState() => _NotebookGalleryPageState();
}

class _NotebookGalleryPageState extends State<NotebookGalleryPage> {
  List<File> _images = [];
  final Set<String> _selectedPaths = {};
  bool _isSelectionMode = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadImages();
  }

  Future<void> _loadImages() async {
    setState(() => _isLoading = true);
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final notebookDir = Directory('${appDir.path}/Notebooks');
      if (await notebookDir.exists()) {
        final files = notebookDir.listSync().whereType<File>().where((f) => f.path.endsWith('.png')).toList();
        // Sort by modified time descending
        files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
        setState(() {
          _images = files;
        });
      }
    } catch (e) {
      debugPrint("Failed to load images: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _toggleSelection(String path) {
    setState(() {
      if (_selectedPaths.contains(path)) {
        _selectedPaths.remove(path);
      } else {
        _selectedPaths.add(path);
      }
      if (_selectedPaths.isEmpty) {
        _isSelectionMode = false;
      }
    });
  }

  Future<void> _generatePdf() async {
    if (_selectedPaths.isEmpty) return;

    final selectedFiles = _images.where((f) => _selectedPaths.contains(f.path)).toList();
    
    final pdf = pw.Document();

    for (var file in selectedFiles) {
      final image = pw.MemoryImage(file.readAsBytesSync());
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Center(
              child: pw.Image(image),
            ); // Center the image on the page
          },
        ),
      );
    }

    final appDir = await getApplicationDocumentsDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final outputPath = '${appDir.path}/SoruDefteri_$timestamp.pdf';
    final outputFile = File(outputPath);
    await outputFile.writeAsBytes(await pdf.save());

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF Oluşturuldu: $outputPath')),
      );
      setState(() {
        _isSelectionMode = false;
        _selectedPaths.clear();
      });
    }
  }

  Future<void> _deleteSelected() async {
    for (var path in _selectedPaths) {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    }
    _selectedPaths.clear();
    _isSelectionMode = false;
    _loadImages();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isSelectionMode ? '${_selectedPaths.length} Seçildi' : 'Soru Defterim'),
        leading: _isSelectionMode
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  setState(() {
                    _isSelectionMode = false;
                    _selectedPaths.clear();
                  });
                },
              )
            : null,
        actions: [
          if (_isSelectionMode) ...[
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: _deleteSelected,
              tooltip: 'Seçilenleri Sil',
            ),
            IconButton(
              icon: const Icon(Icons.picture_as_pdf),
              onPressed: _generatePdf,
              tooltip: 'Seçilenlerden PDF Oluştur',
            ),
          ] else if (_images.isNotEmpty) ...[
            IconButton(
              icon: const Icon(Icons.checklist),
              onPressed: () {
                setState(() {
                  _isSelectionMode = true;
                });
              },
            ),
          ],
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _images.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.photo_album, size: 64, color: Colors.grey.shade400),
                      const SizedBox(height: 16),
                      Text('Soru defteri boş.', style: TextStyle(color: Colors.grey.shade600)),
                      const Text('PDF okuyucuda soruları kırparak buraya ekleyebilirsiniz.'),
                    ],
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(8),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.8,
                  ),
                  itemCount: _images.length,
                  itemBuilder: (context, index) {
                    final file = _images[index];
                    final isSelected = _selectedPaths.contains(file.path);
                    
                    return GestureDetector(
                      onTap: () {
                        if (_isSelectionMode) {
                          _toggleSelection(file.path);
                        } else {
                          // View full image maybe?
                          showDialog(
                            context: context,
                            builder: (context) => Dialog(
                              child: Stack(
                                children: [
                                  Image.file(file),
                                  Positioned(
                                    right: 4,
                                    top: 4,
                                    child: IconButton(
                                      icon: const Icon(Icons.close, color: Colors.black),
                                      onPressed: () => Navigator.pop(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                      },
                      onLongPress: () {
                        if (!_isSelectionMode) {
                          setState(() {
                            _isSelectionMode = true;
                            _selectedPaths.add(file.path);
                          });
                        }
                      },
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              border: Border.all(color: isSelected ? Colors.blue : Colors.grey.shade300, width: isSelected ? 3 : 1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(7),
                              child: Image.file(file, fit: BoxFit.cover),
                            ),
                          ),
                          if (isSelected)
                            const Positioned(
                              top: 8,
                              right: 8,
                              child: Icon(Icons.check_circle, color: Colors.blue),
                            ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}

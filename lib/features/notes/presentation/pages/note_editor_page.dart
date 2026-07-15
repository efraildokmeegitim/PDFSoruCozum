import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import '../widgets/inline_table_embed.dart';

import '../widgets/cover_photo_header.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:file_picker/file_picker.dart';
import '../../domain/models/workspace_item.dart';
import '../../../../core/utils/file_opener.dart';
import '../providers/note_provider.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../widgets/pdf_embed.dart';
import '../widgets/paper_background.dart';
import '../../../pdf_reader/presentation/widgets/drawing_canvas.dart';
import '../../../pdf_reader/presentation/providers/drawing_provider.dart';
import '../../../pdf_reader/domain/models/stroke_model.dart';
import '../../data/repositories/version_service.dart';
import '../widgets/spreadsheet_embed.dart';
import '../widgets/note_embed.dart';
import '../widgets/column_embed.dart';
import '../../../flashcards/presentation/providers/flashcard_provider.dart';
import '../widgets/image_embed.dart';
import 'package:intl/intl.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:http/http.dart' as http;
import '../../../settings/presentation/providers/settings_provider.dart';
import 'package:screen_capturer/screen_capturer.dart';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'dart:io';
import 'package:flutter/rendering.dart';

class NoteEditorPage extends ConsumerStatefulWidget {
  final WorkspaceItem note;
  const NoteEditorPage({super.key, required this.note});

  @override
  ConsumerState<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends ConsumerState<NoteEditorPage> {
  final GlobalKey _exportKey = GlobalKey();
  late QuillController _controller;
  final FocusNode _editorFocusNode = FocusNode();
  final ScrollController _editorScrollController = ScrollController();

  bool _isDrawMode = false;
  PaperStyle _paperStyle = PaperStyle.blank;
  double _paperSpacing = 24.0;
  bool _isShowingLinkDialog = false;
  Timer? _saveTimer;
  
  // Çoklu Tıklama (Çift ve Üç Tıklama) için değişkenler
  int _clickCount = 0;
  DateTime? _lastClickTime;

  @override
  void initState() {
    super.initState();
    _initController();
  }

  @override
  void didUpdateWidget(covariant NoteEditorPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.note.id != widget.note.id) {
      _initController();
    }
  }

  void _initController() {
    Document doc;
    try {
      if (widget.note.content != null && widget.note.content!.isNotEmpty) {
        final parsed = jsonDecode(widget.note.content!);
        if (parsed is Map<String, dynamic> && parsed.containsKey('delta')) {
          doc = Document.fromJson(parsed['delta']);
          _paperStyle = PaperStyle.values.firstWhere(
            (e) => e.name == parsed['paperStyle'],
            orElse: () => PaperStyle.blank,
          );
          _paperSpacing = (parsed['paperSpacing'] as num?)?.toDouble() ?? 24.0;

          WidgetsBinding.instance.addPostFrameCallback((_) {
            ref.read(drawingProvider.notifier).clear();
            if (parsed['strokes'] != null) {
              final strokes = (parsed['strokes'] as List)
                  .map((s) => StrokeModel.fromJson(s))
                  .toList();
              for (var s in strokes) {
                ref.read(drawingProvider.notifier).addStroke(s);
              }
            }
          });
        } else if (parsed is List) {
          doc = Document.fromJson(parsed);
          _paperStyle = PaperStyle.blank;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ref.read(drawingProvider.notifier).clear();
          });
        } else {
          doc = Document();
        }
      } else {
        doc = Document();
        _paperStyle = PaperStyle.blank;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref.read(drawingProvider.notifier).clear();
        });
      }
    } catch (e) {
      doc = Document();
      _paperStyle = PaperStyle.blank;
    }

    _controller = QuillController(
      document: doc,
      selection: const TextSelection.collapsed(offset: 0),
    );

    _controller.document.changes.listen((event) {
      _saveTimer?.cancel();
      _saveTimer = Timer(const Duration(milliseconds: 1500), () {
        _saveNote();
      });
      _checkForZettelkastenLink();
    });
  }

  void _checkForZettelkastenLink() {
    if (!mounted || _isShowingLinkDialog) return;

    final selection = _controller.selection;
    if (!selection.isCollapsed) return;

    final offset = selection.baseOffset;
    if (offset < 2) return;

    final text = _controller.document.toPlainText();
    if (text.length >= offset) {
      final textBeforeCursor = text.substring(offset - 2, offset);
      if (textBeforeCursor == '[[') {
        _isShowingLinkDialog = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showZettelkastenDialog(offset);
        });
      }
    }
  }

  Future<void> _showZettelkastenDialog(int offset) async {
    final allItems = ref.read(workspaceProvider);
    final allNotes = allItems
        .where((i) => i.type == ItemType.note && i.id != widget.note.id)
        .toList();

    final selectedNote = await showDialog<WorkspaceItem>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Zettelkasten: Bir Not Bağla'),
          content: SizedBox(
            width: 400,
            height: 300,
            child: allNotes.isEmpty
                ? const Center(child: Text('Bağlanacak başka not bulunamadı.'))
                : ListView.builder(
                    itemCount: allNotes.length,
                    itemBuilder: (context, index) {
                      final n = allNotes[index];
                      return ListTile(
                        leading: const Icon(Icons.note, color: Colors.blue),
                        title: Text(n.name),
                        onTap: () => Navigator.of(context).pop(n),
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('İptal'),
            ),
          ],
        );
      },
    );

    if (!mounted) return;
    _isShowingLinkDialog = false;

    if (selectedNote != null) {
      // Metne not ismini ekle
      _controller.document.insert(offset, '${selectedNote.name}]]');
      _controller.updateSelection(
        TextSelection.collapsed(offset: offset + selectedNote.name.length + 2),
        ChangeSource.local,
      );

      // WorkspaceItem linkedItemIds güncelle
      final currentLinks = List<String>.from(widget.note.linkedItemIds);
      if (!currentLinks.contains(selectedNote.id)) {
        currentLinks.add(selectedNote.id);
        final updatedNote = widget.note.copyWith(linkedItemIds: currentLinks);
        ref.read(workspaceProvider.notifier).updateItem(updatedNote);
      }
      
      _saveNote();
    }
  }

  void _saveNote() {
    if (!mounted) return;

    final jsonContent = jsonEncode({
      'delta': _controller.document.toDelta().toJson(),
      'paperStyle': _paperStyle.name,
      'paperSpacing': _paperSpacing,
      'strokes': ref.read(drawingProvider).strokes.map((s) => s.toJson()).toList(),
    });
    final delta = _controller.document.toDelta().toJson();
    final strokes = ref
        .read(drawingProvider)
        .strokes
        .map((s) => s.toJson())
        .toList();

    final payload = {
      'delta': delta,
      'strokes': strokes,
      'paperStyle': _paperStyle.name,
      'paperSpacing': _paperSpacing,
    };

    final jsonStr = jsonEncode(payload);
    ref
        .read(workspaceProvider.notifier)
        .updateItemContent(widget.note.id, jsonStr);
    ref.read(versionServiceProvider).saveVersion(widget.note.id, jsonStr);

    // Otomatik Etiket Çıkarımı
    final plainText = _controller.document.toPlainText();
    final RegExp tagRegExp = RegExp(r'#([a-zA-Z0-9_çğışöüÇĞIŞÖÜ]+)');
    final extractedTags = tagRegExp.allMatches(plainText).map((m) => m.group(1)!.toLowerCase()).toSet().toList();

    // Eğer etiketler değişmişse güncelle (Sonsuz döngüyü önlemek için listeleri karşılaştır)
    final currentTags = widget.note.tags;
    bool tagsChanged = extractedTags.length != currentTags.length;
    if (!tagsChanged) {
      for (var t in extractedTags) {
        if (!currentTags.contains(t)) {
          tagsChanged = true;
          break;
        }
      }
    }

    if (tagsChanged) {
      final updatedNote = widget.note.copyWith(tags: extractedTags);
      ref.read(workspaceProvider.notifier).updateItem(updatedNote);
    }
  }

  Future<String> _getBestModelName(String apiKey) async {
    try {
      final response = await http.get(Uri.parse('https://generativelanguage.googleapis.com/v1beta/models?key=$apiKey'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final models = data['models'] as List;
        
        // 1. En güncel ve ücretsiz katmanı olan Flash modeli: 3.1-flash
        for (var m in models) {
          final name = m['name'] as String;
          final methods = m['supportedGenerationMethods'] as List?;
          if (name.contains('gemini-3.1-flash') && methods != null && methods.contains('generateContent')) {
            return name.replaceAll('models/', '');
          }
        }

        // 2. Diğer 3.x Flash modelleri (3.0-flash vb)
        for (var m in models) {
          final name = m['name'] as String;
          final methods = m['supportedGenerationMethods'] as List?;
          if (name.contains('gemini-3') && name.contains('flash') && methods != null && methods.contains('generateContent')) {
            return name.replaceAll('models/', '');
          }
        }

        
        // 3. Fallback: İçinde "gemini" geçen, ama "2.5-flash" olmayan (çünkü o da eski kullanıcılara kapalı olabiliyor)
        for (var m in models) {
          final name = m['name'] as String;
          final methods = m['supportedGenerationMethods'] as List?;
          if (name.contains('gemini') && !name.contains('2.5-flash') && methods != null && methods.contains('generateContent')) {
            return name.replaceAll('models/', '');
          }
        }
      }
    } catch (e) {
      debugPrint('Model auto-discovery failed: $e');
    }
    return 'gemini-3.1-flash'; // Yıl 2026, ücretsiz katmanı olan en güncel model
  }

  Future<void> _fillWithAI() async {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('Anlatım Tarzı Seçin', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              ListTile(
                leading: const Icon(Icons.article),
                title: const Text('Standart Anlatım'),
                onTap: () {
                  Navigator.pop(context);
                  _performAIGeneration('standart');
                },
              ),
              ListTile(
                leading: const Icon(Icons.school),
                title: const Text('TYT / AYT Öğrencisi'),
                subtitle: const Text('Sınava yönelik, hap bilgilerle'),
                onTap: () {
                  Navigator.pop(context);
                  _performAIGeneration('yks');
                },
              ),
              ListTile(
                leading: const Icon(Icons.science),
                title: const Text('Üniversite Öğrencisi'),
                subtitle: const Text('Akademik ve detaylı'),
                onTap: () {
                  Navigator.pop(context);
                  _performAIGeneration('uni');
                },
              ),
              ListTile(
                leading: const Icon(Icons.child_care),
                title: const Text('Çocuk / Basit Dil'),
                subtitle: const Text('Eğlenceli ve anlaşılır'),
                onTap: () {
                  Navigator.pop(context);
                  _performAIGeneration('cocuk');
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _performAIGeneration(String style) async {
    final apiKey = ref.read(settingsProvider).geminiApiKey;
    if (apiKey == null || apiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Lütfen Ayarlar sayfasından Gemini API anahtarınızı girin.',
          ),
        ),
      );
      return;
    }

    final selection = _controller.selection;
    final document = _controller.document;

    String promptText = '';
    int insertOffset = selection.extentOffset;
    bool hasSelection = false;

    if (!selection.isCollapsed) {
      promptText = document.getPlainText(selection.start, selection.end - selection.start).trim();
      insertOffset = selection.end;
      hasSelection = true;
    } else {
      promptText = document.toPlainText().trim();
      insertOffset = document.length;
    }

    final isTextEmpty = promptText.isEmpty;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('AI içerik üretiyor, lütfen bekleyin...')),
    );

    try {
      final modelName = await _getBestModelName(apiKey);
      final model = GenerativeModel(model: modelName, apiKey: apiKey);
      
      String stylePrompt = '';
      if (style == 'yks') {
        stylePrompt = 'Anlatım tarzını üniversiteye hazırlanan bir TYT/AYT öğrencisi için ayarla. Sınavda çıkabilecek önemli noktalara, taktiklere ve hap bilgilere odaklan.';
      } else if (style == 'uni') {
        stylePrompt = 'Anlatım tarzını üniversite lisans öğrencisi için ayarla. Akademik, literatüre uygun ve detaylı bir dil kullan.';
      } else if (style == 'cocuk') {
        stylePrompt = 'Anlatım tarzını küçük bir çocuğun veya konuyu hiç bilmeyen birinin anlayacağı şekilde çok basit, eğlenceli ve benzetmeler (analojiler) kullanarak ayarla.';
      } else {
        stylePrompt = 'Açıklayıcı ve eğitici bir standart dil kullan.';
      }

      String aiPrompt = '';
      if (hasSelection) {
        aiPrompt = '''Aşağıdaki konu/istek hakkında detaylı, eğitici ve açıklayıcı bilgiler ver.
$stylePrompt
Konu/İstek: "$promptText"
Eğer görsel isteniyorsa veya anlattığın konuyu bir görselle daha iyi destekleyebileceğini düşünüyorsan (örneğin anatomi, bilim, cihaz vb), aralara resim etiketleri ekle. 
Resim eklemek için KESİNLİKLE ŞU FORMATI KULLAN: `[WIKI_RESIM: ingilizce_arama_terimi]`
"ingilizce_arama_terimi" kısmına, kullanıcının bahsettiği odak nesnesinin Wikipedia'da bulunabilecek EN BASİT ve NET İngilizce çevirisini yaz (Örnek: Human heart, Plant cell, Engine).
Sadece en önemli kısımlara en fazla 1 veya 2 resim ekle. Sadece istenen içeriği oluştur, ekstra yorum yapma.''';
      } else {
        aiPrompt = isTextEmpty
            ? '"${widget.note.name}" başlığı hakkında içerik oluştur. $stylePrompt Gerektiğinde `[WIKI_RESIM: ingilizce_arama_terimi]` formatıyla görsel ekleyebilirsin.'
            : 'Aşağıdaki metin için devam niteliğinde notlar üret. $stylePrompt Gerektiğinde `[WIKI_RESIM: ingilizce_arama_terimi]` formatıyla görsel ekleyebilirsin.\n\n$promptText';
      }

      final response = await model.generateContent([Content.text(aiPrompt)]);
      
      if (response.text != null && response.text!.isNotEmpty) {
        String responseText = response.text!;
        int currentOffset = insertOffset;
        
        // Paragraf başı yap
        _controller.document.insert(currentOffset, '\n\n');
        currentOffset += 2;

        final imageRegex = RegExp(r'\[WIKI_RESIM:\s*(.*?)\]');
        final matches = imageRegex.allMatches(responseText);
        
        int lastMatchEnd = 0;
        
        for (final match in matches) {
          final textBefore = responseText.substring(lastMatchEnd, match.start);
          if (textBefore.isNotEmpty) {
            _controller.document.insert(currentOffset, textBefore);
            currentOffset += textBefore.length;
          }
          
          final englishPrompt = match.group(1)?.trim() ?? '';
          if (englishPrompt.isNotEmpty) {
            try {
              final searchUrl = Uri.parse('https://en.wikipedia.org/w/api.php?action=query&generator=search&gsrsearch=$englishPrompt&gsrlimit=1&prop=pageimages&pithumbsize=1000&format=json');
              final wikiRes = await http.get(searchUrl);
              String? imageUrl;
              if (wikiRes.statusCode == 200) {
                final data = jsonDecode(wikiRes.body);
                final pages = data['query']?['pages'] as Map<String, dynamic>?;
                if (pages != null && pages.isNotEmpty) {
                  final firstPage = pages.values.first;
                  imageUrl = firstPage['thumbnail']?['source'];
                }
              }

              if (imageUrl != null) {
                // flutter_quill resmi embed
                _controller.document.insert(currentOffset, BlockEmbed.image(imageUrl));
                currentOffset += 1;
                
                _controller.document.insert(currentOffset, '\n');
                currentOffset += 1;
              } else {
                _controller.document.insert(currentOffset, '\n[Görsel bulunamadı: $englishPrompt]\n');
                currentOffset += 24 + englishPrompt.length;
              }
            } catch (e) {
              _controller.document.insert(currentOffset, '\n[Görsel Hatası]\n');
              currentOffset += 17;
            }
          }
          
          lastMatchEnd = match.end;
        }
        
        final textAfter = responseText.substring(lastMatchEnd);
        if (textAfter.isNotEmpty) {
          _controller.document.insert(currentOffset, textAfter);
          currentOffset += textAfter.length;
        }
        
        _controller.document.insert(currentOffset, '\n');
        currentOffset += 1;

        _controller.updateSelection(
          TextSelection.collapsed(offset: currentOffset),
          ChangeSource.local,
        );
        _saveNote();
      }
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Yapay Zeka Hatası'),
            content: SingleChildScrollView(child: Text(e.toString())),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Kapat'),
              ),
            ],
          ),
        );
      }
    }
  }

  Future<void> _performOCR() async {
    final apiKey = ref.read(settingsProvider).geminiApiKey;
    if (apiKey == null || apiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lütfen Ayarlar sayfasından Gemini API anahtarınızı girin.')));
      return;
    }

    try {
      CapturedData? capturedData = await screenCapturer.capture(
        mode: CaptureMode.region,
        imagePath: '${(await Directory.systemTemp.createTemp()).path}/ocr_capture.png',
      );

      if (capturedData != null && capturedData.imagePath != null) {
        final imageBytes = File(capturedData.imagePath!).readAsBytesSync();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('OCR işlemi yapılıyor, lütfen bekleyin...')));

        final modelName = await _getBestModelName(apiKey);
        final model = GenerativeModel(model: modelName, apiKey: apiKey);
        final prompt = 'Lütfen bu görseldeki yazıları, formülleri ve metinleri eksiksiz bir şekilde markdown formatında çıkar. Ekstra yorum yapma.';
        
        final response = await model.generateContent([
          Content.multi([
            TextPart(prompt),
            DataPart('image/png', imageBytes),
          ])
        ]);

        if (response.text != null && response.text!.isNotEmpty) {
          final offset = _controller.selection.extentOffset;
          _controller.document.insert(offset, '\n${response.text!}\n');
          _controller.updateSelection(TextSelection.collapsed(offset: offset + response.text!.length + 2), ChangeSource.local);
          _saveNote();
        }
      }
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('OCR Hatası'),
            content: SingleChildScrollView(child: Text(e.toString())),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Kapat'),
              ),
            ],
          ),
        );
      }
    }
  }

  Future<void> _transcribeAudio() async {
    final apiKey = ref.read(settingsProvider).geminiApiKey;
    if (apiKey == null || apiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lütfen Ayarlar sayfasından Gemini API anahtarınızı girin.')));
      return;
    }

    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'wav', 'm4a', 'ogg', 'flac'],
    );

    if (result != null && result.files.single.path != null) {
      final path = result.files.single.path!;
      final ext = path.split('.').last.toLowerCase();
      
      String mimeType = 'audio/mp3';
      if (ext == 'wav') mimeType = 'audio/wav';
      else if (ext == 'm4a') mimeType = 'audio/m4a';
      else if (ext == 'ogg') mimeType = 'audio/ogg';
      else if (ext == 'flac') mimeType = 'audio/flac';

      try {
        final bytes = File(path).readAsBytesSync();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ses transkript ediliyor, lütfen bekleyin...')));

        final modelName = await _getBestModelName(apiKey);
        final model = GenerativeModel(model: modelName, apiKey: apiKey);
        final prompt = 'Aşağıdaki ses kaydını dinle ve içindeki tüm konuşmaları kelimesi kelimesine markdown formatında metne dök. Ekstra yorum yapma.';
        
        final response = await model.generateContent([
          Content.multi([
            TextPart(prompt),
            DataPart(mimeType, bytes),
          ])
        ]);

        if (response.text != null && response.text!.isNotEmpty) {
          final offset = _controller.selection.extentOffset;
          _controller.document.insert(offset, '\n[Ses Kaydı]: ${response.text!}\n');
          _controller.updateSelection(TextSelection.collapsed(offset: offset + response.text!.length + 15), ChangeSource.local);
          _saveNote();
        }
      } catch (e) {
        if (mounted) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Transkript Hatası'),
              content: SingleChildScrollView(child: Text(e.toString())),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Kapat'),
                ),
              ],
            ),
          );
        }
      }
    }
  }

  Future<void> _exportToPNG() async {
    try {
      final boundary =
          _exportKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData?.buffer.asUint8List();

      if (pngBytes != null) {
        final result = await FilePicker.saveFile(
          dialogTitle: 'Resim Olarak Kaydet (PNG)',
          fileName: '${widget.note.name.replaceAll(' ', '_')}.png',
          type: FileType.custom,
          allowedExtensions: ['png'],
        );

        if (result != null) {
          final file = File(result);
          await file.writeAsBytes(pngBytes);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Resim başarıyla kaydedildi!')),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Dışa aktarılırken hata: $e')));
      }
    }
  }

  Future<void> _createFlashcard() async {
    final selection = _controller.selection;
    if (selection.isCollapsed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen flashcard yapmak istediğiniz metni (soruyu) seçin.')),
      );
      return;
    }

    final selectedText = _controller.document.getPlainText(selection.start, selection.end - selection.start);
    final backController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Yeni Bilgi Kartı (Flashcard)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Ön Yüz (Soru):\n$selectedText', style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                controller: backController,
                decoration: const InputDecoration(
                  labelText: 'Arka Yüz (Cevap)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Oluştur'),
            ),
          ],
        );
      },
    );

    if (result == true && backController.text.isNotEmpty) {
      ref.read(flashcardProvider.notifier).addFlashcard(selectedText, backController.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Flashcard oluşturuldu!')),
        );
      }
    }
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _controller.dispose();
    _editorFocusNode.dispose();
    _editorScrollController.dispose();
    super.dispose();
  }

  void _handlePointerDown(PointerDownEvent event) {
    final now = DateTime.now();
    if (_lastClickTime != null && now.difference(_lastClickTime!) < const Duration(milliseconds: 300)) {
      _clickCount++;
    } else {
      _clickCount = 1;
    }
    _lastClickTime = now;

    if (_clickCount == 2) {
      Future.delayed(const Duration(milliseconds: 50), () => _selectWord());
    } else if (_clickCount == 3) {
      Future.delayed(const Duration(milliseconds: 50), () => _selectParagraph());
    }
  }

  void _selectWord() {
    final offset = _controller.selection.baseOffset;
    final text = _controller.document.toPlainText();
    if (offset < 0 || offset >= text.length) return;

    int start = offset;
    int end = offset;
    final wordBoundary = RegExp(r'[\s\.,;:\!\?\"\(\)\[\]\{\}]');

    while (start > 0 && !wordBoundary.hasMatch(text[start - 1])) {
      start--;
    }
    while (end < text.length && !wordBoundary.hasMatch(text[end])) {
      end++;
    }

    _controller.updateSelection(
      TextSelection(baseOffset: start, extentOffset: end),
      ChangeSource.local,
    );
  }

  void _selectParagraph() {
    final offset = _controller.selection.baseOffset;
    final text = _controller.document.toPlainText();
    if (offset < 0 || offset >= text.length) return;

    int start = offset;
    int end = offset;

    while (start > 0 && text[start - 1] != '\n') {
      start--;
    }
    while (end < text.length && text[end] != '\n') {
      end++;
    }

    _controller.updateSelection(
      TextSelection(baseOffset: start, extentOffset: end),
      ChangeSource.local,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(imageClipboardProvider, (previous, next) {
      if (next != null && previous != next) {
        final activeItem = ref.read(activeItemProvider);
        if (activeItem?.id == widget.note.id) {
          final index = _controller.selection.baseOffset >= 0 ? _controller.selection.baseOffset : _controller.document.length - 1;
          _controller.document.insert(index, BlockEmbed.image(next));
          _controller.updateSelection(TextSelection.collapsed(offset: index + 1), ChangeSource.local);
          _saveNote();
        }
      }
    });

    return Column(
      children: [
        CoverPhotoHeader(item: widget.note),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  _saveTimer?.cancel();
                  _saveNote();
                  if (Navigator.of(context).canPop()) { Navigator.of(context).maybePop(); } else { ref.read(activeItemProvider.notifier).setItem(null); }
                },
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.note.name,
                  style: Theme.of(
                    context,
                  ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
        QuillSimpleToolbar(
          controller: _controller,
          config: QuillSimpleToolbarConfig(
            customButtons: [
              QuillToolbarCustomButtonOptions(
                icon: const Icon(Icons.table_chart, color: Colors.blueGrey),
                tooltip: 'Tablo Ekle',
                onPressed: () {
                  int insertIndex = _controller.selection.baseOffset;
                  if (insertIndex < 0) insertIndex = _controller.document.length > 0 ? _controller.document.length - 1 : 0;
                  
                  final tableId = 'table_${DateTime.now().millisecondsSinceEpoch}';
                  final initialData = '{"id":"' + tableId + '","rows":[["","",""],["","",""],["","",""]]}';
                  
                  _controller.document.insert(insertIndex, BlockEmbed('inline_table', initialData));
                  _controller.updateSelection(TextSelection.collapsed(offset: insertIndex + 1), ChangeSource.local);
                },
              ),
              QuillToolbarCustomButtonOptions(
                icon: const Icon(Icons.view_column, color: Colors.blueGrey),
                tooltip: 'Sütun Ekle',
                onPressed: () {
                  int insertIndex = _controller.selection.baseOffset;
                  if (insertIndex < 0) insertIndex = _controller.document.length > 0 ? _controller.document.length - 1 : 0;
                  _controller.document.insert(insertIndex, BlockEmbed(ColumnEmbeddable.columnType, '{"left":"[{\\"insert\\":\\"\\\\n\\"}]","right":"[{\\"insert\\":\\"\\\\n\\"}]"}'));
                  _controller.updateSelection(TextSelection.collapsed(offset: insertIndex + 1), ChangeSource.local);
                  _saveNote();
                },
              ),
              QuillToolbarCustomButtonOptions(
                icon: const Icon(Icons.picture_as_pdf, color: Colors.redAccent),
                tooltip: 'PDF Ekle',
                onPressed: () {
                  final pdfItems = ref.read(workspaceProvider).where((item) => item.type == ItemType.pdf).toList();
                  int insertIndex = _controller.selection.baseOffset;
                  if (insertIndex < 0) insertIndex = _controller.document.length > 0 ? _controller.document.length - 1 : 0;
                  
                  showModalBottomSheet(
                    context: context,
                    builder: (context) {
                      return SafeArea(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Padding(
                              padding: EdgeInsets.all(16.0),
                              child: Text('Çalışma Alanındaki PDF\'ler', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            ),
                            if (pdfItems.isEmpty)
                              const Padding(padding: EdgeInsets.all(16.0), child: Text('Çalışma alanında hiç PDF bulunamadı.')),
                            Expanded(
                              child: ListView.builder(
                                shrinkWrap: true,
                                itemCount: pdfItems.length,
                                itemBuilder: (context, index) {
                                  final pdf = pdfItems[index];
                                  return ListTile(
                                    leading: const Icon(Icons.picture_as_pdf, color: Colors.redAccent),
                                    title: Text(pdf.name),
                                    onTap: () {
                                      Navigator.pop(context);
                                      if (pdf.content != null && pdf.content!.isNotEmpty) {
                                        _controller.document.insert(
                                          insertIndex,
                                          PdfEmbeddable(pdf.content!),
                                        );
                                        _controller.updateSelection(
                                          TextSelection.collapsed(offset: insertIndex + 1),
                                          ChangeSource.local,
                                        );
                                      }
                                    },
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
              QuillToolbarCustomButtonOptions(
                icon: const Icon(Icons.image, color: Colors.blueAccent),
                tooltip: 'Resim Ekle',
                onPressed: () {
                  final clipboardPath = ref.read(imageClipboardProvider);
                  int insertIndex = _controller.selection.baseOffset;
                  if (insertIndex < 0) insertIndex = _controller.document.length > 0 ? _controller.document.length - 1 : 0;
                  
                  showModalBottomSheet(
                    context: context,
                    builder: (context) {
                      return SafeArea(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Padding(
                              padding: EdgeInsets.all(16.0),
                              child: Text('Resim Ekle', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            ),
                            if (clipboardPath != null)
                              ListTile(
                                leading: const Icon(Icons.paste, color: Colors.green),
                                title: const Text('Panodan Yapıştır (Kırpılan Soru)'),
                                onTap: () {
                                  Navigator.pop(context);
                                  _controller.document.insert(
                                    insertIndex,
                                    BlockEmbed.image(clipboardPath),
                                  );
                                  _controller.updateSelection(
                                    TextSelection.collapsed(offset: insertIndex + 1),
                                    ChangeSource.local,
                                  );
                                },
                              ),
                            ListTile(
                              leading: const Icon(Icons.folder_open),
                              title: const Text('Bilgisayardan Seç'),
                              onTap: () async {
                                Navigator.pop(context);
                                final result = await FilePicker.pickFiles(type: FileType.image);
                                if (result != null && result.files.single.path != null) {
                                  _controller.document.insert(
                                    insertIndex,
                                    BlockEmbed.image(result.files.single.path!),
                                  );
                                  _controller.updateSelection(
                                    TextSelection.collapsed(offset: insertIndex + 1),
                                    ChangeSource.local,
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
              QuillToolbarCustomButtonOptions(
                icon: Icon(Icons.draw, color: _isDrawMode ? Colors.blue : null),
                tooltip: 'Çizim Modu',
                onPressed: () {
                  setState(() {
                    _isDrawMode = !_isDrawMode;
                  });
                },
              ),
              QuillToolbarCustomButtonOptions(
                icon: const Icon(Icons.auto_awesome, color: Colors.purple),
                tooltip: 'Yapay Zeka (AI) ile Doldur',
                onPressed: () {
                  _fillWithAI();
                },
              ),
              QuillToolbarCustomButtonOptions(
                icon: const Icon(Icons.crop_free, color: Colors.teal),
                tooltip: 'Ekranı Kırp ve Yazıya Çevir (OCR)',
                onPressed: _performOCR,
              ),
              QuillToolbarCustomButtonOptions(
                icon: const Icon(Icons.mic, color: Colors.red),
                tooltip: 'Ses Dosyası Yükle & Transkript',
                onPressed: _transcribeAudio,
              ),
              QuillToolbarCustomButtonOptions(
                icon: const Icon(Icons.grid_on),
                tooltip: 'Kağıt Tipi',
                onPressed: () {
                  _showTemplateSettings();
                },
              ),
              QuillToolbarCustomButtonOptions(
                icon: const FaIcon(FontAwesomeIcons.fileExcel, color: Colors.green),
                tooltip: 'Tablo Ekle',
                onPressed: () {
                  _createNewSpreadsheetAndOpen();
                },
              ),
              QuillToolbarCustomButtonOptions(
                icon: const Icon(Icons.description, color: Colors.orangeAccent),
                tooltip: 'Not Referansı Ekle',
                onPressed: () {
                  _showNoteSelector();
                },
              ),
              QuillToolbarCustomButtonOptions(
                icon: const Icon(Icons.download, color: Colors.blue),
                tooltip: 'PNG Olarak Dışa Aktar',
                onPressed: _exportToPNG,
              ),
              QuillToolbarCustomButtonOptions(
                icon: const Icon(Icons.style, color: Colors.deepOrange),
                tooltip: 'Seçili Metni Flashcard Yap',
                onPressed: _createFlashcard,
              ),
              QuillToolbarCustomButtonOptions(
                icon: const Icon(Icons.history),
                tooltip: 'Geçmiş Sürümler',
                onPressed: () {
                  _showVersionHistory();
                },
              ),
            ],
          ),
        ),
        if (_isDrawMode)
          Container(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Text(
                  'Çizim Modu Aktif',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.save),
                  onPressed: _saveNote,
                  tooltip: 'Çizimleri Kaydet',
                ),
                IconButton(
                  icon: const Icon(Icons.clear_all),
                  onPressed: () {
                    ref.read(drawingProvider.notifier).clear();
                    _saveNote();
                  },
                  tooltip: 'Çizimleri Temizle',
                ),
              ],
            ),
          ),
        Expanded(
          child: RepaintBoundary(
            key: _exportKey,
            child: Container(
              margin: const EdgeInsets.symmetric(
                horizontal: 64.0,
                vertical: 24.0,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 48.0,
                vertical: 32.0,
              ),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: PaperBackground(
                style: _paperStyle,
                spacing: _paperSpacing,
                child: DragTarget<WorkspaceItem>(
                  onWillAcceptWithDetails: (details) {
                    final item = details.data;
                    return item.type == ItemType.spreadsheet || item.type == ItemType.pdf;
                  },
                  onAcceptWithDetails: (details) {
                    final item = details.data;
                    int offset = _controller.selection.extentOffset;
                    if (offset < 0) {
                      offset = _controller.document.length - 1;
                      if (offset < 0) offset = 0;
                    }
                    
                    if (item.type == ItemType.spreadsheet) {
                      _controller.document.insert(offset, SpreadsheetEmbeddable(item.id));
                    } else if (item.type == ItemType.pdf) {
                      _controller.document.insert(offset, PdfEmbeddable(item.id));
                    }
                    
                    _controller.updateSelection(
                      TextSelection.collapsed(offset: offset + 1),
                      ChangeSource.local,
                    );
                    _saveNote();
                  },
                  builder: (context, candidateData, rejectedData) {
                    return Stack(
                      children: [
                        Listener(
                      onPointerDown: _handlePointerDown,
                      child: QuillEditor(
                        controller: _controller,
                        focusNode: _editorFocusNode,
                        scrollController: _editorScrollController,
                        config: QuillEditorConfig(
                          placeholder: 'Notunuzu yazmaya başlayın...',
                          padding: const EdgeInsets.all(0),
                          embedBuilders: [
                            InlineTableEmbedBuilder(onSaveRequested: _saveNote),
                            ColumnEmbedBuilder(onSaveRequested: _saveNote),
                            PdfEmbedBuilder(onSaveRequested: _saveNote),
                            SpreadsheetEmbedBuilder(ref, onSaveRequested: _saveNote),
                            NoteEmbedBuilder(ref, onSaveRequested: _saveNote),
                            ImageEmbedBuilder(),
                          ],
                        ),
                      ),
                    ),
                    if (_isDrawMode ||
                        ref.watch(drawingProvider).strokes.isNotEmpty)
                      Positioned.fill(
                        child: IgnorePointer(
                          ignoring: !_isDrawMode,
                          child: DrawingCanvasOverlay(
                            onStrokeEnd: () {
                              _saveNote();
                            },
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
  ],
);
  }

  void _showVersionHistory() {
    final versions = ref
        .read(versionServiceProvider)
        .getVersions(widget.note.id);
    if (versions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Henüz kaydedilmiş bir geçmiş sürüm yok.'),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Geçmiş Sürümler'),
          content: SizedBox(
            width: double.maxFinite,
            height: 400,
            child: ListView.builder(
              itemCount: versions.length,
              itemBuilder: (context, index) {
                final v = versions[index];
                final timeStr = DateFormat(
                  'dd/MM/yyyy HH:mm:ss',
                ).format(v.timestamp);
                return ListTile(
                  title: Text(timeStr),
                  subtitle: Text('ID: ${v.id.substring(0, 8)}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.restore, color: Colors.blue),
                        tooltip: 'Bu Sürüme Dön',
                        onPressed: () {
                          Navigator.pop(context);
                          _restoreVersion(v.content);
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        tooltip: 'Sil',
                        onPressed: () {
                          ref
                              .read(versionServiceProvider)
                              .deleteVersion(widget.note.id, v.id);
                          Navigator.pop(context);
                          _showVersionHistory();
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Kapat'),
            ),
          ],
        );
      },
    );
  }

  void _restoreVersion(String content) {
    try {
      final parsed = jsonDecode(content);
      if (parsed is Map<String, dynamic> && parsed.containsKey('delta')) {
        _controller.document = Document.fromJson(parsed['delta']);
        setState(() {
          _paperStyle = PaperStyle.values.firstWhere(
            (e) => e.name == parsed['paperStyle'],
            orElse: () => PaperStyle.blank,
          );
        });
        ref.read(drawingProvider.notifier).clear();
        if (parsed['strokes'] != null) {
          final strokes = (parsed['strokes'] as List)
              .map((s) => StrokeModel.fromJson(s))
              .toList();
          for (var s in strokes) {
            ref.read(drawingProvider.notifier).addStroke(s);
          }
        }
      }
      _saveNote();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Eski sürüm başarıyla geri yüklendi.')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sürüm geri yüklenirken hata oluştu.')),
      );
    }
  }

  void _createNewSpreadsheetAndOpen() async {
    final newItem = await ref.read(workspaceProvider.notifier).addItem(
      'Yeni Tablo',
      ItemType.spreadsheet,
      parentId: widget.note.parentId,
    );
    
    _controller.document.insert(
      _controller.selection.extentOffset,
      SpreadsheetEmbeddable(newItem.id),
    );
    _controller.updateSelection(
      TextSelection.collapsed(
        offset: _controller.selection.extentOffset + 1,
      ),
      ChangeSource.local,
    );
    _saveNote();
    
    // Açık olan dosyayı harici sistem uygulaması ile aç
    FileOpener.openWorkspaceItem(newItem);
  }

  void _showNoteSelector() {
    // Kendi id'si hariç diğer notlar
    final notes = ref
        .read(workspaceProvider)
        .where((e) => e.type == ItemType.note && e.id != widget.note.id)
        .toList();

    if (notes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Referans verilecek başka bir not bulunamadı.'),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Referans Not Seç'),
          content: SizedBox(
            width: double.maxFinite,
            height: 300,
            child: ListView.builder(
              itemCount: notes.length,
              itemBuilder: (context, index) {
                final n = notes[index];
                return ListTile(
                  leading: const Icon(
                    Icons.description,
                    color: Colors.orangeAccent,
                  ),
                  title: Text(n.name),
                  onTap: () {
                    Navigator.pop(context);
                    _controller.document.insert(
                      _controller.selection.extentOffset,
                      NoteEmbeddable(n.id),
                    );
                    _controller.updateSelection(
                      TextSelection.collapsed(
                        offset: _controller.selection.extentOffset + 1,
                      ),
                      ChangeSource.local,
                    );
                    _saveNote();
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('İptal'),
            ),
          ],
        );
      },
    );
  }

  void _showTemplateSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Sayfa Şablonu', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: PaperStyle.values.map((style) {
                      final isSelected = _paperStyle == style;
                      return ChoiceChip(
                        label: Text(style.name.toUpperCase()),
                        selected: isSelected,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              _paperStyle = style;
                              _saveNote();
                            });
                            setModalState(() {});
                          }
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Text('Çizgi / Kare Aralığı', style: TextStyle(fontWeight: FontWeight.bold)),
                      const Spacer(),
                      Text('${_paperSpacing.toInt()} px', style: const TextStyle(color: Colors.grey)),
                    ],
                  ),
                  Slider(
                    value: _paperSpacing,
                    min: 10.0,
                    max: 100.0,
                    divisions: 90,
                    label: _paperSpacing.toInt().toString(),
                    onChanged: (value) {
                      setState(() {
                        _paperSpacing = value;
                        _saveNote();
                      });
                      setModalState(() {});
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

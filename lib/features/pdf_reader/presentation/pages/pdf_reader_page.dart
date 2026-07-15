import 'dart:ui' as ui;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:window_manager/window_manager.dart';
import 'dart:async';
import '../../../library/domain/models/pdf_document.dart' as model;
import '../../domain/models/stroke_model.dart';
import 'dart:convert';
import 'package:hive/hive.dart';
import '../widgets/drawing_canvas.dart';
import '../providers/drawing_provider.dart';
import 'focus_solver_page.dart';
import '../../../notes/domain/models/workspace_item.dart';
import '../../../notes/presentation/providers/note_provider.dart';

class PdfReaderPage extends ConsumerStatefulWidget {
  final model.PdfDocument document;

  const PdfReaderPage({super.key, required this.document});

  @override
  ConsumerState<PdfReaderPage> createState() => _PdfReaderPageState();
}

class _PdfReaderPageState extends ConsumerState<PdfReaderPage> with WindowListener {
  final PdfViewerController _pdfController = PdfViewerController();
  final GlobalKey _pdfViewerKey = GlobalKey();

  Timer? _globalTimer;
  int _globalSeconds = 0;
  bool _isGlobalTimerRunning = false;

  void _toggleGlobalTimer() {
    if (_isGlobalTimerRunning) {
      _globalTimer?.cancel();
    } else {
      _globalTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (mounted) {
          setState(() {
            _globalSeconds++;
          });
        }
      });
    }
    setState(() {
      _isGlobalTimerRunning = !_isGlobalTimerRunning;
    });
  }

  @override
  void initState() {
    super.initState();
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      windowManager.addListener(this);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadStrokes();
    });
  }

  void _loadStrokes() {
    final box = Hive.box<String>('pdf_strokes');
    final data = box.get(widget.document.id);
    if (data != null) {
      try {
        final List<dynamic> jsonList = jsonDecode(data);
        final strokes = jsonList.map((j) => StrokeModel.fromJson(j)).toList();
        for (var s in strokes) {
          ref.read(drawingProvider.notifier).addStroke(s);
        }
      } catch (e) {
        debugPrint('Failed to load strokes: $e');
      }
    }
  }

  Future<void> _saveStrokes() async {
    final state = ref.read(drawingProvider);
    if (state.strokes.isEmpty) {
      Hive.box<String>('pdf_strokes').delete(widget.document.id);
      return;
    }
    final jsonList = state.strokes.map((s) => s.toJson()).toList();
    await Hive.box<String>('pdf_strokes').put(widget.document.id, jsonEncode(jsonList));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Çizimler Kaydedildi!'), backgroundColor: Colors.green),
      );
    }
  }

  @override
  void dispose() {
    _globalTimer?.cancel();
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      windowManager.removeListener(this);
    }
    super.dispose();
  }

  @override
  void onWindowClose() async {
    bool isPreventClose = await windowManager.isPreventClose();
    if (isPreventClose) {
      final shouldClose = await _showExitWarningDialog();
      if (shouldClose) {
        await windowManager.destroy();
      }
    }
  }

  Future<bool> _showExitWarningDialog() async {
    final drawingState = ref.read(drawingProvider);
    if (drawingState.strokes.isEmpty) return true;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kaydedilmemiş Değişiklikler'),
        content: const Text('PDF üzerinde yaptığınız çizimler henüz kaydedilmedi. Çıkmak istediğinize emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Yine de Çık'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  final List<Color> _presetColors = [
    Colors.black, Colors.grey.shade700, Colors.red, Colors.pink,
    Colors.purple, Colors.deepPurple, Colors.indigo, Colors.blue,
    Colors.lightBlue, Colors.cyan, Colors.teal, Colors.green,
    Colors.lightGreen, Colors.lime, Colors.yellow.shade700, Colors.amber,
    Colors.orange, Colors.deepOrange, Colors.brown, Colors.white,
  ];

  String _formatTime(int seconds) {
    int m = seconds ~/ 60;
    int s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final drawingState = ref.watch(drawingProvider);

    return PopScope(
      canPop: drawingState.strokes.isEmpty,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _showExitWarningDialog();
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop(result);
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        body: SafeArea(
          child: Column(
            children: [
              _buildTopAppBar(context, drawingState),
              // Floating properties toolbar (iPad Style) right under top app bar
              if (drawingState.currentTool == DrawingTool.pen || 
                  drawingState.currentTool == DrawingTool.highlighter || 
                  drawingState.currentTool == DrawingTool.eraser)
                _buildiPadPropertiesBar(context, drawingState),
                
              Expanded(
                child: RepaintBoundary(
                  key: _pdfViewerKey,
                  child: Stack(
                    children: [
                      PdfViewer.file(
                        widget.document.filePath,
                        controller: _pdfController,
                        params: PdfViewerParams(
                          backgroundColor: Colors.grey.shade200,
                          viewerOverlayBuilder: (context, size, handleLinkTap) => [
                            DrawingCanvasOverlay(
                              pdfController: _pdfController,
                              documentId: widget.document.id,
                              onCropSelected: _captureAndSaveCrop,
                              onFocusSelected: _captureAndOpenFocusSolver,
                            ),

                            PdfViewerScrollThumb(
                              controller: _pdfController,
                              orientation: ScrollbarOrientation.right,
                              thumbSize: const Size(40, 25),
                              margin: 4,
                            ),
                          ],
                        ),
                      ),
                      // Render Interactive Timers
                      ...drawingState.timers.map((timer) {
                        return Positioned(
                          left: timer.position.dx,
                          top: timer.position.dy,
                          child: _TimerWidget(timer: timer),
                        );
                      }),

                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopAppBar(BuildContext context, DrawingState state) {
    final notifier = ref.read(drawingProvider.notifier);
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () async {
              await _saveStrokes();
              if (!context.mounted) return;
              
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).maybePop();
              } else {
                ref.read(activeItemProvider.notifier).setItem(null);
              }
            },
          ),
          const SizedBox(width: 8),
          const Text('PDF Görüntüleyici', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 16),
          FilledButton.icon(
            onPressed: () async {
              await _saveStrokes();
              if (context.mounted) {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).maybePop();
                } else {
                  ref.read(activeItemProvider.notifier).setItem(null);
                }
              }
            },
            icon: const Icon(Icons.save),
            label: const Text('Kaydet ve Kapat'),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(
              state.isStrokesVisible ? Icons.visibility : Icons.visibility_off,
              color: state.isStrokesVisible ? Colors.blue : Colors.grey,
            ),
            tooltip: 'Çizimleri Gizle/Göster',
            onPressed: () {
              notifier.toggleStrokesVisibility();
            },
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.grey.shade800,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: _toggleGlobalTimer,
                  child: Icon(
                    _isGlobalTimerRunning ? Icons.pause : Icons.play_arrow,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${(_globalSeconds ~/ 60).toString().padLeft(2, '0')}:${(_globalSeconds % 60).toString().padLeft(2, '0')}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed: () {
              ref.read(drawingProvider.notifier).clear();
            },
            icon: const Icon(Icons.clear_all),
            label: const Text('Temizle', style: TextStyle(color: Colors.red)),
          ),
          const Spacer(),
          // Tools
          _ToolIcon(
            icon: FontAwesomeIcons.arrowPointer,
            isSelected: state.currentTool == DrawingTool.pointer,
            onTap: () => notifier.setTool(DrawingTool.pointer),
            tooltip: 'Seçici',
            activeColor: Colors.grey.shade800,
          ),
          const SizedBox(width: 8),
          _ToolIcon(
            icon: FontAwesomeIcons.hand,
            isSelected: state.isStylusOnly,
            onTap: () => notifier.toggleStylusOnly(),
            tooltip: 'Sadece Kalem (Avuç İçi Reddi)',
            activeColor: Colors.teal,
          ),
          const SizedBox(width: 8),
          _ToolIcon(
            icon: FontAwesomeIcons.pen,
            isSelected: state.currentTool == DrawingTool.pen,
            onTap: () => notifier.setTool(DrawingTool.pen),
            tooltip: 'Kalem',
            activeColor: Colors.blueAccent,
          ),
          const SizedBox(width: 8),
          _ToolIcon(
            icon: FontAwesomeIcons.highlighter,
            isSelected: state.currentTool == DrawingTool.highlighter,
            onTap: () => notifier.setTool(DrawingTool.highlighter),
            tooltip: 'Fosforlu Kalem',
            activeColor: Colors.orangeAccent,
          ),
          const SizedBox(width: 8),
          _ToolIcon(
            icon: FontAwesomeIcons.eraser,
            isSelected: state.currentTool == DrawingTool.eraser,
            onTap: () => notifier.setTool(DrawingTool.eraser),
            tooltip: 'Silgi',
            activeColor: Colors.pinkAccent,
          ),
          const SizedBox(width: 8),
          _ToolIcon(
            icon: FontAwesomeIcons.cropSimple,
            isSelected: state.currentTool == DrawingTool.lasso,
            onTap: () => notifier.setTool(DrawingTool.lasso),
            tooltip: 'Soru Kes / Deftere Ekle',
            activeColor: Colors.indigoAccent,
          ),
          const SizedBox(width: 8),
          _ToolIcon(
            icon: FontAwesomeIcons.eyeLowVision,
            isSelected: state.currentTool == DrawingTool.focus,
            onTap: () => notifier.setTool(DrawingTool.focus),
            tooltip: 'Odak Modu (Focus)',
            activeColor: Colors.deepPurpleAccent,
          ),
          const SizedBox(width: 8),
          _ToolIcon(
            icon: FontAwesomeIcons.shapes,
            isSelected: state.currentTool == DrawingTool.shapes,
            onTap: () => notifier.setTool(DrawingTool.shapes),
            tooltip: 'Şekiller',
            activeColor: Colors.cyan,
          ),
          const SizedBox(width: 8),
          _ToolIcon(
            icon: FontAwesomeIcons.ruler,
            isSelected: state.currentTool == DrawingTool.ruler,
            onTap: () => notifier.setTool(DrawingTool.ruler),
            tooltip: 'Cetvel',
            activeColor: Colors.amber,
          ),
          const SizedBox(width: 8),
          _ToolIcon(
            icon: FontAwesomeIcons.stopwatch,
            isSelected: state.currentTool == DrawingTool.stamp,
            onTap: () => notifier.setTool(DrawingTool.stamp),
            tooltip: 'Sayaç Damgası',
            activeColor: Colors.green,
          ),
          const SizedBox(width: 8),
          _ToolIcon(
            icon: FontAwesomeIcons.faceSmile,
            isSelected: state.currentTool == DrawingTool.sticker,
            onTap: _showStickerPicker,
            tooltip: 'Sticker (Çıkartma)',
            activeColor: Colors.lightGreen,
          ),
          const SizedBox(width: 16),
          IconButton(
            icon: const Icon(Icons.undo),
            onPressed: state.strokes.isNotEmpty ? () => notifier.undo() : null,
            tooltip: 'Geri Al',
          ),
          IconButton(
            icon: const Icon(Icons.redo),
            onPressed: state.redoStack.isNotEmpty ? () => notifier.redo() : null,
            tooltip: 'İleri Al',
          ),
        ],
      ),
    );
  }


  void _showStickerPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        final emojis = ['A', 'B', 'C', 'D', 'E', '✅', '❌', '➖', '⭐', '❓', '❗', '💡', '👍', '👎', '🔥', '📌', '❤️', '👀', '🧠', '✍️', '💯'];
        return Container(
          padding: const EdgeInsets.all(16),
          height: 300,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Sticker Seç', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: emojis.length,
                  itemBuilder: (context, index) {
                    final emoji = emojis[index];
                    return InkWell(
                      onTap: () {
                        ref.read(drawingProvider.notifier).setSticker(emoji);
                        Navigator.pop(context);
                      },
                      borderRadius: BorderRadius.circular(24),
                      child: Center(
                        child: Text(emoji, style: const TextStyle(fontSize: 32)),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildiPadPropertiesBar(BuildContext context, DrawingState state) {
    final notifier = ref.read(drawingProvider.notifier);
    
    final bool isEraser = state.currentTool == DrawingTool.eraser;
    final List<double> thicknessOptions = isEraser 
        ? [5.0, 10.0, 15.0, 20.0, 30.0] 
        : [1.0, 3.0, 5.0, 8.0, 12.0];
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('Kalınlık: ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          const SizedBox(width: 8),
          ...thicknessOptions.map((size) {
            final double innerCircleSize = (size * 2).clamp(4.0, 24.0);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: GestureDetector(
                onTap: () => notifier.setStrokeWidth(size),
                child: Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: state.currentStrokeWidth == size 
                        ? Border.all(color: Colors.blueAccent, width: 2)
                        : Border.all(color: Colors.transparent),
                  ),
                  child: Container(
                    width: innerCircleSize,
                    height: innerCircleSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: state.currentStrokeWidth == size 
                          ? (isEraser ? Colors.grey.shade500 : state.currentColor)
                          : Colors.grey.shade400,
                    ),
                  ),
                ),
              ),
            );
          }),
          if (!isEraser) ...[
            const SizedBox(width: 32),
            const Text('Renkler: ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            const SizedBox(width: 8),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _presetColors.map((color) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: _ColorCircle(
                        color: color,
                        isSelected: state.currentColor == color,
                        onTap: () => notifier.setColor(color),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _captureAndOpenFocusSolver(Rect cropRect) async {
    if (cropRect.width < 10 || cropRect.height < 10) return;
    try {
      final boundary = _pdfViewerKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      
      final ui.Image fullImage = await boundary.toImage(pixelRatio: 2.0);
      
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      
      final scaledRect = Rect.fromLTRB(
        cropRect.left * 2.0, 
        cropRect.top * 2.0, 
        cropRect.right * 2.0, 
        cropRect.bottom * 2.0
      );
      
      canvas.drawImageRect(
        fullImage, 
        scaledRect, 
        Rect.fromLTWH(0, 0, scaledRect.width, scaledRect.height), 
        Paint()
      );
      
      final picture = recorder.endRecording();
      final croppedUiImage = await picture.toImage(scaledRect.width.toInt(), scaledRect.height.toInt());
      final byteData = await croppedUiImage.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData!.buffer.asUint8List();
      
      final appDir = await getApplicationDocumentsDirectory();
      final focusDir = Directory('${appDir.path}/FocusCrops');
      if (!await focusDir.exists()) {
        await focusDir.create();
      }
      
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final file = File('${focusDir.path}/focus_$timestamp.png');
      await file.writeAsBytes(pngBytes);
      
      if (mounted) {
        ref.read(drawingProvider.notifier).createFocusSpace(cropRect, file.path);
        
        // Navigate to FocusSolverPage
        // We need to import focus_solver_page.dart at the top.
        // I will do the import in a separate replace chunk.
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => FocusSolverPage(),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error capturing focus area: $e');
    }
  }

  Future<void> _captureAndSaveCrop(Rect cropRect, List<Offset> points) async {
    if (cropRect.width < 10 || cropRect.height < 10) return;
    try {
      final boundary = _pdfViewerKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      
      final ui.Image fullImage = await boundary.toImage(pixelRatio: 2.0);
      
      // Crop image
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      
      // Adjust cropRect for pixelRatio
      final scaledRect = Rect.fromLTRB(
        cropRect.left * 2.0, 
        cropRect.top * 2.0, 
        cropRect.right * 2.0, 
        cropRect.bottom * 2.0
      );
      
      // Apply lasso clipping mask
      if (points.isNotEmpty) {
        final path = Path();
        path.moveTo((points.first.dx - cropRect.left) * 2.0, (points.first.dy - cropRect.top) * 2.0);
        for (int i = 1; i < points.length; i++) {
          path.lineTo((points[i].dx - cropRect.left) * 2.0, (points[i].dy - cropRect.top) * 2.0);
        }
        path.close();
        canvas.clipPath(path);
      }
      
      canvas.drawImageRect(
        fullImage, 
        scaledRect, 
        Rect.fromLTWH(0, 0, scaledRect.width, scaledRect.height), 
        Paint()
      );
      
      final picture = recorder.endRecording();
      final croppedUiImage = await picture.toImage(scaledRect.width.toInt(), scaledRect.height.toInt());
      final byteData = await croppedUiImage.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData!.buffer.asUint8List();
      
      // Save to directory
      final appDir = await getApplicationDocumentsDirectory();
      final notebookDir = Directory('${appDir.path}/Notebooks');
      if (!await notebookDir.exists()) {
        await notebookDir.create();
      }
      
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final file = File('${notebookDir.path}/crop_$timestamp.png');
      await file.writeAsBytes(pngBytes);
      
      if (mounted) {
        ref.read(imageClipboardProvider.notifier).setPath(file.path);
        
        final activeItem = ref.read(activeItemProvider);
        if (activeItem != null && (activeItem.type == ItemType.note || activeItem.type == ItemType.canvas)) {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Soru başarıyla eklendi.'), backgroundColor: Colors.green),
            );
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Panoya kopyalandı!'), 
              backgroundColor: Colors.green,
              action: SnackBarAction(
                label: 'Yanlış Defterine Ekle',
                textColor: Colors.white,
                onPressed: () async {
                  final items = ref.read(workspaceProvider);
                  WorkspaceItem? mistakesCanvas;
                  for (final item in items) {
                    if (item.name == 'Yanlışlarım' && item.type == ItemType.canvas) {
                      mistakesCanvas = item;
                      break;
                    }
                  }

                  if (mistakesCanvas == null) {
                    mistakesCanvas = await ref.read(workspaceProvider.notifier).addItem('Yanlışlarım', ItemType.canvas);
                  }

                  final canvas = mistakesCanvas!;

                  List<dynamic> nodes = [];
                  List<dynamic> strokes = [];
                  if (canvas.content != null && canvas.content!.isNotEmpty) {
                    try {
                      final data = jsonDecode(canvas.content!);
                      nodes = data['nodes'] ?? [];
                      strokes = data['strokes'] ?? [];
                    } catch (_) {}
                  }

                  nodes.add({
                    'id': DateTime.now().millisecondsSinceEpoch.toString(),
                    'type': 'image',
                    'filePath': file.path,
                    'x': 50.0 + (nodes.length * 20),
                    'y': 50.0 + (nodes.length * 20),
                    'width': 400.0,
                    'height': 400.0,
                  });

                  final newContent = jsonEncode({
                    'nodes': nodes,
                    'strokes': strokes,
                  });

                  await ref.read(workspaceProvider.notifier).updateItemContent(canvas.id, newContent);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Yanlış Defterine eklendi!'), backgroundColor: Colors.blue),
                    );
                  }
                },
              ),
            ),
          );
        }
      }
      
      // Switch back to pointer after clipping
      ref.read(drawingProvider.notifier).setTool(DrawingTool.pointer);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Kırpma hatası: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
}

class _TimerWidget extends ConsumerStatefulWidget {
  final TimerModel timer;
  const _TimerWidget({required this.timer});
  
  @override
  _TimerWidgetState createState() => _TimerWidgetState();
}

class _TimerWidgetState extends ConsumerState<_TimerWidget> {
  Timer? _ticker;
  late int seconds;
  late bool isRunning;
  
  @override
  void initState() {
    super.initState();
    seconds = widget.timer.seconds;
    isRunning = widget.timer.isRunning;
    if (isRunning) _startTicker();
  }
  
  void _startTicker() {
    _ticker = Timer.periodic(const Duration(seconds: 1), (t) {
      if (mounted) setState(() => seconds++);
    });
  }
  
  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
  
  void _toggle() {
    setState(() {
      isRunning = !isRunning;
      if (isRunning) {
        _startTicker();
      } else {
        _ticker?.cancel();
      }
    });
    ref.read(drawingProvider.notifier).updateTimer(widget.timer.id, seconds, isRunning);
  }
  
  @override
  Widget build(BuildContext context) {
    int m = seconds ~/ 60;
    int s = seconds % 60;
    String timeStr = '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    
    return GestureDetector(
      onTap: _toggle,
      onLongPress: () {
        ref.read(drawingProvider.notifier).removeTimer(widget.timer.id);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isRunning ? Colors.redAccent.withValues(alpha: 0.9) : Colors.black87,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            if (isRunning)
              BoxShadow(color: Colors.redAccent.withValues(alpha: 0.4), blurRadius: 8, spreadRadius: 2)
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(isRunning ? Icons.pause : Icons.play_arrow, color: Colors.white, size: 16),
            const SizedBox(width: 6),
            Text(timeStr, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1.2)),
          ],
        ),
      ),
    );
  }
}

class _ToolIcon extends StatelessWidget {
  final dynamic icon;
  final bool isSelected;
  final VoidCallback onTap;
  final String tooltip;
  final Color? activeColor;

  const _ToolIcon({
    required this.icon,
    required this.isSelected,
    required this.onTap,
    required this.tooltip,
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    final color = activeColor ?? Theme.of(context).primaryColor;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutBack,
      decoration: BoxDecoration(
        color: isSelected ? color.withValues(alpha: 0.15) : Colors.transparent,
        borderRadius: BorderRadius.circular(24),
      ),
      child: AnimatedScale(
        scale: isSelected ? 1.15 : 1.0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutBack,
        child: IconButton(
          icon: FaIcon(icon, size: 18),
          color: isSelected ? color : color.withValues(alpha: 0.75),
          onPressed: onTap,
          tooltip: tooltip,
        ),
      ),
    );
  }
}

class _ColorCircle extends StatelessWidget {
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _ColorCircle({
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        width: isSelected ? 28 : 24,
        height: isSelected ? 28 : 24,
        margin: EdgeInsets.symmetric(horizontal: isSelected ? 2 : 0),
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: color.withValues(alpha: 0.5),
                blurRadius: 6,
                spreadRadius: 2,
              )
          ],
          border: Border.all(
            color: isSelected ? Colors.white : Colors.grey.shade300,
            width: isSelected ? 3 : 1,
          ),
        ),
      ),
    );
  }
}

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:screen_capturer/screen_capturer.dart';
import 'package:path_provider/path_provider.dart';
import '../widgets/crop_overlay.dart';
import 'dart:io';
import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter_highlighter/flutter_highlighter.dart';
import 'package:flutter_highlighter/themes/github.dart';
import 'package:any_link_preview/any_link_preview.dart';
import '../../../notes/domain/models/workspace_item.dart';
import '../../../pdf_reader/presentation/pages/pdf_reader_page.dart';
import '../../../../core/utils/file_opener.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../notes/presentation/providers/note_provider.dart';

class CanvasEditorPage extends ConsumerStatefulWidget {
  final WorkspaceItem note;
  const CanvasEditorPage({super.key, required this.note});

  @override
  ConsumerState<CanvasEditorPage> createState() => _CanvasEditorPageState();
}

class _CanvasEditorPageState extends ConsumerState<CanvasEditorPage> {
  final GlobalKey _exportKey = GlobalKey();
  final TransformationController _transformationController =
      TransformationController();
  List<dynamic> nodes = [];
  bool _isDrawingMode = false;
  List<Stroke> _strokes = [];
  List<Stroke> _laserStrokes = [];
  Timer? _laserTimer;
  Stroke? _currentStroke;
  Timer? _shapeSnapTimer;
  bool _isSnapped = false;

  DrawingTool _currentTool = DrawingTool.pen;
  Color _drawingColor = Colors.blue;
  double _strokeWidth = 4.0;

  void _startLaserTimer() {
    if (_laserTimer?.isActive ?? false) return;
    _laserTimer = Timer.periodic(const Duration(milliseconds: 30), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final now = DateTime.now();
      bool changed = false;

      _laserStrokes.removeWhere((stroke) {
        if (now.difference(stroke.createdAt).inMilliseconds > 1500) {
          changed = true;
          return true;
        }
        return false;
      });

      if (_laserStrokes.isEmpty &&
          (_currentStroke == null ||
              _currentStroke!.tool != DrawingTool.laser)) {
        timer.cancel();
      }

      setState(() {});
    });
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _laserTimer?.cancel();
    _shapeSnapTimer?.cancel();
    super.dispose();
  }

  (DrawingTool, List<PointVector>)? _detectShapeCanvas(List<PointVector> stroke) {
    if (stroke.length <= 5) return null;
    final start = stroke.first;
    final end = stroke.last;
    final dx = start.dx - end.dx;
    final dy = start.dy - end.dy;
    final dist = math.sqrt(dx * dx + dy * dy);

    double minX = start.dx, maxX = start.dx, minY = start.dy, maxY = start.dy;
    for (var p in stroke) {
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }

    final width = maxX - minX;
    final height = maxY - minY;

    if (dist < 40) {
      if ((width / height > 0.8 && width / height < 1.2)) {
        return (DrawingTool.circle, [PointVector(minX, minY), PointVector(maxX, maxY)]);
      } else {
        return (DrawingTool.rectangle, [PointVector(minX, minY), PointVector(maxX, maxY)]);
      }
    } else {
      return (DrawingTool.line, [start, end]);
    }
  }

  @override
  void didUpdateWidget(CanvasEditorPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.note.content != oldWidget.note.content ||
        widget.note.id != oldWidget.note.id) {
      _loadData();
    }
  }

  void _loadData() {
    if (widget.note.content != null && widget.note.content!.isNotEmpty) {
      try {
        final data = jsonDecode(widget.note.content!);
        nodes = data['nodes'] ?? [];
        if (data['strokes'] != null) {
          _strokes = (data['strokes'] as List)
              .map((e) => Stroke.fromJson(e))
              .toList();
        } else {
          _strokes = [];
        }
      } catch (e) {
        debugPrint('Canvas verisi yüklenemedi: $e');
      }
    }
  }

  void _saveData() {
    final data = {
      'nodes': nodes,
      'strokes': _strokes.map((e) => e.toJson()).toList(),
    };
    final jsonStr = jsonEncode(data);
    ref
        .read(workspaceProvider.notifier)
        .updateItemContent(widget.note.id, jsonStr);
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

  Widget _buildDrawingToolbar() {
    if (!_isDrawingMode) return const SizedBox.shrink();
    return Positioned(
      top: 16,
      left: 0,
      right: 0,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              const BoxShadow(
                color: Colors.black26,
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildToolButton(Icons.edit, DrawingTool.pen, 'Kalem'),
              _buildToolButton(
                Icons.highlight,
                DrawingTool.highlighter,
                'Fosforlu Kalem',
              ),
              _buildToolButton(
                Icons.flashlight_on,
                DrawingTool.laser,
                'Lazer İşaretleyici',
              ),
              _buildToolButton(
                Icons.horizontal_rule,
                DrawingTool.line,
                'Çizgi',
              ),
              _buildToolButton(
                Icons.crop_square,
                DrawingTool.rectangle,
                'Kare / Dikdörtgen',
              ),
              _buildToolButton(
                Icons.circle_outlined,
                DrawingTool.circle,
                'Daire / Elips',
              ),
              _buildToolButton(
                Icons.change_history,
                DrawingTool.triangle,
                'Üçgen',
              ),
              _buildToolButton(
                Icons.cleaning_services,
                DrawingTool.eraser,
                'Silgi',
              ),
              const SizedBox(width: 16),
              IconButton(
                icon: const Icon(Icons.download, color: Colors.blue),
                tooltip: 'PNG Olarak Dışa Aktar',
                onPressed: _exportToPNG,
              ),
              const SizedBox(width: 16),
              _buildColorButton(Colors.black),
              _buildColorButton(Colors.red),
              _buildColorButton(Colors.blue),
              _buildColorButton(Colors.green),
              _buildColorButton(Colors.yellow),
              const SizedBox(width: 16),
              DropdownButton<double>(
                value: _strokeWidth,
                underline: const SizedBox(),
                items: [2.0, 4.0, 8.0, 16.0]
                    .map(
                      (w) => DropdownMenuItem(
                        value: w,
                        child: Text('${w.toInt()}px'),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _strokeWidth = v!),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToolButton(IconData icon, DrawingTool tool, String tooltip) {
    final isSelected = _currentTool == tool;
    return IconButton(
      icon: Icon(
        icon,
        color: isSelected ? Theme.of(context).colorScheme.primary : null,
      ),
      tooltip: tooltip,
      onPressed: () => setState(() => _currentTool = tool),
    );
  }

  Widget _buildColorButton(Color color) {
    final isSelected = _drawingColor == color;
    return GestureDetector(
      onTap: () => setState(() => _drawingColor = color),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? Colors.grey : Colors.transparent,
            width: 2,
          ),
          boxShadow: [
            if (isSelected)
              const BoxShadow(color: Colors.black45, blurRadius: 4),
          ],
        ),
      ),
    );
  }

  void _addTextNode(Offset localPosition) {
    setState(() {
      nodes.add({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'type': 'text',
        'content': 'Yeni Not',
        'x': localPosition.dx,
        'y': localPosition.dy,
        'width': 200.0,
        'height': 100.0,
      });
      _saveData();
    });
  }

  void _addImageNode(Offset localPosition, String filePath) {
    setState(() {
      nodes.add({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'type': 'image',
        'filePath': filePath,
        'x': localPosition.dx,
        'y': localPosition.dy,
        'width': 300.0,
        'height': 300.0,
      });
      _saveData();
    });
  }

  void _addChecklistNode(Offset localPosition) {
    setState(() {
      nodes.add({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'type': 'checklist',
        'items': [
          {'text': 'Görev 1', 'isDone': false},
        ],
        'x': localPosition.dx,
        'y': localPosition.dy,
        'width': 250.0,
        'height': 150.0,
      });
      _saveData();
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(imageClipboardProvider, (previous, next) {
      if (next != null && previous != next) {
        final activeItem = ref.read(activeItemProvider);
        if (activeItem?.id == widget.note.id) {
          _addImageNode(const Offset(300, 300), next);
        }
      }
    });

    return Scaffold(
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'draw_mode',
            onPressed: () {
              setState(() {
                _isDrawingMode = !_isDrawingMode;
              });
            },
            backgroundColor: _isDrawingMode ? Colors.blue : null,
            child: const Icon(Icons.edit),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            heroTag: 'add_crop_node',
            onPressed: () async {
              final tempDir = await getTemporaryDirectory();
              final screenshotPath =
                  '${tempDir.path}/screenshot_full_${DateTime.now().millisecondsSinceEpoch}.png';

              await ScreenCapturer.instance.capture(
                mode: CaptureMode.screen,
                imagePath: screenshotPath,
                silent: true,
              );

              if (!mounted) return;

              if (File(screenshotPath).existsSync()) {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        CropOverlay(screenshotFile: File(screenshotPath)),
                  ),
                );

                if (result != null && result is String) {
                  final RenderBox renderBox =
                      context.findRenderObject() as RenderBox;
                  final center = renderBox.size.center(Offset.zero);
                  final transform = _transformationController.value.clone();
                  transform.invert();
                  final localPos = MatrixUtils.transformPoint(
                    transform,
                    center,
                  );
                  _addImageNode(localPos, result);
                }
              }
            },
            child: const Icon(Icons.content_cut),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            heroTag: 'add_code_node',
            onPressed: () {
              setState(() {
                nodes.add({
                  'id': DateTime.now().millisecondsSinceEpoch.toString(),
                  'type': 'code',
                  'x': 300.0,
                  'y': 300.0,
                  'width': 300.0,
                  'height': 200.0,
                  'content': 'void main() {\n  print("Hello World");\n}',
                  'language': 'dart',
                });
                _saveData();
              });
            },
            child: const Icon(Icons.code),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            heroTag: 'add_link_node',
            onPressed: () {
              setState(() {
                nodes.add({
                  'id': DateTime.now().millisecondsSinceEpoch.toString(),
                  'type': 'link',
                  'x': 350.0,
                  'y': 350.0,
                  'width': 300.0,
                  'height': 150.0,
                  'content': 'https://flutter.dev',
                });
                _saveData();
              });
            },
            child: const Icon(Icons.link),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            heroTag: 'add_table_node',
            onPressed: () {
              setState(() {
                nodes.add({
                  'id': DateTime.now().millisecondsSinceEpoch.toString(),
                  'type': 'table',
                  'x': 400.0,
                  'y': 400.0,
                  'width': 400.0,
                  'height': 300.0,
                  'content': '[]',
                });
                _saveData();
              });
            },
            child: const FaIcon(FontAwesomeIcons.fileExcel),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            heroTag: 'add_checklist_node',
            onPressed: () => _addChecklistNode(const Offset(400, 300)),
            child: const Icon(Icons.checklist),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            heroTag: 'add_text_node',
            onPressed: () => _addTextNode(const Offset(300, 300)),
            child: const Icon(Icons.text_fields),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            heroTag: 'add_image_node',
            onPressed: () async {
              final result = await FilePicker.pickFiles(type: FileType.image);
              if (result != null && result.files.single.path != null) {
                _addImageNode(
                  const Offset(500, 300),
                  result.files.single.path!,
                );
              }
            },
            child: const Icon(Icons.image),
          ),
        ],
      ),
      body: DropTarget(
        onDragDone: (detail) {
          final RenderBox renderBox = context.findRenderObject() as RenderBox;
          final offset = renderBox.globalToLocal(detail.localPosition);
          final transform = _transformationController.value.clone();
          transform.invert();
          final localPos = MatrixUtils.transformPoint(transform, offset);

          for (final file in detail.files) {
            _addImageNode(localPos, file.path);
          }
        },
        child: GestureDetector(
          onDoubleTapDown: _isDrawingMode
              ? null
              : (details) {
                  final RenderBox renderBox =
                      context.findRenderObject() as RenderBox;
                  final offset = renderBox.globalToLocal(
                    details.globalPosition,
                  );
                  final transform = _transformationController.value.clone();
                  transform.invert();
                  final localPos = MatrixUtils.transformPoint(
                    transform,
                    offset,
                  );
                  _addTextNode(localPos);
                },
          child: Stack(
            children: [
              RepaintBoundary(
                key: _exportKey,
                child: InteractiveViewer(
                  transformationController: _transformationController,
                  constrained: false,
                  minScale: 0.1,
                  maxScale: 5.0,
                  boundaryMargin: const EdgeInsets.all(double.infinity),
                  panEnabled: !_isDrawingMode,
                  child: Container(
                    width: 10000,
                    height: 10000,
                    color: Theme.of(context).colorScheme.surface,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // 2. Nodes Layer
                        IgnorePointer(
                          ignoring: _isDrawingMode,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: nodes.map((n) => _buildNode(n)).toList(),
                          ),
                        ),
                        // 3. Drawing Layer (On top of everything)
                        Positioned.fill(
                          child: IgnorePointer(
                            ignoring: !_isDrawingMode,
                            child: GestureDetector(
                              behavior: HitTestBehavior.translucent,
                              onPanStart: _isDrawingMode
                                  ? (details) {
                                      if (_currentTool == DrawingTool.eraser)
                                        return;
                                      if (_currentTool == DrawingTool.laser) {
                                        _startLaserTimer();
                                      }
                                      _shapeSnapTimer?.cancel();
                                      _isSnapped = false;
                                      setState(() {
                                        _currentStroke = Stroke(
                                          points: [
                                            PointVector(
                                              details.localPosition.dx,
                                              details.localPosition.dy,
                                            ),
                                          ],
                                          color:
                                              _currentTool ==
                                                  DrawingTool.highlighter
                                              ? _drawingColor.withOpacity(0.4)
                                              : (_currentTool ==
                                                        DrawingTool.laser
                                                    ? Colors.redAccent
                                                    : _drawingColor),
                                          size:
                                              _currentTool ==
                                                  DrawingTool.highlighter
                                              ? 16.0
                                              : (_currentTool ==
                                                        DrawingTool.laser
                                                    ? 4.0
                                                    : _strokeWidth),
                                          tool: _currentTool,
                                        );
                                      });
                                    }
                                  : null,
                              onPanUpdate: _isDrawingMode
                                  ? (details) {
                                      if (_currentTool == DrawingTool.eraser) {
                                        final touch = details.localPosition;
                                        setState(() {
                                          _strokes.removeWhere((s) {
                                            if (s.points.isEmpty) return false;
                                            if (s.tool == DrawingTool.pen ||
                                                s.tool ==
                                                    DrawingTool.highlighter) {
                                              return s.points.any(
                                                (p) =>
                                                    (p.dx - touch.dx).abs() <
                                                        20 &&
                                                    (p.dy - touch.dy).abs() <
                                                        20,
                                              );
                                            } else {
                                              final p1 = s.points.first;
                                              final p2 = s.points.last;
                                              final minX =
                                                  math.min(p1.dx, p2.dx) - 20;
                                              final maxX =
                                                  math.max(p1.dx, p2.dx) + 20;
                                              final minY =
                                                  math.min(p1.dy, p2.dy) - 20;
                                              final maxY =
                                                  math.max(p1.dy, p2.dy) + 20;
                                              return touch.dx >= minX &&
                                                  touch.dx <= maxX &&
                                                  touch.dy >= minY &&
                                                  touch.dy <= maxY;
                                            }
                                          });
                                        });
                                      } else if (_currentStroke != null) {
                                        if (_isSnapped) return;
                                        setState(() {
                                          if (_currentTool == DrawingTool.pen ||
                                              _currentTool ==
                                                  DrawingTool.highlighter ||
                                              _currentTool ==
                                                  DrawingTool.laser) {
                                            _currentStroke!.points.add(
                                              PointVector(
                                                details.localPosition.dx,
                                                details.localPosition.dy,
                                              ),
                                            );
                                          } else {
                                            if (_currentStroke!.points.length ==
                                                1) {
                                              _currentStroke!.points.add(
                                                PointVector(
                                                  details.localPosition.dx,
                                                  details.localPosition.dy,
                                                ),
                                              );
                                            } else {
                                              _currentStroke!.points[1] =
                                                  PointVector(
                                                    details.localPosition.dx,
                                                    details.localPosition.dy,
                                                  );
                                            }
                                          }
                                        });
                                        if (_currentTool == DrawingTool.pen) {
                                          _shapeSnapTimer?.cancel();
                                          _shapeSnapTimer = Timer(const Duration(milliseconds: 600), () {
                                            if (_currentStroke != null && _currentStroke!.points.length > 5) {
                                              final shapeData = _detectShapeCanvas(_currentStroke!.points);
                                              if (shapeData != null) {
                                                setState(() {
                                                  _currentStroke = Stroke(
                                                    points: shapeData.$2,
                                                    color: _currentStroke!.color,
                                                    size: _currentStroke!.size,
                                                    tool: shapeData.$1,
                                                  );
                                                  _isSnapped = true;
                                                });
                                              }
                                            }
                                          });
                                        }
                                      }
                                    }
                                  : null,
                              onPanEnd: _isDrawingMode
                                  ? (details) {
                                      _shapeSnapTimer?.cancel();
                                      if (_currentTool == DrawingTool.eraser) {
                                        _saveData();
                                      } else if (_currentStroke != null) {
                                        setState(() {
                                          if (_currentStroke!.tool ==
                                              DrawingTool.laser) {
                                            _laserStrokes.add(_currentStroke!);
                                          } else {
                                            _strokes.add(_currentStroke!);
                                            _saveData();
                                          }
                                          _currentStroke = null;
                                        });
                                      }
                                    }
                                  : null,
                              child: CustomPaint(
                                painter: _StrokesPainter(
                                  strokes: _strokes,
                                  laserStrokes: _laserStrokes,
                                  currentStroke: _currentStroke,
                                ),
                                size: Size.infinite,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _buildDrawingToolbar(),
            ],
          ),
        ),
      ),
    );
  }

  Color _parseColor(String hexString) {
    try {
      final hexCode = hexString.replaceAll('#', '');
      return Color(int.parse('FF$hexCode', radix: 16));
    } catch (e) {
      return Colors.yellow.shade100;
    }
  }

  Widget _buildNode(Map<String, dynamic> node) {
    return Positioned(
      left: node['x'],
      top: node['y'],
      width: node['width'],
      height: node['height'],
      child: GestureDetector(
        onDoubleTapDown:
            (
              _,
            ) {}, // Block background double tap instantly without delaying onTap
        onPanUpdate: (node['isLocked'] == true)
            ? null
            : (details) {
                setState(() {
                  node['x'] += details.delta.dx;
                  node['y'] += details.delta.dy;
                });
              },
        onPanEnd: (node['isLocked'] == true) ? null : (details) => _saveData(),
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                color:
                    node['backgroundColor'] != null &&
                        node['backgroundColor'] != 'transparent'
                    ? _parseColor(node['backgroundColor'])
                    : Colors.transparent,
                border: Border.all(color: Colors.grey.withOpacity(0.3)),
                borderRadius: BorderRadius.circular(24),
                boxShadow:
                    node['backgroundColor'] != null &&
                        node['backgroundColor'] != 'transparent'
                    ? const [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 4,
                          offset: Offset(2, 2),
                        ),
                      ]
                    : null,
              ),
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 24,
                          child: Icon(
                            Icons.drag_handle,
                            size: 20,
                            color: (node['isLocked'] == true)
                                ? Colors.grey.shade300
                                : Colors.grey,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          node['isLocked'] == true
                              ? Icons.lock
                              : Icons.lock_open,
                          size: 16,
                          color: Colors.blueGrey,
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () {
                          setState(() {
                            node['isLocked'] = !(node['isLocked'] == true);
                            _saveData();
                          });
                        },
                      ),
                      PopupMenuButton<String>(
                        icon: const Icon(
                          Icons.format_color_fill,
                          size: 16,
                          color: Colors.blueGrey,
                        ),
                        padding: EdgeInsets.zero,
                        tooltip: 'Arka Plan Rengi',
                        onSelected: (colorHex) {
                          setState(() {
                            node['backgroundColor'] = colorHex;
                            _saveData();
                          });
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'transparent',
                            child: Text(
                              'Şeffaf',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                          const PopupMenuItem(
                            value: '#FFF9C4',
                            child: Text('Sarı', style: TextStyle(fontSize: 13)),
                          ),
                          const PopupMenuItem(
                            value: '#C8E6C9',
                            child: Text(
                              'Yeşil',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                          const PopupMenuItem(
                            value: '#B2EBF2',
                            child: Text('Mavi', style: TextStyle(fontSize: 13)),
                          ),
                          const PopupMenuItem(
                            value: '#E1BEE7',
                            child: Text('Mor', style: TextStyle(fontSize: 13)),
                          ),
                          const PopupMenuItem(
                            value: '#F5F5F5',
                            child: Text('Gri', style: TextStyle(fontSize: 13)),
                          ),
                        ],
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(
                          Icons.close,
                          size: 20,
                          color: Colors.red,
                        ),
                        tooltip: 'Kapat / Sil',
                        onPressed: () {
                          setState(() {
                            nodes.removeWhere((n) => n['id'] == node['id']);
                            _saveData();
                          });
                        },
                      ),
                    ],
                  ),
                  if (node['type'] == 'text')
                    Expanded(
                      child: TextField(
                        controller: TextEditingController(text: node['content'])
                          ..selection = TextSelection.collapsed(
                            offset: node['content'].toString().length,
                          ),
                        maxLines: null,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                        ),
                        style: const TextStyle(color: Colors.black87),
                        onChanged: (val) {
                          node['content'] = val;
                          _saveData();
                        },
                      ),
                    ),
                  if (node['type'] == 'image')
                    Expanded(
                      child: (node['filePath'] as String).startsWith('http')
                          ? Image.network(
                              node['filePath'],
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Center(
                                    child: Icon(
                                      Icons.broken_image,
                                      size: 50,
                                      color: Colors.grey,
                                    ),
                                  ),
                            )
                          : Image.file(
                              File(node['filePath']),
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Center(
                                    child: Icon(
                                      Icons.broken_image,
                                      size: 50,
                                      color: Colors.grey,
                                    ),
                                  ),
                            ),
                    ),
                  if (node['type'] == 'checklist')
                    Expanded(
                      child: Column(
                        children: [
                          ...List.generate((node['items'] as List).length, (
                            index,
                          ) {
                            final item = node['items'][index];
                            return Row(
                              children: [
                                Checkbox(
                                  value: item['isDone'],
                                  onChanged: (val) {
                                    setState(() {
                                      item['isDone'] = val;
                                      _saveData();
                                    });
                                  },
                                ),
                                Expanded(
                                  child: TextField(
                                    controller:
                                        TextEditingController(
                                            text: item['text'],
                                          )
                                          ..selection = TextSelection.collapsed(
                                            offset: item['text']
                                                .toString()
                                                .length,
                                          ),
                                    decoration: const InputDecoration(
                                      border: InputBorder.none,
                                      isDense: true,
                                    ),
                                    onChanged: (val) {
                                      item['text'] = val;
                                      _saveData();
                                    },
                                  ),
                                ),
                              ],
                            );
                          }),
                          TextButton.icon(
                            onPressed: () {
                              setState(() {
                                (node['items'] as List).add({
                                  'text': 'Yeni Görev',
                                  'isDone': false,
                                });
                                _saveData();
                              });
                            },
                            icon: const Icon(Icons.add),
                            label: const Text('Ekle'),
                          ),
                        ],
                      ),
                    ),
                  if (node['type'] == 'code')
                    Expanded(
                      child: Column(
                        children: [
                          TextField(
                            controller:
                                TextEditingController(text: node['language'])
                                  ..selection = TextSelection.collapsed(
                                    offset: node['language'].toString().length,
                                  ),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                              hintText: 'Dil (örn: dart)',
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                            onChanged: (val) {
                              node['language'] = val;
                              _saveData();
                            },
                          ),
                          Expanded(
                            child: Stack(
                              children: [
                                SizedBox.expand(
                                  child: HighlightView(
                                    node['content'] ?? '',
                                    language: node['language'] ?? 'dart',
                                    theme: githubTheme,
                                    padding: const EdgeInsets.all(8),
                                    textStyle: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                TextField(
                                  controller:
                                      TextEditingController(
                                          text: node['content'],
                                        )
                                        ..selection = TextSelection.collapsed(
                                          offset: node['content']
                                              .toString()
                                              .length,
                                        ),
                                  maxLines: null,
                                  expands: true,
                                  decoration: const InputDecoration(
                                    border: InputBorder.none,
                                  ),
                                  style: const TextStyle(
                                    color: Colors.transparent,
                                  ),
                                  cursorColor: Colors.black,
                                  onChanged: (val) {
                                    node['content'] = val;
                                    _saveData();
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (node['type'] == 'link')
                    Expanded(
                      child: Column(
                        children: [
                          TextField(
                            controller:
                                TextEditingController(text: node['content'])
                                  ..selection = TextSelection.collapsed(
                                    offset: node['content'].toString().length,
                                  ),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                              hintText: 'URL',
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.blue,
                            ),
                            onChanged: (val) {
                              node['content'] = val;
                              _saveData();
                            },
                          ),
                          Expanded(
                            child: AnyLinkPreview(
                              link: node['content'] ?? 'https://flutter.dev',
                              displayDirection:
                                  UIDirection.uiDirectionHorizontal,
                              errorWidget: const Center(
                                child: Text('Geçersiz Link'),
                              ),
                              errorImage: 'https://via.placeholder.com/150',
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (node['type'] == 'table')
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const FaIcon(
                            FontAwesomeIcons.fileExcel,
                            size: 48,
                            color: Colors.green,
                          ),
                          const Text('Mini Elektronik Tablo'),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: () {
                              final dummyItem = WorkspaceItem(
                                id: node['id'],
                                name: 'Tuval İçi Tablo',
                                type: ItemType.spreadsheet,
                                parentId: 'root',
                                createdAt: DateTime.now(),
                                updatedAt: DateTime.now(),
                                content: node['content'] == '[]' ? null : node['content'],
                              );
                              FileOpener.openWorkspaceItem(dummyItem).then((_) {
                                final updatedNote = ref
                                    .read(workspaceProvider)
                                    .firstWhere(
                                      (element) => element.id == node['id'],
                                      orElse: () => WorkspaceItem(
                                        id: '',
                                        name: '',
                                        type: ItemType.spreadsheet,
                                        parentId: 'root',
                                        createdAt: DateTime.now(),
                                        updatedAt: DateTime.now(),
                                      ),
                                    );
                                if (updatedNote.id.isNotEmpty &&
                                    updatedNote.content != null) {
                                  setState(() {
                                    node['content'] = updatedNote.content;
                                    _saveData();
                                  });
                                }
                              });
                            },
                            child: const Text('Tabloyu Düzenle'),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanUpdate: (node['isLocked'] == true)
                    ? null
                    : (details) {
                        setState(() {
                          node['width'] = math.max(
                            100.0,
                            (node['width'] as double) + details.delta.dx,
                          );
                          node['height'] = math.max(
                            100.0,
                            (node['height'] as double) + details.delta.dy,
                          );
                        });
                      },
                onPanEnd: (node['isLocked'] == true)
                    ? null
                    : (details) => _saveData(),
                child: MouseRegion(
                  cursor: (node['isLocked'] == true)
                      ? SystemMouseCursors.basic
                      : SystemMouseCursors.resizeDownRight,
                  child: Icon(
                    Icons.crop_square,
                    size: 16,
                    color: (node['isLocked'] == true)
                        ? Colors.transparent
                        : Colors.blue,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showContextMenu(Offset globalPosition, Offset localPosition) {
    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(
        globalPosition.dx,
        globalPosition.dy,
        globalPosition.dx,
        globalPosition.dy,
      ),
      items: [
        PopupMenuItem(
          value: 'text',
          child: const Text('Metin Kutusu Ekle'),
          onTap: () => _addTextNode(localPosition),
        ),
        PopupMenuItem(
          value: 'checklist',
          child: const Text('Kontrol Listesi Ekle'),
          onTap: () => _addChecklistNode(localPosition),
        ),
        PopupMenuItem(
          value: 'image',
          child: const Text('Resim Ekle'),
          onTap: () async {
            final result = await FilePicker.pickFiles(type: FileType.image);
            if (result != null && result.files.single.path != null) {
              _addImageNode(localPosition, result.files.single.path!);
            }
          },
        ),
        PopupMenuItem(
          value: 'table',
          child: const Text('Tablo Ekle'),
          onTap: () {
            final newId = DateTime.now().millisecondsSinceEpoch.toString();
            setState(() {
              nodes.add({
                'id': newId,
                'type': 'table',
                'x': localPosition.dx,
                'y': localPosition.dy,
                'width': 400.0,
                'height': 300.0,
                'content': '[]',
              });
              _saveData();
            });
          },
        ),
      ],
    );
  }
}

enum DrawingTool {
  pen,
  highlighter,
  laser,
  eraser,
  line,
  rectangle,
  circle,
  triangle,
}

class Stroke {
  final List<PointVector> points;
  final Color color;
  final double size;
  final DrawingTool tool;
  final DateTime createdAt;

  Stroke({
    required this.points,
    required this.color,
    this.size = 3.0,
    this.tool = DrawingTool.pen,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'color': color.value,
    'size': size,
    'tool': tool.name,
    'points': points.map((p) => {'x': p.dx, 'y': p.dy}).toList(),
  };

  factory Stroke.fromJson(Map<String, dynamic> json) {
    return Stroke(
      color: Color(json['color'] as int),
      size: (json['size'] as num?)?.toDouble() ?? 3.0,
      tool: DrawingTool.values.firstWhere(
        (e) => e.name == json['tool'],
        orElse: () => DrawingTool.pen,
      ),
      points: (json['points'] as List)
          .map((p) => PointVector(p['x'] as double, p['y'] as double))
          .toList(),
    );
  }
}

class _StrokesPainter extends CustomPainter {
  final List<Stroke> strokes;
  final List<Stroke> laserStrokes;
  final Stroke? currentStroke;

  _StrokesPainter({
    required this.strokes,
    required this.laserStrokes,
    this.currentStroke,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.blue
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.fill;

    for (var stroke in strokes) {
      _paintStroke(canvas, stroke, paint);
    }

    final now = DateTime.now();
    for (var stroke in laserStrokes) {
      final ms = now.difference(stroke.createdAt).inMilliseconds;
      final opacity = (1.0 - (ms / 1500)).clamp(0.0, 1.0);
      if (opacity > 0) {
        paint.color = stroke.color.withOpacity(opacity);
        _paintStroke(canvas, stroke, paint, isLaser: true, opacity: opacity);
      }
    }

    if (currentStroke != null) {
      if (currentStroke!.tool == DrawingTool.laser) {
        final ms = now.difference(currentStroke!.createdAt).inMilliseconds;
        final opacity = (1.0 - (ms / 1500)).clamp(0.0, 1.0);
        paint.color = currentStroke!.color.withOpacity(opacity);
        _paintStroke(
          canvas,
          currentStroke!,
          paint,
          isLaser: true,
          opacity: opacity,
        );
      } else {
        _paintStroke(canvas, currentStroke!, paint);
      }
    }
  }

  void _paintStroke(
    Canvas canvas,
    Stroke stroke,
    Paint paint, {
    bool isLaser = false,
    double opacity = 1.0,
  }) {
    if (!isLaser) {
      paint.color = stroke.color;
    }

    if (stroke.tool == DrawingTool.pen ||
        stroke.tool == DrawingTool.highlighter ||
        stroke.tool == DrawingTool.laser) {
      final outlinePoints = getStroke(
        stroke.points,
        options: StrokeOptions(
          size: stroke.size,
          thinning: 0.5,
          smoothing: 0.5,
          streamline: 0.5,
        ),
      );

      if (outlinePoints.isEmpty) return;

      final path = Path();
      path.moveTo(outlinePoints.first.dx, outlinePoints.first.dy);
      for (int i = 1; i < outlinePoints.length; ++i) {
        path.lineTo(outlinePoints[i].dx, outlinePoints[i].dy);
      }
      path.close();
      canvas.drawPath(path, paint);
    } else if (stroke.points.length >= 2) {
      paint.strokeWidth = stroke.size;
      paint.style = PaintingStyle.stroke;
      final p1 = Offset(stroke.points.first.dx, stroke.points.first.dy);
      final p2 = Offset(stroke.points.last.dx, stroke.points.last.dy);

      if (stroke.tool == DrawingTool.line) {
        canvas.drawLine(p1, p2, paint);
      } else if (stroke.tool == DrawingTool.rectangle) {
        canvas.drawRect(Rect.fromPoints(p1, p2), paint);
      } else if (stroke.tool == DrawingTool.circle) {
        canvas.drawOval(Rect.fromPoints(p1, p2), paint);
      } else if (stroke.tool == DrawingTool.triangle) {
        final path = Path();
        path.moveTo(p1.dx + (p2.dx - p1.dx) / 2, p1.dy);
        path.lineTo(p2.dx, p2.dy);
        path.lineTo(p1.dx, p2.dy);
        path.close();
        canvas.drawPath(path, paint);
      }
      paint.style = PaintingStyle.fill;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

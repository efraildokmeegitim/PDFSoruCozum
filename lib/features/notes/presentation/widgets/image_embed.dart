import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import '../../../pdf_reader/domain/models/stroke_model.dart';

class ImageAnnotation {
  String id;
  String text;
  double anchorDx;
  double anchorDy;
  double boxDx;
  double boxDy;
  Color color;

  ImageAnnotation({
    required this.id,
    required this.text,
    required this.anchorDx,
    required this.anchorDy,
    required this.boxDx,
    required this.boxDy,
    this.color = const Color(0xFFFFF59D), // Pastel yellow
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'anchorDx': anchorDx,
    'anchorDy': anchorDy,
    'boxDx': boxDx,
    'boxDy': boxDy,
    'color': color.value,
  };

  factory ImageAnnotation.fromJson(Map<String, dynamic> json) => ImageAnnotation(
    id: json['id'],
    text: json['text'],
    anchorDx: json['anchorDx'],
    anchorDy: json['anchorDy'],
    boxDx: json['boxDx'],
    boxDy: json['boxDy'],
    color: Color(json['color'] ?? 0xFFFFF59D),
  );
}

class ImageData {
  String url;
  double scale;
  List<ImageAnnotation> annotations;
  List<StrokeModel> strokes;
  bool isSolutionsVisible;
  List<String> tags;
  String difficulty;
  int elapsedSeconds;

  ImageData({
    required this.url, 
    this.scale = 0.8, 
    this.annotations = const [],
    this.strokes = const [],
    this.isSolutionsVisible = true,
    this.tags = const [],
    this.difficulty = 'Normal',
    this.elapsedSeconds = 0,
  });

  Map<String, dynamic> toJson() => {
    'url': url,
    'scale': scale,
    'annotations': annotations.map((e) => e.toJson()).toList(),
    'strokes': strokes.map((e) => e.toJson()).toList(),
    'isSolutionsVisible': isSolutionsVisible,
    'tags': tags,
    'difficulty': difficulty,
    'elapsedSeconds': elapsedSeconds,
  };

  factory ImageData.fromJson(Map<String, dynamic> json) => ImageData(
    url: json['url'],
    scale: (json['scale'] as num?)?.toDouble() ?? 0.8,
    annotations: (json['annotations'] as List?)?.map((e) => ImageAnnotation.fromJson(e)).toList() ?? [],
    strokes: (json['strokes'] as List?)?.map((e) => StrokeModel.fromJson(e)).toList() ?? [],
    isSolutionsVisible: json['isSolutionsVisible'] ?? true,
    tags: (json['tags'] as List?)?.map((e) => e.toString()).toList() ?? [],
    difficulty: json['difficulty'] ?? 'Normal',
    elapsedSeconds: json['elapsedSeconds'] ?? 0,
  );
}

class ImageEmbedBuilder extends EmbedBuilder {
  @override
  String get key => 'image';

  @override
  String toPlainText(Embed node) {
    return '[Resim]';
  }

  @override
  Widget build(
    BuildContext context,
    EmbedContext embedContext,
  ) {
    final rawData = embedContext.node.value.data as String;
    ImageData data;
    
    if (rawData.startsWith('{')) {
      try {
        data = ImageData.fromJson(jsonDecode(rawData));
      } catch (e) {
        data = ImageData(url: rawData);
      }
    } else {
      if (rawData.contains('#scale=')) {
        final parts = rawData.split('#scale=');
        data = ImageData(url: parts[0], scale: double.tryParse(parts[1]) ?? 0.8);
      } else {
        data = ImageData(url: rawData);
      }
    }

    return AnnotatableImageWidget(
      imageData: data,
      controller: embedContext.controller,
      node: embedContext.node,
    );
  }
}

class AnnotatableImageWidget extends StatefulWidget {
  final ImageData imageData;
  final QuillController controller;
  final Embed node;
  
  const AnnotatableImageWidget({
    super.key, 
    required this.imageData,
    required this.controller,
    required this.node,
  });

  @override
  State<AnnotatableImageWidget> createState() => _AnnotatableImageWidgetState();
}

class _AnnotatableImageWidgetState extends State<AnnotatableImageWidget> {
  late double _scale;
  bool _isEditing = false;
  late List<ImageAnnotation> _annotations;
  late List<StrokeModel> _strokes;
  late bool _isSolutionsVisible;
  late List<String> _tags;
  late String _difficulty;
  late int _elapsedSeconds;

  // Timer state
  Timer? _timer;
  bool _isTimerRunning = false;

  // Drawing state
  bool _isDrawingMode = false;
  DrawingTool _currentTool = DrawingTool.pen;
  Color _drawingColor = Colors.red;
  double _strokeWidth = 4.0;
  StrokeModel? _currentStroke;
  
  // Variables for drag state
  String? _draggingId;
  Offset? _dragOffset;

  @override
  void initState() {
    super.initState();
    _scale = widget.imageData.scale;
    _annotations = List.from(widget.imageData.annotations);
    _strokes = List.from(widget.imageData.strokes);
    _isSolutionsVisible = widget.imageData.isSolutionsVisible;
    _tags = List.from(widget.imageData.tags);
    _difficulty = widget.imageData.difficulty;
    _elapsedSeconds = widget.imageData.elapsedSeconds;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(AnnotatableImageWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageData != widget.imageData) {
      _scale = widget.imageData.scale;
      if (_draggingId == null && _currentStroke == null) {
        _annotations = List.from(widget.imageData.annotations);
        _strokes = List.from(widget.imageData.strokes);
        _isSolutionsVisible = widget.imageData.isSolutionsVisible;
        _tags = List.from(widget.imageData.tags);
        _difficulty = widget.imageData.difficulty;
        _elapsedSeconds = widget.imageData.elapsedSeconds;
      }
    }
  }

  void _saveDocument() {
    final offset = widget.node.documentOffset;
    if (offset != null) {
      final newData = ImageData(
        url: widget.imageData.url,
        scale: _scale,
        annotations: _annotations,
        strokes: _strokes,
        isSolutionsVisible: _isSolutionsVisible,
        tags: _tags,
        difficulty: _difficulty,
        elapsedSeconds: _elapsedSeconds,
      );
      
      widget.controller.replaceText(
        offset,
        1,
        BlockEmbed.image(jsonEncode(newData.toJson())),
        TextSelection.collapsed(offset: offset),
      );
    }
  }

  void _updateScale(double value) {
    setState(() {
      _scale = value;
    });
    _saveDocument();
  }

  final GlobalKey _imageKey = GlobalKey();

  void _handleImageTap(TapUpDetails details) {
    if (_isDrawingMode) return;
    
    if (!_isEditing) {
      setState(() => _isEditing = true);
    }
    
    final RenderBox? box = _imageKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;

    final width = box.size.width;
    final height = box.size.height;

    // Calculate relative coordinates
    final dx = details.localPosition.dx / width;
    final dy = details.localPosition.dy / height;

    setState(() {
      final maxDx = max(0.0, (width - 150) / width);
      final maxDy = max(0.0, (height - 60) / height);
      
      final safeBoxDx = min(maxDx, dx + 0.05);
      final safeBoxDy = min(maxDy, dy + 0.05);

      _annotations.add(ImageAnnotation(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        text: 'Yeni Açıklama...',
        anchorDx: dx,
        anchorDy: dy,
        boxDx: safeBoxDx,
        boxDy: safeBoxDy,
      ));
    });
    _saveDocument();
  }

  Future<void> _deleteAnnotation(ImageAnnotation ann) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Silmeyi Onayla'),
        content: const Text('Bu baloncuk kalıcı olarak silinecek, emin misiniz?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('İptal')),
          TextButton(
            onPressed: () => Navigator.pop(context, true), 
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Sil')
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      setState(() {
        _annotations.removeWhere((e) => e.id == ann.id);
      });
      _saveDocument();
    }
  }

  void _editAnnotation(ImageAnnotation ann) {
    showDialog(
      context: context,
      builder: (context) {
        String newText = ann.text;
        Color newColor = ann.color;
        
        final colors = [
          const Color(0xFFFFF59D), // Yellow
          const Color(0xFFA5D6A7), // Green
          const Color(0xFF90CAF9), // Blue
          const Color(0xFFF48FB1), // Pink
          const Color(0xFFCE93D8), // Purple
          Colors.white,
        ];

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Baloncuğu Düzenle'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    decoration: const InputDecoration(labelText: 'Açıklama Metni'),
                    controller: TextEditingController(text: newText),
                    maxLines: 3,
                    onChanged: (val) => newText = val,
                  ),
                  const SizedBox(height: 16),
                  const Text('Renk Seçin:'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: colors.map((c) => GestureDetector(
                      onTap: () => setDialogState(() => newColor = c),
                      child: Container(
                        width: 32, height: 32,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: newColor == c ? Colors.black : Colors.grey.shade300,
                            width: newColor == c ? 2 : 1,
                          ),
                        ),
                      ),
                    )).toList(),
                  )
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      ann.text = newText;
                      ann.color = newColor;
                    });
                    _saveDocument();
                    Navigator.pop(context);
                  },
                  child: const Text('Kaydet'),
                ),
              ],
            );
          }
        );
      }
    );
  }

  Widget _buildDrawingToolbar() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          // Toggle Solutions
          IconButton(
            icon: Icon(_isSolutionsVisible ? Icons.visibility : Icons.visibility_off, color: Colors.blue),
            tooltip: _isSolutionsVisible ? 'Çözümü Gizle' : 'Çözümü Göster',
            onPressed: () {
              setState(() {
                _isSolutionsVisible = !_isSolutionsVisible;
              });
              _saveDocument();
            },
          ),
          Container(width: 1, height: 24, color: Colors.grey.shade400),
          // Toggle Drawing Mode
          IconButton(
            icon: Icon(Icons.draw, color: _isDrawingMode ? Colors.blue : null),
            tooltip: 'Tuval Modu',
            onPressed: () {
              setState(() {
                _isDrawingMode = !_isDrawingMode;
                _isSolutionsVisible = true; // Show solutions if turning on drawing mode
              });
            },
          ),
          if (_isDrawingMode) ...[
            IconButton(
              icon: Icon(Icons.edit, color: _currentTool == DrawingTool.pen ? Colors.blue : null),
              tooltip: 'Kalem',
              onPressed: () => setState(() => _currentTool = DrawingTool.pen),
            ),
            IconButton(
              icon: Icon(Icons.highlight, color: _currentTool == DrawingTool.highlighter ? Colors.blue : null),
              tooltip: 'Fosforlu Kalem',
              onPressed: () => setState(() => _currentTool = DrawingTool.highlighter),
            ),
            IconButton(
              icon: Icon(Icons.cleaning_services, color: _currentTool == DrawingTool.eraser ? Colors.blue : null),
              tooltip: 'Silgi',
              onPressed: () => setState(() => _currentTool = DrawingTool.eraser),
            ),
            const SizedBox(width: 8),
            _buildColorButton(Colors.black),
            _buildColorButton(Colors.red),
            _buildColorButton(Colors.blue),
            _buildColorButton(Colors.green),
            const SizedBox(width: 8),
            DropdownButton<double>(
              value: _strokeWidth,
              underline: const SizedBox(),
              items: [2.0, 4.0, 8.0, 12.0].map((w) => DropdownMenuItem(value: w, child: Text('${w.toInt()}px'))).toList(),
              onChanged: (v) => setState(() => _strokeWidth = v!),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              tooltip: 'Tüm Çizimleri Sil',
              onPressed: () {
                setState(() {
                  _strokes.clear();
                });
                _saveDocument();
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildColorButton(Color color) {
    final isSelected = _drawingColor == color;
    return GestureDetector(
      onTap: () => setState(() => _drawingColor = color),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? Colors.grey : Colors.transparent,
            width: 2,
          ),
          boxShadow: [if (isSelected) const BoxShadow(color: Colors.black45, blurRadius: 4)],
        ),
      ),
    );
  }

  void _toggleTimer() {
    if (_isTimerRunning) {
      _timer?.cancel();
      setState(() => _isTimerRunning = false);
      _saveDocument();
    } else {
      setState(() => _isTimerRunning = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        setState(() {
          _elapsedSeconds++;
        });
      });
    }
  }

  String _formatDuration(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Widget _buildTagsToolbar() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _difficulty == 'Zor' ? Colors.red.withValues(alpha: 0.2) : (_difficulty == 'Kolay' ? Colors.green.withValues(alpha: 0.2) : Colors.blue.withValues(alpha: 0.2)),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _difficulty,
                isDense: true,
                icon: const Icon(Icons.arrow_drop_down, size: 16),
                style: const TextStyle(fontSize: 12),
                items: ['Kolay', 'Normal', 'Zor'].map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _difficulty = v);
                    _saveDocument();
                  }
                },
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _isTimerRunning ? Colors.red.shade100 : Colors.grey.shade200,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: _toggleTimer,
                  child: Icon(_isTimerRunning ? Icons.pause : Icons.play_arrow, size: 16, color: _isTimerRunning ? Colors.red : Colors.black87),
                ),
                const SizedBox(width: 4),
                Text(_formatDuration(_elapsedSeconds), style: TextStyle(fontSize: 12, color: _isTimerRunning ? Colors.red : Colors.black87, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ..._tags.map((t) => Container(
            margin: const EdgeInsets.only(right: 4),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(t, style: const TextStyle(fontSize: 12)),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () {
                    setState(() => _tags.remove(t));
                    _saveDocument();
                  },
                  child: const Icon(Icons.close, size: 12),
                ),
              ],
            ),
          )),
          IconButton(
            icon: const Icon(Icons.add_circle_outline, size: 20),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) {
                  String newTag = '';
                  return AlertDialog(
                    title: const Text('Etiket Ekle'),
                    content: TextField(
                      autofocus: true,
                      onChanged: (v) => newTag = v,
                      decoration: const InputDecoration(hintText: 'Örn: Tekrar Çözülecek'),
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
                      TextButton(onPressed: () {
                        if (newTag.isNotEmpty && !_tags.contains(newTag)) {
                          setState(() => _tags.add(newTag));
                          _saveDocument();
                        }
                        Navigator.pop(context);
                      }, child: const Text('Ekle')),
                    ],
                  );
                }
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: MouseRegion(
        onEnter: (_) => setState(() => _isEditing = true),
        onExit: (_) {
          if (_draggingId == null && !_isDrawingMode) {
            setState(() => _isEditing = false);
          }
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: _scale,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // Base Image
                        GestureDetector(
                          key: _imageKey,
                          onTapUp: _isDrawingMode ? null : (details) => _handleImageTap(details),
                          onPanStart: _isDrawingMode ? (details) {
                            if (_currentTool == DrawingTool.eraser) return;
                            setState(() {
                              _currentStroke = StrokeModel(
                                points: [PointVector(details.localPosition.dx, details.localPosition.dy)],
                                color: _currentTool == DrawingTool.highlighter ? _drawingColor.withOpacity(0.4) : _drawingColor,
                                strokeWidth: _currentTool == DrawingTool.highlighter ? 16.0 : _strokeWidth,
                                tool: _currentTool,
                              );
                            });
                          } : null,
                          onPanUpdate: _isDrawingMode ? (details) {
                            if (_currentTool == DrawingTool.eraser) {
                              final touch = details.localPosition;
                              setState(() {
                                _strokes.removeWhere((s) {
                                  if (s.points.isEmpty) return false;
                                  return s.points.any((p) => (p.dx - touch.dx).abs() < 20 && (p.dy - touch.dy).abs() < 20);
                                });
                              });
                            } else if (_currentStroke != null) {
                              setState(() {
                                _currentStroke!.points.add(PointVector(details.localPosition.dx, details.localPosition.dy));
                              });
                            }
                          } : null,
                          onPanEnd: _isDrawingMode ? (details) {
                            if (_currentTool == DrawingTool.eraser) {
                              _saveDocument();
                            } else if (_currentStroke != null) {
                              setState(() {
                                _strokes.add(_currentStroke!);
                                _currentStroke = null;
                              });
                              _saveDocument();
                            }
                          } : null,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: widget.imageData.url.startsWith('http') 
                            ? Image.network(
                              widget.imageData.url,
                              width: double.infinity,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) {
                                return _buildErrorPlaceholder();
                              },
                            )
                            : Image.file(
                              File(widget.imageData.url),
                              width: double.infinity,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) {
                                return _buildErrorPlaceholder();
                              },
                            ),
                          ),
                        ),
                        
                        // Drawn Strokes (If solutions are visible)
                        if (_isSolutionsVisible)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: ImageStrokePainter(
                                  strokes: _strokes,
                                  currentStroke: _currentStroke,
                                ),
                              ),
                            ),
                          ),

                        // Drawn Lines (Annotations)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: DashedLinePainter(
                                annotations: _annotations,
                              ),
                            ),
                          ),
                        ),

                        // Annotation Bubbles
                        ..._annotations.map((ann) {
                          return Positioned(
                            left: ann.boxDx * constraints.maxWidth,
                            top: ann.boxDy * constraints.maxHeight,
                            child: GestureDetector(
                              onPanStart: (details) {
                                if (_isDrawingMode) return;
                                setState(() => _draggingId = ann.id);
                              },
                              onPanUpdate: (details) {
                                if (_isDrawingMode) return;
                                setState(() {
                                  ann.boxDx += details.delta.dx / constraints.maxWidth;
                                  ann.boxDy += details.delta.dy / constraints.maxHeight;
                                });
                              },
                              onPanEnd: (_) {
                                if (_isDrawingMode) return;
                                setState(() => _draggingId = null);
                                _saveDocument();
                              },
                              onTap: () => _isDrawingMode ? null : _editAnnotation(ann),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                constraints: const BoxConstraints(maxWidth: 150),
                                decoration: BoxDecoration(
                                  color: ann.color,
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black26,
                                      blurRadius: 4,
                                      offset: Offset(2, 2),
                                    )
                                  ],
                                  border: Border.all(color: Colors.black12),
                                ),
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Text(
                                      ann.text,
                                      style: const TextStyle(color: Colors.black87, fontSize: 13),
                                    ),
                                    if (_isEditing && !_isDrawingMode)
                                      Positioned(
                                        top: -16,
                                        right: -16,
                                        child: IconButton(
                                          icon: const Icon(Icons.cancel, color: Colors.red, size: 20),
                                          onPressed: () => _deleteAnnotation(ann),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                        
                        // Anchor dots
                        ..._annotations.map((ann) {
                          return Positioned(
                            left: ann.anchorDx * constraints.maxWidth - 5,
                            top: ann.anchorDy * constraints.maxHeight - 5,
                            child: IgnorePointer(
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    );
                  }
                ),
              ),
            ),
            if (_isEditing || _isDrawingMode) ...[
              _buildTagsToolbar(),
              _buildDrawingToolbar(),
            ],
            if (_isEditing && !_isDrawingMode)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.touch_app, size: 16, color: Colors.blue),
                    const SizedBox(width: 8),
                    const Text('Not eklemek için resme tıklayın', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(width: 16),
                    const Icon(Icons.photo_size_select_large, size: 16),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 150,
                      child: Slider(
                        value: _scale,
                        min: 0.2,
                        max: 1.0,
                        divisions: 8,
                        label: '${(_scale * 100).toInt()}%',
                        onChanged: (value) {
                          setState(() {
                            _scale = value;
                          });
                        },
                        onChangeEnd: _updateScale,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorPlaceholder() {
    return Container(
      color: Colors.grey[200],
      padding: const EdgeInsets.all(16),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.broken_image, color: Colors.grey),
          SizedBox(width: 8),
          Text('Resim yüklenemedi', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}

class ImageStrokePainter extends CustomPainter {
  final List<StrokeModel> strokes;
  final StrokeModel? currentStroke;

  ImageStrokePainter({required this.strokes, this.currentStroke});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.fill;

    void drawStroke(StrokeModel stroke) {
      if (stroke.points.isEmpty) return;
      
      paint.color = stroke.color;
      
      final outlinePoints = getStroke(
        stroke.points,
        options: StrokeOptions(
          size: stroke.strokeWidth,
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
    }

    for (var stroke in strokes) {
      drawStroke(stroke);
    }
    
    if (currentStroke != null) {
      drawStroke(currentStroke!);
    }
  }

  @override
  bool shouldRepaint(covariant ImageStrokePainter oldDelegate) => true;
}

class DashedLinePainter extends CustomPainter {
  final List<ImageAnnotation> annotations;

  DashedLinePainter({required this.annotations});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black54
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    for (var ann in annotations) {
      final start = Offset(ann.anchorDx * size.width, ann.anchorDy * size.height);
      // Connect to the top left of the box approximately
      final end = Offset(ann.boxDx * size.width + 10, ann.boxDy * size.height + 10);
      
      _drawDashedLine(canvas, start, end, paint);
    }
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    const int dashWidth = 5;
    const int dashSpace = 5;
    
    double distance = (p2 - p1).distance;
    double dx = (p2.dx - p1.dx) / distance;
    double dy = (p2.dy - p1.dy) / distance;

    double drawn = 0.0;
    while (drawn < distance) {
      double drawDist = min(dashWidth.toDouble(), distance - drawn);
      canvas.drawLine(
        Offset(p1.dx + dx * drawn, p1.dy + dy * drawn),
        Offset(p1.dx + dx * (drawn + drawDist), p1.dy + dy * (drawn + drawDist)),
        paint,
      );
      drawn += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant DashedLinePainter oldDelegate) => true;
}

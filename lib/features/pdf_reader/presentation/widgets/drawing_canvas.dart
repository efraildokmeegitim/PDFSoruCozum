import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import '../providers/drawing_provider.dart';
import '../../domain/models/stroke_model.dart';
import 'dart:async';
import '../pages/focus_solver_page.dart';

class DrawingCanvasOverlay extends ConsumerStatefulWidget {
  final PdfViewerController? pdfController;
  final String? documentId;
  final void Function(Rect, List<Offset>)? onCropSelected;
  final void Function(Rect)? onFocusSelected;
  final VoidCallback? onStrokeEnd;

  const DrawingCanvasOverlay({
    super.key,
    this.pdfController,
    this.documentId,
    this.onCropSelected,
    this.onFocusSelected,
    this.onStrokeEnd,
  });

  @override
  ConsumerState<DrawingCanvasOverlay> createState() => _DrawingCanvasOverlayState();
}

class _DrawingCanvasOverlayState extends ConsumerState<DrawingCanvasOverlay> {
  List<PointVector> _currentStroke = [];
  Timer? _shapeSnapTimer;
  bool _isSnapped = false;

  @override
  void dispose() {
    _shapeSnapTimer?.cancel();
    super.dispose();
  }

  List<PointVector>? _detectShape(List<PointVector> stroke) {
    if (stroke.length <= 5) return null;
    final start = stroke.first;
    final end = stroke.last;
    final dx = start.dx - end.dx;
    final dy = start.dy - end.dy;
    final dist = sqrt(dx*dx + dy*dy);
    
    double minX = start.dx, maxX = start.dx, minY = start.dy, maxY = start.dy;
    for (var p in stroke) {
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }
    
    final width = maxX - minX;
    final height = maxY - minY;
    
    List<PointVector> shapePoints = [];
    if (dist < 40) {
      if ((width / height > 0.8 && width / height < 1.2)) {
        double radius = width / 2;
        double cx = minX + radius;
        double cy = minY + radius;
        for (int i = 0; i <= 36; i++) {
          double angle = i * 10 * 3.14159 / 180;
          shapePoints.add(PointVector(cx + radius * cos(angle), cy + radius * sin(angle)));
        }
      } else {
        shapePoints = [
          PointVector(minX, minY),
          PointVector(maxX, minY),
          PointVector(maxX, maxY),
          PointVector(minX, maxY),
          PointVector(minX, minY),
        ];
      }
    } else {
      shapePoints = [start, end];
    }
    return shapePoints;
  }

  void _onPanStart(DragStartDetails details) {
    final state = ref.read(drawingProvider);
    if (state.currentTool == DrawingTool.pointer) return;
    if (state.isStylusOnly && details.kind != ui.PointerDeviceKind.stylus && details.kind != ui.PointerDeviceKind.invertedStylus) return;

    if (state.currentTool == DrawingTool.stamp) {
      final timer = TimerModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        position: details.localPosition,
      );
      ref.read(drawingProvider.notifier).addTimer(timer);
      return;
    }

    if (state.currentTool == DrawingTool.sticker) {
      if (state.currentSticker != null) {
        final stroke = StrokeModel(
          points: [PointVector(details.localPosition.dx, details.localPosition.dy)],
          color: state.currentColor,
          strokeWidth: 48.0, // Fixed large size for stickers
          tool: DrawingTool.sticker,
          text: state.currentSticker,
        );
        ref.read(drawingProvider.notifier).addStroke(stroke);
      }
      return;
    }

    _shapeSnapTimer?.cancel();
    _isSnapped = false;

    setState(() {
      _currentStroke = [PointVector(details.localPosition.dx, details.localPosition.dy)];
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final state = ref.read(drawingProvider);
    if (state.currentTool == DrawingTool.pointer || state.currentTool == DrawingTool.stamp) return;
    if (state.isStylusOnly && details.kind != ui.PointerDeviceKind.stylus && details.kind != ui.PointerDeviceKind.invertedStylus) return;
    
    if (_isSnapped) return;

    setState(() {
      _currentStroke.add(PointVector(details.localPosition.dx, details.localPosition.dy));
    });

    if (state.currentTool == DrawingTool.pen) {
      _shapeSnapTimer?.cancel();
      _shapeSnapTimer = Timer(const Duration(milliseconds: 600), () {
        if (_currentStroke.length > 5) {
          final shapePoints = _detectShape(_currentStroke);
          if (shapePoints != null) {
            setState(() {
              _currentStroke = shapePoints;
              _isSnapped = true;
            });
          }
        }
      });
    }
  }

  void _onPanEnd(DragEndDetails details) {
    final state = ref.read(drawingProvider);
    _shapeSnapTimer?.cancel();
    
    if (state.currentTool == DrawingTool.pointer || state.currentTool == DrawingTool.stamp) return;
    if (_currentStroke.isEmpty) return;

    if (state.currentTool == DrawingTool.shapes || _isSnapped) {
      final shapePoints = _isSnapped ? _currentStroke : _detectShape(_currentStroke);
      if (shapePoints != null) {
        final newStroke = StrokeModel(
          points: shapePoints,
          color: state.currentColor,
          strokeWidth: state.currentStrokeWidth,
          tool: DrawingTool.shapes,
        );
        ref.read(drawingProvider.notifier).addStroke(newStroke);
      }
      setState(() {
        _currentStroke.clear();
        _isSnapped = false;
      });
      if (widget.onStrokeEnd != null) {
        widget.onStrokeEnd!();
      }
      return;
    }

    if (state.currentTool == DrawingTool.lasso) {
      if (widget.onCropSelected != null) {
        double minX = _currentStroke.first.dx;
        double maxX = _currentStroke.first.dx;
        double minY = _currentStroke.first.dy;
        double maxY = _currentStroke.first.dy;
        
        for (var p in _currentStroke) {
          if (p.dx < minX) minX = p.dx;
          if (p.dx > maxX) maxX = p.dx;
          if (p.dy < minY) minY = p.dy;
          if (p.dy > maxY) maxY = p.dy;
        }
        
        widget.onCropSelected!(
          Rect.fromLTRB(minX, minY, maxX, maxY),
          _currentStroke.map((p) => Offset(p.dx, p.dy)).toList(),
        );
      }
      setState(() {
        _currentStroke.clear();
      });
      return;
    }

    if (state.currentTool == DrawingTool.focus) {
      double minX = _currentStroke.first.dx;
      double maxX = _currentStroke.first.dx;
      double minY = _currentStroke.first.dy;
      double maxY = _currentStroke.first.dy;
      
      for (var p in _currentStroke) {
        if (p.dx < minX) minX = p.dx;
        if (p.dx > maxX) maxX = p.dx;
        if (p.dy < minY) minY = p.dy;
        if (p.dy > maxY) maxY = p.dy;
      }
      
      final rect = Rect.fromLTRB(minX, minY, maxX, maxY);
      widget.onFocusSelected?.call(rect);
      
      setState(() {
        _currentStroke.clear();
      });
      return;
    }

    final newStroke = StrokeModel(
      points: List.from(_currentStroke),
      color: state.currentTool == DrawingTool.eraser ? Colors.transparent : state.currentColor,
      strokeWidth: state.currentStrokeWidth,
      tool: state.currentTool,
      focusSpaceId: state.activeFocusSpaceId,
    );

    ref.read(drawingProvider.notifier).addStroke(newStroke);
    setState(() {
      _currentStroke.clear();
    });
    if (widget.onStrokeEnd != null) {
      widget.onStrokeEnd!();
    }
  }

  @override
  Widget build(BuildContext context) {
    final drawingState = ref.watch(drawingProvider);

      final eyeIcons = drawingState.focusSpaces
          .where((fs) => fs.id != drawingState.activeFocusSpaceId)
          .map((fs) {
            return Positioned(
              left: fs.rect.left,
              top: fs.rect.top,
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor.withOpacity( 0.9),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2))
                  ]
                ),
                child: IconButton(
                  icon: const Icon(Icons.visibility, color: Colors.blueAccent),
                  onPressed: () {
                    ref.read(drawingProvider.notifier).setActiveFocusSpaceId(fs.id);
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const FocusSolverPage(),
                      ),
                    );
                  },
                ),
              ),
            );
          }).toList();

      return Stack(
        children: [
          IgnorePointer(
            ignoring: drawingState.currentTool == DrawingTool.pointer,
            child: GestureDetector(
              onPanStart: _onPanStart,
              onPanUpdate: _onPanUpdate,
              onPanEnd: _onPanEnd,
              child: Container(
                color: Colors.transparent,
                child: CustomPaint(
                  painter: StrokePainter(
                    strokes: drawingState.strokes,
                    currentStroke: _currentStroke,
                    currentState: drawingState,
                    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                  ),
                  size: Size.infinite,
                ),
              ),
            ),
          ),
          ...eyeIcons,
        ],
      );
  }
}
class StrokePainter extends CustomPainter {
  final List<StrokeModel> strokes;
  final List<PointVector> currentStroke;
  final DrawingState currentState;
  final Color backgroundColor;

  StrokePainter({
    required this.strokes,
    required this.currentStroke,
    required this.currentState,
    required this.backgroundColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Crucial for BlendMode.clear (Eraser) to not erase the underlying PDF layer
    // Use null for bounds to prevent errors if size is infinite
    canvas.saveLayer(null, Paint());

    void drawStroke(List<PointVector> points, Color color, double width, DrawingTool tool, String? text, bool isCurrent) {
      if (points.isEmpty) return;
      
      if (tool == DrawingTool.sticker && text != null) {
        final textSpan = TextSpan(
          text: text,
          style: TextStyle(
            fontSize: width, // The width holds the size (48.0)
          ),
        );
        final textPainter = TextPainter(text: textSpan, textDirection: TextDirection.ltr);
        textPainter.layout();
        // Center the sticker on the tap point
        textPainter.paint(canvas, Offset(points.first.dx - textPainter.width / 2, points.first.dy - textPainter.height / 2));
        return;
      }

      if (tool == DrawingTool.stamp && text != null) {
        final textSpan = TextSpan(
          text: text,
          style: TextStyle(
            color: color, 
            fontSize: 14 + width, 
            fontWeight: FontWeight.bold,
            backgroundColor: Colors.white.withOpacity( 0.7),
          ),
        );
        final textPainter = TextPainter(text: textSpan, textDirection: TextDirection.ltr);
        textPainter.layout();
        textPainter.paint(canvas, Offset(points.first.dx, points.first.dy));
        return;
      }
      
      if (tool == DrawingTool.focus) {
        double minX = points.first.dx;
        double maxX = points.first.dx;
        double minY = points.first.dy;
        double maxY = points.first.dy;

        for (var p in points) {
          if (p.dx < minX) minX = p.dx;
          if (p.dx > maxX) maxX = p.dx;
          if (p.dy < minY) minY = p.dy;
          if (p.dy > maxY) maxY = p.dy;
        }

        final rectPaint = Paint()
          ..color = Colors.black.withOpacity( 0.5)
          ..style = PaintingStyle.fill;
        final borderPaint = Paint()
          ..color = Colors.amber
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;

        final rect = Rect.fromLTRB(minX, minY, maxX, maxY);
        canvas.drawRect(rect, rectPaint);
        canvas.drawRect(rect, borderPaint);
        return;
      }

        if (tool == DrawingTool.lasso) {
          final path = Path();
          path.moveTo(points.first.dx, points.first.dy);
          for (int i = 1; i < points.length; i++) {
            path.lineTo(points[i].dx, points[i].dy);
          }

          final fillPath = Path.from(path)..close();

          final rectPaint = Paint()
            ..color = Colors.blueAccent.withOpacity( 0.3)
            ..style = PaintingStyle.fill;
          final borderPaint = Paint()
            ..color = Colors.blueAccent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0;

          canvas.drawPath(fillPath, rectPaint);
          canvas.drawPath(fillPath, borderPaint);
          return;
        }
      
      final bool isHighlighter = tool == DrawingTool.highlighter;
      final bool isEraser = tool == DrawingTool.eraser;
      
      final paint = Paint()
        ..color = isHighlighter ? color.withOpacity( 0.4) : color
        ..style = PaintingStyle.fill;

      if (isEraser) {
        paint.blendMode = BlendMode.clear;
      }

      final double smoothing = currentState.beautifyHandwriting ? 0.8 : 0.5;

      final outlinePoints = getStroke(
        points,
        options: StrokeOptions(
          size: isHighlighter ? width * 2 : width,
          thinning: isHighlighter ? -0.1 : 0.5,
          smoothing: smoothing,
          streamline: smoothing,
          start: StrokeEndOptions.start(taperEnabled: !isHighlighter, customTaper: 0.0),
          end: StrokeEndOptions.end(taperEnabled: !isHighlighter, customTaper: 0.0),
        ),
      );

      if (outlinePoints.isEmpty) return;

      final path = Path();
      path.moveTo(outlinePoints.first.dx, outlinePoints.first.dy);
      for (int i = 1; i < outlinePoints.length - 1; i++) {
        final p0 = outlinePoints[i];
        final p1 = outlinePoints[i + 1];
        path.quadraticBezierTo(p0.dx, p0.dy, (p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
      }
      path.lineTo(outlinePoints.last.dx, outlinePoints.last.dy);
      path.close();

      canvas.drawPath(path, paint);
    }

    if (currentState.isStrokesVisible) {
      for (var stroke in strokes) {
        bool shouldDrawStroke = stroke.focusSpaceId == currentState.activeFocusSpaceId;
        if (!shouldDrawStroke) continue;

        if (stroke.tool == DrawingTool.shapes) {
          if (stroke.points.isNotEmpty) {
            final paint = Paint()
              ..color = stroke.color
              ..strokeWidth = stroke.strokeWidth
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round
              ..style = PaintingStyle.stroke;
              
            final path = Path();
            path.moveTo(stroke.points.first.dx, stroke.points.first.dy);
            for (int i = 1; i < stroke.points.length; i++) {
              path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
            }
            canvas.drawPath(path, paint);
          }
        } else {
          drawStroke(stroke.points, stroke.color, stroke.strokeWidth, stroke.tool, stroke.text, false);
        }
      }
    }
    
    if (currentStroke.isNotEmpty) {
      drawStroke(currentStroke, currentState.currentColor, currentState.currentStrokeWidth, currentState.currentTool, null, true);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant StrokePainter oldDelegate) => true;
}

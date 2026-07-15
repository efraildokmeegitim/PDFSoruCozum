import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import '../providers/drawing_provider.dart';
import '../../domain/models/stroke_model.dart';
import '../widgets/drawing_canvas.dart';

class FocusSolverPage extends ConsumerStatefulWidget {
  const FocusSolverPage({super.key});

  @override
  ConsumerState<FocusSolverPage> createState() => _FocusSolverPageState();
}

class _FocusSolverPageState extends ConsumerState<FocusSolverPage> {
  final TransformationController _transformationController = TransformationController();
  List<PointVector> _currentStroke = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final drawingState = ref.read(drawingProvider);
      final activeId = drawingState.activeFocusSpaceId;
      if (activeId != null) {
        try {
          final focusSpace = drawingState.focusSpaces.firstWhere((fs) => fs.id == activeId);
          final size = context.size;
          if (size != null) {
            // Center the viewer on the focusSpace rect
            final dx = size.width / 2 - (focusSpace.rect.left + focusSpace.rect.width / 2);
            final dy = size.height / 2 - (focusSpace.rect.top + focusSpace.rect.height / 2);
            _transformationController.value = Matrix4.identity()..translate(dx, dy);
          }
        } catch (_) {}
      }
    });
  }

  void _onPanStart(DragStartDetails details) {
    final state = ref.read(drawingProvider);
    if (state.currentTool == DrawingTool.pointer) return;

    setState(() {
      _currentStroke = [PointVector(details.localPosition.dx, details.localPosition.dy)];
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final state = ref.read(drawingProvider);
    if (state.currentTool == DrawingTool.pointer) return;

    setState(() {
      _currentStroke.add(PointVector(details.localPosition.dx, details.localPosition.dy));
    });
  }

  void _onPanEnd(DragEndDetails details) {
    final state = ref.read(drawingProvider);
    if (state.currentTool == DrawingTool.pointer) return;
    if (_currentStroke.isEmpty) return;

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
  }

  @override
  Widget build(BuildContext context) {
    final drawingState = ref.watch(drawingProvider);
    
    // Find active focus space
    final activeId = drawingState.activeFocusSpaceId;
    FocusSpaceModel? focusSpace;
    if (activeId != null) {
      try {
        focusSpace = drawingState.focusSpaces.firstWhere((fs) => fs.id == activeId);
      } catch (e) {
        // Not found
      }
    }

    if (focusSpace == null) {
      return const Scaffold(body: Center(child: Text("Soru bulunamadı.")));
    }

    final isPointer = drawingState.currentTool == DrawingTool.pointer;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Soru Çözüm Tuvali'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            ref.read(drawingProvider.notifier).setActiveFocusSpaceId(null);
            Navigator.of(context).pop();
          },
        ),
        actions: [
          // Drawing tools
          _buildToolBtn(context, DrawingTool.pointer, Icons.pan_tool, 'Kaydır/Yakınlaştır'),
          _buildToolBtn(context, DrawingTool.pen, Icons.edit, 'Kalem'),
          _buildToolBtn(context, DrawingTool.highlighter, Icons.brush, 'Fosforlu Kalem'),
          _buildToolBtn(context, DrawingTool.eraser, Icons.phonelink_erase, 'Silgi'),
        ],
      ),
      body: Column(
        children: [
          if (drawingState.currentTool == DrawingTool.pen || 
              drawingState.currentTool == DrawingTool.highlighter || 
              drawingState.currentTool == DrawingTool.eraser)
            _buildiPadPropertiesBar(context, drawingState),
          Expanded(
            child: InteractiveViewer(
              transformationController: _transformationController,
              panEnabled: isPointer,
              scaleEnabled: isPointer,
              minScale: 0.1,
              maxScale: 10.0,
              constrained: false, // infinite canvas
              boundaryMargin: const EdgeInsets.all(double.infinity),
              child: GestureDetector(
                onPanStart: _onPanStart,
                onPanUpdate: _onPanUpdate,
                onPanEnd: _onPanEnd,
                child: Container(
                  width: 5000,
                  height: 5000,
                  color: Colors.white,
                  child: Stack(
                    children: [
                      // Draw the captured image in the exact coordinates it was in the PDF
                      if (focusSpace.imagePath != null && File(focusSpace.imagePath!).existsSync())
                        Positioned(
                          left: focusSpace.rect.left,
                          top: focusSpace.rect.top,
                          child: Image.file(
                            File(focusSpace.imagePath!),
                            width: focusSpace.rect.width,
                            height: focusSpace.rect.height,
                            fit: BoxFit.fill,
                          ),
                        ),
                      
                      // Draw the strokes
                      CustomPaint(
                        painter: StrokePainter(
                          strokes: drawingState.strokes,
                          currentStroke: _currentStroke,
                          currentState: drawingState,
                          backgroundColor: Colors.transparent,
                        ),
                        size: const Size(5000, 5000),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  final List<Color> _presetColors = [
    Colors.black,
    Colors.red,
    Colors.blue,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.pink,
    Colors.cyan,
  ];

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

  Widget _buildToolBtn(BuildContext context, DrawingTool tool, IconData icon, String tooltip) {
    final drawingState = ref.watch(drawingProvider);
    final isSelected = drawingState.currentTool == tool;
    
    return IconButton(
      icon: Icon(icon, color: isSelected ? Colors.blueAccent : null),
      tooltip: tooltip,
      onPressed: () {
        ref.read(drawingProvider.notifier).setTool(tool);
      },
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
                color: color.withOpacity(0.5),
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

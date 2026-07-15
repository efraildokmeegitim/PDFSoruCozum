import re

with open('lib/features/pdf_reader/presentation/widgets/drawing_canvas.dart', 'r') as f:
    content = f.read()

sticker_logic = """    if (state.currentTool == DrawingTool.stamp) {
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
    }"""

content = content.replace("""    if (state.currentTool == DrawingTool.stamp) {
      final timer = TimerModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        position: details.localPosition,
      );
      ref.read(drawingProvider.notifier).addTimer(timer);
      return;
    }""", sticker_logic)


paint_logic = """      if (tool == DrawingTool.sticker && text != null) {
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

      if (tool == DrawingTool.stamp && text != null) {"""

content = content.replace("      if (tool == DrawingTool.stamp && text != null) {", paint_logic)

with open('lib/features/pdf_reader/presentation/widgets/drawing_canvas.dart', 'w') as f:
    f.write(content)

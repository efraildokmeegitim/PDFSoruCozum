  Timer? _shapeSnapTimer;
  bool _isSnapped = false;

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

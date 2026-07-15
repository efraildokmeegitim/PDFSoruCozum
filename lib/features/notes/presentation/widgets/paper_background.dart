import 'package:flutter/material.dart';
import 'dart:ui';

enum PaperStyle { blank, lined, grid, dotted, cornell, planner }

class PaperBackground extends StatelessWidget {
  final Widget child;
  final PaperStyle style;
  final double spacing;

  const PaperBackground({
    super.key, 
    required this.child, 
    this.style = PaperStyle.blank,
    this.spacing = 24.0,
  });

  @override
  Widget build(BuildContext context) {
    if (style == PaperStyle.blank) return child;
    return CustomPaint(
      painter: _PaperPainter(
        style: style,
        spacing: spacing,
        lineColor: Theme.of(context).dividerTheme.color?.withValues(alpha: 0.3) ?? Colors.grey.withValues(alpha: 0.2),
      ),
      child: child,
    );
  }
}

class _PaperPainter extends CustomPainter {
  final PaperStyle style;
  final double spacing;
  final Color lineColor;

  _PaperPainter({required this.style, required this.spacing, required this.lineColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.0;

    if (style == PaperStyle.lined) {
      for (double y = spacing; y < size.height; y += spacing) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      }
    } else if (style == PaperStyle.grid) {
      for (double y = spacing; y < size.height; y += spacing) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      }
      for (double x = spacing; x < size.width; x += spacing) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      }
    } else if (style == PaperStyle.dotted) {
      paint.strokeCap = StrokeCap.round;
      paint.strokeWidth = 2.0;
      for (double y = spacing; y < size.height; y += spacing) {
        for (double x = spacing; x < size.width; x += spacing) {
          canvas.drawPoints(PointMode.points, [Offset(x, y)], paint);
        }
      }
    } else if (style == PaperStyle.cornell) {
      // Top title margin (15% height)
      final topMargin = size.height * 0.15;
      // Left margin (30% width)
      final leftMargin = size.width * 0.30;
      // Bottom summary margin (20% height)
      final bottomMargin = size.height * 0.80;

      final thickPaint = Paint()
        ..color = lineColor.withValues(alpha: 0.8)
        ..strokeWidth = 2.0;

      // Draw thick separator lines
      canvas.drawLine(Offset(0, topMargin), Offset(size.width, topMargin), thickPaint); // Top title separator
      canvas.drawLine(Offset(0, bottomMargin), Offset(size.width, bottomMargin), thickPaint); // Bottom summary separator
      canvas.drawLine(Offset(leftMargin, topMargin), Offset(leftMargin, bottomMargin), thickPaint); // Vertical separator

      // Fill main notes section with lines based on spacing
      for (double y = topMargin + spacing; y < bottomMargin; y += spacing) {
        canvas.drawLine(Offset(leftMargin, y), Offset(size.width, y), paint);
      }
    } else if (style == PaperStyle.planner) {
      // Hourly planner lines
      final topMargin = size.height * 0.1;
      final thickPaint = Paint()
        ..color = lineColor.withValues(alpha: 0.8)
        ..strokeWidth = 2.0;
      
      canvas.drawLine(Offset(0, topMargin), Offset(size.width, topMargin), thickPaint);
      
      final textPainter = TextPainter(textDirection: TextDirection.ltr);
      int hour = 8; // Start at 8 AM

      for (double y = topMargin + spacing; y < size.height; y += spacing) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
        
        // Draw time labels on the left margin
        final textSpan = TextSpan(
          text: '${hour.toString().padLeft(2, '0')}:00',
          style: TextStyle(color: lineColor.withValues(alpha: 0.8), fontSize: spacing * 0.4),
        );
        textPainter.text = textSpan;
        textPainter.layout();
        textPainter.paint(canvas, Offset(8, y - textPainter.height - 2));
        
        hour++;
        if (hour > 23) hour = 0;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PaperPainter oldDelegate) {
    return oldDelegate.style != style || oldDelegate.lineColor != lineColor || oldDelegate.spacing != spacing;
  }
}

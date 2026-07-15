import 'package:flutter/material.dart';
import 'package:perfect_freehand/perfect_freehand.dart';

enum DrawingTool { pointer, pen, highlighter, eraser, shapes, ruler, lasso, stamp, focus, sticker }

class StrokeModel {
  final List<PointVector> points;
  final Color color;
  final double strokeWidth;
  final DrawingTool tool;
  final String? text;
  final String? focusSpaceId;

  StrokeModel({
    required this.points,
    required this.color,
    required this.strokeWidth,
    required this.tool,
    this.text,
    this.focusSpaceId,
  });

  StrokeModel copyWith({
    List<PointVector>? points,
    Color? color,
    double? strokeWidth,
    DrawingTool? tool,
    String? text,
    String? focusSpaceId,
  }) {
    return StrokeModel(
      points: points ?? this.points,
      color: color ?? this.color,
      strokeWidth: strokeWidth ?? this.strokeWidth,
      tool: tool ?? this.tool,
      text: text ?? this.text,
      focusSpaceId: focusSpaceId ?? this.focusSpaceId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'points': points.map((p) => {'x': p.dx, 'y': p.dy}).toList(),
      'color': color.value,
      'strokeWidth': strokeWidth,
      'tool': tool.index,
      'text': text,
      'focusSpaceId': focusSpaceId,
    };
  }

  factory StrokeModel.fromJson(Map<String, dynamic> json) {
    return StrokeModel(
      points: (json['points'] as List).map((p) => PointVector((p['x'] as num).toDouble(), (p['y'] as num).toDouble())).toList(),
      color: Color(json['color']),
      strokeWidth: (json['strokeWidth'] as num).toDouble(),
      tool: DrawingTool.values[json['tool']],
      text: json['text'],
      focusSpaceId: json['focusSpaceId'],
    );
  }
}

class FocusSpaceModel {
  final String id;
  final Rect rect;
  final String? imagePath;

  FocusSpaceModel({
    required this.id,
    required this.rect,
    this.imagePath,
  });

  FocusSpaceModel copyWith({
    Rect? rect,
    String? imagePath,
  }) {
    return FocusSpaceModel(
      id: id,
      rect: rect ?? this.rect,
      imagePath: imagePath ?? this.imagePath,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'rect': {
        'left': rect.left,
        'top': rect.top,
        'right': rect.right,
        'bottom': rect.bottom,
      },
      'imagePath': imagePath,
    };
  }

  factory FocusSpaceModel.fromJson(Map<String, dynamic> json) {
    return FocusSpaceModel(
      id: json['id'],
      rect: Rect.fromLTRB(
        (json['rect']['left'] as num).toDouble(),
        (json['rect']['top'] as num).toDouble(),
        (json['rect']['right'] as num).toDouble(),
        (json['rect']['bottom'] as num).toDouble(),
      ),
      imagePath: json['imagePath'],
    );
  }
}

class TimerModel {
  final String id;
  final Offset position;
  final int seconds;
  final bool isRunning;

  TimerModel({
    required this.id,
    required this.position,
    this.seconds = 0,
    this.isRunning = false,
  });

  TimerModel copyWith({
    Offset? position,
    int? seconds,
    bool? isRunning,
  }) {
    return TimerModel(
      id: id,
      position: position ?? this.position,
      seconds: seconds ?? this.seconds,
      isRunning: isRunning ?? this.isRunning,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'position': {'dx': position.dx, 'dy': position.dy},
      'seconds': seconds,
      'isRunning': isRunning,
    };
  }

  factory TimerModel.fromJson(Map<String, dynamic> json) {
    return TimerModel(
      id: json['id'],
      position: Offset((json['position']['dx'] as num).toDouble(), (json['position']['dy'] as num).toDouble()),
      seconds: json['seconds'],
      isRunning: json['isRunning'],
    );
  }
}

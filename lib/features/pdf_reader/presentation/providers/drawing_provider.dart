import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/stroke_model.dart';
import 'dart:async';

class DrawingState {
  final List<StrokeModel> strokes;
  final List<StrokeModel> redoStack;
  final DrawingTool currentTool;
  final Color currentColor;
  final double currentStrokeWidth;
  final bool beautifyHandwriting;
  final bool isStylusOnly;
  final List<TimerModel> timers;
  final Rect? focusRect;
  final String? currentSticker;
  final bool isStrokesVisible;
  final List<FocusSpaceModel> focusSpaces;
  final String? activeFocusSpaceId;

  DrawingState({
    this.strokes = const [],
    this.redoStack = const [],
    this.currentTool = DrawingTool.pointer,
    this.currentColor = Colors.black,
    this.currentStrokeWidth = 2.0,
    this.beautifyHandwriting = false,
    this.isStylusOnly = false,
    this.timers = const [],
    this.focusRect,
    this.currentSticker,
    this.isStrokesVisible = true,
    this.focusSpaces = const [],
    this.activeFocusSpaceId,
  });

  DrawingState copyWith({
    List<StrokeModel>? strokes,
    List<StrokeModel>? redoStack,
    DrawingTool? currentTool,
    Color? currentColor,
    double? currentStrokeWidth,
    bool? beautifyHandwriting,
    bool? isStylusOnly,
    List<TimerModel>? timers,
    Rect? focusRect,
    bool clearFocus = false,
    String? currentSticker,
    bool? isStrokesVisible,
    List<FocusSpaceModel>? focusSpaces,
    String? activeFocusSpaceId,
    bool clearActiveFocusSpaceId = false,
  }) {
    return DrawingState(
      strokes: strokes ?? this.strokes,
      redoStack: redoStack ?? this.redoStack,
      currentTool: currentTool ?? this.currentTool,
      currentColor: currentColor ?? this.currentColor,
      currentStrokeWidth: currentStrokeWidth ?? this.currentStrokeWidth,
      beautifyHandwriting: beautifyHandwriting ?? this.beautifyHandwriting,
      isStylusOnly: isStylusOnly ?? this.isStylusOnly,
      timers: timers ?? this.timers,
      focusRect: clearFocus ? null : (focusRect ?? this.focusRect),
      currentSticker: currentSticker ?? this.currentSticker,
      isStrokesVisible: isStrokesVisible ?? this.isStrokesVisible,
      focusSpaces: focusSpaces ?? this.focusSpaces,
      activeFocusSpaceId: clearActiveFocusSpaceId ? null : (activeFocusSpaceId ?? this.activeFocusSpaceId),
    );
  }
}

final drawingProvider = NotifierProvider<DrawingNotifier, DrawingState>(DrawingNotifier.new);

class DrawingNotifier extends Notifier<DrawingState> {
  Timer? _timer;

  @override
  DrawingState build() {
    ref.onDispose(() {
      _timer?.cancel();
    });
    return DrawingState();
  }

  void setTool(DrawingTool tool) {
    state = state.copyWith(currentTool: tool);
  }

  void setSticker(String sticker) {
    state = state.copyWith(currentSticker: sticker, currentTool: DrawingTool.sticker);
  }

  void setColor(Color color) {
    state = state.copyWith(currentColor: color);
  }

  void setStrokeWidth(double width) {
    state = state.copyWith(currentStrokeWidth: width);
  }

  void toggleBeautify() {
    state = state.copyWith(beautifyHandwriting: !state.beautifyHandwriting);
  }

  void toggleStylusOnly() {
    state = state.copyWith(isStylusOnly: !state.isStylusOnly);
  }

  void addTimer(TimerModel timer) {
    state = state.copyWith(
      timers: [...state.timers, timer],
      currentTool: DrawingTool.pointer, // Switch back to pointer after placing timer
    );
  }

  void updateTimer(String id, int seconds, bool isRunning) {
    final newTimers = state.timers.map((t) {
      if (t.id == id) {
        return t.copyWith(seconds: seconds, isRunning: isRunning);
      }
      return t;
    }).toList();
    state = state.copyWith(timers: newTimers);
  }

  void removeTimer(String id) {
    state = state.copyWith(timers: state.timers.where((t) => t.id != id).toList());
  }

  void createFocusSpace(Rect rect, String imagePath) {
    final newId = DateTime.now().millisecondsSinceEpoch.toString();
    final newFocusSpace = FocusSpaceModel(
      id: newId,
      rect: rect,
      imagePath: imagePath,
    );

    state = state.copyWith(
      currentTool: DrawingTool.pointer,
      focusSpaces: [...state.focusSpaces, newFocusSpace],
      activeFocusSpaceId: newId,
    );
  }

  void setActiveFocusSpaceId(String? id) {
    state = state.copyWith(
      activeFocusSpaceId: id,
      clearActiveFocusSpaceId: id == null,
    );
  }

  void addStroke(StrokeModel stroke) {
    state = state.copyWith(
      strokes: [...state.strokes, stroke],
      redoStack: [],
    );
  }

  void undo() {
    if (state.strokes.isEmpty) return;
    final strokes = List<StrokeModel>.from(state.strokes);
    final lastStroke = strokes.removeLast();
    
    state = state.copyWith(
      strokes: strokes,
      redoStack: [...state.redoStack, lastStroke],
    );
  }

  void redo() {
    if (state.redoStack.isEmpty) return;
    final redoStack = List<StrokeModel>.from(state.redoStack);
    final nextStroke = redoStack.removeLast();
    
    state = state.copyWith(
      strokes: [...state.strokes, nextStroke],
      redoStack: redoStack,
    );
  }

  void toggleStrokesVisibility() {
    state = state.copyWith(isStrokesVisible: !state.isStrokesVisible);
  }

  void clear() {
    state = state.copyWith(strokes: [], redoStack: []);
  }
}

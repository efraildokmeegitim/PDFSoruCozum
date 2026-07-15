import 'package:flutter/material.dart';

class ResizableEmbedWrapper extends StatefulWidget {
  final Widget child;
  final double initialWidth;
  final double initialHeight;
  final Function(double width, double height)? onResizeEnd;

  const ResizableEmbedWrapper({
    super.key,
    required this.child,
    this.initialWidth = 500,
    this.initialHeight = 300,
    this.onResizeEnd,
  });

  @override
  State<ResizableEmbedWrapper> createState() => _ResizableEmbedWrapperState();
}

class _ResizableEmbedWrapperState extends State<ResizableEmbedWrapper> {
  late double _width;
  late double _height;
  bool _isResizing = false;

  @override
  void initState() {
    super.initState();
    _width = widget.initialWidth;
    _height = widget.initialHeight;
  }

  @override
  void didUpdateWidget(covariant ResizableEmbedWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isResizing) {
      if (oldWidget.initialWidth != widget.initialWidth) {
        _width = widget.initialWidth;
      }
      if (oldWidget.initialHeight != widget.initialHeight) {
        _height = widget.initialHeight;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          SizedBox(
            width: _width,
            height: _height,
            child: widget.child,
          ),
          // Drag handle at bottom right
          Positioned(
            right: 0,
            bottom: 0,
            child: GestureDetector(
              onPanStart: (_) {
                setState(() => _isResizing = true);
              },
              onPanUpdate: (details) {
                setState(() {
                  _width = (_width + details.delta.dx).clamp(200.0, 1200.0);
                  _height = (_height + details.delta.dy).clamp(100.0, 1000.0);
                });
              },
              onPanEnd: (_) {
                setState(() => _isResizing = false);
                widget.onResizeEnd?.call(_width, _height);
              },
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: const Center(
                  child: Icon(Icons.open_in_full, size: 16, color: Colors.blueAccent),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

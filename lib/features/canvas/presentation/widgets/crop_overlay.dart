import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class CropOverlay extends StatefulWidget {
  final File screenshotFile;

  const CropOverlay({Key? key, required this.screenshotFile}) : super(key: key);

  @override
  State<CropOverlay> createState() => _CropOverlayState();
}

class _CropOverlayState extends State<CropOverlay> {
  bool _isLassoMode = true;
  List<Offset> _points = [];
  Rect? _rect;
  Offset? _startPoint;
  ui.Image? _image;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  Future<void> _loadImage() async {
    final bytes = await widget.screenshotFile.readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    setState(() {
      _image = frame.image;
    });
  }

  Future<void> _processCrop() async {
    if (_image == null) return;
    if (_points.isEmpty && _rect == null) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      final bytes = await widget.screenshotFile.readAsBytes();
      final decodedImage = img.decodeImage(bytes);
      
      if (decodedImage == null) {
        if (mounted) Navigator.pop(context);
        return;
      }

      img.Image croppedImage;

      if (_isLassoMode && _points.isNotEmpty) {
        // Find bounding box of lasso
        double minX = _points.first.dx;
        double minY = _points.first.dy;
        double maxX = minX;
        double maxY = minY;
        
        for (var p in _points) {
          if (p.dx < minX) minX = p.dx;
          if (p.dx > maxX) maxX = p.dx;
          if (p.dy < minY) minY = p.dy;
          if (p.dy > maxY) maxY = p.dy;
        }
        
        final rect = Rect.fromLTRB(minX, minY, maxX, maxY);
        croppedImage = img.copyCrop(
          decodedImage,
          x: rect.left.toInt(),
          y: rect.top.toInt(),
          width: rect.width.toInt(),
          height: rect.height.toInt(),
        );

        // TODO: Actually mask the image pixels outside the polygon (Lasso).
        // For a basic implementation, the bounding box of the lasso is used.
        // Doing full polygon masking in Dart 'image' package requires checking if each pixel is inside the polygon.
      } else if (!_isLassoMode && _rect != null) {
        croppedImage = img.copyCrop(
          decodedImage,
          x: _rect!.left.toInt(),
          y: _rect!.top.toInt(),
          width: _rect!.width.toInt(),
          height: _rect!.height.toInt(),
        );
      } else {
        if (mounted) Navigator.pop(context);
        return;
      }

      final pngBytes = img.encodePng(croppedImage);
      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/crop_${DateTime.now().millisecondsSinceEpoch}.png');
      await tempFile.writeAsBytes(pngBytes);

      if (mounted) {
        Navigator.pop(context, tempFile.path);
      }
    } catch (e) {
      print('Crop error: $e');
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_image == null) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onPanStart: (details) {
                setState(() {
                  if (_isLassoMode) {
                    _points = [details.localPosition];
                  } else {
                    _startPoint = details.localPosition;
                    _rect = Rect.fromPoints(_startPoint!, _startPoint!);
                  }
                });
              },
              onPanUpdate: (details) {
                setState(() {
                  if (_isLassoMode) {
                    _points.add(details.localPosition);
                  } else {
                    _rect = Rect.fromPoints(_startPoint!, details.localPosition);
                  }
                });
              },
              onPanEnd: (details) {
                _processCrop();
              },
              child: CustomPaint(
                painter: _CropPainter(
                  image: _image!,
                  points: _points,
                  rect: _rect,
                  isLassoMode: _isLassoMode,
                ),
                size: Size.infinite,
              ),
            ),
          ),
          if (_isProcessing)
            const Positioned.fill(
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),
          Positioned(
            top: 40,
            right: 40,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  ToggleButtons(
                    isSelected: [_isLassoMode, !_isLassoMode],
                    onPressed: (index) {
                      setState(() {
                        _isLassoMode = index == 0;
                        _points.clear();
                        _rect = null;
                      });
                    },
                    children: const [
                      Icon(Icons.gesture), // Lasso
                      Icon(Icons.crop_square), // Rect
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CropPainter extends CustomPainter {
  final ui.Image image;
  final List<Offset> points;
  final Rect? rect;
  final bool isLassoMode;

  _CropPainter({
    required this.image,
    required this.points,
    this.rect,
    required this.isLassoMode,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw background image
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint(),
    );

    // Draw dark overlay
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = Colors.black54,
    );

    // Punch hole for the selection
    if (isLassoMode && points.isNotEmpty) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (var p in points) {
        path.lineTo(p.dx, p.dy);
      }
      path.close();

      canvas.saveLayer(Rect.fromLTWH(0, 0, size.width, size.height), Paint());
      canvas.drawPath(path, Paint()..blendMode = BlendMode.clear);
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Rect.fromLTWH(0, 0, size.width, size.height),
        Paint()..blendMode = BlendMode.dstOver,
      );
      canvas.restore();

      // Draw dashed line around it
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    } else if (!isLassoMode && rect != null) {
      canvas.saveLayer(Rect.fromLTWH(0, 0, size.width, size.height), Paint());
      canvas.drawRect(rect!, Paint()..blendMode = BlendMode.clear);
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Rect.fromLTWH(0, 0, size.width, size.height),
        Paint()..blendMode = BlendMode.dstOver,
      );
      canvas.restore();

      canvas.drawRect(
        rect!,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CropPainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.rect != rect || oldDelegate.isLassoMode != isLassoMode;
  }
}

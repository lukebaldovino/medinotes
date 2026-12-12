import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Full-screen square cropper for profile pictures.
///
/// The user pinches to zoom, drags to reposition, and can rotate in 90° steps.
/// Pops with the cropped image as a temporary PNG [File], or `null` if cancelled.
/// Pure Flutter, so it needs no extra packages or Android setup.
class PhotoCropScreen extends StatefulWidget {
  final File imageFile;

  /// Width and height of the saved image, in pixels. Small sources are never upscaled.
  final int outputSize;

  const PhotoCropScreen({
    super.key,
    required this.imageFile,
    this.outputSize = 512,
  });

  static Future<File?> open(BuildContext context, File imageFile) {
    return Navigator.of(context).push<File>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => PhotoCropScreen(imageFile: imageFile),
      ),
    );
  }

  @override
  State<PhotoCropScreen> createState() => _PhotoCropScreenState();
}

class _PhotoCropScreenState extends State<PhotoCropScreen> {
  final TransformationController _controller = TransformationController();

  ui.Image? _image;
  String? _loadError;
  bool _isSaving = false;
  bool _isFitted = false;
  double _viewportSize = 0;
  double _minScale = 1;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void dispose() {
    _controller.dispose();
    _image?.dispose();
    super.dispose();
  }

  Future<void> _loadImage() async {
    try {
      final bytes = await widget.imageFile.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      setState(() => _image = frame.image);
    } catch (e) {
      if (mounted) setState(() => _loadError = 'Could not open this photo: $e');
    }
  }

  /// Scales the image so it just covers the crop square, centered.
  void _fitToViewport(double viewport) {
    final image = _image;
    if (image == null || viewport <= 0) return;
    final scale = math.max(viewport / image.width, viewport / image.height);
    final dx = (viewport - image.width * scale) / 2;
    final dy = (viewport - image.height * scale) / 2;

    setState(() {
      _viewportSize = viewport;
      _minScale = scale;
      _controller.value = Matrix4.identity()
        ..setEntry(0, 0, scale)
        ..setEntry(1, 1, scale)
        ..setEntry(0, 3, dx)
        ..setEntry(1, 3, dy);
      _isFitted = true;
    });
  }

  Future<void> _rotateClockwise() async {
    final source = _image;
    if (source == null || _isSaving) return;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.translate(source.height.toDouble(), 0);
    canvas.rotate(math.pi / 2);
    canvas.drawImage(source, Offset.zero, Paint()..filterQuality = FilterQuality.high);
    final picture = recorder.endRecording();
    final rotated = await picture.toImage(source.height, source.width);
    picture.dispose();

    if (!mounted) {
      rotated.dispose();
      return;
    }
    setState(() {
      _image = rotated;
      _isFitted = false;
    });
    // Dispose the old image only after the frame showing the new one.
    WidgetsBinding.instance.addPostFrameCallback((_) => source.dispose());
  }

  Future<void> _cropAndReturn() async {
    final image = _image;
    if (image == null || _viewportSize <= 0 || _isSaving) return;
    setState(() => _isSaving = true);

    try {
      // No rotation or skew is possible, so the matrix is just scale + translate.
      final m = _controller.value.storage;
      final scale = m[0];
      final tx = m[12];
      final ty = m[13];

      final maxSide = math.min(image.width, image.height).toDouble();
      final side = math.min(_viewportSize / scale, maxSide);
      final left = (-tx / scale).clamp(0.0, image.width - side).toDouble();
      final top = (-ty / scale).clamp(0.0, image.height - side).toDouble();
      final outputSize = math.max(1, math.min(widget.outputSize, side.round()));

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(left, top, side, side),
        Rect.fromLTWH(0, 0, outputSize.toDouble(), outputSize.toDouble()),
        Paint()..filterQuality = FilterQuality.high,
      );
      final picture = recorder.endRecording();
      final cropped = await picture.toImage(outputSize, outputSize);
      picture.dispose();

      final byteData = await cropped.toByteData(format: ui.ImageByteFormat.png);
      cropped.dispose();
      if (byteData == null) throw StateError('Could not encode the cropped photo.');

      final tempDir = await getTemporaryDirectory();
      final file = File(
        p.join(tempDir.path, 'cropped_${DateTime.now().millisecondsSinceEpoch}.png'),
      );
      await file.writeAsBytes(byteData.buffer.asUint8List(), flush: true);

      if (!mounted) return;
      Navigator.of(context).pop(file);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to crop photo: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Crop Photo'),
        actions: [
          IconButton(
            icon: const Icon(Icons.rotate_right_rounded),
            tooltip: 'Rotate',
            onPressed: image == null || _isSaving ? null : _rotateClockwise,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _loadError != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          _loadError!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ),
                    )
                  : image == null
                      ? const Center(child: CircularProgressIndicator(color: Colors.white))
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            final viewport = math.max(
                              0.0,
                              math.min(constraints.maxWidth, constraints.maxHeight) - 32,
                            );
                            if (viewport > 0 && (!_isFitted || viewport != _viewportSize)) {
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (mounted) _fitToViewport(viewport);
                              });
                            }
                            return Center(
                              child: SizedBox.square(
                                dimension: viewport,
                                child: Opacity(
                                  opacity: _isFitted ? 1 : 0,
                                  child: Stack(
                                    children: [
                                      Positioned.fill(
                                        child: InteractiveViewer(
                                          transformationController: _controller,
                                          constrained: false,
                                          boundaryMargin: EdgeInsets.zero,
                                          minScale: _minScale,
                                          maxScale: _minScale * 6,
                                          clipBehavior: Clip.hardEdge,
                                          child: SizedBox(
                                            width: image.width.toDouble(),
                                            height: image.height.toDouble(),
                                            child: RawImage(image: image, fit: BoxFit.fill),
                                          ),
                                        ),
                                      ),
                                      Positioned.fill(
                                        child: IgnorePointer(
                                          child: CustomPaint(painter: _CircleMaskPainter()),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'Pinch to zoom and drag to position your face inside the circle.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54),
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: image == null || _isSaving ? null : _cropAndReturn,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2.5),
                            )
                          : const Text('Use Photo'),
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
}

/// Darkens the corners of the crop square and outlines the circle the avatar will show.
class _CircleMaskPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shade = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect)
      ..addOval(rect);
    canvas.drawPath(shade, Paint()..color = Colors.black.withValues(alpha: 0.55));
    canvas.drawOval(
      rect.deflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: 0.9),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// Paints a static [painter] once into a raster image (at the device pixel
/// ratio) and then just draws that image.
///
/// For procedural backgrounds with many path segments (wood grain, the wire
/// spiral). On the web every frame replays every layer's picture, even
/// layers behind a RepaintBoundary, so while the learner writes (one frame
/// per pen sample) or a page turns, a heavy background is re-rasterised on
/// each frame; an image is one cheap blit. The image is rebuilt only when
/// the size, the pixel ratio or the painter (by [CustomPainter.shouldRepaint])
/// changes. Two of these with the same (constant) painter, size and ratio have
/// one image: the desk under the closed notebook and the app's own.
class RasterizedPaint extends StatefulWidget {
  const RasterizedPaint({super.key, required this.painter});

  final CustomPainter painter;

  @override
  State<RasterizedPaint> createState() => _RasterizedPaintState();
}

class _RasterizedPaintState extends State<RasterizedPaint> {
  /// The states that have an image now.
  static final _all = <_RasterizedPaintState>{};

  ui.Image? _image;
  Size? _size;
  double? _dpr;
  CustomPainter? _painter;

  /// How many times the image was rasterised (diagnostics).
  int rasterisations = 0;

  @override
  void dispose() {
    _all.remove(this);
    _image?.dispose();
    super.dispose();
  }

  ui.Image? _imageFor(Size size, double dpr) {
    if (size.isEmpty || !size.isFinite) return null;
    final p = _painter;
    final stale = _image == null ||
        size != _size ||
        dpr != _dpr ||
        p == null ||
        (!identical(p, widget.painter) &&
            (p.runtimeType != widget.painter.runtimeType || widget.painter.shouldRepaint(p)));
    if (!stale) return _image;
    final image = _shared(size, dpr) ?? _rasterise(size, dpr);
    _image?.dispose();
    _image = image;
    _size = size;
    _dpr = dpr;
    _painter = widget.painter;
    _all.add(this);
    return image;
  }

  ui.Image? _shared(Size size, double dpr) {
    for (final o in _all) {
      if (!identical(o, this) && identical(o._painter, widget.painter) && o._size == size && o._dpr == dpr) return o._image!.clone();
    }
    return null;
  }

  ui.Image _rasterise(Size size, double dpr) {
    final w = (size.width * dpr).ceil();
    final h = (size.height * dpr).ceil();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(dpr);
    widget.painter.paint(canvas, size);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(w, h);
    picture.dispose();
    rasterisations++;
    return image;
  }

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
    return LayoutBuilder(
      builder: (context, c) {
        final image = _imageFor(c.biggest, dpr);
        if (image == null) return const SizedBox.shrink();
        return RepaintBoundary(
          child: RawImage(image: image, scale: dpr, width: c.maxWidth, height: c.maxHeight, fit: BoxFit.fill),
        );
      },
    );
  }
}

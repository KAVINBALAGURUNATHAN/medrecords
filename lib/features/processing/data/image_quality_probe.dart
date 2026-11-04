import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../domain/page_image_renderer.dart';
import '../domain/page_quality.dart';

/// A page image ready for the cloud check: measured, identifier lines
/// blacked out, scaled and JPEG-encoded. Held in memory only.
class PreparedPage {
  const PreparedPage({required this.jpeg, required this.width, required this.height, required this.measures});

  final Uint8List jpeg;

  /// Upright size of the source image (the OCR box space), in pixels.
  final int width;
  final int height;
  final ImageMeasures measures;
}

/// Input for [ImageQualityProbe.prepare]: an encoded photo, or raw BGRA
/// pixels of a rendered PDF page. Boxes are in the source image's pixels
/// (as OCR reported them).
class PageImageSource {
  const PageImageSource.encoded(Uint8List this.encoded)
      : bgra = null,
        width = 0,
        height = 0;

  const PageImageSource.bgra(Uint8List this.bgra, this.width, this.height) : encoded = null;

  final Uint8List? encoded;
  final Uint8List? bgra;
  final int width;
  final int height;
}

/// A page image and a hash of its source (the cache key).
class LoadedPageImage {
  const LoadedPageImage({required this.source, required this.hash});

  final PageImageSource source;

  /// SHA-256 of the photo, or of the PDF plus the page number.
  final String hash;
}

/// The page images of one record (photos, or rendered PDF pages).
abstract interface class PageImageSet {
  Future<int> pageCount();

  /// 1-based [page]; null when it cannot be loaded.
  Future<LoadedPageImage?> load(int page);

  Future<void> close();
}

/// On-device image measures (no extra dependencies: package:image only)
/// and preparation of the page image that is sent. Every heavy step runs
/// in a background isolate.
abstract final class ImageQualityProbe {
  /// Measures are taken on a copy with this long edge, so thresholds do not
  /// depend on the camera's resolution.
  static const measureLongEdge = 1000;

  /// Grid cell (pixels on the measured copy) for finding marks no OCR box
  /// covers.
  static const _cell = 25;

  /// Prepares one page in a background isolate. [textBoxes] and [masks]
  /// are [left, top, right, bottom] in source pixels; masks (identifier
  /// lines) are painted black before encoding. Returns null when the image
  /// cannot be decoded.
  static Future<PreparedPage?> prepare(
    PageImageSource source, {
    List<List<double>> textBoxes = const [],
    List<List<double>> masks = const [],
    int longEdge = cloudLongEdge,
    int quality = cloudJpegQuality,
  }) =>
      Isolate.run(() => prepareSync(source, textBoxes: textBoxes, masks: masks, longEdge: longEdge, quality: quality));

  static PreparedPage? prepareSync(
    PageImageSource source, {
    List<List<double>> textBoxes = const [],
    List<List<double>> masks = const [],
    int longEdge = cloudLongEdge,
    int quality = cloudJpegQuality,
  }) {
    final image = _decode(source);
    if (image == null) return null;
    final w = image.width.toDouble(), h = image.height.toDouble();
    PageBox norm(List<double> b) => PageBox.fromPixels(b[0], b[1], b[2], b[3], w, h);
    final measures = measure(image, [for (final b in textBoxes) norm(b)]);
    for (final m in masks) {
      // A little margin so no digit edge stays readable.
      final pad = max(2.0, (m[3] - m[1]) * 0.15);
      img.fillRect(
        image,
        x1: max(0, (m[0] - pad).floor()),
        y1: max(0, (m[1] - pad).floor()),
        x2: min(image.width - 1, (m[2] + pad).ceil()),
        y2: min(image.height - 1, (m[3] + pad).ceil()),
        color: img.ColorRgb8(0, 0, 0),
      );
    }
    final scale = longEdge / max(image.width, image.height);
    final out = scale < 1
        ? img.copyResize(
            image,
            width: max(1, (image.width * scale).round()),
            height: max(1, (image.height * scale).round()),
            interpolation: img.Interpolation.average,
          )
        : image;
    return PreparedPage(
      jpeg: img.encodeJpg(out, quality: quality),
      width: image.width,
      height: image.height,
      measures: measures,
    );
  }

  static img.Image? _decode(PageImageSource s) {
    if (s.bgra case final px?) {
      return img.Image.fromBytes(
        width: s.width,
        height: s.height,
        bytes: px.buffer,
        bytesOffset: px.offsetInBytes,
        numChannels: 4,
        order: img.ChannelOrder.bgra,
      );
    }
    try {
      final decoded = img.decodeImage(s.encoded!);
      // ML Kit reads photos upright (EXIF orientation applied), so boxes
      // match the baked image.
      return decoded == null ? null : img.bakeOrientation(decoded);
    } catch (_) {
      return null;
    }
  }

  /// Sharpness, contrast and marks without OCR text on [image]. [textBoxes]
  /// are OCR row boxes in 0-1000 of the image.
  static ImageMeasures measure(img.Image image, List<PageBox> textBoxes) {
    final scale = measureLongEdge / max(image.width, image.height);
    final small = scale < 1
        ? img.copyResize(
            image,
            width: max(1, (image.width * scale).round()),
            height: max(1, (image.height * scale).round()),
            interpolation: img.Interpolation.average,
          )
        : image;
    final w = small.width, h = small.height;
    final lum = Uint8List(w * h);
    final hist = List<int>.filled(256, 0);
    var i = 0;
    for (final p in small) {
      final l = (0.299 * p.r + 0.587 * p.g + 0.114 * p.b).round().clamp(0, 255);
      lum[i++] = l;
      hist[l]++;
    }
    int percentile(double q) {
      final target = (w * h * q).round();
      var acc = 0;
      for (var v = 0; v < 256; v++) {
        acc += hist[v];
        if (acc >= target) return v;
      }
      return 255;
    }

    // Paper is most of a page: the darkest 1% (ink) against the paper.
    final dark = percentile(0.01), paper = percentile(0.9);

    // Variance of the 4-neighbour Laplacian.
    var sum = 0.0, sumSq = 0.0, n = 0;
    for (var y = 1; y < h - 1; y++) {
      for (var x = 1; x < w - 1; x++) {
        final c = y * w + x;
        final v = lum[c - 1] + lum[c + 1] + lum[c - w] + lum[c + w] - 4 * lum[c];
        sum += v;
        sumSq += v * v;
        n++;
      }
    }
    final mean = n == 0 ? 0.0 : sum / n;
    final sharpness = n == 0 ? 0.0 : sumSq / n - mean * mean;

    return ImageMeasures(
      width: image.width,
      height: image.height,
      sharpness: sharpness,
      contrast: max(0, paper - dark).toDouble(),
      inkWithoutText: _inkWithoutText(lum, w, h, background: percentile(0.9), textBoxes: textBoxes),
    );
  }

  /// Grid cells with enough dark pixels that no (slightly grown) OCR box
  /// covers, merged into regions. Page borders are ignored (scanner edges,
  /// shadows). A crude signal: stamps, logos and rule lines count too.
  static List<PageBox> _inkWithoutText(
    Uint8List lum,
    int w,
    int h, {
    required int background,
    required List<PageBox> textBoxes,
  }) {
    final ink = max(0, min(160, background - 80));
    if (ink == 0) return const [];
    final covered = [for (final b in textBoxes) b.grow(12)];
    final cells = <PageBox>[];
    for (var cy = 0; cy + _cell <= h; cy += _cell) {
      for (var cx = 0; cx + _cell <= w; cx += _cell) {
        final box = PageBox.fromPixels(cx.toDouble(), cy.toDouble(), (cx + _cell).toDouble(), (cy + _cell).toDouble(),
            w.toDouble(), h.toDouble());
        if (box.x0 < 30 || box.y0 < 30 || box.x1 > 970 || box.y1 > 970) continue;
        if (covered.any(box.overlaps)) continue;
        var dark = 0;
        for (var y = cy; y < cy + _cell; y++) {
          for (var x = cx; x < cx + _cell; x++) {
            if (lum[y * w + x] <= ink) dark++;
          }
        }
        if (dark / (_cell * _cell) >= 0.04) cells.add(box);
      }
    }
    // Lone specks are noise; keep regions made of at least two cells.
    final merged = PageQualityAssessor.mergeRegions(cells, margin: 2);
    final cellArea = cells.isEmpty ? 0 : cells.first.width * cells.first.height;
    return [
      for (final r in merged)
        if (r.width * r.height >= cellArea * 2) r,
    ];
  }
}

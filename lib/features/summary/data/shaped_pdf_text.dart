import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/security/app_logger.dart';
import 'doctor_summary_pdf_fonts.dart';

/// Complex-script text for the doctor-summary PDF.
///
/// The pdf package places glyphs one by one (no OpenType shaping), so Tamil
/// prefix vowel signs (ெ ே ை) and conjuncts, and Devanagari matras and
/// conjuncts, come out wrong. Flutter's own text engine (HarfBuzz behind
/// dart:ui [ui.Paragraph]) shapes them correctly. Every text run (a pw.Text
/// or a label/value line) that contains Tamil or Devanagari is therefore
/// laid out with dart:ui at the exact width the PDF layout gives it,
/// rasterised at [ShapedTextCache.scale]x (216 dpi at 3x) and embedded as
/// an image. Latin-only text stays real PDF text.
///
/// Rasterising is async, PDF layout is synchronous: the document is built,
/// laid out and saved once with [ShapedTextCache] recording every
/// (text, style, width) it is asked for (unknown runs fall back to the old
/// per-glyph text), the recorded runs are rasterised, then the document is
/// built again, now finding every image in the cache.

/// Whether [s] contains characters that need complex-script shaping
/// (Tamil, Devanagari incl. Vedic / extended blocks).
bool needsShaping(String s) {
  for (final r in s.runes) {
    if ((r >= 0x0B80 && r <= 0x0BFF) || // Tamil
        (r >= 0x0900 && r <= 0x097F) || // Devanagari
        (r >= 0xA8E0 && r <= 0xA8FF) || // Devanagari Extended
        (r >= 0x11FC0 && r <= 0x11FFF)) {
      // Tamil Supplement
      return true;
    }
  }
  return false;
}

/// One styled piece of a shaped run.
class ShapedSpan {
  const ShapedSpan(this.text, {this.bold = false, required this.color});

  final String text;
  final bool bold;
  final PdfColor color;

  String get _key => '${bold ? 'b' : 'n'}${color.toInt().toRadixString(16)}:${text.length}:$text';
}

/// A rasterised run: straight (non-premultiplied) RGBA pixels and its size
/// in PDF points.
class ShapedImage {
  ShapedImage._(this.image, this.width, this.height, this.pixelWidth, this.pixelHeight, this.baselineShift);

  /// Shared by every use of the run, so the PDF embeds it once.
  final pw.ImageProvider image;

  /// Size in PDF points.
  final double width, height;

  /// Size in pixels.
  final int pixelWidth, pixelHeight;

  /// How far (points) the first baseline sits below where Helvetica text of
  /// the same size would have it (the Noto fonts have taller line metrics).
  /// The image is drawn this much higher, so shaped and plain cells in a
  /// table row share their baseline.
  final double baselineShift;
}

class _Request {
  _Request(this.spans, this.fontSize, this.maxWidth);
  final List<ShapedSpan> spans;
  final double fontSize;
  final double maxWidth; // double.infinity: not wrapped
}

/// Ascent of the PDF built-in Helvetica (em), where pw.Text puts its
/// first baseline.
const _helveticaAscent = 0.931;

/// dart:ui font families registered by [loadShapingFonts].
const shapingFontFamilies = (
  latin: 'MedRecordsPdfLatin',
  tamil: 'MedRecordsPdfTamil',
  devanagari: 'MedRecordsPdfDevanagari',
);

Future<bool>? _fontsLoaded;

/// Registers the bundled fonts with Flutter's text engine under
/// [shapingFontFamilies] (Roboto for Latin, Noto Sans Tamil / Devanagari),
/// once. Works the same in the app and in tests, where pubspec fonts are not
/// loaded. False if they cannot be loaded (the PDF then keeps the
/// unshaped per-glyph text).
Future<bool> loadShapingFonts([AssetBundle? bundle]) => _fontsLoaded ??= _loadFonts(bundle ?? rootBundle);

Future<bool> _loadFonts(AssetBundle bundle) async {
  try {
    final a = summaryPdfFontAssets;
    final latin = FontLoader(shapingFontFamilies.latin)
      ..addFont(bundle.load('assets/fonts/Roboto-Regular.ttf'))
      ..addFont(bundle.load('assets/fonts/Roboto-Bold.ttf'));
    final tamil = FontLoader(shapingFontFamilies.tamil)
      ..addFont(bundle.load(a.tamilRegular))
      ..addFont(bundle.load(a.tamilBold));
    final devanagari = FontLoader(shapingFontFamilies.devanagari)
      ..addFont(bundle.load(a.devanagariRegular))
      ..addFont(bundle.load(a.devanagariBold));
    await Future.wait([latin.load(), tamil.load(), devanagari.load()]);
    return true;
  } catch (e) {
    AppLogger.error('summary_pdf_shaping_fonts', e);
    _fontsLoaded = null; // try again next time
    return false;
  }
}

/// Cache of rasterised complex-script runs for one PDF, keyed by
/// (spans, font size, available width). See the library comment.
class ShapedTextCache {
  ShapedTextCache({this.scale = 3});

  /// Pixels per PDF point (3 = 216 dpi: sharp in print, small files).
  final double scale;

  final _images = <String, ShapedImage>{};
  final _pending = <String, _Request>{};

  /// Runs requested by a layout pass but not rasterised yet.
  bool get hasPending => _pending.isNotEmpty;

  /// Number of distinct rasterised runs.
  int get length => _images.length;

  /// Total pixels of all rasterised runs (for size checks).
  int get totalPixels => _images.values.fold(0, (sum, i) => sum + i.pixelWidth * i.pixelHeight);

  static String _key(List<ShapedSpan> spans, double fontSize, double maxWidth) =>
      '${fontSize.toStringAsFixed(2)}|${maxWidth.isFinite ? maxWidth.toStringAsFixed(2) : 'inf'}|'
      '${spans.map((s) => s._key).join('|')}';

  /// The image for [spans] at [maxWidth], or null (and the run is recorded
  /// for [rasterisePending]).
  ShapedImage? lookup(List<ShapedSpan> spans, double fontSize, double maxWidth) {
    final key = _key(spans, fontSize, maxWidth);
    final hit = _images[key];
    if (hit == null) _pending[key] ??= _Request(spans, fontSize, maxWidth);
    return hit;
  }

  /// A PDF widget for [spans]: the shaped image when it is cached for the
  /// width the layout gives it, otherwise [fallback] (per-glyph text) while
  /// the run is recorded.
  pw.Widget widget(List<ShapedSpan> spans, double fontSize, pw.Widget fallback) => pw.LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = constraints?.maxWidth ?? double.infinity;
          final hit = lookup(spans, fontSize, maxWidth);
          if (hit == null) return fallback;
          final image = pw.Image(hit.image, width: hit.width, height: hit.height, fit: pw.BoxFit.fill);
          // Takes up the height minus the shift; the image overflows upwards
          // into the space above (padding), keeping the baseline in line.
          return pw.SizedBox(
            width: hit.width,
            height: hit.height - hit.baselineShift,
            child: pw.OverflowBox(
              alignment: pw.Alignment.bottomLeft,
              minHeight: hit.height,
              maxHeight: hit.height,
              child: image,
            ),
          );
        },
      );

  /// Lays out and rasterises every recorded run with Flutter's text engine.
  /// Needs [loadShapingFonts] to have completed.
  Future<void> rasterisePending() async {
    final requests = Map.of(_pending);
    _pending.clear();
    for (final MapEntry(:key, value: r) in requests.entries) {
      _images[key] = await _rasterise(r);
    }
  }

  /// When the whole run has one colour, sets every pixel's RGB to it so
  /// only the alpha channel varies: the PDF stores colour and alpha as two
  /// deflated streams, and a constant colour stream is almost free. The
  /// look is unchanged (straight alpha decides coverage).
  static void _flattenColour(Uint8List rgba, List<ShapedSpan> spans) {
    final c = spans.first.color.toInt();
    if (spans.any((s) => s.color.toInt() != c)) return;
    final r = (c >> 16) & 0xFF, g = (c >> 8) & 0xFF, b = c & 0xFF;
    for (var i = 0; i + 3 < rgba.length; i += 4) {
      rgba[i] = r;
      rgba[i + 1] = g;
      rgba[i + 2] = b;
    }
  }

  Future<ShapedImage> _rasterise(_Request r) async {
    final f = shapingFontFamilies;
    final builder = ui.ParagraphBuilder(ui.ParagraphStyle(
      fontFamily: f.latin,
      fontSize: r.fontSize,
      textDirection: ui.TextDirection.ltr,
    ));
    for (final s in r.spans) {
      builder
        ..pushStyle(ui.TextStyle(
          color: ui.Color(s.color.toInt()),
          fontFamily: f.latin,
          fontFamilyFallback: [f.tamil, f.devanagari],
          fontSize: r.fontSize,
          fontWeight: s.bold ? ui.FontWeight.w700 : ui.FontWeight.w400,
        ))
        ..addText(s.text)
        ..pop();
    }
    final paragraph = builder.build()
      ..layout(ui.ParagraphConstraints(width: r.maxWidth.isFinite ? r.maxWidth : 1e6));
    // Points: as wide as the longest line (like pw.Text), never wider than
    // the space given.
    var width = r.maxWidth.isFinite
        ? math.min(paragraph.longestLine.ceilToDouble(), r.maxWidth)
        : paragraph.maxIntrinsicWidth.ceilToDouble();
    width = math.max(width, 1);
    final height = math.max(paragraph.height.ceilToDouble(), 1.0);
    final pw_ = (width * scale).ceil(), ph = (height * scale).ceil();

    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder)
      ..scale(scale)
      ..drawParagraph(paragraph, ui.Offset.zero);
    final picture = recorder.endRecording();
    final image = await picture.toImage(pw_, ph);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
      final bytes = Uint8List.view(data!.buffer, data.offsetInBytes, data.lengthInBytes);
      _flattenColour(bytes, r.spans);
      return ShapedImage._(
        pw.RawImage(bytes: bytes, width: pw_, height: ph),
        pw_ / scale,
        ph / scale,
        pw_,
        ph,
        (paragraph.alphabeticBaseline - _helveticaAscent * r.fontSize).clamp(0.0, 0.25 * r.fontSize),
      );
    } finally {
      image.dispose();
      picture.dispose();
      paragraph.dispose();
    }
  }
}

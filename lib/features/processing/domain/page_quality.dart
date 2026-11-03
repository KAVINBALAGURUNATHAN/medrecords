import 'dart:math';

import 'text_extraction.dart';

/// A box on a page image in 0-1000 of its width (x) and height (y): the
/// coordinates the cloud check uses.
class PageBox {
  const PageBox(this.x0, this.y0, this.x1, this.y1);

  /// [left]..[bottom] in pixels of an image [width] x [height].
  factory PageBox.fromPixels(double left, double top, double right, double bottom, double width, double height) {
    int n(double v, double of) => (v / of * 1000).round().clamp(0, 1000);
    return PageBox(n(left, width), n(top, height), n(right, width), n(bottom, height));
  }

  final int x0, y0, x1, y1;

  int get width => x1 - x0;
  int get height => y1 - y0;
  bool get isValid => x0 < x1 && y0 < y1;

  PageBox grow(int by) =>
      PageBox(max(0, x0 - by), max(0, y0 - by), min(1000, x1 + by), min(1000, y1 + by));

  bool overlaps(PageBox o) => x0 < o.x1 && o.x0 < x1 && y0 < o.y1 && o.y0 < y1;

  PageBox union(PageBox o) => PageBox(min(x0, o.x0), min(y0, o.y0), max(x1, o.x1), max(y1, o.y1));

  List<int> toJson() => [x0, y0, x1, y1];

  static PageBox? fromJson(Object? raw) {
    if (raw is! List || raw.length != 4 || raw.any((v) => v is! num)) return null;
    final b = PageBox(
      (raw[0] as num).round(),
      (raw[1] as num).round(),
      (raw[2] as num).round(),
      (raw[3] as num).round(),
    );
    final inRange = b.toJson().every((v) => v >= 0 && v <= 1000);
    return inRange && b.isValid ? b : null;
  }

  @override
  bool operator ==(Object other) =>
      other is PageBox && other.x0 == x0 && other.y0 == y0 && other.x1 == x1 && other.y1 == y1;

  @override
  int get hashCode => Object.hash(x0, y0, x1, y1);

  @override
  String toString() => 'PageBox($x0, $y0, $x1, $y1)';
}

/// Measures of one page image computed on the phone (see
/// ImageQualityProbe). Heuristics, not a guarantee of anything.
class ImageMeasures {
  const ImageMeasures({
    required this.width,
    required this.height,
    required this.sharpness,
    required this.contrast,
    this.inkWithoutText = const [],
  });

  /// Upright image size in pixels.
  final int width;
  final int height;

  /// Variance of the Laplacian of the greyscale image (scaled to a fixed
  /// size): low means blurred.
  final double sharpness;

  /// Paper (90th luminance percentile) minus ink (1st percentile), 0-255.
  final double contrast;

  /// Areas with dark marks (print or handwriting) that no OCR box covers:
  /// text the OCR may have missed, or a stamp, logo or rule line.
  final List<PageBox> inkWithoutText;
}

/// What looked doubtful about a page (value-free codes, safe to log).
enum PageIssue {
  noText('no_text'),
  blurry('blurry'),
  lowResolution('low_resolution'),
  lowContrast('low_contrast'),
  skewed('skewed'),
  cropped('cropped'),
  lowConfidence('low_confidence'),
  garbledText('garbled_text'),
  missedText('missed_text');

  const PageIssue(this.code);

  final String code;

  /// Issues that make the whole page doubtful (not one region).
  bool get wholePage => this == noText || this == blurry || this == lowResolution || this == lowContrast ||
      this == skewed || this == garbledText;
}

/// The phone's assessment of one OCR'd page.
class PageQualityReport {
  const PageQualityReport({
    required this.page,
    this.issues = const {},
    this.regions = const [],
    this.doubtfulRows = const [],
    this.minConfidence,
  });

  final int page;
  final Set<PageIssue> issues;

  /// Areas worth a closer look (missed text, cut-off text, unsure rows).
  final List<PageBox> regions;

  /// Indexes (in the page's rows) of rows the OCR engine was unsure about.
  final List<int> doubtfulRows;
  final double? minConfidence;

  bool get suspicious => issues.isNotEmpty;
  bool get wholePageDoubtful => issues.any((i) => i.wholePage);
}

/// Scores a page from its OCR rows and (when the image could be measured)
/// its [ImageMeasures]. Thresholds are deliberately cautious heuristics:
/// a doubtful page is checked, nothing is changed because of a score.
abstract final class PageQualityAssessor {
  /// Below this ML Kit line confidence a row is doubtful (same as the OCR
  /// engine's own uncertain-line threshold).
  static const minRowConfidence = 0.7;

  /// More than this share of doubtful rows makes the page doubtful.
  static const maxDoubtfulShare = 0.2;

  /// Laplacian variance below this (on the probe's fixed-size image) is
  /// treated as blurred.
  static const minSharpness = 60.0;

  /// Luminance spread below this is low contrast.
  static const minContrast = 80.0;

  /// Short edge below this many pixels is too small for small print.
  static const minShortEdge = 700;

  /// Median line angle beyond this many degrees is skewed.
  static const maxSkewDegrees = 5.0;

  /// Text within this many 1/1000 of an edge may be cut off.
  static const edgeMargin = 8;

  /// Share of words that look like real words or numbers below which the
  /// page text is garbled (see [textQuality]).
  static const minTextQuality = 0.6;

  static PageQualityReport assess({
    required int page,
    required List<LayoutRow> rows,
    required double imageWidth,
    required double imageHeight,
    ImageMeasures? measures,
  }) {
    final issues = <PageIssue>{};
    final regions = <PageBox>[];
    final doubtful = <int>[];
    double? minConf;
    final text = rows.map((r) => r.text).join('\n');
    if (text.trim().isEmpty) issues.add(PageIssue.noText);
    for (final (i, r) in rows.indexed) {
      final c = r.confidence;
      if (c == null) continue;
      minConf = minConf == null ? c : min(minConf, c);
      if (c < minRowConfidence) {
        doubtful.add(i);
        if (_boxOf(r, imageWidth, imageHeight) case final b?) regions.add(b);
      }
    }
    if (doubtful.isNotEmpty) {
      issues.add(PageIssue.lowConfidence);
    }
    if (rows.isNotEmpty && doubtful.length / rows.length > maxDoubtfulShare) issues.add(PageIssue.garbledText);
    if (text.trim().isNotEmpty && textQuality(text) < minTextQuality) issues.add(PageIssue.garbledText);

    final angles = [
      for (final r in rows)
        for (final l in r.lines) ?l.angle,
    ]..sort();
    if (angles.isNotEmpty && angles[angles.length ~/ 2].abs() > maxSkewDegrees) issues.add(PageIssue.skewed);

    for (final r in rows) {
      final b = _boxOf(r, imageWidth, imageHeight);
      if (b == null) continue;
      if (b.x0 <= edgeMargin || b.y0 <= edgeMargin || b.x1 >= 1000 - edgeMargin || b.y1 >= 1000 - edgeMargin) {
        issues.add(PageIssue.cropped);
        regions.add(b);
      }
    }

    if (measures != null) {
      if (measures.sharpness < minSharpness) issues.add(PageIssue.blurry);
      if (measures.contrast < minContrast) issues.add(PageIssue.lowContrast);
      if (min(measures.width, measures.height) < minShortEdge) issues.add(PageIssue.lowResolution);
      if (measures.inkWithoutText.isNotEmpty) {
        issues.add(PageIssue.missedText);
        regions.addAll(measures.inkWithoutText);
      }
    }
    return PageQualityReport(
      page: page,
      issues: issues,
      regions: mergeRegions(regions),
      doubtfulRows: doubtful,
      minConfidence: minConf,
    );
  }

  /// A row's box (union of its lines) in 0-1000 of the image.
  static PageBox? _boxOf(LayoutRow r, double w, double h) {
    if (r.lines.isEmpty || w <= 0 || h <= 0) return null;
    final left = r.lines.map((l) => l.left).reduce(min);
    final top = r.lines.map((l) => l.top).reduce(min);
    final right = r.lines.map((l) => l.right).reduce(max);
    final bottom = r.lines.map((l) => l.bottom).reduce(max);
    final b = PageBox.fromPixels(left, top, right, bottom, w, h);
    return b.isValid ? b : null;
  }

  static PageBox? rowBox(LayoutRow r, double w, double h) => _boxOf(r, w, h);

  /// Overlapping or touching regions merged (with a small margin), so one
  /// area is asked about once. At most [limit] regions are kept, largest
  /// first.
  static List<PageBox> mergeRegions(List<PageBox> boxes, {int margin = 10, int limit = 30}) {
    final out = <PageBox>[];
    for (final b in boxes.where((b) => b.isValid)) {
      var cur = b.grow(margin);
      var merged = true;
      while (merged) {
        merged = false;
        for (var i = 0; i < out.length; i++) {
          if (out[i].overlaps(cur)) {
            cur = cur.union(out.removeAt(i));
            merged = true;
            break;
          }
        }
      }
      out.add(cur);
    }
    out.sort((a, b) => (b.width * b.height).compareTo(a.width * a.height));
    return out.take(limit).toList()..sort((a, b) => a.y0 != b.y0 ? a.y0.compareTo(b.y0) : a.x0.compareTo(b.x0));
  }
}

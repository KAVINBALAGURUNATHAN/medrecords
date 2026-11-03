import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:medrecords/features/processing/data/image_quality_probe.dart';
import 'package:medrecords/features/processing/domain/page_quality.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';

/// A white page with dark "text" bars (synthetic; no real document).
img.Image page({int width = 1200, int height = 1600, List<List<int>> bars = const [], int ink = 20, int paper = 245}) {
  final im = img.Image(width: width, height: height);
  img.fill(im, color: img.ColorRgb8(paper, paper, paper));
  for (final b in bars) {
    // Bars made of thin strokes, like letters.
    for (var x = b[0]; x < b[2]; x += 6) {
      img.fillRect(im, x1: x, y1: b[1], x2: x + 2, y2: b[3], color: img.ColorRgb8(ink, ink, ink));
    }
  }
  return im;
}

LayoutRow row(String text, double l, double t, double r, double b, {double? confidence, double? angle, int page = 1}) =>
    LayoutRow(text, page: page, lines: [OcrLine(text, left: l, top: t, right: r, bottom: b, confidence: confidence, angle: angle)]);

void main() {
  group('ImageQualityProbe (synthetic images)', () {
    const bars = [
      [100, 200, 900, 240],
      [100, 300, 700, 340],
      [100, 400, 1000, 440],
    ];

    test('a blurred copy is less sharp than the original', () {
      final sharp = page(bars: bars);
      final blurred = img.gaussianBlur(page(bars: bars), radius: 6);
      final s = ImageQualityProbe.measure(sharp, const []);
      final b = ImageQualityProbe.measure(blurred, const []);
      expect(b.sharpness, lessThan(s.sharpness));
      expect(b.sharpness, lessThan(PageQualityAssessor.minSharpness));
      expect(s.sharpness, greaterThan(PageQualityAssessor.minSharpness));
    });

    test('grey ink on grey paper is low contrast', () {
      final low = ImageQualityProbe.measure(page(bars: bars, ink: 150, paper: 190), const []);
      final ok = ImageQualityProbe.measure(page(bars: bars), const []);
      expect(low.contrast, lessThan(PageQualityAssessor.minContrast));
      expect(ok.contrast, greaterThanOrEqualTo(PageQualityAssessor.minContrast));
    });

    test('marks no OCR box covers are reported; covered marks are not', () {
      final im = page(bars: bars);
      final all = [
        for (final b in bars) PageBox.fromPixels(b[0].toDouble(), b[1].toDouble(), b[2].toDouble(), b[3].toDouble(), 1200, 1600),
      ];
      expect(ImageQualityProbe.measure(im, all).inkWithoutText, isEmpty);
      final missing = ImageQualityProbe.measure(im, all.take(2).toList()).inkWithoutText;
      expect(missing, isNotEmpty);
      // The uncovered bar is the third one (y 400-440 of 1600 = 250-275).
      expect(missing.any((r) => r.y0 <= 260 && r.y1 >= 270), isTrue);
    });

    test('prepare blacks out identifier lines and scales to the upload size', () {
      final im = page(width: 2000, height: 2800, bars: const [
        [100, 100, 1800, 160],
      ]);
      final png = img.encodePng(im);
      final prepared = ImageQualityProbe.prepareSync(
        PageImageSource.encoded(png),
        masks: const [
          [100, 500, 900, 560],
        ],
      )!;
      expect(prepared.width, 2000);
      expect(prepared.height, 2800);
      final out = img.decodeJpg(prepared.jpeg)!;
      expect(out.height, 1600);
      // Inside the mask is black after scaling (2800 -> 1600).
      final p = out.getPixel((500 * 1600 / 2800).round(), (530 * 1600 / 2800).round());
      expect(p.r, lessThan(30));
    });

    test('undecodable bytes give null, not a crash', () {
      expect(ImageQualityProbe.prepareSync(PageImageSource.encoded(img.encodePng(img.Image(width: 1, height: 1)).sublist(0, 8))), isNull);
    });
  });

  group('PageQualityAssessor', () {
    test('a clear page with confident rows has no issues', () {
      final r = PageQualityAssessor.assess(
        page: 1,
        rows: [row('Haemoglobin 13.1 g/dL 13.5 - 17.5', 100, 200, 900, 240, confidence: 0.95)],
        imageWidth: 1200,
        imageHeight: 1600,
        measures: const ImageMeasures(width: 1200, height: 1600, sharpness: 500, contrast: 200),
      );
      expect(r.issues, isEmpty);
      expect(r.suspicious, isFalse);
    });

    test('low-confidence rows become regions; many of them make the page doubtful', () {
      final rows = [
        row('Haemoglobin 13.1 g/dL', 100, 200, 900, 240, confidence: 0.4),
        row('Platelets 2.5 lakh', 100, 300, 900, 340, confidence: 0.95),
      ];
      final r = PageQualityAssessor.assess(page: 1, rows: rows, imageWidth: 1200, imageHeight: 1600);
      expect(r.issues, containsAll([PageIssue.lowConfidence, PageIssue.garbledText]));
      expect(r.doubtfulRows, [0]);
      expect(r.regions, hasLength(1));
      expect(r.minConfidence, 0.4);
    });

    test('blur, low resolution, skew and cut-off text are each reported', () {
      final r = PageQualityAssessor.assess(
        page: 2,
        rows: [row('Creatinine 1.1 mg/dL', 0, 200, 600, 240, confidence: 0.9, angle: 9)],
        imageWidth: 600,
        imageHeight: 800,
        measures: const ImageMeasures(width: 600, height: 800, sharpness: 10, contrast: 200),
      );
      expect(r.issues, containsAll([PageIssue.blurry, PageIssue.lowResolution, PageIssue.skewed, PageIssue.cropped]));
      expect(r.wholePageDoubtful, isTrue);
    });

    test('no confidence reported (iOS) is never treated as low', () {
      final r = PageQualityAssessor.assess(
        page: 1,
        rows: [row('Sodium 140 mmol/L', 100, 200, 900, 240)],
        imageWidth: 1200,
        imageHeight: 1600,
      );
      expect(r.issues, isEmpty);
      expect(r.minConfidence, isNull);
    });

    test('regions that touch are merged', () {
      final m = PageQualityAssessor.mergeRegions(const [PageBox(100, 100, 200, 150), PageBox(195, 120, 300, 160), PageBox(600, 600, 700, 650)]);
      expect(m, hasLength(2));
    });
  });
}

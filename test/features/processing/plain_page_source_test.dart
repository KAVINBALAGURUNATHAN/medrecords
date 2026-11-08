import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/processing/data/plain_page_source.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';

/// Synthetic page: white with one light-grey "text" bar.
List<int> _page() {
  final im = img.Image(width: 600, height: 800);
  img.fill(im, color: img.ColorRgb8(250, 250, 250));
  img.fillRect(im, x1: 50, y1: 100, x2: 550, y2: 130, color: img.ColorRgb8(200, 200, 200));
  return img.encodePng(im);
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('plain_pages'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<List<String>> files(int n) async => [
        for (var i = 0; i < n; i++) (await File('${dir.path}/p$i.png').writeAsBytes(_page())).path,
      ];

  const extraction = TextExtractionResult(text: '', method: ExtractionMethod.ocr, pageCount: 1);

  test('pages are sent as they are: nothing blacked out, no OCR', () async {
    final paths = await files(1);
    final pages = await const PlainPageSource().prepare(path: paths.first, kind: DocumentFileKind.image, extraction: extraction);
    expect(pages, hasLength(1));
    expect(pages.single.masks, 0);
    expect(pages.single.page.mimeType, 'image/jpeg');
    final out = img.decodeJpg(pages.single.page.bytes)!;
    // No black box anywhere: the darkest pixel is still the light-grey bar.
    var darkest = 255;
    for (final p in out) {
      if (p.r < darkest) darkest = p.r.toInt();
    }
    expect(darkest, greaterThan(150));
  });

  test('only the first maxPages pages are prepared', () async {
    final paths = await files(3);
    final pages = await const PlainPageSource(maxPages: 2).prepare(
      path: paths.first,
      kind: DocumentFileKind.image,
      morePaths: paths.skip(1).toList(),
      extraction: extraction,
    );
    expect(pages, hasLength(2));
  });
}

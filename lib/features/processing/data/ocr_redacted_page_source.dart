import 'dart:io';

import '../../../core/security/app_logger.dart';
import '../../../core/utils/app_clock.dart';
import '../../documents/domain/medical_document.dart';
import '../domain/cloud_document_reader.dart';
import '../domain/text_extraction.dart';
import '../domain/verification/independent_pages.dart';
import 'image_quality_probe.dart';
import 'page_image_set.dart';

/// Every page of a record as a JPEG with identifiers blacked out. A photo or
/// scanned page uses the rows OCR already read; a PDF with a text layer has no
/// boxes, so its rendered page is read by the on-device OCR first. If a page
/// cannot be opened or searched, this throws and nothing is sent.
class OcrRedactedPageSource implements RedactedPageSource {
  const OcrRedactedPageSource(this._ocr, this._tempDir);

  final OcrEngine _ocr;
  final Future<Directory> Function() _tempDir;

  @override
  Future<List<RedactedPage>> prepare({
    required String path,
    required DocumentFileKind kind,
    List<String> morePaths = const [],
    required TextExtractionResult extraction,
  }) async {
    final set = FilePageImageSet([PageFile.path(path, kind), for (final p in morePaths) PageFile.path(p, kind)]);
    try {
      final rowsByPage = <int, List<LayoutRow>>{};
      for (final r in extraction.layout) {
        rowsByPage.putIfAbsent(r.page, () => []).add(r);
      }
      final count = await set.pageCount();
      final out = <RedactedPage>[];
      for (var p = 1; p <= count; p++) {
        final loaded = await set.load(p);
        if (loaded == null) throw StateError('page not loaded');
        final rows = rowsByPage[p] ?? await _ocrPage(loaded.source);
        final masks = identifierMaskBoxes(rows);
        final page = await ImageQualityProbe.prepare(loaded.source, masks: masks);
        if (page == null) throw StateError('page not prepared');
        out.add(RedactedPage(CloudPage(page.jpeg, 'image/jpeg'), masks: masks.length, ocrRows: rows.length));
      }
      return out;
    } finally {
      await set.close();
    }
  }

  /// The boxes must be in the source's pixels, so the page is written
  /// unscaled for OCR. The temporary copy holds nothing blacked out and is
  /// deleted at once.
  Future<List<LayoutRow>> _ocrPage(PageImageSource source) async {
    final full = await ImageQualityProbe.prepare(source, longEdge: 1 << 20, quality: 90);
    if (full == null) throw StateError('page not prepared for OCR');
    final dir = await _tempDir();
    final file = File('${dir.path}${Platform.pathSeparator}redact_${appNow().microsecondsSinceEpoch}.jpg');
    try {
      await file.writeAsBytes(full.jpeg, flush: true);
      return (await _ocr.recognizeImageFile(file.path)).rows;
    } finally {
      try {
        if (await file.exists()) await file.delete();
      } catch (e) {
        AppLogger.error('redact_temp_delete', e);
      }
    }
  }
}

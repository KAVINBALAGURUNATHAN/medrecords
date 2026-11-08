import '../../documents/domain/medical_document.dart';
import '../domain/cloud_document_reader.dart';
import '../domain/text_extraction.dart';
import '../domain/verification/independent_pages.dart';
import 'image_quality_probe.dart';
import 'page_image_set.dart';

/// Every page of a record as a JPEG, as it is: nothing is blacked out and no
/// on-device OCR runs (the user chose to send pages unchanged, 2026-11-08,
/// because blacking out also hid names and dates). Throws when a page cannot
/// be opened; nothing is sent then.
class PlainPageSource implements RedactedPageSource {
  const PlainPageSource({this.maxPages});

  /// Only the first pages are prepared (null: all), so a long PDF is not
  /// rendered in full when only its first pages are sent.
  final int? maxPages;

  @override
  Future<List<RedactedPage>> prepare({
    required String path,
    required DocumentFileKind kind,
    List<String> morePaths = const [],
    required TextExtractionResult extraction,
  }) async {
    final set = FilePageImageSet([PageFile.path(path, kind), for (final p in morePaths) PageFile.path(p, kind)]);
    try {
      final all = await set.pageCount();
      final count = maxPages == null || maxPages! > all ? all : maxPages!;
      final out = <RedactedPage>[];
      for (var p = 1; p <= count; p++) {
        final loaded = await set.load(p);
        if (loaded == null) throw StateError('page not loaded');
        final page = await ImageQualityProbe.prepare(loaded.source);
        if (page == null) throw StateError('page not prepared');
        out.add(RedactedPage(CloudPage(page.jpeg, 'image/jpeg'), masks: 0, ocrRows: 0));
      }
      return out;
    } finally {
      await set.close();
    }
  }
}

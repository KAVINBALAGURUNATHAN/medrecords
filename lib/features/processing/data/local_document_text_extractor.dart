import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:pdfrx/pdfrx.dart';

import '../../../core/security/app_logger.dart';
import '../../documents/domain/medical_document.dart';
import '../domain/text_extraction.dart';
import '../../../l10n/l10n.dart';

/// Text-based PDFs: reads the embedded text (fast, exact).
/// Scanned PDFs: renders each page to an image and runs OCR.
/// Images: OCR directly.
///
/// Never modifies the source file. Rendered page images are written to the
/// app-private temp directory only for the OCR call and deleted right after.
class LocalDocumentTextExtractor implements DocumentTextExtractor {
  LocalDocumentTextExtractor(this._ocr, this._tempDir);

  final OcrEngine _ocr;
  final Future<Directory> Function() _tempDir;

  /// Below this many letters/digits per page, a PDF is treated as scanned.
  static const _minCharsPerPage = 40;

  /// Long scans are capped so OCR finishes in reasonable time on a phone.
  static const maxOcrPages = 10;

  /// Page images are rendered about this wide; enough for small print.
  static const _renderWidth = 2000.0;

  @override
  Future<TextExtractionResult> extract(
    String path,
    DocumentFileKind kind, {
    void Function(String status)? onProgress,
  }) async {
    if (kind == DocumentFileKind.image) {
      onProgress?.call(currentL10n.rvReadingImageText);
      final ocr = await _ocr.recognizeImageFile(path);
      return TextExtractionResult(
        text: ocr.text,
        method: ExtractionMethod.ocr,
        pageCount: 1,
        lowConfidenceLines: ocr.lowConfidenceLines,
        pageStartLines: const [1],
        layout: ocr.rows,
      );
    }

    final PdfDocument doc;
    try {
      doc = await PdfDocument.openFile(path);
    } catch (e) {
      AppLogger.error('pdf_open', e);
      throw const UnreadableDocumentException();
    }

    try {
      final pages = doc.pages;
      if (pages.isEmpty) throw const EmptyDocumentException();

      onProgress?.call('Extracting text…');
      final embedded = <String>[];
      for (final page in pages) {
        embedded.add((await page.loadStructuredText()).fullText);
      }
      final meaningful = embedded.join().replaceAll(RegExp(r'[^A-Za-z0-9]'), '').length;
      if (meaningful >= _minCharsPerPage * pages.length) {
        final joined = joinPages(embedded);
        return TextExtractionResult(
          text: joined.text,
          method: ExtractionMethod.pdfText,
          pageCount: pages.length,
          pageStartLines: joined.pageStartLines,
        );
      }

      // Scanned PDF: OCR each page image.
      final count = min(pages.length, maxOcrPages);
      final texts = <String>[];
      final unsure = <String>{};
      final layout = <LayoutRow>[];
      final sizes = <int, OcrImageSize>{};
      for (var i = 0; i < count; i++) {
        onProgress?.call(count == 1
            ? 'Running OCR on scanned page…'
            : 'Running OCR on page ${i + 1} of $count…');
        final ocr = await _ocrPage(pages[i]);
        sizes[i + 1] = ocrRenderSize(pages[i].width, pages[i].height);
        texts.add(ocr.text);
        unsure.addAll(ocr.lowConfidenceLines);
        layout.addAll([for (final r in ocr.rows) r.onPage(i + 1)]);
      }
      final joined = joinPages(texts);
      return TextExtractionResult(
        text: joined.text,
        pageStartLines: joined.pageStartLines,
        method: ExtractionMethod.ocr,
        pageCount: pages.length,
        pagesProcessed: count < pages.length ? count : null,
        lowConfidenceLines: unsure,
        layout: layout,
        pageSizes: sizes,
      );
    } finally {
      await doc.dispose();
    }
  }

  /// Pixel size a scanned PDF page is rendered at for OCR (and for the
  /// cloud check, so OCR boxes line up with the page image).
  static OcrImageSize ocrRenderSize(double pageWidth, double pageHeight) {
    final scale = min(_renderWidth / pageWidth, 4.0);
    return OcrImageSize((pageWidth * scale).roundToDouble(), (pageHeight * scale).roundToDouble());
  }

  Future<OcrResult> _ocrPage(PdfPage page) async {
    final size = ocrRenderSize(page.width, page.height);
    final w = size.width.toInt();
    final h = size.height.toInt();
    final rendered = await page.render(
      fullWidth: w.toDouble(),
      fullHeight: h.toDouble(),
      width: w,
      height: h,
      backgroundColor: 0xFFFFFFFF,
    );
    if (rendered == null) return const OcrResult('');

    File? file;
    try {
      final image = await rendered.createImage();
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (png == null) return const OcrResult('');
      final dir = await _tempDir();
      file = File('${dir.path}${Platform.pathSeparator}ocr_${DateTime.now().microsecondsSinceEpoch}.png');
      await file.writeAsBytes(png.buffer.asUint8List(), flush: true);
      return await _ocr.recognizeImageFile(file.path);
    } finally {
      rendered.dispose();
      try {
        if (file != null && await file.exists()) await file.delete();
      } catch (e) {
        AppLogger.error('ocr_temp_delete', e);
      }
    }
  }
}

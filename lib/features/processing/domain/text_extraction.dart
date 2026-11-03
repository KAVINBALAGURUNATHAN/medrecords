import '../../documents/domain/medical_document.dart';

/// How the text of a document was obtained.
enum ExtractionMethod {
  /// Selectable text embedded in a PDF.
  pdfText,

  /// On-device OCR of a scanned PDF page or an image.
  ocr,
}

class TextExtractionResult {
  const TextExtractionResult({
    required this.text,
    required this.method,
    required this.pageCount,
    this.pagesProcessed,
    this.lowConfidenceLines = const {},
    this.pageStartLines = const [],
    this.layout = const [],
    this.pageSizes = const {},
  });

  /// Pixel size of the image OCR read, by 1-based page, when the extractor
  /// rendered it (scanned PDF pages); photos are absent (their size is
  /// known once the photo is decoded). Boxes in [layout] are in these
  /// pixels. Never saved.
  final Map<int, OcrImageSize> pageSizes;

  /// OCR rows with their boxes and page, in reading order (one per line of
  /// [text] for OCR); empty for PDF text and when unknown. Used by the
  /// local verifier for same-row evidence; never saved.
  final List<LayoutRow> layout;

  /// 1-based line of [text] where each page starts (page 1 first); empty
  /// when unknown. See [joinPages].
  final List<int> pageStartLines;

  final String text;

  /// OCR lines the engine itself was unsure about. Values found on these
  /// lines are marked "uncertain" for the user to check.
  final Set<String> lowConfidenceLines;
  final ExtractionMethod method;
  final int pageCount;

  /// Set when OCR stopped before the last page (very long scans).
  final int? pagesProcessed;

  bool get isEmpty => text.trim().isEmpty;

  /// Rough share (0-1) of tokens that look like real words or numbers.
  /// OCR of blurry or skewed pages produces lots of fragments and symbols.
  double get quality => textQuality(text);
}

/// Produces plain text from an imported file. Implementations must work
/// on-device: medical documents never leave the phone.
abstract interface class DocumentTextExtractor {
  /// [onProgress] receives short status messages such as "Reading page 2 of 3".
  Future<TextExtractionResult> extract(
    String path,
    DocumentFileKind kind, {
    void Function(String status)? onProgress,
  });
}

/// Recognises text in an image file. Kept separate so the OCR library can be
/// replaced without touching PDF handling.
abstract interface class OcrEngine {
  Future<OcrResult> recognizeImageFile(String path);
}

class OcrResult {
  const OcrResult(this.text, {this.lowConfidenceLines = const {}, this.rows = const []});

  /// The rows of [text] with the engine's line boxes; empty when unknown.
  final List<LayoutRow> rows;

  /// One recognised row per line, in reading order.
  final String text;
  final Set<String> lowConfidenceLines;
}

/// The file could not be opened as a PDF (corrupt, encrypted, not a PDF).
class UnreadableDocumentException implements Exception {
  const UnreadableDocumentException();
  @override
  String toString() => 'UnreadableDocumentException';
}

/// The PDF opened but has no pages.
class EmptyDocumentException implements Exception {
  const EmptyDocumentException();
  @override
  String toString() => 'EmptyDocumentException';
}

/// Joins page texts the way the extractor always has (a blank line between
/// pages) and records the line where each page starts, so a value can be
/// traced back to its page.
({String text, List<int> pageStartLines}) joinPages(List<String> pages) {
  final starts = <int>[];
  var line = 1;
  for (final (i, p) in pages.indexed) {
    starts.add(line);
    line += '\n'.allMatches(p).length + (i < pages.length - 1 ? 2 : 0);
  }
  return (text: pages.join('\n\n'), pageStartLines: starts);
}

double textQuality(String text) {
  final tokens = text.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
  if (tokens.isEmpty) return 0;
  final good = RegExp(r'^[\(\[]?[A-Za-z]{2,}[\.,:;\)\]]?$|^[<>]?\d[\d,.\-/:%]*$');
  final hits = tokens.where(good.hasMatch).length;
  return hits / tokens.length;
}

/// Width and height in pixels of an image OCR read.
class OcrImageSize {
  const OcrImageSize(this.width, this.height);

  final double width;
  final double height;
}

/// One recognised line of an OCR engine: its text, box (image pixels) and
/// confidence (0-1; null = the engine did not say, never "low"). [angle]
/// (degrees) and [words] are reported by ML Kit on Android only; null /
/// empty elsewhere.
class OcrLine {
  const OcrLine(
    this.text, {
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
    this.confidence,
    this.angle,
    this.words = const [],
  });

  final String text;
  final double left;
  final double top;
  final double right;
  final double bottom;
  final double? confidence;
  final double? angle;
  final List<OcrWord> words;
}

/// One word (ML Kit "element") of a line: text, box (image pixels) and
/// confidence (null = not reported).
class OcrWord {
  const OcrWord(this.text, {required this.left, required this.top, required this.right, required this.bottom, this.confidence});

  final String text;
  final double left;
  final double top;
  final double right;
  final double bottom;
  final double? confidence;
}

/// One row of a page as read: the lines at the same height, left to right,
/// and their joined [text] (one line of the extracted text).
class LayoutRow {
  const LayoutRow(this.text, {this.page = 1, this.lines = const []});

  final String text;

  /// 1-based page of the document.
  final int page;
  final List<OcrLine> lines;

  /// Lowest confidence of the row's lines; null when none was reported.
  double? get confidence {
    final c = [for (final l in lines) ?l.confidence];
    return c.isEmpty ? null : c.reduce((a, b) => a < b ? a : b);
  }

  LayoutRow onPage(int page) => LayoutRow(text, page: page, lines: lines);
}

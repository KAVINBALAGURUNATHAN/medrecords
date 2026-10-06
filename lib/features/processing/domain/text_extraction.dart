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
  });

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
  const OcrResult(this.text, {this.lowConfidenceLines = const {}});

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

import '../../../documents/domain/hospital_identifiers.dart';
import '../../../documents/domain/medical_document.dart';
import '../cloud_document_reader.dart';
import '../page_image_renderer.dart';
import '../text_extraction.dart';

/// One page ready for independent reading: identifiers blacked out.
class RedactedPage {
  const RedactedPage(this.page, {required this.masks, required this.ocrRows});

  final CloudPage page;

  /// Boxes blacked out on this page.
  final int masks;

  /// OCR rows the identifier search looked through. Blacking out can only
  /// cover what OCR read: developers see this count for every page.
  final int ocrRows;
}

/// Every page of a document as images with identifiers blacked out. Throws
/// when a page cannot be read or searched: nothing is sent then.
abstract interface class RedactedPageSource {
  Future<List<RedactedPage>> prepare({
    required String path,
    required DocumentFileKind kind,
    List<String> morePaths = const [],
    required TextExtractionResult extraction,
  });
}

/// The developer-only transcript service, separate from extraction.
abstract interface class TranscriptReader {
  Future<CloudReadResult> transcribe(List<CloudPage> pages);
}

/// [items] in batches of at most [size] (the service takes six pages).
List<List<T>> inBatches<T>(List<T> items, {int size = maxCloudPages}) => [
      for (var i = 0; i < items.length; i += size) items.sublist(i, i + size > items.length ? items.length : i + size),
    ];

final _contact = RegExp(r'[\w.+\-]+@[\w\-]+\.[\w.]+|(?<![\d./])\+?\d[\d \-]{8,}\d(?![\d./%])');

final _startsLikeDate = RegExp(r'^\d{1,2}[-\s]\d{1,2}[-\s]\d{2,4}(?!\d)|^\d{4}[-\s]\d{1,2}[-\s]\d{1,2}(?!\d)');

/// A date ("20-06-2024", "20 06 2024 10") is never a phone number, and a
/// phone number has at least ten digits. Dates are medical information and
/// are never blacked out.
bool _isDateNotContact(String match) {
  if (match.contains('@')) return false;
  return _startsLikeDate.hasMatch(match) || RegExp(r'\d').allMatches(match).length < 10;
}

/// Boxes (source pixels) of identifiers on OCR [rows]: the value only when
/// ML Kit reported words, so "HOSP NO: 123 DEPT: CARDIOLOGY" keeps its other
/// column; otherwise that part of the line. Also phone numbers and email addresses,
/// and the line after a label that stands alone.
List<List<double>> identifierMaskBoxes(List<LayoutRow> rows) {
  final out = <List<double>>[];
  List<double> box(num l, num t, num r, num b) => [l.toDouble(), t.toDouble(), r.toDouble(), b.toDouble()];
  for (final r in rows) {
    for (final (i, l) in r.lines.indexed) {
      if (isHospitalIdentifierLabel(l.text)) {
        out.add(box(l.left, l.top, l.right, l.bottom));
        if (i + 1 < r.lines.length) {
          final n = r.lines[i + 1];
          out.add(box(n.left, n.top, n.right, n.bottom));
        }
        continue;
      }
      final spans = <(int, int)>[];
      final redacted = redactHospitalIdentifiers(l.text);
      if (redacted != l.text) {
        var start = 0;
        while (start < l.text.length && start < redacted.length && l.text[start] == redacted[start]) {
          start++;
        }
        var end = l.text.length, rEnd = redacted.length;
        while (end > start && rEnd > start && l.text[end - 1] == redacted[rEnd - 1]) {
          end--;
          rEnd--;
        }
        spans.add((start, end));
      }
      for (final m in _contact.allMatches(l.text)) {
        if (!_isDateNotContact(m[0]!)) spans.add((m.start, m.end));
      }
      if (spans.isEmpty) continue;
      // No word boxes: the part of the line by its share of the characters,
      // with a margin, so a date in the same line stays readable.
      List<double> part((int, int) s) {
        final n = l.text.isEmpty ? 1 : l.text.length;
        final w = l.right - l.left;
        return box(l.left + w * ((s.$1 - 2).clamp(0, n) / n), l.top, l.left + w * ((s.$2 + 2).clamp(0, n) / n), l.bottom);
      }

      if (l.words.isEmpty) {
        out.addAll(spans.map(part));
        continue;
      }
      var cursor = 0;
      var hit = false;
      for (final w in l.words) {
        final at = l.text.indexOf(w.text, cursor);
        if (at < 0) continue;
        cursor = at + w.text.length;
        if (spans.any((s) => at < s.$2 && cursor > s.$1)) {
          out.add(box(w.left, w.top, w.right, w.bottom));
          hit = true;
        }
      }
      // Words that do not line up with the text.
      if (!hit) out.addAll(spans.map(part));
    }
  }
  return out;
}

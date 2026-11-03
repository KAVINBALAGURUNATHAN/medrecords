import '../../documents/domain/medical_details.dart';
import 'extracted_record.dart';
import 'medicine_name_matcher.dart';
import '../../../l10n/l10n.dart';

/// Cross-checks medicines that are written more than once in a document
/// (e.g. in a table on page 1 and again in the notes on page 2).
///
/// Two rows are the same medicine when their names are very similar
/// ([sameNameThreshold], OCR-aware) and their numbers match. When the dose
/// pattern also agrees, the later row is folded into the first and the
/// first gets the reason "Also written on page N." This only helps the user
/// judge the value: an UNCERTAIN row stays UNCERTAIN and must still be
/// confirmed; a FOUND row is left as it is. When the dose patterns differ,
/// both rows are kept and both say so.
abstract final class MedicineCrossCheck {
  static const sameNameThreshold = 0.85;

  static String alsoOnPage(int page) => currentL10n.rvAlsoOnPage(page);
  static String alsoOnPageDifferentDose(int page) =>
      currentL10n.rvAlsoOnPageDifferentDose(page);

  static List<ExtractedItem<Medicine>> apply(List<ExtractedItem<Medicine>> items) {
    final out = <ExtractedItem<Medicine>>[];
    final notes = <int, List<String>>{};
    for (final item in items) {
      final m = item.value;
      final i = out.indexWhere((o) => _sameMedicine(o.value, m) && o.value.page != null && m.page != null && o.value.page != m.page);
      if (i < 0) {
        out.add(item);
        continue;
      }
      final first = out[i].value;
      if (consistentDose(first, m)) {
        // Same medicine, same dose: one row, with the other page noted.
        (notes[i] ??= []).add(alsoOnPage(m.page!));
        out[i] = out[i].withValue(_fillGaps(first, m), uncertainReason: out[i].uncertainReason);
      } else {
        (notes[i] ??= []).add(alsoOnPageDifferentDose(m.page!));
        notes[out.length] = [alsoOnPageDifferentDose(first.page!)];
        out.add(item);
      }
    }
    return [
      for (final (i, item) in out.indexed)
        if (notes[i] == null || !item.isUncertain && consistentNotes(notes[i]!))
          item
        else
          item.withValue(item.value, uncertainReason: _join(item.uncertainReason, notes[i]!)),
    ];
  }

  /// Every note only says the medicine is also written elsewhere with the
  /// same dose (no conflict).
  static bool consistentNotes(List<String> notes) => notes.every((n) {
        final page = int.tryParse(RegExp(r'\d+').firstMatch(n)?[0] ?? '');
        return page == null || n != alsoOnPageDifferentDose(page);
      });

  static bool _sameMedicine(Medicine a, Medicine b) =>
      MedicineNameMatcher.similarity(a.name, b.name) >= sameNameThreshold &&
      _digits(a.name) == _digits(b.name);

  /// Dose patterns agree: frequency, dosage and duration are the same where
  /// both rows have them (ignoring case, spaces and punctuation; "1-0-1" =
  /// "1 - 0 - 1"; "BD" = "bd"). A value written on only one row is not a
  /// conflict.
  static bool consistentDose(Medicine a, Medicine b) =>
      _agree(a.frequency, b.frequency) && _agree(a.dosage, b.dosage) && _agree(a.duration, b.duration);

  static bool _agree(String? a, String? b) {
    if (a == null || b == null || a.trim().isEmpty || b.trim().isEmpty) return true;
    return _key(a) == _key(b);
  }

  static String _key(String s) => s
      .toLowerCase()
      .replaceAll('½', '1/2')
      .replaceAll(RegExp(r'\b(?:days?|d)\b'), 'd')
      .replaceAll(RegExp(r'[^a-z0-9/]'), '');

  static String _digits(String s) => s.replaceAll(RegExp(r'[^0-9]'), '');

  static Medicine _fillGaps(Medicine a, Medicine b) => Medicine(
    name: a.name,
    dosage: a.dosage ?? b.dosage,
    frequency: a.frequency ?? b.frequency,
    duration: a.duration ?? b.duration,
    instructions: a.instructions ?? b.instructions,
    page: a.page,
  );

  static String _join(String? reason, List<String> notes) => [?reason, ...notes].join(' ');
}

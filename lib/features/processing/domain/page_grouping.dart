import '../../documents/domain/document_similarity.dart';
import '../../people/domain/patient_identity.dart';
import 'document_classifier.dart';
import 'rule_based_medical_extractor.dart';

/// Why photos picked together may not be one document. Each is shown to
/// the user, who decides; nothing is split or grouped on its own.
enum PageGroupingReason {
  /// Two pages name different patients.
  differentPatients,

  /// Different hospitals / labs are printed on different pages.
  differentHospitals,

  /// Pages carry different document dates.
  differentDates,

  /// Different document headings (e.g. PRESCRIPTION and LAB REPORT).
  differentTypes,

  /// Printed "Page x of n" numbers that do not form one sequence.
  pageNumbers,

  /// Several pages each have their own full header (patient and date) and
  /// nothing printed says they are pages of one document. The same patient
  /// or hospital alone is never a reason to group.
  eachComplete,

  /// Too little was read to tell.
  unclear,
}

/// Result of [analyzePageGrouping].
class PageGrouping {
  const PageGrouping({this.reasons = const [], this.duplicates = const []});

  /// Empty when the pages look like one document.
  final List<PageGroupingReason> reasons;

  /// (page, samePageAs), 1-based: a later page that is the same file or
  /// nearly the same text as an earlier one.
  final List<(int, int)> duplicates;

  /// The user must choose: one document or separate documents.
  bool get mustAsk => reasons.isNotEmpty;
}

final _pageNumber = RegExp(r'\bpage\s*(?:no\.?\s*)?(\d{1,2})\s*(?:of|/)\s*(\d{1,2})\b', caseSensitive: false);

/// The printed "Page x of n" on a page, if any.
(int, int)? printedPageNumber(String text) {
  final m = _pageNumber.firstMatch(text);
  if (m == null) return null;
  final x = int.parse(m.group(1)!), n = int.parse(m.group(2)!);
  if (x < 1 || n < 1 || x > n) return null;
  return (x, n);
}

/// Whether the pages (OCR text of each photo, in the chosen order) look
/// like one document. Conservative: pages are only treated as one without
/// asking when printed page numbers run 1..n, or when every page after the
/// first is a continuation (no patient name or date of its own) and
/// nothing conflicts. [pageHashes] (SHA-256 per page, may hold nulls) find
/// the same photo picked twice.
PageGrouping analyzePageGrouping(
  List<String> pageTexts, {
  List<String?> pageHashes = const [],
  DocumentClassifier classifier = const DocumentClassifier(),
  RuleBasedMedicalExtractor extractor = const RuleBasedMedicalExtractor(),
}) {
  final n = pageTexts.length;
  final duplicates = <(int, int)>[];
  for (var i = 1; i < n; i++) {
    for (var j = 0; j < i; j++) {
      final sameFile = i < pageHashes.length && pageHashes[i] != null && pageHashes[i] == pageHashes[j];
      final sameText = pageTexts[i].trim().length >= 40 && looksLikeSameDocument(pageTexts[i], pageTexts[j]);
      if (sameFile || sameText) {
        duplicates.add((i + 1, j + 1));
        break;
      }
    }
  }
  if (n < 2) return PageGrouping(duplicates: duplicates);

  // A repeated page says nothing about grouping: left out of the checks.
  final repeated = {for (final (p, _) in duplicates) p - 1};
  final pages = [for (var i = 0; i < n; i++) if (!repeated.contains(i)) pageTexts[i]];
  final reasons = <PageGroupingReason>{};

  final records = [for (final t in pages) extractor.extractRecord(t, classifier.classify(t))];
  final names = [
    for (final r in records) r.patientName.isMissing ? null : normalizePersonName(r.patientName.value),
  ];
  final named = names.whereType<String>().where((s) => s.isNotEmpty).toList();
  for (var i = 1; i < named.length; i++) {
    if (!personNamesMatch(named[0], named[i])) reasons.add(PageGroupingReason.differentPatients);
  }
  DateTime? day(DateTime? d) => d == null ? null : DateTime(d.year, d.month, d.day);
  final dates = [for (final r in records) r.date.isMissing ? null : day(r.date.value)];
  if (dates.whereType<DateTime>().toSet().length > 1) reasons.add(PageGroupingReason.differentDates);

  final headingPages = <int>{};
  final headings = <String>{};
  for (final (i, t) in pages.indexed) {
    for (final (_, h) in DocumentClassifier.documentHeadingsIn(t)) {
      headingPages.add(i);
      headings.add(h.trim().toLowerCase());
    }
  }
  if (headingPages.length > 1 && headings.length > 1) reasons.add(PageGroupingReason.differentTypes);

  final printed = [for (final (i, t) in pages.indexed) for (final h in RuleBasedMedicalExtractor.printedHospitals(t, const [])) (i, h)];
  if (RuleBasedMedicalExtractor.distinctHospitals([for (final (_, h) in printed) h]) >= 2 &&
      {for (final (i, _) in printed) i}.length > 1) {
    reasons.add(PageGroupingReason.differentHospitals);
  }

  final numbers = [for (final t in pages) printedPageNumber(t)];
  final numbered = numbers.whereType<(int, int)>().toList();
  var sequence = false;
  if (numbered.isNotEmpty) {
    final totals = {for (final (_, t) in numbered) t};
    final xs = [for (final (x, _) in numbered) x];
    final increasing = [for (var i = 1; i < xs.length; i++) xs[i] > xs[i - 1]].every((b) => b);
    if (totals.length > 1 || !increasing) {
      reasons.add(PageGroupingReason.pageNumbers);
    } else {
      sequence = numbered.length == pages.length && xs.first == 1 && xs.length <= totals.single;
    }
  }

  if (reasons.isEmpty && !sequence) {
    bool header(int i) => names[i] != null && names[i]!.isNotEmpty && dates[i] != null;
    final headers = [for (var i = 0; i < pages.length; i++) if (header(i)) i];
    final anyIdentity = names.any((s) => s != null && s.isNotEmpty) || dates.any((d) => d != null);
    if (headers.length > 1) {
      reasons.add(PageGroupingReason.eachComplete);
    } else if (!anyIdentity) {
      reasons.add(PageGroupingReason.unclear);
    }
  }
  return PageGrouping(reasons: reasons.toList()..sort((a, b) => a.index - b.index), duplicates: duplicates);
}

import 'document_type.dart';
import 'medical_document.dart';

enum DateFilter {
  all('All time'),
  thisMonth('This month'),
  last3Months('Last 3 months'),
  thisYear('This year'),
  custom('Custom');

  const DateFilter(this.label);

  final String label;
}

/// What the user is looking for: free text plus filters. Used by both the
/// timeline filters and search, so every screen agrees on what "matches".
///
/// Plain data with no I/O, so a future search engine (OCR text, semantic
/// search) can take the same query object.
class DocumentQuery {
  const DocumentQuery({
    this.text = '',
    this.type,
    this.dateFilter = DateFilter.all,
    this.customStart,
    this.customEnd,
  });

  final String text;

  /// null = all types.
  final DocumentType? type;
  final DateFilter dateFilter;

  /// Inclusive calendar dates, only used when [dateFilter] is custom.
  final DateTime? customStart;
  final DateTime? customEnd;

  bool get hasFilters => type != null || dateFilter != DateFilter.all;

  DocumentQuery withText(String text) => DocumentQuery(
        text: text,
        type: type,
        dateFilter: dateFilter,
        customStart: customStart,
        customEnd: customEnd,
      );

  DocumentQuery withoutType() => DocumentQuery(
        text: text,
        dateFilter: dateFilter,
        customStart: customStart,
        customEnd: customEnd,
      );

  DocumentQuery withoutDate() => DocumentQuery(text: text, type: type);

  bool matches(MedicalDocument doc, {DateTime? now}) =>
      (type == null || doc.type == type) &&
      _matchesDate(doc.documentDate, now ?? DateTime.now()) &&
      _matchesText(doc);

  /// Every word must appear in at least one searchable field, including
  /// the verified details and the raw extracted (PDF/OCR) text.
  bool _matchesText(MedicalDocument doc) {
    final terms = text.toLowerCase().split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
    if (terms.isEmpty) return true;
    final haystack = _searchableFields(doc).join('\n').toLowerCase();
    return terms.every(haystack.contains);
  }

  static Iterable<String> _searchableFields(MedicalDocument doc) => [
        doc.title,
        doc.type.label,
        ?doc.doctor,
        ?doc.hospital,
        ?doc.patientName,
        ?doc.department,
        ?doc.diagnosis,
        ?doc.notes,
        ?doc.testsOrdered,
        for (final t in doc.labResults) t.testName,
        for (final m in doc.medicines) m.name,
        ?doc.imaging?.scanType,
        ?doc.imaging?.bodyPart,
        ?doc.imaging?.impression,
        ?doc.extractedText,
      ];

  /// Undated documents only match "All time": they cannot be placed in a
  /// date range, and the import date is not a medical date.
  bool _matchesDate(DateTime? date, DateTime now) {
    if (dateFilter == DateFilter.all) return true;
    if (date == null) return false;
    final (start, end) = dateBounds(now);
    return (start == null || !date.isBefore(start)) &&
        (end == null || date.isBefore(end));
  }

  /// Start (inclusive) and end (exclusive) of the date filter.
  (DateTime?, DateTime?) dateBounds(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    return switch (dateFilter) {
      DateFilter.all => (null, null),
      DateFilter.thisMonth => (
          DateTime(now.year, now.month),
          DateTime(now.year, now.month + 1),
        ),
      DateFilter.last3Months => (
          DateTime(today.year, today.month - 3, today.day),
          tomorrow,
        ),
      DateFilter.thisYear => (DateTime(now.year), DateTime(now.year + 1)),
      DateFilter.custom => (
          customStart,
          customEnd == null
              ? null
              : DateTime(customEnd!.year, customEnd!.month, customEnd!.day + 1),
        ),
    };
  }
}

import '../../../core/config/app_features.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/app_clock.dart';
import '../../../l10n/l10n.dart';
import '../../people/domain/person.dart';
import '../../records/domain/record_browse.dart';
import '../../records/domain/record_category.dart';
import 'document_type.dart';
import 'medical_document.dart';

enum DateFilter {
  all,
  thisMonth,
  last3Months,
  thisYear,
  custom,

  /// Only records whose date is not known ("Date not known").
  unknown;

  /// "Last 3 months" in the user's language.
  String get label => switch (this) {
        all => currentL10n.dateFilterAll,
        thisMonth => currentL10n.dateFilterThisMonth,
        last3Months => currentL10n.dateFilterLast3Months,
        thisYear => currentL10n.dateFilterThisYear,
        custom => currentL10n.dateFilterCustom,
        // Same words as the "Date not known" group in Records browse.
        unknown => currentL10n.recDateUnknown,
      };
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
    this.category,
    this.hospitalId,
    this.unknownHospital = false,
    this.person = PersonFilter.all,
  });

  final String text;

  /// Whose records: one person, the unassigned ones, or everyone (default).
  final PersonFilter person;

  /// Only records without a matched hospital (ignored when [hospitalId]
  /// is set).
  final bool unknownHospital;

  /// null = every category (v15 browse categories).
  final RecordCategory? category;

  /// Only records filed under this hospital; null = any hospital.
  final int? hospitalId;

  /// null = all types.
  final DocumentType? type;
  final DateFilter dateFilter;

  /// Inclusive calendar dates, only used when [dateFilter] is custom.
  final DateTime? customStart;
  final DateTime? customEnd;

  /// Filters the user chose (the person is not one: it is whose records
  /// are shown).
  bool get hasFilters =>
      type != null || dateFilter != DateFilter.all || category != null || hospitalId != null || unknownHospital;

  /// A copy with the given values changed; `clear*` set one to null.
  DocumentQuery copyWith({
    String? text,
    DocumentType? type,
    bool clearType = false,
    DateFilter? dateFilter,
    DateTime? customStart,
    DateTime? customEnd,
    RecordCategory? category,
    bool clearCategory = false,
    int? hospitalId,
    bool clearHospital = false,
    bool? unknownHospital,
    PersonFilter? person,
  }) {
    final date = dateFilter ?? this.dateFilter;
    final keepRange = dateFilter == null;
    return DocumentQuery(
      text: text ?? this.text,
      type: clearType ? null : (type ?? this.type),
      dateFilter: date,
      customStart: keepRange ? this.customStart : customStart,
      customEnd: keepRange ? this.customEnd : customEnd,
      category: clearCategory ? null : (category ?? this.category),
      hospitalId: clearHospital ? null : (hospitalId ?? this.hospitalId),
      unknownHospital: clearHospital ? false : (unknownHospital ?? this.unknownHospital),
      person: person ?? this.person,
    );
  }

  DocumentQuery withText(String text) => copyWith(text: text);

  DocumentQuery withoutType() => copyWith(clearType: true);

  DocumentQuery withoutDate() => copyWith(dateFilter: DateFilter.all);

  DocumentQuery withoutCategory() => copyWith(clearCategory: true);

  DocumentQuery withoutHospital() => copyWith(clearHospital: true);

  /// No filters; the search text and the person are kept (the person is
  /// changed by the app-wide pill, never by Reset / Clear all).
  DocumentQuery cleared() => DocumentQuery(text: text, person: person);

  /// Without the filters a screen fixes itself (a drill-down screen's
  /// category or hospital), which it shows and applies on its own.
  DocumentQuery withoutLocked({bool category = false, bool hospital = false}) => copyWith(
        clearCategory: category,
        clearHospital: hospital,
      );

  /// The filters (not the text or person) for a browse [entry]: the same
  /// rules as [matches] and as the SQL of `RecordsBrowser.entries`
  /// ([filteredEntries]); kept in parity by tests.
  bool matchesEntry(RecordEntry entry, {DateTime? now}) =>
      (type == null || entry.documentType == type) &&
      (category == null || entry.category == category) &&
      (hospitalId != null ? entry.hospitalId == hospitalId : !unknownHospital || entry.hospitalId == null) &&
      _matchesDate(entry.relevantDate.date, now ?? appNow());

  /// The lowercased words of [text]; each must be found for a match.
  List<String> get terms =>
      text.toLowerCase().split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();

  /// [searchableText] may pass a cached [searchableTextOf] for [doc].
  /// [textElsewhere] is asked about a word not found in the document's
  /// fields: search uses it for words found in the extracted text in the
  /// database when [doc] was loaded without that text.
  bool matches(
    MedicalDocument doc, {
    DateTime? now,
    String? searchableText,
    bool Function(String term)? textElsewhere,
  }) =>
      person.matches(doc) &&
      (type == null || doc.type == type) &&
      (category == null || RecordCategory.of(doc) == category) &&
      (hospitalId != null ? doc.hospitalId == hospitalId : !unknownHospital || doc.hospitalId == null) &&
      _matchesDate(relevantDateOfDocument(doc).date, now ?? appNow()) &&
      _matchesText(doc, searchableText, textElsewhere);

  /// Every word must appear in at least one searchable field, including
  /// the verified details and the raw extracted (PDF/OCR) text.
  bool _matchesText(MedicalDocument doc, String? searchableText, bool Function(String term)? textElsewhere) {
    final terms = this.terms;
    if (terms.isEmpty) return true;
    final haystack = searchableText ?? searchableTextOf(doc);
    return terms.every((t) => haystack.contains(t) || (textElsewhere?.call(t) ?? false));
  }

  /// All searchable fields of [doc], lowercased, one per line. Includes the
  /// extracted text only when [doc] was loaded with it.
  static String searchableTextOf(MedicalDocument doc) => _searchableFields(doc).join('\n').toLowerCase();

  static Iterable<String> _searchableFields(MedicalDocument doc) => AppFeatures.fileOnlyRecords
      ? [
          doc.type.label,
          doc.type.displayLabel,
          if (relevantDateOfDocument(doc).date case final date?) formatLongDate(date),
        ]
      : [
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

  /// Undated documents only match "All time" and "Date not known": they
  /// cannot be placed in a date range, and the import date is not a
  /// medical date. [date] is the event date ([relevantDateOfDocument], the
  /// same rule as `DriftRecordsBrowser.eventDateSql`).
  bool _matchesDate(DateTime? date, DateTime now) {
    if (dateFilter == DateFilter.all) return true;
    if (dateFilter == DateFilter.unknown) return date == null;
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
      DateFilter.all || DateFilter.unknown => (null, null),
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

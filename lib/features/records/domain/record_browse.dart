import '../../../core/utils/app_clock.dart';
import '../../documents/domain/document_query.dart';
import '../../documents/domain/document_type.dart';
import '../../documents/domain/medical_details.dart';
import '../../people/domain/person.dart';
import 'record_category.dart';

/// What a [RecordEntry] is.
enum RecordSource { document, appointment }

/// One record in the browse tree, with the date it is filed under.
class RecordEntry {
  const RecordEntry({
    required this.source,
    required this.id,
    required this.personId,
    required this.category,
    required this.title,
    required this.relevantDate,
    this.documentType,
    this.hospitalId,
    this.hospitalName,
    this.printedHospital,
    this.hospitalVisitId,
    this.extractionSource,
    this.extractionEngine,
    this.appointmentTime,
    this.hospitalLocation,
    this.addedAt,
    this.hasDetails = true,
  });

  final RecordSource source;

  /// documents.id or appointments.id (see [source]).
  final int id;

  /// Null = unassigned.
  final int? personId;
  final RecordCategory category;

  /// Document title, or for an appointment its doctor / hospital / "Appointment".
  final String title;

  /// Date and date kind it is filed under; [RelevantDate.date] null =
  /// "date unknown". Never the upload date.
  final RelevantDate relevantDate;

  /// Documents only.
  final DocumentType? documentType;

  /// The matched hospital; null = unknown hospital.
  final int? hospitalId;

  /// Display name of [hospitalId].
  final String? hospitalName;

  /// Hospital as printed on the document / typed in the appointment.
  final String? printedHospital;

  /// The hospital visit it is linked to, if any.
  final int? hospitalVisitId;

  /// How the text was read (documents). Every value stored on a document
  /// was confirmed by the user on the review screen, so a document is
  /// always "confirmed"; null source = saved before v2 / entered manually.
  final ExtractionSource? extractionSource;

  /// What suggested the details (rules / cloud AI ...), null for manual entry.
  final ExtractionEngine? extractionEngine;

  /// Appointments only: "HH:mm" or null.
  final String? appointmentTime;

  /// Location of [hospitalId], if known.
  final String? hospitalLocation;

  /// When the record was added to the app (shown as "Added on", never
  /// used for filing).
  final DateTime? addedAt;

  /// Whether the document has details the user checked on the review
  /// screen (see `DriftRecordsBrowser.hasDetailsSql`). False for a file
  /// saved without details ("Save file only"): nothing was checked.
  final bool hasDetails;

  /// Documents are saved only after the user checked them on the review
  /// screen; appointments are typed by the user.
  bool get userConfirmed => true;

  @override
  String toString() => 'RecordEntry($source $id, $category, ${relevantDate.date})';
}

/// A hospital in a category: [hospitalId] null = "unknown hospital".
class HospitalBucket {
  const HospitalBucket({
    required this.hospitalId,
    required this.name,
    required this.recordCount,
    this.location,
    this.latestDate,
  });
  final int? hospitalId;

  /// Null for the unknown bucket.
  final String? name;
  final int recordCount;

  /// The hospital's location, if known.
  final String? location;

  /// Newest relevant date of its records; null when none is dated.
  final DateTime? latestDate;

  bool get isUnknown => hospitalId == null;
}

/// Which hospital to look in: a hospital, or the unknown bucket.
class HospitalRef {
  const HospitalRef.hospital(int this.id);
  const HospitalRef.unknown() : id = null;
  final int? id;

  bool get isUnknown => id == null;

  @override
  bool operator ==(Object other) => other is HospitalRef && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Records on one relevant date ([date] null = "date unknown").
class DateGroup {
  const DateGroup({required this.date, required this.recordCount});
  final DateTime? date;
  final int recordCount;

  bool get isUnknown => date == null;
}

/// Category counts of one person (or [personId] null = unassigned), for
/// the "Everyone" overview.
class PersonCategorySummary {
  const PersonCategorySummary({required this.personId, required this.counts});
  final int? personId;
  final Map<RecordCategory, int> counts;

  int get total => counts.values.fold(0, (a, b) => a + b);

  PersonFilter get filter => personId == null ? PersonFilter.unassigned : PersonFilter.person(personId!);
}

/// Browsing records Patient -> Category -> Hospital -> Date -> Records.
/// Every query is for ONE person or the unassigned records (filtered in
/// SQL); [PersonFilter.all] is rejected (ArgumentError) — use
/// [everyoneSummary] for the Everyone view.
abstract interface class RecordsBrowser {
  /// Emits whenever documents, appointments, hospitals or visits change,
  /// so screens can re-run their query.
  Stream<void> get changes;

  /// Count per category (every category present, 0 when empty).
  Future<Map<RecordCategory, int>> categoryCounts(PersonFilter filter);

  /// Per person (and unassigned, personId null, when it has records),
  /// counts per category. People without records are included with 0.
  Future<List<PersonCategorySummary>> everyoneSummary();

  /// Hospitals with records in [category], by name; the unknown-hospital
  /// bucket last when it has records.
  Future<List<HospitalBucket>> hospitalsIn(PersonFilter filter, RecordCategory category);

  /// Dates with records, newest first; "date unknown" last.
  Future<List<DateGroup>> dateGroups(PersonFilter filter, RecordCategory category, HospitalRef hospital);

  /// Records on [date] (date only; null = date unknown).
  Future<List<RecordEntry>> records(PersonFilter filter, RecordCategory category, HospitalRef hospital, DateTime? date);

  /// Records of the filter, newest relevant (event) date first, undated
  /// last, then newest id first. Every given condition is AND-ed and
  /// filtered in SQL:
  /// - [category]: null = every category;
  /// - [hospital]: null = any hospital; [HospitalRef.unknown] = only
  ///   records without a matched hospital;
  /// - [from] (inclusive) and [toExclusive]: the event date is in
  ///   [from, toExclusive); undated records never match a bound;
  /// - [undatedOnly]: only records whose event date is not known;
  /// - [type]: null = every document type.
  Future<List<RecordEntry>> entries(
    PersonFilter filter, {
    RecordCategory? category,
    HospitalRef? hospital,
    DateTime? from,
    DateTime? toExclusive,
    bool undatedOnly = false,
    DocumentType? type,
  });
}

/// [filter]'s records matching [query]'s filters, all applied in SQL
/// ([RecordsBrowser.entries]; the same rules as
/// [DocumentQuery.matchesEntry]). A [category] or [hospital] the screen
/// fixes replaces the query's own (the locked filter sections).
Future<List<RecordEntry>> filteredEntries(
  RecordsBrowser browser,
  PersonFilter filter,
  DocumentQuery query, {
  RecordCategory? category,
  HospitalRef? hospital,
  bool lockCategory = false,
  bool lockHospital = false,
  DateTime? now,
}) {
  final (from, toExclusive) = query.dateBounds(now ?? appNow());
  final HospitalRef? queryHospital = query.hospitalId != null
      ? HospitalRef.hospital(query.hospitalId!)
      : (query.unknownHospital ? const HospitalRef.unknown() : null);
  return browser.entries(
    filter,
    category: lockCategory ? category : query.category,
    hospital: lockHospital ? hospital : queryHospital,
    from: from,
    toExclusive: toExclusive,
    undatedOnly: query.dateFilter == DateFilter.unknown,
    type: query.type,
  );
}

/// Hospitals of [entries] by name, the unknown-hospital bucket last.
List<HospitalBucket> hospitalBucketsOf(List<RecordEntry> entries) {
  final counts = <int?, int>{};
  final first = <int?, RecordEntry>{};
  final latest = <int?, DateTime>{};
  for (final e in entries) {
    counts[e.hospitalId] = (counts[e.hospitalId] ?? 0) + 1;
    first.putIfAbsent(e.hospitalId, () => e);
    final d = e.relevantDate.date;
    if (d != null && (latest[e.hospitalId] == null || d.isAfter(latest[e.hospitalId]!))) latest[e.hospitalId] = d;
  }
  final known = [
    for (final MapEntry(:key, :value) in counts.entries)
      if (key != null)
        HospitalBucket(
          hospitalId: key,
          name: first[key]!.hospitalName ?? '',
          recordCount: value,
          location: first[key]!.hospitalLocation,
          latestDate: latest[key],
        ),
  ]..sort((a, b) {
      final byName = a.name!.toLowerCase().compareTo(b.name!.toLowerCase());
      return byName != 0 ? byName : a.hospitalId!.compareTo(b.hospitalId!);
    });
  return [
    ...known,
    if (counts[null] case final n?) HospitalBucket(hospitalId: null, name: null, recordCount: n, latestDate: latest[null]),
  ];
}

/// Dates of [entries] at [hospital], newest first, "date unknown" last.
List<DateGroup> dateGroupsIn(List<RecordEntry> entries, HospitalRef hospital) {
  final counts = <DateTime?, int>{};
  for (final e in entries) {
    if (e.hospitalId != hospital.id) continue;
    counts[e.relevantDate.date] = (counts[e.relevantDate.date] ?? 0) + 1;
  }
  final dated = [
    for (final MapEntry(:key, :value) in counts.entries)
      if (key != null) DateGroup(date: key, recordCount: value),
  ]..sort((a, b) => b.date!.compareTo(a.date!));
  return [
    ...dated,
    if (counts[null] case final n?) DateGroup(date: null, recordCount: n),
  ];
}

/// [entries] at [hospital] on [date] (date only; null = date unknown).
List<RecordEntry> recordsAt(List<RecordEntry> entries, HospitalRef hospital, DateTime? date) {
  final day = date == null ? null : DateTime(date.year, date.month, date.day);
  return [
    for (final e in entries)
      if (e.hospitalId == hospital.id && e.relevantDate.date == day) e,
  ];
}

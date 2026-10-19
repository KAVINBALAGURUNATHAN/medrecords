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

  /// All records of the filter in [category] (or every category), newest
  /// relevant date first, undated last.
  Future<List<RecordEntry>> entries(PersonFilter filter, {RecordCategory? category});
}

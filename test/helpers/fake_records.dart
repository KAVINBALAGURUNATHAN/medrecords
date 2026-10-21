import 'dart:async';

import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/records/domain/hospital.dart';
import 'package:medrecords/features/records/domain/hospital_name.dart';
import 'package:medrecords/features/records/domain/record_browse.dart';
import 'package:medrecords/features/records/domain/record_category.dart';

/// In-memory hospitals, visits and browsing over the SAME document and
/// appointment lists the fake repositories use. Synthetic data only.
class FakeRecordsWorld {
  FakeRecordsWorld({
    required this.docs,
    required this.appointments,
    List<Hospital>? hospitals,
    List<HospitalVisit>? visits,
    this.personIds = const {},
  }) : hospitals = hospitals ?? [],
       visits = visits ?? [];

  final List<MedicalDocument> docs;
  final List<Appointment> appointments;
  final List<Hospital> hospitals;
  final List<HospitalVisit> visits;

  /// Existing people (visits can only be created for them when non-empty).
  final Set<int> personIds;

  final _changes = StreamController<void>.broadcast();

  void changed() => _changes.add(null);

  late final browser = FakeRecordsBrowser(this);
  late final hospitalRepo = FakeHospitalRepository(this);
  late final visitRepo = FakeHospitalVisitRepository(this);

  Hospital? hospital(int? id) => id == null ? null : hospitals.where((h) => h.id == id).firstOrNull;

  void setDocVisit(int docId, int? visitId) {
    final i = docs.indexWhere((d) => d.id == docId);
    docs[i] = copyDoc(docs[i], visitId: visitId);
  }

  void setDocHospital(int docId, int? hospitalId) {
    final i = docs.indexWhere((d) => d.id == docId);
    docs[i] = copyDoc(docs[i], hospitalId: hospitalId, keepHospital: false);
  }

  void setAppointmentVisit(int id, int? visitId) {
    final i = appointments.indexWhere((a) => a.id == id);
    appointments[i] = copyAppointment(appointments[i], visitId: visitId);
  }

  void setAppointmentHospital(int id, int? hospitalId) {
    final i = appointments.indexWhere((a) => a.id == id);
    appointments[i] = copyAppointment(appointments[i], hospitalId: hospitalId, keepHospital: false);
  }

  List<RecordEntry> entries(
    PersonFilter filter, {
    RecordCategory? category,
    HospitalRef? hospital,
    DateTime? from,
    DateTime? toExclusive,
    bool undatedOnly = false,
    DocumentType? type,
  }) {
    if (filter.isAll) throw ArgumentError('all');
    final out = <RecordEntry>[];
    for (final d in docs) {
      if (!filter.matches(d)) continue;
      final cat = RecordCategory.of(d);
      if (category != null && cat != category) continue;
      if (type != null && d.type != type) continue;
      final h = this.hospital(d.hospitalId);
      if (hospital != null && h?.id != hospital.id) continue;
      final date = relevantDateOfDocument(d).date;
      if (undatedOnly && date != null) continue;
      if (from != null && (date == null || date.isBefore(from))) continue;
      if (toExclusive != null && (date == null || !date.isBefore(toExclusive))) continue;
      out.add(
        RecordEntry(
          source: RecordSource.document,
          id: d.id,
          personId: d.personId,
          category: cat,
          title: d.title,
          documentType: d.type,
          relevantDate: relevantDateOfDocument(d),
          hospitalId: h?.id,
          hospitalName: h?.name,
          hospitalLocation: h?.location,
          printedHospital: d.hospital,
          hospitalVisitId: d.hospitalVisitId,
          extractionSource: d.extractionSource,
          extractionEngine: d.extractionEngine,
          addedAt: d.createdAt,
          hasDetails: (d.extractionSource != null && d.extractionSource != ExtractionSource.manual) ||
              d.labResults.isNotEmpty ||
              d.medicines.isNotEmpty ||
              d.documentDate != null ||
              d.reportDate != null ||
              d.doctor != null,
        ),
      );
    }
    out.sort((a, b) {
      final da = a.relevantDate.date, db = b.relevantDate.date;
      if (da != db) {
        if (da == null) return 1;
        if (db == null) return -1;
        return db.compareTo(da);
      }
      return b.id.compareTo(a.id);
    });
    return out;
  }
}

MedicalDocument copyDoc(
  MedicalDocument d, {
  int? visitId,
  int? hospitalId,
  bool keepVisit = true,
  bool keepHospital = true,
}) => MedicalDocument(
  id: d.id,
  type: d.type,
  title: d.title,
  fileRef: d.fileRef,
  fileKind: d.fileKind,
  createdAt: d.createdAt,
  documentDate: d.documentDate,
  reportDate: d.reportDate,
  doctor: d.doctor,
  hospital: d.hospital,
  personId: d.personId,
  extractionSource: d.extractionSource,
  extractionEngine: d.extractionEngine,
  labResults: d.labResults,
  medicines: d.medicines,
  hospitalId: keepHospital ? d.hospitalId : hospitalId,
  hospitalVisitId: visitId ?? (keepVisit ? d.hospitalVisitId : null),
);

Appointment copyAppointment(Appointment a, {int? visitId, int? hospitalId, bool keepHospital = true}) => Appointment(
  id: a.id,
  date: a.date,
  createdAt: a.createdAt,
  updatedAt: a.updatedAt,
  time: a.time,
  doctor: a.doctor,
  hospital: a.hospital,
  notes: a.notes,
  personId: a.personId,
  hospitalId: keepHospital ? a.hospitalId : hospitalId,
  hospitalVisitId: visitId,
);

class FakeRecordsBrowser implements RecordsBrowser {
  FakeRecordsBrowser(this.w);
  final FakeRecordsWorld w;

  @override
  Stream<void> get changes => w._changes.stream;

  @override
  Future<Map<RecordCategory, int>> categoryCounts(PersonFilter filter) async {
    final counts = {for (final c in RecordCategory.values) c: 0};
    for (final e in w.entries(filter)) {
      counts[e.category] = counts[e.category]! + 1;
    }
    return counts;
  }

  @override
  Future<List<PersonCategorySummary>> everyoneSummary() async {
    final ids = <int?>{...w.personIds, for (final d in w.docs) d.personId, for (final a in w.appointments) a.personId};
    final sorted = ids.whereType<int>().toList()..sort();
    return [
      for (final id in sorted)
        PersonCategorySummary(personId: id, counts: await categoryCounts(PersonFilter.person(id))),
      if (ids.contains(null))
        PersonCategorySummary(personId: null, counts: await categoryCounts(PersonFilter.unassigned)),
    ];
  }

  @override
  Future<List<HospitalBucket>> hospitalsIn(PersonFilter filter, RecordCategory category) async =>
      hospitalBucketsOf(w.entries(filter, category: category));

  @override
  Future<List<DateGroup>> dateGroups(PersonFilter filter, RecordCategory category, HospitalRef hospital) async =>
      dateGroupsIn(w.entries(filter, category: category), hospital);

  @override
  Future<List<RecordEntry>> records(
    PersonFilter filter,
    RecordCategory category,
    HospitalRef hospital,
    DateTime? date,
  ) async => recordsAt(w.entries(filter, category: category), hospital, date);

  @override
  Future<List<RecordEntry>> entries(
    PersonFilter filter, {
    RecordCategory? category,
    HospitalRef? hospital,
    DateTime? from,
    DateTime? toExclusive,
    bool undatedOnly = false,
    DocumentType? type,
  }) async => w.entries(
    filter,
    category: category,
    hospital: hospital,
    from: from,
    toExclusive: toExclusive,
    undatedOnly: undatedOnly,
    type: type,
  );
}

class FakeHospitalRepository implements HospitalRepository {
  FakeHospitalRepository(this.w);
  final FakeRecordsWorld w;

  List<Hospital> _sorted() =>
      List.of(w.hospitals)..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  @override
  Stream<List<Hospital>> watchAll() async* {
    yield _sorted();
    await for (final _ in w._changes.stream) {
      yield _sorted();
    }
  }

  @override
  Future<Hospital?> findById(int id) async => w.hospital(id);

  @override
  Future<Hospital> findOrCreate(String name, {String? location}) async {
    final key = hospitalMatchKey(name);
    if (key.isEmpty) throw ArgumentError('blank');
    final existing = w.hospitals.where((h) => h.matchKey == key).firstOrNull;
    if (existing != null) return existing;
    final id = w.hospitals.fold(0, (m, h) => h.id > m ? h.id : m) + 1;
    final loc = location?.trim();
    final h = Hospital(
      id: id,
      name: name.trim(),
      matchKey: key,
      location: loc == null || loc.isEmpty ? null : loc,
      createdAt: DateTime(2026, 10, 1),
      updatedAt: DateTime(2026, 10, 1),
    );
    w.hospitals.add(h);
    w.changed();
    return h;
  }

  @override
  Future<List<HospitalSuggestion>> similar(String name) async {
    final key = hospitalMatchKey(name);
    if (key.isEmpty) return const [];
    return [
      for (final h in w.hospitals)
        if (h.matchKey == key || keysSimilar(h.matchKey, key)) HospitalSuggestion(h, editDistance(h.matchKey, key)),
    ]..sort((a, b) => a.distance.compareTo(b.distance));
  }

  @override
  Future<Hospital> edit(int id, {required String name, String? location}) async {
    final key = hospitalMatchKey(name);
    final other = w.hospitals.where((h) => h.matchKey == key && h.id != id).firstOrNull;
    if (other != null) throw HospitalNameConflictException(other.id);
    final i = w.hospitals.indexWhere((h) => h.id == id);
    final old = w.hospitals[i];
    final loc = location?.trim();
    w.hospitals[i] = Hospital(
      id: id,
      name: name.trim(),
      matchKey: key,
      location: loc == null || loc.isEmpty ? null : loc,
      createdAt: old.createdAt,
      updatedAt: old.updatedAt,
    );
    w.changed();
    return w.hospitals[i];
  }

  @override
  Future<void> merge(List<int> sourceIds, int targetId) async {
    final sources = sourceIds.where((s) => s != targetId).toSet();
    for (final d in List.of(w.docs)) {
      if (sources.contains(d.hospitalId)) w.setDocHospital(d.id, targetId);
    }
    for (final a in List.of(w.appointments)) {
      if (sources.contains(a.hospitalId)) w.setAppointmentHospital(a.id, targetId);
    }
    w.hospitals.removeWhere((h) => sources.contains(h.id));
    w.changed();
  }

  @override
  Future<void> delete(int id) async {
    for (final d in List.of(w.docs)) {
      if (d.hospitalId == id) w.setDocHospital(d.id, null);
    }
    for (final a in List.of(w.appointments)) {
      if (a.hospitalId == id) w.setAppointmentHospital(a.id, null);
    }
    w.hospitals.removeWhere((h) => h.id == id);
    w.changed();
  }
}

class FakeHospitalVisitRepository implements HospitalVisitRepository {
  FakeHospitalVisitRepository(this.w);
  final FakeRecordsWorld w;

  @override
  Future<HospitalVisit> create({required int personId, int? hospitalId, DateTime? visitDate, String? notes}) async {
    if (w.personIds.isNotEmpty && !w.personIds.contains(personId)) throw ArgumentError('no person');
    final id = w.visits.fold(0, (m, v) => v.id > m ? v.id : m) + 1;
    final v = HospitalVisit(
      id: id,
      personId: personId,
      hospitalId: hospitalId,
      visitDate: visitDate == null ? null : DateTime(visitDate.year, visitDate.month, visitDate.day),
      notes: notes,
      createdAt: DateTime(2026, 10, 1),
      updatedAt: DateTime(2026, 10, 1),
    );
    w.visits.add(v);
    w.changed();
    return v;
  }

  @override
  Future<HospitalVisit?> findById(int id) async => w.visits.where((v) => v.id == id).firstOrNull;

  @override
  Future<HospitalVisit> edit(int id, {int? hospitalId, DateTime? visitDate, String? notes}) async {
    final i = w.visits.indexWhere((v) => v.id == id);
    final old = w.visits[i];
    w.visits[i] = HospitalVisit(
      id: id,
      personId: old.personId,
      hospitalId: hospitalId,
      visitDate: visitDate,
      notes: notes,
      createdAt: old.createdAt,
      updatedAt: old.updatedAt,
    );
    w.changed();
    return w.visits[i];
  }

  List<HospitalVisit> _for(int personId) => [
    for (final v in w.visits)
      if (v.personId == personId) v,
  ];

  @override
  Stream<List<HospitalVisit>> watchForPerson(int personId) async* {
    yield _for(personId);
    await for (final _ in w._changes.stream) {
      yield _for(personId);
    }
  }

  /// Every link attempt refused for belonging to another person.
  final refused = <String>[];

  @override
  Future<void> linkDocument(int visitId, int documentId) async {
    final v = (await findById(visitId))!;
    final d = w.docs.firstWhere((d) => d.id == documentId);
    if (d.personId == null || d.personId != v.personId) {
      refused.add('document $documentId');
      throw const CrossPatientLinkException('document belongs to someone else');
    }
    w.setDocVisit(documentId, visitId);
    w.changed();
  }

  @override
  Future<void> unlinkDocument(int documentId) async {
    final i = w.docs.indexWhere((d) => d.id == documentId);
    w.docs[i] = copyDoc(w.docs[i], keepVisit: false);
    w.changed();
  }

  @override
  Future<void> linkAppointment(int visitId, int appointmentId) async {
    final v = (await findById(visitId))!;
    final a = w.appointments.firstWhere((a) => a.id == appointmentId);
    if (a.personId == null || a.personId != v.personId) {
      refused.add('appointment $appointmentId');
      throw const CrossPatientLinkException('appointment belongs to someone else');
    }
    w.setAppointmentVisit(appointmentId, visitId);
    w.changed();
  }

  @override
  Future<void> unlinkAppointment(int appointmentId) async {
    w.setAppointmentVisit(appointmentId, null);
    w.changed();
  }

  @override
  Future<HospitalVisitContents?> contents(int visitId) async {
    final v = await findById(visitId);
    if (v == null) return null;
    return HospitalVisitContents(
      visit: v,
      documents: [
        for (final d in w.docs)
          if (d.hospitalVisitId == visitId) d,
      ],
      appointments: [
        for (final a in w.appointments)
          if (a.hospitalVisitId == visitId) a,
      ],
    );
  }

  @override
  Future<List<VisitSuggestion>> suggestVisits(int personId) async {
    // Scheduled visits are not records (not in browse), but still group.
    final groups = <(int, DateTime), (List<int>, List<int>)>{};
    for (final e in w.entries(PersonFilter.person(personId))) {
      final d = e.relevantDate.date;
      if (e.hospitalId == null || d == null || e.hospitalVisitId != null) continue;
      (groups[(e.hospitalId!, d)] ??= (<int>[], <int>[])).$1.add(e.id);
    }
    for (final a in w.appointments) {
      if (a.personId != personId || a.hospitalId == null || a.hospitalVisitId != null) continue;
      (groups[(a.hospitalId!, DateTime(a.date.year, a.date.month, a.date.day))] ??= (<int>[], <int>[])).$2.add(a.id);
    }
    return [
      for (final MapEntry(:key, :value) in groups.entries)
        if (value.$1.length + value.$2.length >= 2)
          VisitSuggestion(
            personId: personId,
            hospitalId: key.$1,
            date: key.$2,
            documentIds: value.$1,
            appointmentIds: value.$2,
          ),
    ]..sort((a, b) => b.date.compareTo(a.date));
  }

  @override
  Future<void> delete(int id) async {
    for (final d in List.of(w.docs)) {
      if (d.hospitalVisitId == id) await unlinkDocument(d.id);
    }
    for (final a in List.of(w.appointments)) {
      if (a.hospitalVisitId == id) w.setAppointmentVisit(a.id, null);
    }
    w.visits.removeWhere((v) => v.id == id);
    w.changed();
  }
}

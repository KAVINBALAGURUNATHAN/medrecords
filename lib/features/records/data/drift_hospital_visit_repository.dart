import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/utils/app_clock.dart';
import '../../appointments/domain/appointment.dart';
import '../../appointments/domain/appointment_repository.dart';
import '../../documents/domain/document_repository.dart';
import '../../documents/domain/medical_document.dart';
import '../../people/domain/person.dart';
import '../domain/hospital.dart';
import '../domain/record_browse.dart';
import 'drift_records_browser.dart';
import 'record_ownership.dart';

/// [HospitalVisitRepository] on the app's database. Visit contents are
/// loaded through the document and appointment repositories so they look
/// exactly like everywhere else.
class DriftHospitalVisitRepository implements HospitalVisitRepository {
  DriftHospitalVisitRepository(this._db, this._documents, this._appointments);

  final AppDatabase _db;
  final DocumentRepository _documents;
  final AppointmentRepository _appointments;

  @override
  Future<HospitalVisit> create({required int personId, int? hospitalId, DateTime? visitDate, String? notes}) async {
    final person = await (_db.select(_db.people)..where((p) => p.id.equals(personId))).getSingleOrNull();
    if (person == null) throw ArgumentError.value(personId, 'personId', 'no such person');
    final now = appNow();
    final id = await _db.into(_db.hospitalVisits).insert(HospitalVisitsCompanion.insert(
          personId: personId,
          hospitalId: Value(hospitalId),
          visitDate: Value(_day(visitDate)),
          notes: Value(_blankToNull(notes)),
          createdAt: Value(now),
          updatedAt: Value(now),
        ));
    AppLogger.event('hospital_visit_created');
    return (await findById(id))!;
  }

  @override
  Future<HospitalVisit?> findById(int id) async {
    final row = await (_db.select(_db.hospitalVisits)..where((v) => v.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<HospitalVisit> edit(int id, {int? hospitalId, DateTime? visitDate, String? notes}) async {
    await (_db.update(_db.hospitalVisits)..where((v) => v.id.equals(id))).write(HospitalVisitsCompanion(
      hospitalId: Value(hospitalId),
      visitDate: Value(_day(visitDate)),
      notes: Value(_blankToNull(notes)),
      updatedAt: Value(appNow()),
    ));
    return (await findById(id))!;
  }

  @override
  Stream<List<HospitalVisit>> watchForPerson(int personId) => (_db.select(_db.hospitalVisits)
        ..where((v) => v.personId.equals(personId))
        ..orderBy([
          (v) => OrderingTerm(expression: v.visitDate, mode: OrderingMode.desc, nulls: NullsOrder.last),
          (v) => OrderingTerm.desc(v.id),
        ]))
      .watch()
      .map((rows) => rows.map(_toDomain).toList());

  Future<HospitalVisitRow> _visit(int id) async {
    final row = await (_db.select(_db.hospitalVisits)..where((v) => v.id.equals(id))).getSingleOrNull();
    if (row == null) throw ArgumentError.value(id, 'visitId', 'no such visit');
    return row;
  }

  @override
  Future<void> linkDocument(int visitId, int documentId) => _db.transaction(() async {
        final visit = await _visit(visitId);
        final doc = await (_db.select(_db.documents)..where((d) => d.id.equals(documentId))).getSingleOrNull();
        if (doc == null) throw ArgumentError.value(documentId, 'documentId', 'no such document');
        RecordOwnership.requireSameOwner(recordPersonId: doc.personId, visitPersonId: visit.personId, what: 'The record');
        await (_db.update(_db.documents)..where((d) => d.id.equals(documentId)))
            .write(DocumentsCompanion(hospitalVisitId: Value(visitId)));
      });

  @override
  Future<void> unlinkDocument(int documentId) => (_db.update(_db.documents)..where((d) => d.id.equals(documentId)))
      .write(const DocumentsCompanion(hospitalVisitId: Value(null)));

  @override
  Future<void> linkAppointment(int visitId, int appointmentId) => _db.transaction(() async {
        final visit = await _visit(visitId);
        final appt = await (_db.select(_db.appointments)..where((a) => a.id.equals(appointmentId))).getSingleOrNull();
        if (appt == null) throw ArgumentError.value(appointmentId, 'appointmentId', 'no such appointment');
        RecordOwnership.requireSameOwner(
            recordPersonId: appt.personId, visitPersonId: visit.personId, what: 'The appointment');
        await (_db.update(_db.appointments)..where((a) => a.id.equals(appointmentId)))
            .write(AppointmentsCompanion(hospitalVisitId: Value(visitId)));
      });

  @override
  Future<void> unlinkAppointment(int appointmentId) =>
      (_db.update(_db.appointments)..where((a) => a.id.equals(appointmentId)))
          .write(const AppointmentsCompanion(hospitalVisitId: Value(null)));

  @override
  Future<HospitalVisitContents?> contents(int visitId) async {
    final visit = await findById(visitId);
    if (visit == null) return null;
    // Only the visit's person's rows are read (the ownership rule keeps
    // links same-person; the person filter here makes sure of it).
    // Newest event date first (the same rule as Records browse and the
    // Timeline), undated last, then newest id.
    final docIds = await _db.customSelect(
      'SELECT d.id, ${DriftRecordsBrowser.eventDateSql} AS event_date FROM documents d '
      'WHERE d.hospital_visit_id = ? AND d.person_id = ? '
      'ORDER BY event_date IS NULL, event_date DESC, d.id DESC',
      variables: [Variable.withInt(visitId), Variable.withInt(visit.personId)],
      readsFrom: {_db.documents},
    ).map((r) => r.read<int>('id')).get();
    final apptIds = await (_db.selectOnly(_db.appointments)
          ..addColumns([_db.appointments.id])
          ..where(
              _db.appointments.hospitalVisitId.equals(visitId) & _db.appointments.personId.equals(visit.personId)))
        .map((r) => r.read(_db.appointments.id)!)
        .get();
    // A visit holds a handful of records: loaded one by one, in order,
    // only while they belong to the visit's person.
    final owner = PersonFilter.person(visit.personId);
    final docs = <MedicalDocument>[
      for (final id in docIds) ?await _documents.findOwned(id, owner),
    ];
    final appts = <Appointment>[
      for (final id in apptIds) ?await _appointments.findById(id),
    ]..sort(compareAppointments);
    return HospitalVisitContents(visit: visit, documents: docs, appointments: appts);
  }

  @override
  Future<List<VisitSuggestion>> suggestVisits(int personId) async {
    final entries = await DriftRecordsBrowser(_db).entries(PersonFilter.person(personId));
    final groups = <(int, DateTime), (List<int>, List<int>)>{};
    for (final e in entries) {
      final hospital = e.hospitalId;
      final date = e.relevantDate.date;
      if (hospital == null || date == null || e.hospitalVisitId != null) continue;
      final g = groups.putIfAbsent((hospital, date), () => (<int>[], <int>[]));
      (e.source == RecordSource.document ? g.$1 : g.$2).add(e.id);
    }
    // Scheduled visits are not in Records browse, but a hospital visit may
    // still group them: read them here, on their own day.
    final appts = await (_db.select(_db.appointments)
          ..where((a) => a.personId.equals(personId) & a.hospitalId.isNotNull() & a.hospitalVisitId.isNull()))
        .get();
    for (final a in appts) {
      final day = DateTime(a.date.year, a.date.month, a.date.day);
      groups.putIfAbsent((a.hospitalId!, day), () => (<int>[], <int>[])).$2.add(a.id);
    }
    final result = [
      for (final MapEntry(:key, :value) in groups.entries)
        if (value.$1.length + value.$2.length >= 2)
          VisitSuggestion(
            personId: personId,
            hospitalId: key.$1,
            date: key.$2,
            documentIds: value.$1..sort(),
            appointmentIds: value.$2..sort(),
          ),
    ]..sort((a, b) {
        final d = b.date.compareTo(a.date);
        return d != 0 ? d : a.hospitalId.compareTo(b.hospitalId);
      });
    return result;
  }

  @override
  Future<void> delete(int id) async {
    await _db.transaction(() async {
      // ON DELETE SET NULL does this too; explicit updates notify watchers.
      await (_db.update(_db.documents)..where((d) => d.hospitalVisitId.equals(id)))
          .write(const DocumentsCompanion(hospitalVisitId: Value(null)));
      await (_db.update(_db.appointments)..where((a) => a.hospitalVisitId.equals(id)))
          .write(const AppointmentsCompanion(hospitalVisitId: Value(null)));
      await (_db.delete(_db.hospitalVisits)..where((v) => v.id.equals(id))).go();
    });
    AppLogger.event('hospital_visit_deleted');
  }

  static HospitalVisit _toDomain(HospitalVisitRow r) => HospitalVisit(
        id: r.id,
        personId: r.personId,
        hospitalId: r.hospitalId,
        visitDate: r.visitDate,
        notes: r.notes,
        createdAt: r.createdAt,
        updatedAt: r.updatedAt,
      );

  static DateTime? _day(DateTime? d) => d == null ? null : DateTime(d.year, d.month, d.day);

  static String? _blankToNull(String? s) {
    final t = s?.trim();
    return t == null || t.isEmpty ? null : t;
  }
}

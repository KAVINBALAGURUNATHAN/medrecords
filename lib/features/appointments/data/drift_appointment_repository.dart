import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/clock_time.dart';
import '../../records/data/drift_hospital_repository.dart';
import '../../records/data/record_ownership.dart';
import '../domain/appointment.dart';
import '../domain/appointment_repository.dart';

/// [AppointmentRepository] on the app's SQLCipher database.
class DriftAppointmentRepository implements AppointmentRepository {
  DriftAppointmentRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Appointment>> watchAll() =>
      _db.select(_db.appointments).watch().map((rows) => rows.map(_toDomain).toList()..sort(compareAppointments));

  @override
  Future<Appointment?> findById(int id) async {
    final row = await (_db.select(_db.appointments)..where((a) => a.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<Appointment> add(AppointmentDraft draft) async {
    final now = appNow();
    final id = await _db.transaction(() async {
      // Filed under the hospital with the same name key; the typed text
      // is stored as entered.
      final hospitalId = await chosenOrMatchedHospitalId(_db, draft.hospitalId, draft.hospital);
      return _db.into(_db.appointments).insert(_companion(draft).copyWith(
            createdAt: Value(now),
            updatedAt: Value(now),
            hospitalId: Value(hospitalId),
            // Source finding: only when added, never changed by an edit.
            sourceFindingId: Value(draft.sourceFindingId),
            sourcePage: Value(draft.sourcePage),
          ));
    });
    AppLogger.event('appointment_added');
    return (await findById(id))!;
  }

  @override
  Future<Appointment> update(int id, AppointmentDraft draft) async {
    await _db.transaction(() async {
      final stored = await (_db.select(_db.appointments)..where((a) => a.id.equals(id))).getSingleOrNull();
      final hospital = _blankToNull(draft.hospital);
      // Same hospital text: keep its filing (hospitals may have been
      // merged or renamed). Changed: filed by the new name.
      // A hospital chosen in the picker wins over the typed text.
      final hospitalId = draft.hospitalId != null
          ? await chosenOrMatchedHospitalId(_db, draft.hospitalId, hospital)
          : stored != null && stored.hospital == hospital
          ? stored.hospitalId
          : await hospitalIdForName(_db, hospital);
      await (_db.update(_db.appointments)..where((a) => a.id.equals(id)))
          .write(_companion(draft).copyWith(updatedAt: Value(appNow()), hospitalId: Value(hospitalId)));
      // Moved to another person: it leaves a visit of the old one.
      await RecordOwnership.dropForeignVisitLinks(_db);
    });
    AppLogger.event('appointment_updated');
    return (await findById(id))!;
  }

  @override
  Future<void> delete(int id) async {
    await (_db.delete(_db.appointments)..where((a) => a.id.equals(id))).go();
    AppLogger.event('appointment_deleted');
  }

  static AppointmentsCompanion _companion(AppointmentDraft d) {
    final custom = d.reminderEnabled && d.reminderOffset == ReminderOffset.custom;
    final timed = d.reminderEnabled && d.reminderOffset != null && d.reminderOffset != ReminderOffset.custom;
    return AppointmentsCompanion(
      personId: Value(d.personId),
      date: Value(dateOnly(d.date)),
      time: Value(normalizeClockTime(d.time)),
      doctor: Value(_blankToNull(d.doctor)),
      hospital: Value(_blankToNull(d.hospital)),
      notes: Value(_blankToNull(d.notes)),
      sourceDocumentId: Value(d.sourceDocumentId),
      sourceDocumentLabel: Value(_blankToNull(d.sourceDocumentLabel)),
      reminderEnabled: Value(d.reminderEnabled && d.reminderOffset != null),
      reminderOffset: Value(d.reminderEnabled ? d.reminderOffset?.dbValue : null),
      reminderTime: Value(timed ? normalizeClockTime(d.reminderTime) : null),
      reminderAt: Value(custom ? d.reminderAt : null),
      dateOrigin: Value(d.dateOrigin?.dbValue),
      reminderMorningOf: Value(timed || custom ? d.reminderMorningOf : false),
    );
  }

  static Appointment _toDomain(AppointmentRow r) => Appointment(
        id: r.id,
        personId: r.personId,
        date: r.date,
        time: normalizeClockTime(r.time),
        doctor: r.doctor,
        hospital: r.hospital,
        notes: r.notes,
        sourceDocumentId: r.sourceDocumentId,
        sourceDocumentLabel: r.sourceDocumentLabel,
        reminderEnabled: r.reminderEnabled,
        reminderOffset: ReminderOffset.fromDb(r.reminderOffset),
        reminderTime: r.reminderTime,
        reminderAt: r.reminderAt,
        dateOrigin: AppointmentDateOrigin.fromDb(r.dateOrigin),
        reminderMorningOf: r.reminderMorningOf,
        hospitalId: r.hospitalId,
        hospitalVisitId: r.hospitalVisitId,
        sourceFindingId: r.sourceFindingId,
        sourcePage: r.sourcePage,
        createdAt: r.createdAt,
        updatedAt: r.updatedAt,
      );

  static String? _blankToNull(String? s) {
    final t = s?.trim();
    return t == null || t.isEmpty ? null : t;
  }
}

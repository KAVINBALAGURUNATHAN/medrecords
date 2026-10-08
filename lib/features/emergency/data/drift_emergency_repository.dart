import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/utils/app_clock.dart';
import '../domain/emergency_details.dart';
import '../domain/emergency_repository.dart';

class DriftEmergencyRepository implements EmergencyRepository {
  DriftEmergencyRepository(this._db, {DateTime Function()? clock}) : _clock = clock ?? appNow;

  final AppDatabase _db;
  final DateTime Function() _clock;

  @override
  Stream<Map<int, EmergencyDetails>> watchAll() =>
      _db.select(_db.emergencyInfo).watch().map((rows) => {for (final r in rows) r.personId: _toDomain(r)});

  @override
  Future<void> save(int personId, EmergencyDetails details) async {
    final d = details.normalized();
    if (d.isEmpty) {
      await delete(personId);
      return;
    }
    await _db.into(_db.emergencyInfo).insertOnConflictUpdate(EmergencyInfoCompanion.insert(
          personId: Value(personId),
          bloodGroup: Value(d.bloodGroup?.label),
          allergies: Value(d.allergies),
          conditions: Value(d.conditions),
          implantsDevices: Value(d.implantsDevices),
          emergencyContact1Name: Value(d.contact1.name),
          emergencyContact1Phone: Value(d.contact1.phone),
          emergencyContact1Relation: Value(d.contact1.relation),
          emergencyContact2Name: Value(d.contact2.name),
          emergencyContact2Phone: Value(d.contact2.phone),
          emergencyContact2Relation: Value(d.contact2.relation),
          doctorName: Value(d.doctorName),
          doctorPhone: Value(d.doctorPhone),
          notes: Value(d.notes),
          updatedAt: _clock(),
        ));
    AppLogger.event('emergency_card_saved');
  }

  @override
  Future<void> delete(int personId) async {
    await (_db.delete(_db.emergencyInfo)..where((e) => e.personId.equals(personId))).go();
    AppLogger.event('emergency_card_deleted');
  }

  static EmergencyDetails _toDomain(EmergencyInfoRow r) => EmergencyDetails(
        bloodGroup: BloodGroup.fromLabel(r.bloodGroup),
        allergies: r.allergies,
        conditions: r.conditions,
        implantsDevices: r.implantsDevices,
        contact1: EmergencyContact(
          name: r.emergencyContact1Name,
          phone: r.emergencyContact1Phone,
          relation: r.emergencyContact1Relation,
        ),
        contact2: EmergencyContact(
          name: r.emergencyContact2Name,
          phone: r.emergencyContact2Phone,
          relation: r.emergencyContact2Relation,
        ),
        doctorName: r.doctorName,
        doctorPhone: r.doctorPhone,
        notes: r.notes,
        updatedAt: r.updatedAt,
      );
}

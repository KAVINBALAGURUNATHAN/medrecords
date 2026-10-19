import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/hospital.dart';

/// The ONE place that decides whether a record may be in a hospital
/// visit: only when the record belongs to the visit's person. Everything
/// that links a record to a visit, or changes a record's person, goes
/// through here.
abstract final class RecordOwnership {
  /// Throws [CrossPatientLinkException] unless [recordPersonId] is the
  /// visit's person. Unassigned records (null) are always rejected.
  static void requireSameOwner({required int? recordPersonId, required int visitPersonId, required String what}) {
    if (recordPersonId == null) {
      throw CrossPatientLinkException('$what is not assigned to anyone; assign it before adding it to a visit');
    }
    if (recordPersonId != visitPersonId) {
      throw CrossPatientLinkException('$what belongs to another person than the visit');
    }
  }

  /// Unlinks every document and appointment whose person is no longer the
  /// person of its visit (after a record was moved to another person or
  /// unassigned). Call inside the transaction that changed the person.
  static Future<void> dropForeignVisitLinks(AppDatabase db) async {
    const mismatch = 'hospital_visit_id IS NOT NULL AND (person_id IS NULL OR person_id IS NOT '
        '(SELECT v.person_id FROM hospital_visits v WHERE v.id = hospital_visit_id))';
    await db.customUpdate(
      'UPDATE documents SET hospital_visit_id = NULL WHERE $mismatch',
      updates: {db.documents},
      updateKind: UpdateKind.update,
    );
    await db.customUpdate(
      'UPDATE appointments SET hospital_visit_id = NULL WHERE $mismatch',
      updates: {db.appointments},
      updateKind: UpdateKind.update,
    );
  }
}

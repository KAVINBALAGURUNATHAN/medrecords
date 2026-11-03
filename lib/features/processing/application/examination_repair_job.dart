import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/utils/app_clock.dart';
import '../../documents/domain/document_type.dart';
import '../../documents/domain/field_review.dart';
import '../domain/examination_repair.dart';

/// Run at start: discharge summaries saved with vital signs moved out of
/// the examination by the old rule get their examination back as printed
/// and no Vitals ([ExaminationRepair]). Every other record is left as it
/// is: a record with any review entry for its examination or vitals (the
/// user saw or changed them) is never touched. Idempotent: a repaired
/// record has no vitals, so it is not picked again. Each change is
/// recorded in field_reviews (auto_corrected, with the values before and
/// after). Returns how many records were repaired; only that count is
/// logged.
Future<int> repairDischargeExaminations(AppDatabase db) async {
  final d = db.dischargeDetails, doc = db.documents;
  final rows = await (db.select(d).join([innerJoin(doc, doc.id.equalsExp(d.documentId))])
        ..where(d.vitals.isNotNull() &
            doc.extractedText.isNotNull() &
            doc.documentType.equals(DocumentType.dischargeSummary.name)))
      .get();
  final examKey = FieldKeys.doc('examination'), vitalsKey = FieldKeys.doc('vitals');
  var repaired = 0;
  for (final r in rows) {
    final details = r.readTable(d);
    final printed = ExaminationRepair.examinationAsPrinted(
      extractedText: r.readTable(doc).extractedText,
      examination: details.examination,
      vitals: details.vitals,
    );
    if (printed == null) continue;
    final id = details.documentId;
    final done = await db.transaction(() async {
      final reviewed = await (db.select(db.fieldReviews)
            ..where((t) => t.documentId.equals(id) & t.fieldKey.isIn([examKey, vitalsKey])))
          .get();
      if (reviewed.isNotEmpty) return false;
      // Only the row as it was read above is changed.
      final changed = await (db.update(d)
            ..where((t) =>
                t.documentId.equals(id) &
                t.vitals.equals(details.vitals!) &
                (details.examination == null ? t.examination.isNull() : t.examination.equals(details.examination!))))
          .write(DischargeDetailsCompanion(examination: Value(printed), vitals: const Value(null)));
      if (changed != 1) return false;
      final now = appNow();
      for (final (key, before, after) in [
        (examKey, details.examination, printed),
        (vitalsKey, details.vitals, null),
      ]) {
        await db.into(db.fieldReviews).insert(FieldReviewsCompanion.insert(
              documentId: id,
              fieldKey: key,
              status: FieldReviewStatus.autoCorrected.dbValue,
              originalValue: Value(before),
              finalValue: Value(after),
              reason: const Value(ExaminationRepair.reason),
              method: const Value(ExaminationRepair.method),
              decidedAt: Value(now),
              createdAt: now,
            ));
      }
      return true;
    });
    if (done) repaired++;
  }
  if (repaired > 0) AppLogger.event('examination_repair records=$repaired');
  return repaired;
}

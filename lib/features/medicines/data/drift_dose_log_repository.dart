import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/security/app_logger.dart';
import '../domain/dose_log.dart';
import '../domain/dose_log_repository.dart';

class DriftDoseLogRepository implements DoseLogRepository {
  DriftDoseLogRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<DoseEntry>> watchBetween(DateTime from, DateTime to) {
    final q = _db.select(_db.doseLog)
      ..where((d) => d.scheduledAt.isBiggerOrEqualValue(from) & d.scheduledAt.isSmallerThanValue(to))
      ..orderBy([(d) => OrderingTerm.asc(d.scheduledAt), (d) => OrderingTerm.asc(d.id)]);
    return q.watch().map((rows) => [for (final r in rows) _entry(r)]);
  }

  @override
  Future<void> record({
    required int planId,
    required DateTime scheduledAt,
    required DoseStatus status,
    required DateTime actedAt,
  }) async {
    final plan = await (_db.select(_db.medicationPlans)..where((p) => p.id.equals(planId))).getSingleOrNull();
    if (plan == null) return;
    await _db.into(_db.doseLog).insert(
          DoseLogCompanion.insert(
            planId: planId,
            personId: Value(plan.personId),
            scheduledAt: scheduledAt,
            status: status.dbValue,
            actedAt: Value(actedAt),
            createdAt: Value(actedAt),
          ),
          onConflict: DoUpdate(
            (_) => DoseLogCompanion(status: Value(status.dbValue), actedAt: Value(actedAt)),
            target: [_db.doseLog.planId, _db.doseLog.scheduledAt],
          ),
        );
    AppLogger.event('dose_${status.dbValue}');
  }

  @override
  Future<void> undo({required int planId, required DateTime scheduledAt}) async {
    await (_db.delete(_db.doseLog)..where((d) => d.planId.equals(planId) & d.scheduledAt.equals(scheduledAt))).go();
    AppLogger.event('dose_undone');
  }

  static DoseEntry _entry(DoseLogRow r) => DoseEntry(
        id: r.id,
        planId: r.planId,
        personId: r.personId,
        scheduledAt: r.scheduledAt,
        status: DoseStatus.fromDb(r.status),
        actedAt: r.actedAt,
      );
}

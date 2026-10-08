import 'dose_log.dart';

/// The dose log. Screens and the notification handler use only this
/// interface.
abstract interface class DoseLogRepository {
  /// Entries whose planned time is in [from, to), oldest first. Emits again
  /// on every change.
  Stream<List<DoseEntry>> watchBetween(DateTime from, DateTime to);

  /// Records [status] for the dose of [planId] planned at [scheduledAt],
  /// replacing anything recorded for it before. Does nothing when the
  /// plan no longer exists.
  Future<void> record({
    required int planId,
    required DateTime scheduledAt,
    required DoseStatus status,
    required DateTime actedAt,
  });

  /// Removes what was recorded for that dose (Undo).
  Future<void> undo({required int planId, required DateTime scheduledAt});
}

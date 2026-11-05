import 'hybrid_debug.dart';

/// A saved run as listed (no stages or fields loaded).
class DebugRunHeader {
  const DebugRunHeader({
    required this.id,
    required this.runId,
    required this.documentId,
    required this.mode,
    required this.createdAt,
    required this.status,
    this.documentTitle,
    this.documentType,
    this.inputKind,
    this.model,
    this.totalMs = 0,
    this.fieldCount = 0,
    this.uncertainCount = 0,
    this.conflictCount = 0,
  });

  final int id;
  final String runId;
  final int documentId;
  final DebugRunMode mode;
  final DateTime createdAt;
  final String status;
  final String? documentTitle;
  final String? documentType;
  final String? inputKind;
  final String? model;
  final int totalMs, fieldCount, uncertainCount, conflictCount;
}

/// DEVELOPER ONLY: where extraction runs are kept (encrypted database,
/// v23 debug tables).
abstract interface class DebugRunStore {
  /// Saves [runs] for the saved record [documentId]; returns how many.
  Future<int> saveRuns(int documentId, List<DebugRun> runs);

  /// Newest first.
  Future<List<DebugRunHeader>> recentRuns({int limit = 100});

  Future<List<DebugRunHeader>> runsFor(int documentId);

  /// The full run (stages and field provenance); null when gone.
  Future<DebugRun?> load(String runId);

  /// Deletes runs created before now - [maxAge]; returns how many.
  Future<int> prune(Duration maxAge);
}

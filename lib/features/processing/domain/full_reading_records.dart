import '../../documents/domain/medical_document.dart';
import 'instruction_reading.dart';

/// What the background full reading needs from saved records (v24 tables
/// DocumentFindings and DocumentReadingRuns). Kept apart from the other
/// repository interfaces so existing fakes stay small.
///
/// Writes ONLY those two tables: never medicines, reminders, appointments
/// or a record's follow-up columns.
abstract interface class FullReadingRecords {
  /// Records whose type and date were read (file-only, cloud checked) and
  /// whose full reading is not done, with fewer than [maxAttempts] failed
  /// attempts; oldest first.
  Future<List<MedicalDocument>> awaitingFullReading({required int maxAttempts});

  /// The reading of [documentId] started (state processing).
  Future<void> markReadingProcessing(int documentId);

  /// Replaces [documentId]'s findings with [findings] and marks its reading
  /// done, in one transaction. [pages] is how many pages were read. Nothing
  /// happens when the record no longer exists.
  Future<void> saveFindings(int documentId, List<DocumentFinding> findings, {required int pages, String? model});

  /// The reading failed (value-free [errorCode]); its findings are left as
  /// they were and it is tried again later.
  Future<void> markReadingFailed(int documentId, String errorCode);

  /// Null when the record was never read.
  Future<ReadingRunState?> readingStateOf(int documentId);

  /// Internal use only (later AI summaries); never shown as confirmed.
  Future<List<DocumentFinding>> findingsOf(int documentId);
}

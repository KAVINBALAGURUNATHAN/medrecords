import '../../documents/domain/medical_document.dart';
import '../../medicines/domain/medicine_check.dart';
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

  /// Replaces [documentId]'s PENDING findings with [findings] and marks its
  /// reading done, in one transaction. Findings the user already confirmed
  /// or dismissed are kept as they are, and a new finding matching one of
  /// them (same kind, name or text, and evidence) is not added again. [pages] is how many pages were read. Nothing
  /// happens when the record no longer exists.
  Future<void> saveFindings(int documentId, List<DocumentFinding> findings, {required int pages, String? model});

  /// The reading failed (value-free [errorCode]); its findings are left as
  /// they were and it is tried again later.
  Future<void> markReadingFailed(int documentId, String errorCode);

  /// Null when the record was never read.
  Future<ReadingRunState?> readingStateOf(int documentId);

  /// Internal use only; never shown as confirmed.
  Future<List<DocumentFinding>> findingsOf(int documentId);
}

/// A finding waiting for the family's review, with its record.
class FindingForReview {
  const FindingForReview(this.finding, this.document);
  final DocumentFinding finding;
  final MedicalDocument document;
}

/// The family review workflow (v25): only medicines and written follow-ups
/// are offered. Nothing is created here: a plan or appointment is made by
/// the user's own Save, and only then is the finding marked confirmed.
abstract interface class FindingReviewRecords {
  /// Pending medicine findings and pending follow-ups that are written
  /// (found or unclear), with their records. Emits again on every change.
  Stream<List<FindingForReview>> watchPendingReview();

  Future<FindingForReview?> findingForReview(int findingId);

  /// The user's decision. Confirming needs the record's person to be
  /// confirmed first (throws [StateError] for an unassigned record).
  Future<void> setFindingReviewStatus(int findingId, FindingReviewStatus status);

  /// Confirms medicine finding [findingId] with the details the user checked.
  /// Applies [medicineCheckProblems] to the stored record (whose record it
  /// is, its date, the finding's context) and throws
  /// [MedicineCheckException] when anything is missing: the same rule the
  /// check screen shows, so nothing unchecked is ever confirmed.
  Future<void> confirmMedicineFinding(int findingId, MedicineCheck check, {required bool confirmedCurrent});
}

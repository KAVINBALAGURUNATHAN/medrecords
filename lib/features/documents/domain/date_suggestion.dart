import 'medical_document.dart';

/// The `kind` of a document_findings row that holds a date suggestion (no
/// schema change: the row's follow_up_date is the suggested date and its
/// evidence_text the date exactly as written). Not a medical finding: it is
/// never listed for review with medicines and follow-ups.
const documentDateFindingKind = 'document_date';

/// A date written on a record that cloud AI could not read for sure (often
/// handwritten). The record keeps "Date not known" until the user says Yes,
/// picks another date, or says it is not known. Never applied on its own.
class DateSuggestion {
  const DateSuggestion({
    required this.id,
    required this.documentId,
    required this.date,
    this.evidence,
    this.page,
    this.handwritten = false,
  });

  /// The finding row's id.
  final int id;
  final int documentId;

  /// The one possible reading of [evidence] (worked out by the service).
  final DateTime date;

  /// The date exactly as written on the document.
  final String? evidence;
  final int? page;
  final bool handwritten;
}

/// What the date suggestion needs from saved records.
abstract interface class DateSuggestionRecords {
  /// Records already read for type and date that still have no date and no
  /// suggestion (nor a "nothing to suggest" marker): read once more for one.
  Future<List<MedicalDocument>> awaitingDateSuggestion();

  /// Stores what one reading found for record [documentId] when the record
  /// still has no date: [date] as a pending suggestion, or (null) a marker
  /// so the record is not read for this again. A suggestion the user already
  /// answered is kept; never changes the record's date.
  Future<void> saveDateSuggestion(int documentId, {DateTime? date, String? evidence, int? page, bool handwritten = false});

  /// Pending suggestions by record id.
  Stream<Map<int, DateSuggestion>> watchDateSuggestions();

  /// "Yes" (or "Change" with another [date]): the record's date becomes
  /// [date] and the suggestion is answered. The written text is kept.
  Future<void> confirmDateSuggestion(int suggestionId, DateTime date);

  /// "Not known": the record stays "Date not known".
  Future<void> dismissDateSuggestion(int suggestionId);
}

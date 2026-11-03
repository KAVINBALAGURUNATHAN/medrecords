import '../../trends/domain/lab_values.dart';

/// Review state of one value of a record.
///
/// Approved values ([isApproved]) are the only ones used outside the record
/// itself (Test Results, charts, the timeline, summaries, reminders).
/// [userVerified] and [userCorrected] come only from the user's own action,
/// never from a rule or an AI reading.
enum FieldReviewStatus {
  /// Read and checked without doubt.
  passed('passed'),

  /// Read, but the user should check it.
  needsReview('needs_review'),

  /// Two readings that are both written in the document; neither is picked.
  conflicting('conflicting'),

  /// No reading the document supports.
  unreadable('unreadable'),

  /// Changed by a deterministic, evidence-backed rule (see LocalVerifier).
  autoCorrected('auto_corrected'),

  /// The user confirmed the value as read.
  userVerified('user_verified'),

  /// The user changed the value or accepted a suggestion.
  userCorrected('user_corrected'),

  /// Not in the document.
  notFound('not_found'),

  /// Cloud AI read the same value on the page image (v22). Not a
  /// guarantee: shown as "checked by cloud AI".
  geminiVerified('gemini_verified'),

  /// The cloud check of this value was tried and failed; the value stays
  /// as checked on the phone (v22).
  verificationFailed('verification_failed');

  const FieldReviewStatus(this.dbValue);

  final String dbValue;

  static FieldReviewStatus? fromDb(String? v) => values.where((s) => s.dbValue == v).firstOrNull;

  bool get isApproved =>
      this == passed ||
      this == autoCorrected ||
      this == userVerified ||
      this == userCorrected ||
      this == geminiVerified ||
      this == verificationFailed;

  /// Still waiting for the user.
  bool get isOpen => this == needsReview || this == conflicting || this == unreadable;
}

/// What the user did with a flagged value.
enum FieldReviewAction {
  confirmed('confirmed'),
  edited('edited'),
  acceptedSuggestion('accepted_suggestion'),
  rejectedSuggestion('rejected_suggestion'),
  leftUnresolved('left_unresolved');

  const FieldReviewAction(this.dbValue);

  final String dbValue;

  static FieldReviewAction? fromDb(String? v) => values.where((s) => s.dbValue == v).firstOrNull;
}

/// Where a suggested value came from.
enum SuggestionSource {
  rules('rules'),
  cloud('cloud');

  const SuggestionSource(this.dbValue);

  final String dbValue;

  static SuggestionSource? fromDb(String? v) => values.where((s) => s.dbValue == v).firstOrNull;
}

/// The review trail of one value of a record. [originalValue] is what was
/// first read and is never overwritten once saved.
class FieldReview {
  const FieldReview({
    this.id,
    required this.fieldKey,
    required this.status,
    this.originalValue,
    this.suggestedValue,
    this.suggestionSource,
    this.finalValue,
    this.evidenceText,
    this.page,
    this.reason,
    this.method,
    this.userAction,
    this.decidedAt,
    this.createdAt,
    this.region,
  });

  final int? id;

  /// Where on which page the value (or the cloud's reading) is, as
  /// {"page": n, "box": [x0, y0, x1, y1]} in 0-1000 (v22); null when
  /// unknown.
  final String? region;
  final String fieldKey;
  final FieldReviewStatus status;
  final String? originalValue;
  final String? suggestedValue;
  final SuggestionSource? suggestionSource;
  final String? finalValue;
  final String? evidenceText;
  final int? page;
  final String? reason;
  final String? method;
  final FieldReviewAction? userAction;
  final DateTime? decidedAt;
  final DateTime? createdAt;

  bool get isAutomatic => status == FieldReviewStatus.autoCorrected && userAction == null;

  FieldReview copyWith({
    FieldReviewStatus? status,
    String? suggestedValue,
    SuggestionSource? suggestionSource,
    String? finalValue,
    FieldReviewAction? userAction,
    DateTime? decidedAt,
  }) =>
      FieldReview(
        id: id,
        fieldKey: fieldKey,
        status: status ?? this.status,
        originalValue: originalValue,
        suggestedValue: suggestedValue ?? this.suggestedValue,
        suggestionSource: suggestionSource ?? this.suggestionSource,
        finalValue: finalValue ?? this.finalValue,
        evidenceText: evidenceText,
        page: page,
        reason: reason,
        method: method,
        userAction: userAction ?? this.userAction,
        decidedAt: decidedAt ?? this.decidedAt,
        createdAt: createdAt,
        region: region,
      );
}

/// Stable review keys. Lab rows are keyed by normalised test name plus the
/// occurrence of that name in the record ('lab:hb#0.value'), so a key
/// survives reordering and deleting other rows (row ids change on every
/// edit).
abstract final class FieldKeys {
  static String doc(String field) => 'doc.$field';

  static String labRow(String testName, int occurrence) => 'lab:${normalizeTestName(testName)}#$occurrence';

  static String lab(String rowKey, String part) => '$rowKey.$part';

  /// Row keys of [testNames] in order: occurrence counted per name.
  static List<String> labRowKeys(Iterable<String> testNames) {
    final seen = <String, int>{};
    return [
      for (final n in testNames)
        () {
          final k = normalizeTestName(n);
          final i = seen[k] ?? 0;
          seen[k] = i + 1;
          return 'lab:$k#$i';
        }(),
    ];
  }

  static bool isLab(String key) => key.startsWith('lab:');

  /// Medicine rows, keyed like lab rows ('med:paracetamol 500 mg#0.dosage').
  static String medRow(String name, int occurrence) => 'med:${_medName(name)}#$occurrence';

  static String med(String rowKey, String part) => '$rowKey.$part';

  static List<String> medRowKeys(Iterable<String> names) {
    final seen = <String, int>{};
    return [
      for (final n in names)
        () {
          final k = _medName(n);
          final i = seen[k] ?? 0;
          seen[k] = i + 1;
          return 'med:$k#$i';
        }(),
    ];
  }

  static bool isMed(String key) => key.startsWith('med:');

  /// Text the cloud check found on a page that the phone's reading lacks
  /// (not a value of the record): 'page:2.missing#0'.
  static String missingText(int page, int index) => 'page:$page.missing#$index';

  /// A printed line the cloud check read differently: 'page:2.row:p2r7'.
  static String pageRow(int page, String rowId) => 'page:$page.row:$rowId';

  static bool isPageFinding(String key) => key.startsWith('page:');

  static String _medName(String n) => n.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

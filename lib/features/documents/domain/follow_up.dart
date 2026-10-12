// What a document says about the next visit. This is DOCUMENT information
// only: it never creates an appointment. The user schedules one from it.

import '../../../core/utils/date_format.dart';
import '../../../l10n/l10n.dart';
import '../../medicines/domain/schedule_suggestions.dart' show CourseUnit, coursePeriod, suggestFollowUpDate;

/// How the document states the follow-up. Persisted by [dbValue] (v12).
enum FollowUpKind {
  /// A written date ("Next visit: 10 October 2026").
  exactDate('exact_date'),

  /// A period only ("Review after 4 weeks"); no date is stored.
  interval('interval'),

  /// Only when needed ("Return if symptoms worsen", "SOS review").
  conditional('conditional'),

  /// Explicitly no follow-up ("No follow-up required").
  none('none'),

  /// Something is written but it is not clear what it means.
  uncertain('uncertain');

  const FollowUpKind(this.dbValue);

  final String dbValue;

  static FollowUpKind? fromDb(String? value) => values.where((k) => k.dbValue == value).firstOrNull;
}

/// Unit of a follow-up interval. Persisted by [dbValue] (v12).
enum FollowUpIntervalUnit {
  days('days'),
  weeks('weeks'),
  months('months');

  const FollowUpIntervalUnit(this.dbValue);

  final String dbValue;

  static FollowUpIntervalUnit? fromDb(String? value) => values.where((u) => u.dbValue == value).firstOrNull;

  /// "4 weeks", "1 month", "10 days".
  String describe(int n) {
    final word = switch (this) { days => 'day', weeks => 'week', months => 'month' };
    return n == 1 ? '1 $word' : '$n ${word}s';
  }
}

/// The follow-up of one document. [kind] null means nothing is written
/// ("Not specified").
class FollowUpInfo {
  const FollowUpInfo({this.kind, this.intervalValue, this.intervalUnit});

  final FollowUpKind? kind;
  final int? intervalValue;
  final FollowUpIntervalUnit? intervalUnit;

  bool get hasInterval => intervalValue != null && intervalUnit != null;

  /// "4 weeks"; null without an interval. English (it is also parsed and
  /// compared with the written instructions); see [displayIntervalText].
  String? get intervalText => hasInterval ? intervalUnit!.describe(intervalValue!) : null;

  /// [intervalText] in the user's language.
  String? get displayIntervalText {
    if (!hasInterval) return null;
    final n = intervalValue!;
    return switch (intervalUnit!) {
      FollowUpIntervalUnit.days => currentL10n.docIntervalDays(n),
      FollowUpIntervalUnit.weeks => currentL10n.docIntervalWeeks(n),
      FollowUpIntervalUnit.months => currentL10n.docIntervalMonths(n),
    };
  }

  @override
  bool operator ==(Object other) =>
      other is FollowUpInfo && other.kind == kind && other.intervalValue == intervalValue && other.intervalUnit == intervalUnit;

  @override
  int get hashCode => Object.hash(kind, intervalValue, intervalUnit);

  @override
  String toString() => 'FollowUpInfo($kind, $intervalValue ${intervalUnit?.dbValue})';
}

final _none = RegExp(
  r'\bno\s+(?:further\s+|more\s+)?(?:follow[\s-]*up|review|revisit|visit)s?\b|'
  r'\b(?:follow[\s-]*up|review|revisit)\s+(?:is\s+)?not\s+(?:required|needed|necessary)\b|'
  r'\bnot\s+required\s+to\s+(?:come|return|review)\b|\bno\s+need\s+(?:to\s+)?(?:come|return|review|revisit)\b',
  caseSensitive: false,
);

final _conditional = RegExp(
  r'\b(?:if|when|in\s+case|as\s+needed|as\s+required|when\s+required|if\s+required|if\s+needed|sos|prn|s\.o\.s)\b',
  caseSensitive: false,
);

/// "Review after 2 weeks or earlier if needed": still an interval.
final _orEarlier = RegExp(r'\bor\s+(?:earlier|sooner|before)\b', caseSensitive: false);

final _writtenDate = RegExp(r'\b\d{1,2}[/.\-]\d{1,2}[/.\-]\d{2,4}\b|\b\d{4}-\d{2}-\d{2}\b');

/// Classifies what the document says about the next visit.
///
/// - A follow-up [date] -> exact date.
/// - "No follow-up required", "No further review" -> none.
/// - One clear period ("after 4 weeks", "review in 1 month", "2/52")
///   -> interval (the date stays null; it is never worked out here).
/// - "Return if symptoms worsen", "Come back as needed", "SOS review"
///   -> conditional (no date, no interval).
/// - Anything else written -> uncertain. Nothing written -> kind null.
///
/// Never uses the document date or the import date as a follow-up date.
FollowUpInfo classifyFollowUp({DateTime? date, String? instructions}) {
  final text = instructions?.trim() ?? '';
  final period = text.isEmpty ? null : coursePeriod(text);
  final interval = period == null
      ? (value: null, unit: null)
      : (
          value: period.$1,
          unit: switch (period.$2) {
            CourseUnit.day => FollowUpIntervalUnit.days,
            CourseUnit.week => FollowUpIntervalUnit.weeks,
            CourseUnit.month => FollowUpIntervalUnit.months,
          },
        );
  if (date != null) {
    return FollowUpInfo(kind: FollowUpKind.exactDate, intervalValue: interval.value, intervalUnit: interval.unit);
  }
  if (text.isEmpty) return const FollowUpInfo();
  if (_none.hasMatch(text)) return const FollowUpInfo(kind: FollowUpKind.none);
  final conditional = _conditional.hasMatch(text.replaceAll(_orEarlier, ' '));
  if (period != null && !_writtenDate.hasMatch(text)) {
    final earlierOnly = _orEarlier.hasMatch(text);
    if (!conditional || earlierOnly) {
      return FollowUpInfo(kind: FollowUpKind.interval, intervalValue: interval.value, intervalUnit: interval.unit);
    }
    // "Review after 1 week if fever persists": both. Ask the user.
    return FollowUpInfo(kind: FollowUpKind.uncertain, intervalValue: interval.value, intervalUnit: interval.unit);
  }
  if (conditional && !_writtenDate.hasMatch(text)) return const FollowUpInfo(kind: FollowUpKind.conditional);
  return const FollowUpInfo(kind: FollowUpKind.uncertain);
}

/// The suggested visit date for an interval follow-up: the interval
/// counted from [documentDate]. Null when the document date is unknown
/// (the import date is never used) or there is no interval.
DateTime? suggestedFollowUpDate(FollowUpInfo info, DateTime? documentDate) {
  if (documentDate == null || !info.hasInterval) return null;
  return suggestFollowUpDate(info.intervalText, documentDate);
}

/// "Review after 4 weeks".
String intervalSentence(FollowUpInfo info) => currentL10n.docReviewAfter(info.displayIntervalText ?? '');

/// "Based on 4 weeks after 15 September 2026".
String suggestionBasis(FollowUpInfo info, DateTime documentDate) =>
    currentL10n.docSuggestionBasis(info.displayIntervalText ?? '', formatLongDate(documentDate));

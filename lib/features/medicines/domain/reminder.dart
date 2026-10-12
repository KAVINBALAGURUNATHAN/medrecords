import '../../../l10n/l10n.dart';

/// What a one-off reminder is for. Persisted by [dbValue].
enum ReminderKind {
  followUp('follow_up'),
  repeatTest('repeat_test'),
  custom('custom');

  const ReminderKind(this.dbValue);

  final String dbValue;

  /// "Follow-up visit" / "Repeat test" / "Reminder" in the app's language.
  String get label => labelIn(currentL10n);

  String labelIn(AppLocalizations l) => switch (this) {
        followUp => l.medReminderKindFollowUp,
        repeatTest => l.medReminderKindRepeatTest,
        custom => l.medReminderKindCustom,
      };

  static ReminderKind fromDb(String value) =>
      ReminderKind.values.firstWhere((k) => k.dbValue == value, orElse: () => ReminderKind.custom);
}

/// A one-off reminder: a follow-up visit, a repeat test, or anything else.
class Reminder {
  const Reminder({
    required this.id,
    required this.kind,
    required this.title,
    required this.dueAt,
    required this.createdAt,
    this.personId,
    this.documentId,
    this.notify = true,
    this.done = false,
  });

  final int id;
  final int? personId;
  final int? documentId;
  final ReminderKind kind;
  final String title;
  final DateTime dueAt;

  /// Show a phone notification at [dueAt].
  final bool notify;
  final bool done;
  final DateTime createdAt;
}

class ReminderDraft {
  const ReminderDraft({
    required this.kind,
    required this.title,
    required this.dueAt,
    this.personId,
    this.documentId,
    this.notify = true,
  });

  final int? personId;
  final int? documentId;
  final ReminderKind kind;
  final String title;
  final DateTime dueAt;
  final bool notify;
}

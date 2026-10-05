/// What a one-off reminder is for. Persisted by [dbValue].
enum ReminderKind {
  followUp('follow_up', 'Follow-up visit'),
  repeatTest('repeat_test', 'Repeat test'),
  custom('custom', 'Reminder');

  const ReminderKind(this.dbValue, this.label);

  final String dbValue;
  final String label;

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

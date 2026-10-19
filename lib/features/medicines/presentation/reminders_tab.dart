import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/states.dart';
import '../../people/domain/person.dart';
import '../../records/domain/hospital.dart';
import '../../records/presentation/record_labels.dart';
import '../domain/reminder.dart';
import 'reminder_flows.dart';
import 'reminder_form_screen.dart';
import 'reminder_widgets.dart';
import '../../../l10n/l10n.dart';

/// The "General" sub-tab: upcoming and done one-off reminders, with the
/// one "Add a reminder" button.
class RemindersTab extends StatefulWidget {
  const RemindersTab({
    super.key,
    required this.person,
    required this.people,
    required this.reminders,
    this.clock = appNow,
  });

  final PersonFilter person;
  final List<Person> people;

  /// Reminders for [person], soonest first.
  final List<Reminder> reminders;
  final DateTime Function() clock;

  @override
  State<RemindersTab> createState() => _RemindersTabState();
}

class _RemindersTabState extends State<RemindersTab> {
  Stream<List<Hospital>>? _hospitals;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _hospitals ??= AppScope.of(context).hospitals?.watchAll();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Hospital>>(
      stream: _hospitals,
      builder: (context, snap) {
        if (snap.hasError) AppLogger.error('reminders_hospitals', snap.error!);
        final hospitals = {for (final h in snap.data ?? const <Hospital>[]) h.id: hospitalDisplayName(h)};
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: _general(context, hospitals),
        );
      },
    );
  }

  List<Widget> _general(BuildContext context, Map<int, String> hospitals) {
    final reminders = widget.reminders;
    final upcoming = reminders.where((r) => !r.done).toList();
    final done = reminders.where((r) => r.done).toList().reversed.toList();
    final names = {for (final p in widget.people) p.id: p.name};
    final person = widget.person;
    final l = context.l10n;
    ReminderTile tile(Reminder r) => ReminderTile(
          reminder: r,
          personName: person.isAll ? names[r.personId] : null,
          hospitalName: hospitals[r.hospitalId],
          clock: widget.clock,
        );
    return [
      SectionHeader(l.medUpcoming),
      if (upcoming.isEmpty)
        EmptyNote(icon: AppIcons.alarm, title: l.medNoRemindersTitle, message: l.medNoRemindersMessage),
      for (final r in upcoming) tile(r),
      const SizedBox(height: 8),
      // The one "Add a reminder" button; the main action when there is
      // nothing yet.
      if (upcoming.isEmpty)
        PrimaryButton(
          key: const ValueKey('addReminder'),
          label: l.medAddReminder,
          icon: AppIcons.alarmAdd,
          onPressed: () => addCustomReminder(context, personId: person.personId),
        )
      else
        SecondaryButton(
          key: const ValueKey('addReminder'),
          label: l.medAddReminder,
          icon: AppIcons.alarmAdd,
          onPressed: () => addCustomReminder(context, personId: person.personId),
        ),
      if (done.isNotEmpty) ...[
        const SizedBox(height: 24),
        SectionHeader(l.medDoneSection),
        for (final r in done) tile(r),
      ],
    ];
  }
}

class ReminderTile extends StatelessWidget {
  const ReminderTile({
    super.key,
    required this.reminder,
    this.personName,
    this.hospitalName,
    this.clock = appNow,
  });

  final Reminder reminder;
  final String? personName;
  final String? hospitalName;
  final DateTime Function() clock;

  Future<void> _run(BuildContext context, Future<void> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } catch (e) {
      AppLogger.error('reminder_action', e);
      messenger.showSnackBar(SnackBar(content: Text(currentL10n.medReminderChangeError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final repo = AppScope.of(context).medicines;
    final r = reminder;
    final l = context.l10n;
    final past = !r.done && r.isOverdueAt(clock());
    final secondary = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final due = r.hasTime
        ? formatDueAt(context, r.dueAt)
        : '${formatLongDate(r.dueAt, locale: l.localeName)} · ${l.medNoTimeSet}';
    final details = [
      r.kind.labelIn(l),
      if (!r.notify) l.medNoNotification,
      ?personName,
    ].join(' · ');
    final snoozed = r.snoozedUntil;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: r.done,
                  semanticLabel: r.done ? l.medMarkNotDone(r.title) : l.medMarkDone(r.title),
                  onChanged: repo == null ? null : (v) => _run(context, () => repo.setReminderDone(r.id, v ?? false)),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: ExcludeSemantics(child: Icon(reminderKindIcon(r.kind), color: AppColors.primary)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: MergeSemantics(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.title,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                              decoration: r.done ? TextDecoration.lineThrough : null,
                            ),
                          ),
                          Text(details, style: secondary),
                          if (r.description case final d?)
                            Text(d, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyMedium),
                          Text(due, style: secondary),
                          if (hospitalName case final h?) Text(h, style: secondary),
                          if (snoozed != null && !r.done)
                            Text(
                              l.medSnoozedUntil(formatDueAt(context, snoozed)),
                              style: theme.textTheme.labelLarge?.copyWith(color: AppColors.amber),
                            ),
                          if (past)
                            Text(l.medDatePassed, style: theme.textTheme.labelLarge?.copyWith(color: AppColors.errorStrong)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (repo != null)
              Wrap(
                alignment: WrapAlignment.end,
                children: [
                  TextButton.icon(
                    key: ValueKey('editReminder-${r.id}'),
                    icon: const Icon(AppIcons.edit),
                    label: Text(l.edit),
                    onPressed: () => editReminder(context, r),
                  ),
                  if (!r.done)
                    TextButton.icon(
                      key: ValueKey('snoozeReminder-${r.id}'),
                      icon: const Icon(AppIcons.schedule),
                      label: Text(l.medSnooze),
                      onPressed: () => snoozeReminder(context, r),
                    ),
                  TextButton.icon(
                    key: ValueKey('deleteReminder-${r.id}'),
                    style: TextButton.styleFrom(foregroundColor: AppColors.error),
                    icon: Icon(AppIcons.delete, semanticLabel: l.medDeleteReminderTooltip(r.title)),
                    label: Text(l.delete),
                    onPressed: () async {
                      final ok = await showConfirmationDialog(
                        context,
                        title: l.medDeleteReminderTitle,
                        message: r.title,
                        confirmLabel: l.delete,
                        destructive: true,
                      );
                      if (ok && context.mounted) await _run(context, () => repo.deleteReminder(r.id));
                    },
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

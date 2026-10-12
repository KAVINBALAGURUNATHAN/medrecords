import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/states.dart';
import '../../people/domain/person.dart';
import '../domain/reminder.dart';
import 'reminder_flows.dart';
import 'reminder_widgets.dart';
import '../../../l10n/l10n.dart';

/// Upcoming and done one-off reminders.
class RemindersTab extends StatelessWidget {
  const RemindersTab({super.key, required this.person, required this.people, required this.reminders});

  final PersonFilter person;
  final List<Person> people;

  /// Reminders for [person], soonest first.
  final List<Reminder> reminders;

  @override
  Widget build(BuildContext context) {
    final upcoming = reminders.where((r) => !r.done).toList();
    final done = reminders.where((r) => r.done).toList().reversed.toList();
    final names = {for (final p in people) p.id: p.name};
    final l = context.l10n;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        SectionHeader(l.medUpcoming),
        if (upcoming.isEmpty)
          EmptyNote(
            icon: Icons.alarm_outlined,
            title: l.medNoRemindersTitle,
            message: l.medNoRemindersMessage,
          ),
        for (final r in upcoming) ReminderTile(reminder: r, personName: person.isAll ? names[r.personId] : null),
        const SizedBox(height: 8),
        // The main action when there is nothing yet.
        if (upcoming.isEmpty)
          PrimaryButton(
            label: l.medAddReminder,
            icon: Icons.add_alarm_outlined,
            onPressed: () => addCustomReminder(context, personId: person.personId),
          )
        else
          SecondaryButton(
            label: l.medAddReminder,
            icon: Icons.add_alarm_outlined,
            onPressed: () => addCustomReminder(context, personId: person.personId),
          ),
        if (done.isNotEmpty) ...[
          const SizedBox(height: 24),
          SectionHeader(l.medDoneSection),
          for (final r in done) ReminderTile(reminder: r, personName: person.isAll ? names[r.personId] : null),
        ],
      ],
    );
  }
}

class ReminderTile extends StatelessWidget {
  const ReminderTile({super.key, required this.reminder, this.personName});

  final Reminder reminder;
  final String? personName;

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
    final past = !r.done && r.dueAt.isBefore(appNow());
    final icon = switch (r.kind) {
      ReminderKind.followUp => Icons.event_available_outlined,
      ReminderKind.repeatTest => Icons.science_outlined,
      ReminderKind.custom => Icons.alarm,
    };
    final details = [
      r.kind.labelIn(l),
      formatDueAt(context, r.dueAt),
      if (!r.notify) l.medNoNotification,
      ?personName,
    ].join(' · ');
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
        child: Row(
          children: [
            Checkbox(
              value: r.done,
              semanticLabel: r.done ? l.medMarkNotDone(r.title) : l.medMarkDone(r.title),
              onChanged: repo == null ? null : (v) => _run(context, () => repo.setReminderDone(r.id, v ?? false)),
            ),
            ExcludeSemantics(child: Icon(icon, color: AppColors.primary)),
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
                      Text(details, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                      if (past)
                        Text(l.medDatePassed, style: theme.textTheme.labelLarge?.copyWith(color: AppColors.errorStrong)),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: l.medDeleteReminderTooltip(r.title),
              color: AppColors.error,
              icon: const Icon(Icons.delete_outline),
              onPressed: repo == null
                  ? null
                  : () async {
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
      ),
    );
  }
}

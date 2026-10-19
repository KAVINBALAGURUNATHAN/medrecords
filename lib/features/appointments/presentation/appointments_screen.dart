import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/clock_time.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/states.dart';
import '../../people/domain/person.dart';
import '../../../l10n/l10n.dart';
import '../../people/presentation/active_person_widgets.dart';
import '../../people/presentation/person_widgets.dart';
import '../domain/appointment.dart';
import 'appointment_flows.dart';

/// Upcoming (soonest first) and past appointments, per family member.
class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key, this.initialPerson});

  /// Shown first instead of the app-wide active person (null: follow it).
  final PersonFilter? initialPerson;

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> with ActivePersonState {
  /// Whose items are shown: the app-wide active person.
  PersonFilter get _person => activePerson;
  set _person(PersonFilter value) => selectPerson(value);

  @override
  void initState() {
    super.initState();
    overridePerson(widget.initialPerson);
  }
  Stream<List<Appointment>>? _appointments;
  Stream<List<Person>>? _people;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _appointments ??= scope.appointments?.watchAll();
    _people ??= scope.people?.watchAll();
  }

  Future<void> _new() => createManualAppointment(context, personId: _person.personId);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return StreamBuilder<List<Person>>(
      stream: _people,
      builder: (context, peopleSnap) => StreamBuilder<List<Appointment>>(
        stream: _appointments,
        builder: (context, snap) {
          Widget body;
          var hasVisits = false;
          final all = snap.data;
          if (snap.hasError) {
            AppLogger.error('appointments_load', snap.error!);
            body = ErrorState(message: l.apptLoadError);
          } else if (all == null) {
            body = const LoadingState();
          } else {
            final people = _people == null ? null : (peopleSnap.data ?? const <Person>[]);
            if (people != null && _person.personId != null && peopleSnap.hasData && !people.any((p) => p.id == _person.personId)) {
              reconcilePeople(people);
            }
            final names = {for (final p in people ?? const <Person>[]) p.id: p.displayName};
            // Only the selected person's visits (or everyone's).
            final mine = all.where((a) => _person.matchesPersonId(a.personId)).toList();
            hasVisits = mine.isNotEmpty;
            final now = appNow();
            final upcoming = mine.where((a) => a.isUpcoming(now)).toList();
            // Most recent past visit first.
            final past = mine.where((a) => !a.isUpcoming(now)).toList().reversed.toList();
            body = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (people != null && people.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: ActivePersonBar(people: people, selected: _person, onSelected: (p) => _person = p),
                  ),
                Expanded(
                  child: mine.isEmpty
                      // Empty: the one create action is this button (no FAB).
                      ? EmptyState(
                          icon: AppIcons.event,
                          title: all.isEmpty ? l.apptEmptyTitle : l.apptEmptyFor(personFilterLabel(_person, people ?? const [], l10n: l)),
                          message: l.apptEmptyMessage,
                          action: PrimaryButton(label: l.apptNew, icon: AppIcons.add, onPressed: _new),
                        )
                      : StaggerScope(
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(
                                AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.fabClearance),
                            children: [
                              for (final (i, w) in <Widget>[
                                _Header(l.apptUpcoming, first: true),
                                if (upcoming.isEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Text(
                                      l.apptNoUpcoming,
                                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
                                    ),
                                  ),
                                for (final a in upcoming) AppointmentCard(appointment: a, personName: names[a.personId]),
                                if (past.isNotEmpty) ...[
                                  _Header(l.apptPast),
                                  for (final a in past) AppointmentCard(appointment: a, personName: names[a.personId]),
                                ],
                              ].indexed)
                                StaggerItem(index: i, child: w),
                            ],
                          ),
                        ),
                ),
              ],
            );
          }
          return Scaffold(
            appBar: AppBar(title: Text(l.apptTitle)),
            // With visits listed: the one create action is this FAB.
            floatingActionButton: hasVisits
                ? FloatingActionButton.extended(
                    onPressed: _new,
                    icon: const Icon(AppIcons.add),
                    label: Text(l.apptNew),
                    tooltip: l.apptNewTooltip,
                  )
                : null,
            body: body,
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.label, {this.first = false});

  final String label;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(4, first ? 8 : 20, 4, 8),
      child: Semantics(
        header: true,
        child: Text(label, style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

/// One appointment in a list.
class AppointmentCard extends StatelessWidget {
  const AppointmentCard({super.key, required this.appointment, this.personName});

  final Appointment appointment;
  final String? personName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final a = appointment;
    final who = [
      for (final s in [a.doctor, a.hospital])
        if (s != null && s.trim().isNotEmpty) s.trim(),
    ];
    final muted = theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PressScale(
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openAppointment(context, a.id),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DateTile(date: a.date),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  // "Tomorrow · 9 October 2026" for the coming week.
                  [?relativeFutureDay(a.date), formatLongDate(a.date)].join(' · '),
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
                ),
                Text(
                  a.time == null ? l.apptTimeNotSet : formatClockTime12(a.time!),
                  style: a.time == null ? muted : theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                // Empty doctor / hospital are left out, not shown as a blank.
                if (who.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(who.join(' · '), style: AppTheme.fieldValue.copyWith(fontSize: 17)),
                ],
                if (personName != null) Text(l.apptForPerson(personName!), style: muted),
                for (final line in appointmentSourceLines(a, l10n: l))
                  Text(line, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                const SizedBox(height: 8),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(a.reminderEnabled ? AppIcons.alarmOn : AppIcons.alarmOff, size: 20, color: AppColors.primary),
                        const SizedBox(width: 4),
                        Flexible(child: Text(a.reminderEnabled ? reminderSummary(a.toDraft(), l10n: l) : l.apptNoReminder, style: muted)),
                      ],
                    ),
                    TextButton(
                      onPressed: () => openAppointment(context, a.id),
                      child: Semantics(
                        label: l.apptViewOn(formatLongDate(a.date)),
                        excludeSemantics: true,
                        child: Text(l.apptView),
                      ),
                    ),
                  ],
                ),
              ],
            ),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}

/// A calendar-style date: the day number large, the month short below it.
/// Decorative (the full date is in the card's text).
class DateTile extends StatelessWidget {
  const DateTile({super.key, required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.l10n.localeName;
    return ExcludeSemantics(
      child: Container(
        width: 56,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(AppRadius.control)),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${date.day}',
                style: theme.textTheme.titleLarge?.copyWith(color: AppColors.navy, height: 1.1),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                DateFormat('MMM', locale).format(date),
                maxLines: 1,
                style: theme.textTheme.labelMedium?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

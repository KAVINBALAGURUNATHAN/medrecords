import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/clock_time.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/states.dart';
import '../../people/domain/person.dart';
import '../../people/presentation/person_widgets.dart';
import '../domain/appointment.dart';
import 'appointment_flows.dart';

/// Upcoming (soonest first) and past appointments, per family member.
class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key, this.initialPerson = PersonFilter.all});

  final PersonFilter initialPerson;

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  late PersonFilter _person = widget.initialPerson;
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
    return Scaffold(
      appBar: AppBar(title: const Text('Appointments')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _new,
        icon: const Icon(Icons.add),
        label: const Text('New appointment'),
        tooltip: 'Add a new appointment',
      ),
      body: StreamBuilder<List<Person>>(
        stream: _people,
        builder: (context, peopleSnap) => StreamBuilder<List<Appointment>>(
          stream: _appointments,
          builder: (context, snap) {
            if (snap.hasError) {
              AppLogger.error('appointments_load', snap.error!);
              return const ErrorState(message: 'Unable to load your appointments.');
            }
            final all = snap.data;
            if (all == null) return const LoadingState();
            final people = _people == null ? null : (peopleSnap.data ?? const <Person>[]);
            if (people != null && _person.personId != null && peopleSnap.hasData && !people.any((p) => p.id == _person.personId)) {
              _person = PersonFilter.all;
            }
            final names = {for (final p in people ?? const <Person>[]) p.id: p.displayName};
            final mine = all.where((a) => _person.matchesPersonId(a.personId)).toList();
            final now = appNow();
            final upcoming = mine.where((a) => a.isUpcoming(now)).toList();
            // Most recent past appointment first.
            final past = mine.where((a) => !a.isUpcoming(now)).toList().reversed.toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (people != null && people.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: PersonSwitcher(
                      people: people,
                      selected: _person,
                      onSelected: (p) => setState(() => _person = p),
                    ),
                  ),
                Expanded(
                  child: mine.isEmpty
                      ? EmptyState(
                          icon: Icons.event_outlined,
                          title: all.isEmpty ? 'No appointments yet' : 'No appointments for ${personFilterLabel(_person, people ?? const [])}',
                          message: 'Add a doctor appointment, or open a record and tap “Schedule appointment”.',
                          action: PrimaryButton(label: 'New appointment', icon: Icons.add, onPressed: _new),
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, AppSpacing.fabClearance),
                          children: [
                            _Header('Upcoming', first: true),
                            if (upcoming.isEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Text(
                                  'No upcoming appointments.',
                                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
                                ),
                              ),
                            for (final a in upcoming) AppointmentCard(appointment: a, personName: names[a.personId]),
                            if (past.isNotEmpty) ...[
                              _Header('Past'),
                              for (final a in past) AppointmentCard(appointment: a, personName: names[a.personId]),
                            ],
                          ],
                        ),
                ),
              ],
            );
          },
        ),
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
    final a = appointment;
    final who = [
      for (final s in [a.doctor, a.hospital])
        if (s != null && s.trim().isNotEmpty) s.trim(),
    ];
    final muted = theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openAppointment(context, a.id),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ExcludeSemantics(child: Icon(Icons.event_outlined, color: AppColors.primary)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        // "Tomorrow · 9 October 2026" for the coming week.
                        [?relativeFutureDay(a.date), formatLongDate(a.date)].join(' · '),
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600, color: AppColors.navy),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  a.time == null ? 'Time not set' : formatClockTime12(a.time!),
                  style: a.time == null ? muted?.copyWith(fontStyle: FontStyle.italic) : theme.textTheme.bodyLarge,
                ),
                Text(
                  who.isEmpty ? 'Not specified' : who.join(' · '),
                  style: who.isEmpty ? muted?.copyWith(fontStyle: FontStyle.italic) : theme.textTheme.bodyLarge,
                ),
                if (personName != null) Text(personName!, style: muted),
                const SizedBox(height: 8),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(a.reminderEnabled ? Icons.alarm_on : Icons.alarm_off, size: 20, color: AppColors.primary),
                        const SizedBox(width: 4),
                        Flexible(child: Text(a.reminderEnabled ? reminderSummary(a.toDraft()) : 'No reminder', style: muted)),
                      ],
                    ),
                    TextButton(
                      onPressed: () => openAppointment(context, a.id),
                      child: Semantics(
                        label: 'View appointment on ${formatLongDate(a.date)}',
                        excludeSemantics: true,
                        child: const Text('View'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

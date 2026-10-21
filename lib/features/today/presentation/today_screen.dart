import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/clock_time.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/states.dart';
import '../../appointments/domain/appointment.dart';
import '../../appointments/domain/appointment_repository.dart';
import '../../appointments/presentation/appointment_flows.dart';
import '../../appointments/presentation/appointments_screen.dart';
import '../../documents/presentation/add_record_flow.dart';
import '../../medicines/domain/dose_log.dart';
import '../../medicines/domain/dose_trends.dart';
import '../../medicines/domain/medication_plan.dart';
import '../../medicines/domain/reminder.dart';
import '../../medicines/presentation/dose_trend_widgets.dart';
import '../../medicines/presentation/dose_widgets.dart';
import '../../medicines/presentation/medicines_screen.dart';
import '../../medicines/presentation/missed_doses_screen.dart';
import '../../medicines/presentation/reminder_flows.dart';
import '../../medicines/presentation/reminder_form_screen.dart' show reminderKindIcon;
import '../../medicines/presentation/reminder_widgets.dart' show formatDueAt;
import '../../people/domain/person.dart';
import '../../people/presentation/active_person_widgets.dart';
import '../../../l10n/l10n.dart';

/// "Friday, 2 October 2026" (Tamil day and month names in Tamil).
String todayDateLine(DateTime now, {String? locale}) {
  final loc = locale ?? currentLocaleName;
  return '${DateFormat('EEEE', loc).format(now)}, ${formatLongDate(now, locale: loc)}';
}

/// Days counted in the adherence line.
const adherenceDays = 7;

/// Repeat tests due within this many days are shown under "Due soon".
const dueSoonDays = 14;

/// The first screen: today's medicines with Taken / Skip, the next
/// appointment, repeat tests due soon and a plain count of the last 7
/// days, for one family member or everyone. New users see a 3-step guide.
class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key, this.initialPerson});

  /// Shown first instead of the app-wide active person (null: follow it).
  final PersonFilter? initialPerson;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> with WidgetsBindingObserver, ActivePersonState {
  /// Whose items are shown: the app-wide active person.
  PersonFilter get _person => activePerson;
  set _person(PersonFilter value) => selectPerson(value);
  final _subs = <StreamSubscription<Object?>>[];
  StreamSubscription<Object?>? _doseSub;
  Timer? _tick;
  DateTime? _doseDay;
  bool _subscribed = false;
  Object? _error;

  List<Person>? _people;
  /// Whether any record exists (only used to tell a new user; no
  /// records are loaded for it).
  bool? _hasDocuments;
  List<MedicationPlan>? _plans;
  List<Reminder>? _reminders;
  List<Appointment>? _appointments;
  List<DoseEntry>? _doses;

  @override
  void initState() {
    super.initState();
    overridePerson(widget.initialPerson);
    WidgetsBinding.instance.addObserver(this);
    // Due -> Missed, and a new day at midnight, without user action.
    _tick = Timer.periodic(const Duration(minutes: 1), (_) => _refresh());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_subscribed) return;
    _subscribed = true;
    final scope = AppScope.of(context);
    void listen<T>(Stream<T>? stream, void Function(T value) apply, String what) {
      if (stream == null) return;
      _subs.add(stream.listen(
        (v) {
          if (mounted) setState(() => apply(v));
        },
        onError: (Object e) {
          AppLogger.error(what, e);
          if (mounted) setState(() => _error = e);
        },
      ));
    }

    listen(scope.people?.watchAll(), (v) => _people = v, 'today_people');
    listen(scope.documents.watchHasAny(), (v) => _hasDocuments = v, 'today_documents');
    listen(scope.medicines?.watchPlans(), (v) => _plans = v, 'today_plans');
    listen(scope.medicines?.watchReminders(), (v) => _reminders = v, 'today_reminders');
    listen(scope.appointments?.watchAll(), (v) => _appointments = v, 'today_appointments');
    _watchDoses();
    unawaited(scope.doseActions?.replayPending());
  }

  /// Dose log from 6 days ago to the end of today (adherence + today).
  void _watchDoses() {
    final log = AppScope.of(context).doseLog;
    final today = dateOnly(appNow());
    if (log == null || _doseDay == today) return;
    _doseDay = today;
    unawaited(_doseSub?.cancel());
    _doseSub = log
        .watchBetween(DateTime(today.year, today.month, today.day - (adherenceDays - 1)),
            DateTime(today.year, today.month, today.day + 1))
        .listen(
      (v) {
        if (mounted) setState(() => _doses = v);
      },
      onError: (Object e) {
        AppLogger.error('today_doses', e);
        if (mounted) setState(() => _error = e);
      },
    );
  }

  void _refresh() {
    if (!mounted) return;
    _watchDoses();
    unawaited(AppScope.of(context).doseActions?.replayPending());
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Taken / Skip tapped on a notification while the app was away.
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tick?.cancel();
    unawaited(_doseSub?.cancel());
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    super.dispose();
  }

  Person? get _selectedPerson =>
      _person.personId == null ? null : _people?.where((p) => p.id == _person.personId).firstOrNull;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final person = _selectedPerson;
    final title = person == null ? context.l10n.todayTitle : context.l10n.todayTitleFor(person.name);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: _body(context, scope),
    );
  }

  Widget _body(BuildContext context, AppScope scope) {
    final l = context.l10n;
    if (_error != null) return ErrorState(message: l.todayLoadError);
    final loading = _hasDocuments == null ||
        (scope.medicines != null && (_plans == null || _reminders == null)) ||
        (scope.appointments != null && _appointments == null) ||
        (scope.doseLog != null && _doses == null);
    if (loading) return const LoadingState();
    final people = scope.people == null ? null : (_people ?? const <Person>[]);
    if (people != null && _person.personId != null && _people != null && !people.any((p) => p.id == _person.personId)) {
      reconcilePeople(people);
    }
    final now = appNow();
    final plans = _plans ?? const <MedicationPlan>[];
    final appointments = _appointments ?? const <Appointment>[];
    final isNew = !_hasDocuments! && plans.isEmpty && appointments.isEmpty;

    final children = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
        child: Text(todayDateLine(now, locale: l.localeName), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
      ),
      if (people != null && people.isNotEmpty && !isNew)
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 4),
          child: ActivePersonBar(people: people, selected: _person, onSelected: (p) => _person = p),
        ),
    ];
    if (isNew) {
      children.add(_GettingStarted(scope: scope, personId: _person.personId));
    } else {
      // Every section shows only the selected person's items.
      final mine = plans.where((p) => _person.matchesPersonId(p.personId)).toList();
      // What needs attention today first (doses, an appointment today), then
      // the next appointment, then repeat tests due soon, then the week.
      final sections = <List<Widget>>[
        if (scope.medicines != null) _medicineSection(context, scope, mine, people ?? const [], now),
        if (scope.appointments != null) _appointmentSection(context, appointments, people, now),
        if (scope.medicines != null) _remindersTodaySection(context, people ?? const [], now),
        if (scope.medicines != null) _dueSoonSection(context, now),
        if (scope.medicines != null && scope.doseLog != null) _weekSection(context, mine, people ?? const [], now),
      ];
      for (final s in sections) {
        children.addAll(s);
      }
    }
    // Sections fade up once, staggered, when Today first appears.
    return StaggerScope(
      child: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
        children: [for (final (i, c) in children.indexed) StaggerItem(index: i, child: c)],
      ),
    );
  }

  List<Widget> _medicineSection(
    BuildContext context,
    AppScope scope,
    List<MedicationPlan> plans,
    List<Person> people,
    DateTime now,
  ) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final entries = _doses ?? const <DoseEntry>[];
    final doses = DoseSchedule.today(plans, entries, now);
    final out = <Widget>[
      Padding(padding: const EdgeInsets.fromLTRB(20, AppSpacing.section, 20, 0), child: SectionHeader(l.todayMedicinesToday)),
    ];
    if (doses.isEmpty) {
      out.add(_CompactEmpty(
        message: l.todayNoMedicineReminders,
        action: l.todayManageReminders,
        onAction: () => addMedicineByHand(context, personId: _person.personId),
      ));
    } else {
      // Everyone: one group per family member (in the order they were added).
      final byPerson = _person.isAll && people.isNotEmpty;
      final groups = <(String?, List<PlannedDose>)>[];
      if (byPerson) {
        for (final p in people) {
          final list = doses.where((d) => d.plan.personId == p.id).toList();
          if (list.isNotEmpty) groups.add((p.displayName, list));
        }
        final rest = doses.where((d) => !people.any((p) => p.id == d.plan.personId)).toList();
        if (rest.isNotEmpty) groups.add((l.todayNotAssignedToAnyone, rest));
      } else {
        groups.add((null, doses));
      }
      for (final (name, list) in groups) {
        if (name != null) {
          out.add(Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Semantics(
              header: true,
              child: Text(name, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.primary)),
            ),
          ));
        }
        for (final part in DayPart.values) {
          final inPart = list.where((d) => d.dayPart == part).toList();
          if (inPart.isEmpty) continue;
          out.add(Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Semantics(
              header: true,
              child: Text(part.labelIn(l),
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy)),
            ),
          ));
          // One surface per part of the day; doses divided by lines.
          out.add(Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, d) in inPart.indexed) ...[
                    if (i > 0) const Divider(indent: 16, endIndent: 16),
                    DoseCard(dose: d, now: now),
                  ],
                ],
              ),
            ),
          ));
        }
      }
    }
    // Plain count, no judgement.
    if (scope.doseLog != null) {
      final counts = DoseSchedule.countsOf(DoseSchedule.history(plans, entries, now, days: adherenceDays), now);
      if (!counts.isEmpty) {
        out.add(Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Row(
            children: [
              const ExcludeSemantics(child: Icon(AppIcons.insights, color: AppColors.primary)),
              const SizedBox(width: 8),
              Expanded(child: Text(adherenceLine(counts, days: adherenceDays, l10n: l), style: theme.textTheme.bodyLarge)),
            ],
          ),
        ));
      }
    }
    return out;
  }

  /// "This week": a 7-day strip per person with an active plan, and how
  /// many doses were missed. Tapping the sentence opens Missed doses.
  List<Widget> _weekSection(BuildContext context, List<MedicationPlan> plans, List<Person> people, DateTime now) {
    final active = plans.where((p) => p.remindsOn(now)).toList();
    if (active.isEmpty) return const [];
    final l = context.l10n;
    final entries = _doses ?? const <DoseEntry>[];
    final groups = <(String?, PersonFilter, List<MedicationPlan>)>[];
    if (_person.isAll && people.isNotEmpty) {
      for (final p in people) {
        final list = plans.where((x) => x.personId == p.id).toList();
        if (list.any((x) => x.remindsOn(now))) groups.add((p.name, PersonFilter.person(p.id), list));
      }
      final rest = plans.where((x) => !people.any((p) => p.id == x.personId)).toList();
      if (rest.any((x) => x.remindsOn(now))) groups.add((l.todayNotAssigned, PersonFilter.unassigned, rest));
    } else {
      groups.add((null, _person, plans));
    }
    return [
      Padding(padding: const EdgeInsets.fromLTRB(20, AppSpacing.section, 20, 0), child: SectionHeader(l.todayThisWeek)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
        child: Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, (name, filter, list)) in groups.indexed) ...[
                if (i > 0) const Divider(indent: 16, endIndent: 16),
                WeekStrip(
                  name: name,
                  days: DoseTrends.days(list, entries, now, days: adherenceDays),
                  now: now,
                  compact: groups.length > 1,
                  onOpen: () => openMissedDoses(context, person: filter),
                ),
              ],
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _appointmentSection(
    BuildContext context,
    List<Appointment> appointments,
    List<Person>? people,
    DateTime now,
  ) {
    final upcoming = appointments
        .where((a) => _person.matchesPersonId(a.personId) && a.isUpcoming(now))
        .toList()
      ..sort(compareAppointments);
    final next = upcoming.firstOrNull;
    // An appointment today is called out ("Appointment today"), not just
    // listed as the next one.
    final isToday = next != null && dateOnly(next.date) == dateOnly(now);
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, AppSpacing.section, 20, 0),
        child: SectionHeader(
          isToday ? context.l10n.todayAppointmentToday : context.l10n.todayNextAppointment,
          // Also when nothing is upcoming, so past appointments stay reachable.
          trailing: TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () =>
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AppointmentsScreen())),
            child: Text(context.l10n.todayViewAll, semanticsLabel: context.l10n.todayViewAllAppointmentsSemantics),
          ),
        ),
      ),
      if (next == null)
        _CompactEmpty(
          message: context.l10n.todayNoUpcomingAppointments,
          action: context.l10n.todayAddAppointmentAction,
          onAction: () => createManualAppointment(context, personId: _person.personId),
        )
      else
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
          child: _NextAppointmentCard(
            appointment: next,
            now: now,
            personName: _person.isAll && next.personId != null
                ? people?.where((p) => p.id == next.personId).firstOrNull?.name
                : null,
          ),
        ),
    ];
  }

  /// General reminders due today or earlier and not done. Lab-test
  /// (repeat test) reminders are left out: "Due soon" already lists every
  /// one due by then, and nothing is shown twice. Hidden when none.
  List<Widget> _remindersTodaySection(BuildContext context, List<Person> people, DateTime now) {
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final due = (_reminders ?? const <Reminder>[])
        .where((r) =>
            !r.done &&
            r.kind != ReminderKind.repeatTest &&
            r.dueAt.isBefore(tomorrow) &&
            _person.matchesPersonId(r.personId))
        .toList()
      // Timed first by time, then those without a time.
      ..sort((a, b) {
        if (a.hasTime != b.hasTime) return a.hasTime ? -1 : 1;
        return a.dueAt.compareTo(b.dueAt);
      });
    if (due.isEmpty) return const [];
    final l = context.l10n;
    final names = {for (final p in people) p.id: p.name};
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, AppSpacing.section, 20, 0),
        child: SectionHeader(
          l.todayRemindersToday,
          trailing: TextButton(
            key: const ValueKey('todayRemindersViewAll'),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => const MedicinesScreen(initialTab: 1))),
            child: Text(l.todayViewAll, semanticsLabel: l.todayViewAllRemindersSemantics),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
        child: Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, r) in due.indexed) ...[
                if (i > 0) const Divider(indent: 16, endIndent: 16),
                TodayReminderRow(
                  key: ValueKey('todayReminder-${r.id}'),
                  reminder: r,
                  now: now,
                  personName: _person.isAll ? names[r.personId] : null,
                ),
              ],
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _dueSoonSection(BuildContext context, DateTime now) {
    final today = dateOnly(now);
    final limit = DateTime(today.year, today.month, today.day + dueSoonDays + 1);
    final due = (_reminders ?? const <Reminder>[])
        .where((r) =>
            r.kind == ReminderKind.repeatTest &&
            !r.done &&
            r.dueAt.isBefore(limit) &&
            _person.matchesPersonId(r.personId))
        .toList()
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
    // Nothing due: no section at all. Only real repeat-test dates are shown.
    if (due.isEmpty) return const [];
    final l = context.l10n;
    return [
      Padding(padding: const EdgeInsets.fromLTRB(20, AppSpacing.section, 20, 0), child: SectionHeader(l.todayDueSoon)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
        child: Card(
          child: Column(
            children: [
              for (final (i, r) in due.indexed) ...[
                if (i > 0) const Divider(indent: 16, endIndent: 16),
                MergeSemantics(
                  child: ListTile(
                    title: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(_dueText(r.dueAt, today, l)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ];
  }

  static String _dueText(DateTime due, DateTime today, AppLocalizations l) {
    final d = dateOnly(due);
    final date = formatShortDate(d, locale: l.localeName);
    if (d.isBefore(today)) return l.todayRepeatTestWasDue(date);
    final rel = relativeFutureDay(d, now: today, l10n: l);
    return rel == null ? l.todayRepeatTestDueOn(date) : l.todayRepeatTestDueRelative(rel.toLowerCase(), date);
  }
}

/// Seven day columns (status icon + words for screen readers) and one
/// tappable sentence: "2 doses missed this week".
class WeekStrip extends StatelessWidget {
  const WeekStrip({
    super.key,
    required this.days,
    required this.now,
    required this.onOpen,
    this.name,
    this.compact = false,
  });

  final List<DayDoses> days;
  final DateTime now;
  final VoidCallback onOpen;

  /// The person's name in "Everyone" mode.
  final String? name;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final missed = DoseTrends.total(days).missed;
    final l = context.l10n;
    final line = missedThisWeekLine(missed, l10n: l);
    return Padding(
      padding: EdgeInsets.fromLTRB(12, compact ? 8 : 12, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (name != null)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 4),
              child: Semantics(
                header: true,
                child: Text(name!, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.primary)),
              ),
            ),
          DayDotsRow(days: days, now: now, iconSize: compact ? 26 : 30),
          const SizedBox(height: 4),
          Semantics(
            button: true,
            label: name == null ? l.todayOpenMissedSemantics(line) : l.todayOpenMissedSemanticsFor(name!, line),
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onOpen,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    const SizedBox(width: 4),
                    Icon(missed > 0 ? AppIcons.error : AppIcons.checkCircle,
                        color: missed > 0 ? AppColors.coral : AppColors.success, fill: 1),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(line, style: AppTheme.fieldValue.copyWith(fontSize: 17)),
                    ),
                    const Icon(AppIcons.chevronRight, color: AppColors.primary),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One general reminder due today (or earlier): a checkbox to mark it
/// done, its category, title and time ("Any time" without one). Tapping
/// the row opens the edit form.
class TodayReminderRow extends StatelessWidget {
  const TodayReminderRow({super.key, required this.reminder, required this.now, this.personName});

  final Reminder reminder;
  final DateTime now;
  final String? personName;

  Future<void> _complete(BuildContext context) async {
    final repo = AppScope.of(context).medicines;
    if (repo == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      // Notifications are rescheduled by the reminder sync on every change.
      await repo.setReminderDone(reminder.id, true);
    } catch (e) {
      AppLogger.error('today_reminder_done', e);
      messenger.showSnackBar(SnackBar(content: Text(currentL10n.medReminderChangeError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final r = reminder;
    final secondary = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final time = r.hasTime ? formatTimeOf(context, r.dueAt) : l.todayReminderAnyTime;
    final earlierDay = dateOnly(r.dueAt).isBefore(dateOnly(now));
    final when = earlierDay ? l.todayReminderOnDay(formatShortDate(r.dueAt, locale: l.localeName), time) : time;
    final details = [r.kind.labelIn(l), when, ?personName].join(' · ');
    final snoozed = r.snoozedUntil;
    return InkWell(
      onTap: () => editReminder(context, r),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 16, 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: Checkbox(
                  value: false,
                  semanticLabel: l.medMarkDone(r.title),
                  onChanged: (_) => _complete(context),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: ExcludeSemantics(child: Icon(reminderKindIcon(r.kind), color: AppColors.primary)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Semantics(
                  button: true,
                  onTapHint: l.edit,
                  child: MergeSemantics(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.title, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                          Text(details, style: secondary),
                          if (snoozed != null)
                            Text(
                              l.medSnoozedUntil(formatDueAt(context, snoozed)),
                              style: theme.textTheme.labelLarge?.copyWith(color: AppColors.amber),
                            ),
                          if (r.isOverdueAt(now))
                            Text(l.todayReminderOverdue,
                                style: theme.textTheme.labelLarge?.copyWith(color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One planned dose with big Taken / Skip buttons, or Undo once marked.
class DoseCard extends StatefulWidget {
  const DoseCard({super.key, required this.dose, required this.now});

  final PlannedDose dose;
  final DateTime now;

  @override
  State<DoseCard> createState() => _DoseCardState();
}

class _DoseCardState extends State<DoseCard> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String failure) async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } catch (e) {
      AppLogger.error('dose_mark', e);
      messenger.showSnackBar(SnackBar(content: Text(failure)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _mark(DoseStatus status) async {
    final log = AppScope.of(context).doseLog;
    if (log == null) return;
    await _run(
      () => log.record(
        planId: widget.dose.plan.id,
        scheduledAt: widget.dose.scheduledAt,
        status: status,
        actedAt: appNow(),
      ),
      context.l10n.todaySaveError,
    );
  }

  Future<void> _undo() async {
    final log = AppScope.of(context).doseLog;
    if (log == null) return;
    await _run(
      () => log.undo(planId: widget.dose.plan.id, scheduledAt: widget.dose.scheduledAt),
      context.l10n.todayUndoError,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dose = widget.dose;
    final state = dose.stateAt(widget.now);
    final name = readablePlanName(dose.plan);
    final time = formatTimeOf(context, dose.scheduledAt);
    final amount = dose.plan.dosage?.trim();
    final marked = state == DoseState.taken || state == DoseState.skipped;
    // Undo only on the day of the dose.
    final canUndo = marked && dateOnly(dose.scheduledAt) == dateOnly(widget.now);
    const buttonSize = Size(128, 56);
    final l = context.l10n;
    // No box of its own: the doses of one part of the day share a surface.
    // Time first and large, then the medicine in bold, then big buttons.
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  time,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 2),
                Text(name, style: AppTheme.fieldValue.copyWith(fontWeight: FontWeight.w700)),
                if (amount != null && amount.isNotEmpty)
                  Text(amount, style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary)),
                const SizedBox(height: 6),
                StatusSwitcher(
                  child: KeyedSubtree(
                    key: ValueKey(state),
                    child: DoseStateLine(dose: dose, state: state, now: widget.now),
                  ),
                ),
              ],
            ),
          ),
          if (!marked || canUndo) const SizedBox(height: 12),
          // Taken / Skip and Undo swap with a short fade + slide.
          StatusSwitcher(
            child: Wrap(
            key: ValueKey((marked, canUndo)),
            spacing: 12,
            runSpacing: 8,
            children: [
              if (!marked) ...[
                Semantics(
                  button: true,
                  label: l.todayMarkTaken(name, time),
                  excludeSemantics: true,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(minimumSize: buttonSize),
                    onPressed: _busy ? null : () => _mark(DoseStatus.taken),
                    icon: const Icon(AppIcons.check),
                    label: Text(l.todayTakenButton),
                  ),
                ),
                Semantics(
                  button: true,
                  label: l.todayMarkSkipped(name, time),
                  excludeSemantics: true,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: buttonSize),
                    onPressed: _busy ? null : () => _mark(DoseStatus.skipped),
                    icon: const Icon(AppIcons.redo),
                    label: Text(l.todaySkipButton),
                  ),
                ),
              ],
              if (canUndo)
                Semantics(
                  button: true,
                  label: l.todayUndoDose(name, time),
                  excludeSemantics: true,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: buttonSize),
                    onPressed: _busy ? null : _undo,
                    icon: const Icon(AppIcons.undo),
                    label: Text(l.todayUndoButton),
                  ),
                ),
            ],
          ),
          ),
        ],
      ),
    );
  }
}

class _NextAppointmentCard extends StatelessWidget {
  const _NextAppointmentCard({required this.appointment, required this.now, this.personName});

  final Appointment appointment;
  final DateTime now;
  final String? personName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = appointment;
    final l = context.l10n;
    final isToday = dateOnly(a.date) == dateOnly(now);
    final rel = isToday ? null : relativeFutureDay(a.date, now: now, l10n: l);
    final long = formatLongDate(a.date, locale: l.localeName);
    final date = rel == null ? long : '$rel, $long';
    final time = normalizeClockTime(a.time);
    final doctor = a.doctor?.trim();
    final hospital = a.hospital?.trim();
    final sourceLines = appointmentSourceLines(a, l10n: l);
    return Card(
      elevation: 0,
      // Today: a primary outline so it stands out from other cards.
      shape: isToday
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.card),
              side: const BorderSide(color: AppColors.primary, width: 2),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isToday) ...[
                    _TodayBadge(label: l.relToday),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  Text(date, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    time == null
                        ? (isToday ? l.todayTodayTimeNotSet : l.todayTimeNotSet)
                        : isToday
                            ? '${l.relToday}, ${formatClockTime12(time, l10n: l)}'
                            : formatClockTime12(time, l10n: l),
                    style: time == null
                        ? theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary)
                        : theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  if (doctor != null && doctor.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(doctor, style: AppTheme.fieldValue),
                  ],
                  if (hospital != null && hospital.isNotEmpty)
                    Text(hospital, style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary)),
                  if (personName != null)
                    Text(l.todayForPerson(personName!),
                        style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                  for (final line in sourceLines)
                    Text(line, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(120, 56)),
                icon: const Icon(AppIcons.openInNew),
                label: Text(l.todayView),
                onPressed: () => openAppointment(context, a.id),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Today": a filled pill on today's appointment (text, not only colour).
class _TodayBadge extends StatelessWidget {
  const _TodayBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: const ShapeDecoration(color: AppColors.primary, shape: StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(AppIcons.event, size: 16, color: Colors.white),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// A section with nothing to show: one short line and one small text
/// action (48dp target) instead of a large empty card.
class _CompactEmpty extends StatelessWidget {
  const _CompactEmpty({required this.message, required this.action, required this.onAction});

  final String message;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
      // Message and action share a line when they fit; else the action wraps below.
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        children: [
          Text(message, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary)),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: onAction,
            child: Text(action),
          ),
        ],
      ),
    );
  }
}

/// First run: three friendly steps, each with its button.
class _GettingStarted extends StatelessWidget {
  const _GettingStarted({required this.scope, this.personId});

  final AppScope scope;
  final int? personId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final steps = <(IconData, String, String, String, VoidCallback)>[
      (
        AppIcons.description,
        l.todayAddReport,
        l.todayAddReportText,
        l.todayAddReport,
        () => startAddRecordFlow(context),
      ),
      if (scope.medicines != null)
        (
          AppIcons.alarmAdd,
          l.todaySetMedicineReminders,
          l.todaySetRemindersText,
          l.todaySetMedicineReminders,
          () => addMedicineByHand(context, personId: personId),
        ),
      if (scope.appointments != null)
        (
          AppIcons.event,
          l.todayAddAppointment,
          l.todayAddAppointmentText,
          l.todayAddAppointment,
          () => createManualAppointment(context, personId: personId),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.todayWelcome, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(l.todayThreeSteps, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 12),
          for (final (i, (icon, title, text, button, onPressed)) in steps.indexed)
            Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    MergeSemantics(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ExcludeSemantics(
                            child: CircleAvatar(
                              backgroundColor: AppColors.lightBlue,
                              foregroundColor: AppColors.primary,
                              child: Icon(icon),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(l.todayStep(i + 1, title),
                                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                                Text(text, style: theme.textTheme.bodyLarge),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                      onPressed: onPressed,
                      child: Text(button),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

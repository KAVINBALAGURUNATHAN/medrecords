import 'dart:async';
import 'dart:math' as math;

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
import '../../medicines/domain/dose_log.dart';
import '../../medicines/domain/dose_trends.dart';
import '../../medicines/domain/medication_plan.dart';
import '../../medicines/domain/reminder.dart';
import '../../medicines/presentation/dose_trend_widgets.dart';
import '../../medicines/presentation/dose_widgets.dart';
import '../../home/presentation/home_tabs.dart';
import '../../medicines/presentation/medicines_screen.dart';
import '../../medicines/presentation/medicines_tab.dart' show planInstructionsText;
import '../../medicines/presentation/missed_doses_screen.dart';
import '../../medicines/presentation/reminder_flows.dart';
import '../../medicines/presentation/reminder_form_screen.dart' show reminderKindIcon;
import '../../medicines/presentation/reminder_widgets.dart' show formatDueAt;
import '../../people/domain/person.dart';
import '../../people/presentation/active_person_widgets.dart' show ActivePersonState;
import '../../people/presentation/person_widgets.dart' show addPersonFlow;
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

/// The first screen (Home): a Family card to choose whose items to show,
/// today's medicine reminders (tap a dose for Taken / Skip / Undo), the
/// next appointment, then reminders due today, repeat tests due soon and
/// the last 7 days, for one family member or everyone.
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
    final loading = (scope.medicines != null && (_plans == null || _reminders == null)) ||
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
    final children = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
        child: Text(todayDateLine(now, locale: l.localeName), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
      ),
      // Whose items every section shows (the app-wide active person).
      if (people != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.sm, AppSpacing.screen, 0),
          child: FamilyCard(
            people: people,
            selected: _person,
            onSelected: (p) => _person = p,
            onAdd: () => _addMember(scope),
          ),
        ),
    ];
    // Every section shows only the selected person's items; empty ones show
    // a short line with an action instead of disappearing.
    final mine = plans.where((p) => _person.matchesPersonId(p.personId)).toList();
    // Today's doses first, then the next appointment, then reminders due
    // today, repeat tests due soon and the week.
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
    // Sections fade up once, staggered, when Today first appears.
    return StaggerScope(
      child: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
        children: [for (final (i, c) in children.indexed) StaggerItem(index: i, child: c)],
      ),
    );
  }

  /// "Add member": the usual add-family-member dialog; the new person is
  /// chosen at once (as in the person switcher).
  Future<void> _addMember(AppScope scope) async {
    final repository = scope.people;
    if (repository == null) return;
    final person = await addPersonFlow(context, repository);
    if (person != null && mounted) _person = PersonFilter.person(person.id);
  }

  /// "View all" medicine reminders: the Reminders tab (Medicines), or the
  /// Reminders screen pushed when Today is shown on its own.
  void _openMedicineReminders(BuildContext context) {
    final tabs = HomeTabs.maybeOf(context);
    if (tabs != null) {
      tabs.openReminders();
    } else {
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const MedicinesScreen()));
    }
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
    final body = <Widget>[];
    if (doses.isEmpty) {
      body.add(_CompactEmpty(
        message: l.todayNoMedicineReminders,
        action: l.todayManageReminders,
        onAction: () => addMedicineByHand(context, personId: _person.personId),
        padding: EdgeInsets.zero,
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
          body.add(Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.xs),
            child: Semantics(
              header: true,
              child: Text(name, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.primary)),
            ),
          ));
        }
        for (final (i, d) in list.indexed) {
          if (i > 0) body.add(const Divider(height: 1));
          body.add(TodayDoseRow(
            key: ValueKey('todayDose-${d.plan.id}-${d.scheduledAt.hour}-${d.scheduledAt.minute}'),
            dose: d,
            now: now,
          ));
        }
      }
    }
    // Plain count, no judgement.
    if (scope.doseLog != null) {
      final counts = DoseSchedule.countsOf(DoseSchedule.history(plans, entries, now, days: adherenceDays), now);
      if (!counts.isEmpty) {
        body.add(Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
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
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.lg, AppSpacing.screen, 0),
        child: DashboardCard(
          icon: AppIcons.medication,
          title: l.todayMedicinesToday,
          action: _ViewAllButton(
            key: const ValueKey('todayMedicinesViewAll'),
            semanticsLabel: l.todayViewAllMedicinesSemantics,
            onPressed: () => _openMedicineReminders(context),
          ),
          children: body,
        ),
      ),
    ];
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
    final l = context.l10n;
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.lg, AppSpacing.screen, 0),
        child: DashboardCard(
          icon: AppIcons.calendarToday,
          title: l.todayNextAppointment,
          // Also when nothing is upcoming, so past appointments stay reachable.
          action: _ViewAllButton(
            key: const ValueKey('todayAppointmentsViewAll'),
            semanticsLabel: l.todayViewAllAppointmentsSemantics,
            onPressed: () =>
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AppointmentsScreen())),
          ),
          children: [
            if (next == null)
              _CompactEmpty(
                message: l.todayNoUpcomingAppointments,
                action: l.todayAddAppointmentAction,
                onAction: () => createManualAppointment(context, personId: _person.personId),
                padding: EdgeInsets.zero,
              )
            else
              _NextAppointmentPanel(
                appointment: next,
                now: now,
                personName: _person.isAll && next.personId != null
                    ? people?.where((p) => p.id == next.personId).firstOrNull?.name
                    : null,
              ),
          ],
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
  const DoseCard({super.key, required this.dose, required this.now, this.onChanged});

  final PlannedDose dose;
  final DateTime now;

  /// Called once a change is saved (e.g. to close the sheet it is in).
  final VoidCallback? onChanged;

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
      widget.onChanged?.call();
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

/// A white dashboard card: a light-blue icon well, a title with an optional
/// compact "View all" action on the same row, level with the title's first
/// line, then [children]. The title wraps beside the action (never cut);
/// when it would need more than [_maxTitleLines] lines there, or a word
/// would not fit (large text, Tamil), it takes the full width and the
/// action moves under it, aligned to the end (never under the icon).
/// A thin outline instead of a heavy shadow.
class DashboardCard extends StatelessWidget {
  const DashboardCard({super.key, required this.icon, required this.title, this.action, required this.children});

  final IconData icon;
  final String title;
  final Widget? action;
  final List<Widget> children;

  /// Height of the header row: the action's 48dp touch target.
  static const _rowHeight = 48.0;

  /// Most lines the title may take beside the action.
  static const _maxTitleLines = 3;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final style = theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy);
    // Centre the title's first line on the 48dp row (and the action).
    final lineHeight = scaler.scale(style?.fontSize ?? 18) * (style?.height ?? 1.3);
    final titleTop = math.max(0.0, (_rowHeight - lineHeight) / 2);
    final heading = Padding(
      padding: EdgeInsets.only(top: titleTop),
      child: Semantics(header: true, child: Text(title, style: style)),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: (_rowHeight - _IconWell.size) / 2),
                  child: _IconWell(icon: icon),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: action == null
                      ? heading
                      : LayoutBuilder(builder: (context, constraints) {
                          final actionWidth = _ViewAllButton.estimatedWidth(context);
                          final titleWidth = constraints.maxWidth - actionWidth - AppSpacing.xs;
                          bool fits(String text, int maxLines) {
                            final painter = TextPainter(
                              text: TextSpan(text: text, style: style),
                              textDirection: Directionality.of(context),
                              textScaler: scaler,
                              maxLines: maxLines,
                            )..layout(maxWidth: math.max(0.0, titleWidth));
                            final ok = !painter.didExceedMaxLines && painter.width <= titleWidth;
                            painter.dispose();
                            return ok;
                          }

                          final besideAction = titleWidth > 0 &&
                              fits(title, _maxTitleLines) &&
                              // No word broken in the middle.
                              title.split(RegExp(r'\s+')).every((w) => w.isEmpty || fits(w, 1));
                          if (besideAction) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: heading),
                                const SizedBox(width: AppSpacing.xs),
                                action!,
                              ],
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              heading,
                              Align(alignment: AlignmentDirectional.centerEnd, child: action),
                            ],
                          );
                        }),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// A 40dp light-blue circle with a primary icon.
class _IconWell extends StatelessWidget {
  const _IconWell({required this.icon});

  final IconData icon;
  static const size = 40.0;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(color: AppColors.lightBlue, shape: BoxShape.circle),
        child: Icon(icon, color: AppColors.primary, size: size * 0.55),
      ),
    );
  }
}

/// "View all >": a small 48dp text button.
class _ViewAllButton extends StatelessWidget {
  const _ViewAllButton({super.key, required this.semanticsLabel, required this.onPressed});

  final String semanticsLabel;
  final VoidCallback onPressed;

  static const _padding = 8.0;
  static const _iconSize = 20.0;

  /// Width the button takes (label + chevron + padding, at least 48dp), so
  /// [DashboardCard] can tell whether its title fits beside it.
  static double estimatedWidth(BuildContext context) {
    final painter = TextPainter(
      text: TextSpan(text: context.l10n.todayViewAll, style: Theme.of(context).textTheme.labelLarge),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return math.max(48.0, width.ceilToDouble() + _iconSize + 2 * _padding + 1);
  }

  @override
  Widget build(BuildContext context) {
    return TextButton(
      style: TextButton.styleFrom(minimumSize: const Size(48, 48), padding: const EdgeInsets.symmetric(horizontal: _padding)),
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(context.l10n.todayViewAll, semanticsLabel: semanticsLabel)),
          const ExcludeSemantics(child: Icon(AppIcons.chevronRight, size: _iconSize)),
        ],
      ),
    );
  }
}

/// Soft background + strong foreground for a family member's avatar,
/// from the app palette, so each person keeps the same colour.
(Color, Color) personAvatarColors(int personId) => const [
      (AppColors.lightBlue, AppColors.primary),
      (AppColors.successSoft, AppColors.success),
      (AppColors.amberSoft, AppColors.amber),
      (AppColors.coralSoft, AppColors.coral),
    ][personId.abs() % 4];

/// "Family": whose items Today (and every tab) shows, as a row of chips
/// that scrolls sideways: Everyone, each family member (initial, name,
/// relation) and Unassigned, as in the person switcher. "Add member" opens
/// the add-family-member dialog.
class FamilyCard extends StatelessWidget {
  const FamilyCard({
    super.key = const ValueKey('todayFamily'),
    required this.people,
    required this.selected,
    required this.onSelected,
    required this.onAdd,
  });

  final List<Person> people;
  final PersonFilter selected;
  final ValueChanged<PersonFilter> onSelected;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    String? relationOf(Person p) => switch (p.relation?.trim()) {
          final r? when r.isNotEmpty && r.toLowerCase() != p.name.toLowerCase() => p.isMe ? l.relationMe : r,
          _ => null,
        };
    Widget chip(PersonFilter value, Widget avatar, String name, String? subtitle, String key) => Padding(
          padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
          child: _FamilyChip(
            key: ValueKey('familyChip-$key'),
            avatar: avatar,
            name: name,
            subtitle: subtitle,
            selected: value == selected,
            onTap: () => onSelected(value),
          ),
        );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                children: [
                  Semantics(
                    header: true,
                    child: Text(l.recFamilyTitle, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy)),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('todayAddMember'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: const StadiumBorder(),
                      side: const BorderSide(color: AppColors.border),
                      backgroundColor: AppColors.lightBlue,
                    ),
                    onPressed: onAdd,
                    icon: const Icon(AppIcons.personAdd, size: 20),
                    label: Text(l.todayAddMember, semanticsLabel: l.peopleAddTitle),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 2, AppSpacing.lg, AppSpacing.md),
              child: Text(l.todayFamilyHint, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  chip(PersonFilter.all, const _SymbolAvatar(AppIcons.groups), l.peopleEveryone, null, 'all'),
                  for (final p in people)
                    chip(PersonFilter.person(p.id), _InitialAvatar(person: p), p.name, relationOf(p), '${p.id}'),
                  chip(PersonFilter.unassigned, const _SymbolAvatar(AppIcons.help), l.peopleUnassigned, null, 'unassigned'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InitialAvatar extends StatelessWidget {
  const _InitialAvatar({required this.person});

  final Person person;

  @override
  Widget build(BuildContext context) {
    final trimmed = person.name.trim();
    final initial = trimmed.isEmpty ? '?' : String.fromCharCode(trimmed.runes.first).toUpperCase();
    final (soft, strong) = personAvatarColors(person.id);
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: soft, shape: BoxShape.circle),
      child: Text(
        initial,
        style: TextStyle(color: strong, fontWeight: FontWeight.w700, fontSize: 18, height: 1.1),
        textScaler: TextScaler.noScaling,
      ),
    );
  }
}

class _SymbolAvatar extends StatelessWidget {
  const _SymbolAvatar(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(color: AppColors.lightBlue, shape: BoxShape.circle),
      child: Icon(icon, color: AppColors.primary, size: 22),
    );
  }
}

/// One family member: avatar, name, relation; selected = blue outline,
/// light-blue fill and a check.
class _FamilyChip extends StatelessWidget {
  const _FamilyChip({
    super.key,
    required this.avatar,
    required this.name,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final Widget avatar;
  final String name;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    return Semantics(
      button: true,
      selected: selected,
      label: [name, ?subtitle, if (selected) l.peopleSelected].join(', '),
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.lightBlue : AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? AppColors.primary : AppColors.border, width: selected ? 2 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56, maxWidth: 220),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(child: avatar),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                          ),
                      ],
                    ),
                  ),
                  if (selected) ...[
                    const SizedBox(width: 6),
                    const Icon(AppIcons.checkCircle, color: AppColors.primary, size: 20, fill: 1),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One of today's doses: medicine and strength, amount and instructions,
/// the time and a status pill (Taken / Pending / Missed / Skipped).
/// Tapping it opens [showDoseActions] (Taken / Skip / Undo).
class TodayDoseRow extends StatelessWidget {
  const TodayDoseRow({super.key, required this.dose, required this.now});

  final PlannedDose dose;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final state = dose.stateAt(now);
    final name = readablePlanName(dose.plan);
    final time = formatTimeOf(context, dose.scheduledAt);
    final details = [
      if (dose.plan.dosage?.trim() case final d? when d.isNotEmpty) d,
      ?planInstructionsText(dose.plan.instructions, l),
    ].join(' • ');
    final pill = DoseStatusPill(state: state);
    final timeText = Text(
      time,
      style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy, fontFeatures: appNumberFeatures),
    );
    return Semantics(
      button: true,
      label: [name, if (details.isNotEmpty) details, time, doseStatusLabel(state, l)].join(', '),
      onTap: () => showDoseActions(context, dose: dose, now: now),
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showDoseActions(context, dose: dose, now: now),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: LayoutBuilder(builder: (context, constraints) {
              final texts = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy)),
                  if (details.isNotEmpty)
                    Text(details, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                ],
              );
              // Side by side when there is room; with large text the time
              // and the pill go under the name.
              final stacked = constraints.maxWidth < MediaQuery.textScalerOf(context).scale(240);
              if (stacked) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    texts,
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [timeText, pill],
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: texts),
                  const SizedBox(width: AppSpacing.md),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.45),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [timeText, const SizedBox(height: 4), pill],
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// "Taken", "Pending", "Missed", "Skipped" for a dose's status pill.
String doseStatusLabel(DoseState state, AppLocalizations l) => switch (state) {
      DoseState.taken => l.medDoseStatusTaken,
      DoseState.skipped => l.medDoseStatusSkipped,
      DoseState.missed => l.medDoseStatusMissed,
      DoseState.due => l.todayDosePending,
    };

/// A tinted pill with an icon and the status in words: Taken green,
/// Pending amber, Missed coral, Skipped grey.
class DoseStatusPill extends StatelessWidget {
  const DoseStatusPill({super.key, required this.state});

  final DoseState state;

  @override
  Widget build(BuildContext context) {
    final (soft, strong, icon) = switch (state) {
      DoseState.taken => (AppColors.successSoft, AppColors.success, AppIcons.checkCircle),
      DoseState.due => (AppColors.amberSoft, AppColors.amber, AppIcons.schedule),
      DoseState.missed => (AppColors.coralSoft, AppColors.coral, AppIcons.schedule),
      DoseState.skipped => (AppColors.hairline, AppColors.textSecondary, AppIcons.skipCircle),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: ShapeDecoration(color: soft, shape: const StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(child: Icon(icon, size: 16, color: strong, fill: state == DoseState.taken ? 1 : 0)),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              doseStatusLabel(state, context.l10n),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(color: strong, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// The dose's Taken / Skip / Undo actions ([DoseCard]) in a bottom sheet,
/// closed once the change is saved.
Future<void> showDoseActions(BuildContext context, {required PlannedDose dose, required DateTime now}) {
  return showModalBottomSheet<void>(
    sheetAnimationStyle: AppMotion.sheetStyle,
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        child: DoseCard(dose: dose, now: now, onChanged: () => Navigator.pop(sheetContext)),
      ),
    ),
  );
}

/// The next appointment in a light-blue panel: doctor, hospital, date and
/// time (when set), who it is for, where it came from, and View Details.
class _NextAppointmentPanel extends StatelessWidget {
  const _NextAppointmentPanel({required this.appointment, required this.now, this.personName});

  final Appointment appointment;
  final DateTime now;
  final String? personName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = appointment;
    final l = context.l10n;
    final isToday = dateOnly(a.date) == dateOnly(now);
    final date = DateFormat('EEE, d MMM y', l.localeName).format(a.date);
    final time = normalizeClockTime(a.time);
    final doctor = a.doctor?.trim();
    final hospital = a.hospital?.trim();
    final hasDoctor = doctor != null && doctor.isNotEmpty;
    final hasHospital = hospital != null && hospital.isNotEmpty;
    final secondary = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    Widget iconLine(IconData icon, String text, {TextStyle? style}) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(child: Icon(icon, size: 18, color: AppColors.primary)),
            const SizedBox(width: 6),
            Flexible(child: Text(text, style: style ?? theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600))),
          ],
        );
    return DecoratedBox(
      decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(AppRadius.inner)),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isToday) ...[
                    Align(alignment: AlignmentDirectional.centerStart, child: _TodayBadge(label: l.relToday)),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  // Doctor on the left, date and time on the right; the
                  // date moves under the doctor when both do not fit.
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.sm,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: const BoxDecoration(color: AppColors.card, shape: BoxShape.circle),
                            child: const ExcludeSemantics(child: Icon(AppIcons.medicalServices, color: AppColors.primary)),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  hasDoctor ? doctor : (hasHospital ? hospital : l.apptSingle),
                                  style: AppTheme.fieldValue.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
                                ),
                                if (hasDoctor && hasHospital) Text(hospital, style: secondary),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          iconLine(AppIcons.calendarToday, date),
                          if (time != null) ...[
                            const SizedBox(height: 4),
                            iconLine(AppIcons.schedule, formatClockTime12(time, l10n: l)),
                          ],
                        ],
                      ),
                    ],
                  ),
                  if (personName != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(l.todayForPerson(personName!), style: secondary),
                  ],
                  for (final line in appointmentSourceLines(a, l10n: l)) Text(line, style: secondary),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => openAppointment(context, a.id),
              child: Text(l.todayViewDetails),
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
  const _CompactEmpty({
    required this.message,
    required this.action,
    required this.onAction,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
  });

  final String message;
  final String action;
  final VoidCallback onAction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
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


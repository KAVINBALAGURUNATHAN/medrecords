import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/clock_time.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/states.dart';
import '../../appointments/domain/appointment.dart';
import '../../appointments/domain/appointment_repository.dart';
import '../../appointments/presentation/appointment_flows.dart';
import '../../documents/domain/medical_document.dart';
import '../../documents/presentation/add_record_flow.dart';
import '../../medicines/domain/dose_log.dart';
import '../../medicines/domain/dose_trends.dart';
import '../../medicines/domain/medication_plan.dart';
import '../../medicines/domain/reminder.dart';
import '../../medicines/presentation/dose_trend_widgets.dart';
import '../../medicines/presentation/dose_widgets.dart';
import '../../medicines/presentation/missed_doses_screen.dart';
import '../../medicines/presentation/reminder_flows.dart';
import '../../people/domain/person.dart';
import '../../people/presentation/person_widgets.dart';

const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// "Friday, 2 October 2026"
String todayDateLine(DateTime now) => '${_weekdays[now.weekday - 1]}, ${formatLongDate(now)}';

/// Days counted in the adherence line.
const adherenceDays = 7;

/// Repeat tests due within this many days are shown under "Due soon".
const dueSoonDays = 14;

/// The first screen: today's medicines with Taken / Skip, the next
/// appointment, repeat tests due soon and a plain count of the last 7
/// days, for one family member or everyone. New users see a 3-step guide.
class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key, this.initialPerson = PersonFilter.all});

  final PersonFilter initialPerson;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> with WidgetsBindingObserver {
  late PersonFilter _person = widget.initialPerson;
  final _subs = <StreamSubscription<Object?>>[];
  StreamSubscription<Object?>? _doseSub;
  Timer? _tick;
  DateTime? _doseDay;
  bool _subscribed = false;
  Object? _error;

  List<Person>? _people;
  List<MedicalDocument>? _documents;
  List<MedicationPlan>? _plans;
  List<Reminder>? _reminders;
  List<Appointment>? _appointments;
  List<DoseEntry>? _doses;

  @override
  void initState() {
    super.initState();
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
    listen(scope.documents.watchSummaries(), (v) => _documents = v, 'today_documents');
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
    final title = person == null ? 'Today' : 'Today — ${person.name}';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: _body(context, scope),
    );
  }

  Widget _body(BuildContext context, AppScope scope) {
    if (_error != null) return const ErrorState(message: 'Unable to load today’s plan.');
    final loading = _documents == null ||
        (scope.medicines != null && (_plans == null || _reminders == null)) ||
        (scope.appointments != null && _appointments == null) ||
        (scope.doseLog != null && _doses == null);
    if (loading) return const LoadingState();
    final people = scope.people == null ? null : (_people ?? const <Person>[]);
    if (people != null && _person.personId != null && _people != null && !people.any((p) => p.id == _person.personId)) {
      _person = PersonFilter.all;
    }
    final now = appNow();
    final plans = _plans ?? const <MedicationPlan>[];
    final appointments = _appointments ?? const <Appointment>[];
    final isNew = _documents!.isEmpty && plans.isEmpty && appointments.isEmpty;

    final children = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Text(todayDateLine(now), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
      ),
      if (people != null && people.isNotEmpty && !isNew)
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 4),
          child: PersonSwitcher(
            people: people,
            selected: _person,
            allLabel: 'Everyone',
            onSelected: (p) => setState(() => _person = p),
          ),
        ),
    ];
    if (isNew) {
      children.add(_GettingStarted(scope: scope, personId: _person.personId));
    } else {
      final mine = plans.where((p) => _person.matchesPersonId(p.personId)).toList();
      if (scope.medicines != null && scope.doseLog != null) {
        children.addAll(_weekSection(context, mine, people ?? const [], now));
      }
      if (scope.medicines != null) {
        children.addAll(_medicineSection(context, scope, mine, people ?? const [], now));
      }
      if (scope.appointments != null) children.addAll(_appointmentSection(context, appointments, people, now));
      if (scope.medicines != null) children.addAll(_dueSoonSection(context, now));
    }
    return ListView(padding: const EdgeInsets.only(bottom: 32), children: children);
  }

  List<Widget> _medicineSection(
    BuildContext context,
    AppScope scope,
    List<MedicationPlan> plans,
    List<Person> people,
    DateTime now,
  ) {
    final theme = Theme.of(context);
    final entries = _doses ?? const <DoseEntry>[];
    final doses = DoseSchedule.today(plans, entries, now);
    final out = <Widget>[
      const Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, 0), child: SectionHeader('Medicines today')),
    ];
    if (doses.isEmpty) {
      out.add(Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const EmptyNote(
              icon: Icons.medication_outlined,
              title: 'No medicine reminders today',
              message: 'Medicines with reminder times show here, with buttons to mark them taken.',
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.alarm_add_outlined),
              label: const Text('Set medicine reminders'),
              onPressed: () => addMedicineByHand(context, personId: _person.personId),
            ),
          ],
        ),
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
        if (rest.isNotEmpty) groups.add(('Not assigned to anyone', rest));
      } else {
        groups.add((null, doses));
      }
      for (final (name, list) in groups) {
        if (name != null) {
          out.add(Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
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
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Semantics(
              header: true,
              child: Text(part.label,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy)),
            ),
          ));
          // One surface per part of the day; doses divided by lines.
          out.add(Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            children: [
              const ExcludeSemantics(child: Icon(Icons.insights_outlined, color: AppColors.primary)),
              const SizedBox(width: 8),
              Expanded(child: Text(adherenceLine(counts, days: adherenceDays), style: theme.textTheme.bodyLarge)),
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
    final entries = _doses ?? const <DoseEntry>[];
    final groups = <(String?, PersonFilter, List<MedicationPlan>)>[];
    if (_person.isAll && people.isNotEmpty) {
      for (final p in people) {
        final list = plans.where((x) => x.personId == p.id).toList();
        if (list.any((x) => x.remindsOn(now))) groups.add((p.name, PersonFilter.person(p.id), list));
      }
      final rest = plans.where((x) => !people.any((p) => p.id == x.personId)).toList();
      if (rest.any((x) => x.remindsOn(now))) groups.add(('Not assigned', PersonFilter.unassigned, rest));
    } else {
      groups.add((null, _person, plans));
    }
    return [
      const Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, 0), child: SectionHeader('This week')),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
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
    return [
      const Padding(padding: EdgeInsets.fromLTRB(16, 24, 16, 0), child: SectionHeader('Next appointment')),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: next == null
            ? _NoAppointment(personId: _person.personId)
            : _NextAppointmentCard(
                appointment: next,
                now: now,
                personName: _person.isAll && next.personId != null
                    ? people?.where((p) => p.id == next.personId).firstOrNull?.name
                    : null,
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
    final theme = Theme.of(context);
    return [
      const Padding(padding: EdgeInsets.fromLTRB(16, 24, 16, 0), child: SectionHeader('Due soon')),
      if (due.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text('No repeat tests due in the next $dueSoonDays days.', style: theme.textTheme.bodyLarge),
        ),
      if (due.isNotEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Card(
            child: Column(
              children: [
                for (final (i, r) in due.indexed) ...[
                  if (i > 0) const Divider(indent: 16, endIndent: 16),
                  MergeSemantics(
                    child: ListTile(
                      title: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(_dueText(r.dueAt, today)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
    ];
  }

  static String _dueText(DateTime due, DateTime today) {
    final d = dateOnly(due);
    if (d.isBefore(today)) return 'Repeat test · was due on ${formatShortDate(d)}';
    final rel = relativeFutureDay(d, now: today);
    return 'Repeat test · due ${rel == null ? 'on ${formatShortDate(d)}' : '${rel.toLowerCase()} (${formatShortDate(d)})'}';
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
    final line = missedThisWeekLine(missed);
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
            label: name == null ? '$line. Open missed doses' : '$name: $line. Open missed doses',
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onOpen,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    const SizedBox(width: 4),
                    Icon(missed > 0 ? Icons.error_outline : Icons.check_circle_outline,
                        color: missed > 0 ? AppColors.errorStrong : AppColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(line, style: AppTheme.fieldValue.copyWith(fontSize: 17)),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.primary),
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
      'Unable to save. Please try again.',
    );
  }

  Future<void> _undo() async {
    final log = AppScope.of(context).doseLog;
    if (log == null) return;
    await _run(
      () => log.undo(planId: widget.dose.plan.id, scheduledAt: widget.dose.scheduledAt),
      'Unable to undo. Please try again.',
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
    // No box of its own: the doses of one part of the day share a surface.
    // Time first and large, then the medicine in bold, then big buttons.
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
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
                DoseStateLine(dose: dose, state: state, now: widget.now),
              ],
            ),
          ),
          if (!marked || canUndo) const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              if (!marked) ...[
                Semantics(
                  button: true,
                  label: 'Mark $name at $time as taken',
                  excludeSemantics: true,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(minimumSize: buttonSize),
                    onPressed: _busy ? null : () => _mark(DoseStatus.taken),
                    icon: const Icon(Icons.check),
                    label: const Text('Taken'),
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Mark $name at $time as skipped',
                  excludeSemantics: true,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: buttonSize),
                    onPressed: _busy ? null : () => _mark(DoseStatus.skipped),
                    icon: const Icon(Icons.redo),
                    label: const Text('Skip'),
                  ),
                ),
              ],
              if (canUndo)
                Semantics(
                  button: true,
                  label: 'Undo $name at $time',
                  excludeSemantics: true,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: buttonSize),
                    onPressed: _busy ? null : _undo,
                    icon: const Icon(Icons.undo),
                    label: const Text('Undo'),
                  ),
                ),
            ],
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
    final rel = relativeFutureDay(a.date, now: now);
    final date = rel == null ? formatLongDate(a.date) : '$rel, ${formatLongDate(a.date)}';
    final time = normalizeClockTime(a.time);
    final doctor = a.doctor?.trim();
    final hospital = a.hospital?.trim();
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(date, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    time == null ? 'Time not set' : formatClockTime12(time),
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
                    Text('For $personName',
                        style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(120, 56)),
                icon: const Icon(Icons.open_in_new),
                label: const Text('View'),
                onPressed: () => openAppointment(context, a.id),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoAppointment extends StatelessWidget {
  const _NoAppointment({this.personId});

  final int? personId;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('No upcoming appointments', style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(120, 56)),
              icon: const Icon(Icons.add),
              label: const Text('Add'),
              onPressed: () => createManualAppointment(context, personId: personId),
            ),
          ],
        ),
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
    final steps = <(IconData, String, String, String, VoidCallback)>[
      (
        Icons.description_outlined,
        'Add a report',
        'Take a photo of a prescription or lab report, or pick a PDF.',
        'Add a report',
        () => startAddRecordFlow(context),
      ),
      if (scope.medicines != null)
        (
          Icons.alarm_add_outlined,
          'Set medicine reminders',
          'Get a reminder at each time, and mark doses taken here.',
          'Set medicine reminders',
          () => addMedicineByHand(context, personId: personId),
        ),
      if (scope.appointments != null)
        (
          Icons.event_outlined,
          'Add an appointment',
          'Keep the next doctor visit in one place.',
          'Add an appointment',
          () => createManualAppointment(context, personId: personId),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Welcome! Let’s get started', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('Three simple steps. You can do them in any order.', style: theme.textTheme.bodyLarge),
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
                                Text('Step ${i + 1}: $title',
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

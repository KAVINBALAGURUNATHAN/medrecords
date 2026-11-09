import '../../../core/config/app_features.dart';
import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/widgets/states.dart';
import '../../documents/domain/medical_document.dart';
import '../../people/domain/person.dart';
import '../../people/presentation/active_person_widgets.dart';
import '../domain/dose_log.dart';
import '../domain/medication_plan.dart';
import '../domain/reminder.dart';
import 'medicines_tab.dart';
import 'reminder_flows.dart' show addMedicineByHand;
import 'reminders_tab.dart';
import '../../../l10n/l10n.dart';
import '../../../core/theme/app_theme.dart';

/// True when a plan / reminder owned by [personId] is shown for [filter].
bool personFilterMatches(PersonFilter filter, int? personId) {
  if (filter.isAll) return true;
  if (filter.isUnassigned) return personId == null;
  return personId == filter.personId;
}

/// The Reminders section (bottom tab): "Medicines" (current plans, doses
/// and recently prescribed: full medicine management) and "General"
/// (one-off reminders), per family member.
class MedicinesScreen extends StatefulWidget {
  const MedicinesScreen({super.key, this.initialPerson, this.initialTab = 0});

  /// Shown first instead of the app-wide active person (null: follow it).
  final PersonFilter? initialPerson;

  /// 0 = Medicines, 1 = General (one-off reminders).
  final int initialTab;

  @override
  State<MedicinesScreen> createState() => _MedicinesScreenState();
}

class _MedicinesScreenState extends State<MedicinesScreen> with ActivePersonState {
  /// Whose items are shown: the app-wide active person.
  PersonFilter get _person => activePerson;
  set _person(PersonFilter value) => selectPerson(value);

  @override
  void initState() {
    super.initState();
    overridePerson(widget.initialPerson);
  }
  Stream<List<MedicalDocument>>? _documents;

  /// Whose documents [_documents] loads (filtered in SQL; everyone's only
  /// in Everyone mode).
  PersonFilter? _documentsFor;
  Stream<List<Person>>? _people;

  Stream<List<MedicalDocument>> _documentsOf(PersonFilter person) {
    if (_documents == null || _documentsFor != person) {
      _documentsFor = person;
      // File-only records offer no medicines or prescriber to show here.
      _documents = AppFeatures.fileOnlyRecords
          ? Stream.value(const [])
          : AppScope.of(context).documents.watchSummaries(person: person);
    }
    return _documents!;
  }
  Stream<List<MedicationPlan>>? _plans;
  Stream<List<Reminder>>? _reminders;
  Stream<List<DoseEntry>>? _doses;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _people ??= scope.people?.watchAll();
    _plans ??= scope.medicines?.watchPlans();
    _reminders ??= scope.medicines?.watchReminders();
    if (_doses == null && scope.doseLog != null) {
      // The last 7 days, for the dot row under each medicine.
      final today = dateOnly(appNow());
      _doses = scope.doseLog!.watchBetween(
        DateTime(today.year, today.month, today.day - 6),
        DateTime(today.year, today.month, today.day + 1),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialTab,
      child: Builder(builder: _buildScaffold),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    final l = context.l10n;
    final tabs = DefaultTabController.of(context);
    return StreamBuilder<List<Person>>(
      stream: _people,
      builder: (context, titlePeopleSnap) => Scaffold(
        // "Reminders" with whose reminders on the same row.
        appBar: AppBar(
          titleSpacing: AppSpacing.lg,
          title: Row(
            children: [
              Expanded(child: Text(l.medRemindersTab, maxLines: 1, overflow: TextOverflow.ellipsis)),
              if (_people != null && titlePeopleSnap.hasData)
                Flexible(
                  flex: 2,
                  child: ActivePersonBar(
                    key: const ValueKey('remindersPersonChip'),
                    compact: true,
                    // The app bar leaves 16dp; the pill lines up with the
                    // other tabs' 20dp screen edge.
                    padding: const EdgeInsetsDirectional.only(end: AppSpacing.screen - AppSpacing.lg),
                    people: titlePeopleSnap.data!,
                    selected: _person,
                    onSelected: (p) => _person = p,
                  ),
                ),
            ],
          ),
        ),
        // "Add a medicine" on the Medicines tab only (the General tab has
        // its own add action).
        floatingActionButton: AnimatedBuilder(
          animation: tabs,
          builder: (context, _) => tabs.index == 0
              ? FloatingActionButton.extended(
                  key: const ValueKey('addMedicineFab'),
                  onPressed: () => addMedicineByHand(context, personId: _person.personId),
                  icon: const Icon(AppIcons.add),
                  label: Text(l.medAddMedicine),
                )
              : const SizedBox.shrink(),
        ),
        // One subscription to the family list (above); the body reuses it.
        body: _WithSnapshot<List<Person>>(
          snapshot: titlePeopleSnap,
          builder: (context, peopleSnap) => StreamBuilder<List<MedicalDocument>>(
            stream: _documentsOf(_person),
            builder: (context, docsSnap) => StreamBuilder<List<MedicationPlan>>(
              stream: _plans,
              builder: (context, plansSnap) => StreamBuilder<List<Reminder>>(
                stream: _reminders,
                builder: (context, remindersSnap) {
                  if (docsSnap.hasError || plansSnap.hasError || remindersSnap.hasError) {
                    return ErrorState(message: context.l10n.medLoadError);
                  }
                  final docs = docsSnap.data;
                  final plans = plansSnap.data;
                  final reminders = remindersSnap.data;
                  if (docs == null || plans == null || reminders == null) return const LoadingState();
                  final people = _people == null ? null : (peopleSnap.data ?? const <Person>[]);
                  if (people != null && peopleSnap.hasData && needsReconcile(people)) {
                    reconcilePeople(people);
                  }
                  return StreamBuilder<List<DoseEntry>>(
                    stream: _doses,
                    builder: (context, dosesSnap) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _SectionTabs(),
                        Expanded(
                          child: TabBarView(
                            children: [
                              MedicinesTab(
                                person: _person,
                                documents: docs,
                                plans: plans.where((p) => personFilterMatches(_person, p.personId)).toList(),
                                allPlans: plans,
                                doses: dosesSnap.data,
                                dosesFailed: dosesSnap.hasError,
                                people: people ?? const [],
                              ),
                              RemindersTab(
                                person: _person,
                                people: people ?? const [],
                                reminders: reminders.where((r) => personFilterMatches(_person, r.personId)).toList(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Medicines / General: a segmented control with the selected tab filled
/// in the app's blue, so which one is open is always clear.
class _SectionTabs extends StatelessWidget {
  const _SectionTabs();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, 0),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.lightBlue,
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: TabBar(
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          indicator: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(AppTheme.radius - 4),
          ),
          labelColor: Colors.white,
          unselectedLabelColor: AppColors.primary,
          labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          tabs: [
            Tab(height: 44, child: _TabLabel(icon: AppIcons.medication, text: l.medMedicinesTitle)),
            Tab(height: 44, child: _TabLabel(icon: AppIcons.alarm, text: l.medRemindersViewGeneral)),
          ],
        ),
      ),
    );
  }
}

class _TabLabel extends StatelessWidget {
  const _TabLabel({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 6),
          Flexible(child: Text(text, overflow: TextOverflow.ellipsis)),
        ],
      );
}

/// Hands an already-listened [snapshot] to [builder] (a stream can only be
/// listened to once; the title row and the body share the family list).
class _WithSnapshot<T> extends StatelessWidget {
  const _WithSnapshot({required this.snapshot, required this.builder});

  final AsyncSnapshot<T> snapshot;
  final Widget Function(BuildContext context, AsyncSnapshot<T> snapshot) builder;

  @override
  Widget build(BuildContext context) => builder(context, snapshot);
}

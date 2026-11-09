import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/widgets/states.dart';
import '../../documents/presentation/document_details_screen.dart';
import '../../medicines/domain/dose_log.dart';
import '../../medicines/domain/dose_trends.dart';
import '../../medicines/domain/medication_plan.dart';
import '../../medicines/presentation/dose_trend_widgets.dart';
import '../../medicines/presentation/dose_widgets.dart';
import '../../../core/widgets/buttons.dart';
import '../../medicines/presentation/medicines_screen.dart' show MedicinesScreen, personFilterMatches;
import '../../people/domain/person.dart';
import '../../people/presentation/active_person_widgets.dart';
import '../../../l10n/l10n.dart';

/// Weeks shown per medicine.
const medicineTrendWeeks = 8;

/// Trends → Medicines taken: each medicine with how many doses were taken
/// in each of the last 8 weeks (only weeks with doses due). Plain numbers.
/// Each shows its dose and instructions as saved, and opens the record it
/// was set up from. It is a past log: it never says a medicine is taken now.
class MedicinesTakenView extends StatefulWidget {
  const MedicinesTakenView({super.key});

  @override
  State<MedicinesTakenView> createState() => _MedicinesTakenViewState();
}

class _MedicinesTakenViewState extends State<MedicinesTakenView> with ActivePersonState {
  /// Whose items are shown: the app-wide active person.
  PersonFilter get _person => activePerson;
  set _person(PersonFilter value) => selectPerson(value);
  Stream<List<Person>>? _people;
  Stream<List<MedicationPlan>>? _plans;
  Stream<List<DoseEntry>>? _entries;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _people ??= scope.people?.watchAll();
    _plans ??= scope.medicines?.watchPlans();
    if (_entries == null) {
      final now = appNow();
      final today = dateOnly(now);
      _entries = scope.doseLog?.watchBetween(
        DoseTrends.firstWeekStart(now, weeks: medicineTrendWeeks),
        DateTime(today.year, today.month, today.day + 1),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Person>>(
      stream: _people,
      builder: (context, peopleSnap) => StreamBuilder<List<MedicationPlan>>(
        stream: _plans,
        builder: (context, plansSnap) => StreamBuilder<List<DoseEntry>>(
          stream: _entries,
          builder: (context, entriesSnap) {
            if (plansSnap.hasError || entriesSnap.hasError) {
              return ErrorState(message: context.l10n.trendsDoseHistoryLoadError);
            }
            final plans = plansSnap.data;
            final entries = entriesSnap.data;
            if (plans == null || entries == null || (_people != null && !peopleSnap.hasData)) {
              return const LoadingState();
            }
            final people = _people == null ? null : peopleSnap.data!;
            if (people != null && needsReconcile(people)) {
              reconcilePeople(people);
            }
            final now = appNow();
            final rows = [
              for (final p in plans)
                if (personFilterMatches(_person, p.personId) && !p.asNeeded)
                  if (DoseTrends.weeks([p], entries, now, weeks: medicineTrendWeeks) case final w when w.isNotEmpty)
                    (p, w),
            ];
            // Reminders already set up whose first dose isn't due yet (or
            // only-when-needed ones, which have no doses to count): say so,
            // and point to where the reminders are.
            final hasReminders = plans.any((p) => p.active && personFilterMatches(_person, p.personId));
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (people != null && people.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 8),
                    child: ActivePersonBar(people: people, selected: _person, onSelected: (p) => _person = p),
                  ),
                Expanded(
                  child: rows.isEmpty
                      ? EmptyState(
                          key: ValueKey(hasReminders ? 'trendsNoDosesYet' : 'trendsNoDoses'),
                          icon: AppIcons.medication,
                          title: hasReminders ? context.l10n.trendsNoDosesDueTitle : context.l10n.trendsNoDosesTitle,
                          message: hasReminders ? context.l10n.trendsNoDosesDueMessage : context.l10n.trendsNoDosesMessage,
                          action: hasReminders
                              ? SecondaryButton(
                                  key: const ValueKey('trendsSeeReminders'),
                                  label: context.l10n.trendsSeeReminders,
                                  icon: AppIcons.alarm,
                                  onPressed: () => Navigator.of(context)
                                      .push(MaterialPageRoute<void>(builder: (_) => const MedicinesScreen())),
                                )
                              : null,
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, AppSpacing.xxl),
                          children: [
                            for (final (plan, weeks) in rows)
                              Card(
                                margin: const EdgeInsets.only(bottom: AppSpacing.lg),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Semantics(
                                        header: true,
                                        child: Text(readablePlanName(plan), style: AppTheme.fieldValue),
                                      ),
                                      if (plan.dosage?.trim() case final d? when d.isNotEmpty)
                                        Text(d, style: Theme.of(context).textTheme.bodyLarge),
                                      // As written, not reworded.
                                      if (plan.instructions?.trim() case final i? when i.isNotEmpty)
                                        Text(
                                          context.l10n.trendsMedicineInstructions(i),
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                                        ),
                                      if (plan.documentId case final id?)
                                        Align(
                                          alignment: AlignmentDirectional.centerStart,
                                          child: TextButton.icon(
                                            key: ValueKey('medicineSource-${plan.id}'),
                                            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                                            icon: const Icon(AppIcons.description),
                                            label: Text(context.l10n.apptOpenRecord),
                                            onPressed: () => openOwnedDocument(context, id, PersonFilter.ofOwner(plan.personId)),
                                          ),
                                        ),
                                      const SizedBox(height: 4),
                                      Text(context.l10n.trendsDosesEachWeek, style: AppTheme.fieldLabel),
                                      WeeklyTakenList(weeks: weeks),
                                    ],
                                  ),
                                ),
                              ),
                            Text(
                              context.l10n.trendsWeeksFootnote(DoseSchedule.graceWindow.inHours),
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                            ),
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

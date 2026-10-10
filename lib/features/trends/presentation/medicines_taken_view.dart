import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/widgets/states.dart';
import '../../medicines/domain/dose_log.dart';
import '../../medicines/domain/dose_trends.dart';
import '../../medicines/domain/medication_plan.dart';
import '../../medicines/presentation/dose_trend_widgets.dart';
import '../../medicines/presentation/dose_widgets.dart';
import '../../medicines/presentation/medicines_screen.dart' show personFilterMatches;
import '../../people/domain/person.dart';
import '../../people/presentation/person_widgets.dart';

/// Weeks shown per medicine.
const medicineTrendWeeks = 8;

/// Trends → Medicines taken: each medicine with how many doses were taken
/// in each of the last 8 weeks (only weeks with doses due). Plain numbers.
class MedicinesTakenView extends StatefulWidget {
  const MedicinesTakenView({super.key});

  @override
  State<MedicinesTakenView> createState() => _MedicinesTakenViewState();
}

class _MedicinesTakenViewState extends State<MedicinesTakenView> {
  PersonFilter _person = PersonFilter.all;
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
              return const ErrorState(message: 'Unable to load the dose history.');
            }
            final plans = plansSnap.data;
            final entries = entriesSnap.data;
            if (plans == null || entries == null || (_people != null && !peopleSnap.hasData)) {
              return const LoadingState();
            }
            final people = _people == null ? null : peopleSnap.data!;
            if (people != null && _person.personId != null && !people.any((p) => p.id == _person.personId)) {
              _person = PersonFilter.all;
            }
            final now = appNow();
            final rows = [
              for (final p in plans)
                if (personFilterMatches(_person, p.personId) && !p.asNeeded)
                  if (DoseTrends.weeks([p], entries, now, weeks: medicineTrendWeeks) case final w when w.isNotEmpty)
                    (p, w),
            ];
            final names = {for (final p in people ?? const <Person>[]) p.id: p.name};
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (people != null && people.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 8),
                    child: PersonSwitcher(
                      people: people,
                      selected: _person,
                      allLabel: 'Everyone',
                      onSelected: (f) => setState(() => _person = f),
                    ),
                  ),
                Expanded(
                  child: rows.isEmpty
                      ? const EmptyState(
                          icon: Icons.medication_outlined,
                          title: 'No doses to show yet',
                          message: 'Each medicine with reminder times shows here, '
                              'with how many doses were taken each week.',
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
                                      if (_person.isAll && names[plan.personId] != null)
                                        Text('For ${names[plan.personId]}', style: AppTheme.fieldLabel),
                                      const SizedBox(height: 4),
                                      const Text('Doses taken each week (Monday to Sunday)', style: AppTheme.fieldLabel),
                                      WeeklyTakenList(weeks: weeks),
                                    ],
                                  ),
                                ),
                              ),
                            Text(
                              'Weeks with no doses due are left out. A dose not marked within '
                              '${DoseSchedule.graceWindow.inHours} hours of its time counts as missed.',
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

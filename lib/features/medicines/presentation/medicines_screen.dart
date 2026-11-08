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
import 'findings_review.dart';
import 'medicines_tab.dart';
import 'reminders_tab.dart';
import '../../../l10n/l10n.dart';
import '../../../core/theme/app_icons.dart';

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
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.l10n.medRemindersTab),
          bottom: TabBar(
            tabs: [
              Tab(icon: const Icon(AppIcons.medication), text: context.l10n.medMedicinesTitle, iconMargin: const EdgeInsets.only(bottom: 2)),
              Tab(icon: const Icon(AppIcons.alarm), text: context.l10n.medRemindersViewGeneral, iconMargin: const EdgeInsets.only(bottom: 2)),
            ],
          ),
        ),
        body: StreamBuilder<List<Person>>(
          stream: _people,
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
                        if (people != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: ActivePersonBar(people: people, selected: _person, onSelected: (p) => _person = p),
                          ),
                        // What the reading found in documents, to check
                        // before anything is set up (never automatic).
                        FindingsReviewBanner(person: _person),
                        Expanded(
                          child: TabBarView(
                            children: [
                              MedicinesTab(
                                person: _person,
                                documents: docs,
                                plans: plans.where((p) => personFilterMatches(_person, p.personId)).toList(),
                                allPlans: plans,
                                doses: dosesSnap.data,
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

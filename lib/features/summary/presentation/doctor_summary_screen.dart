import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/medical_disclaimer.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/states.dart';
import '../../documents/domain/medical_document.dart';
import '../../documents/presentation/widgets/lab_results_table.dart';
import '../../medicines/domain/dose_log.dart';
import '../../medicines/domain/dose_trends.dart';
import '../../medicines/domain/medication_plan.dart';
import '../../people/domain/person.dart';
import '../../trends/domain/lab_values.dart';
import '../data/doctor_summary_pdf.dart';
import '../data/doctor_summary_pdf_fonts.dart';
import '../data/summary_sharer.dart';
import '../domain/doctor_summary.dart';
import '../domain/summary_text.dart';

/// Asks whose summary to make. [initial] is marked when it is a single
/// person or Unassigned. Resolves to null when dismissed.
Future<PersonFilter?> showSummaryPersonPicker(
  BuildContext context, {
  required List<Person> people,
  required PersonFilter initial,
}) {
  return showModalBottomSheet<PersonFilter>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      Widget option(PersonFilter value, String label, IconData icon) {
        final selected = value == initial;
        return ListTile(
          minTileHeight: 56,
          leading: Icon(icon, color: AppColors.primary),
          title: Text(label),
          selected: selected,
          trailing: selected
              ? const Icon(Icons.check, color: AppColors.primary, semanticLabel: 'Selected')
              : null,
          onTap: () => Navigator.pop(sheetContext, value),
        );
      }

      return SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Semantics(
                header: true,
                child: Text('Who is this summary for?', style: theme.textTheme.titleLarge),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                'You will see a preview before anything is shared.',
                style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              ),
            ),
            for (final p in people)
              option(PersonFilter.person(p.id), p.displayName, Icons.person_outline),
            option(PersonFilter.unassigned, 'Unassigned records', Icons.help_outline),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: SecondaryButton(label: 'Cancel', onPressed: () => Navigator.pop(sheetContext)),
            ),
          ],
        ),
      );
    },
  );
}

/// Preview of the "Share with doctor" summary for one person, mirroring the
/// PDF sections, with a button that shares the PDF through the OS share
/// sheet. Nothing is uploaded by the app.
class DoctorSummaryScreen extends StatefulWidget {
  const DoctorSummaryScreen({
    super.key,
    required this.subject,
    this.sharer = const OsSummarySharer(),
    this.clock = appNow,
  });

  /// One person or Unassigned (All only when there are no family members).
  final PersonFilter subject;
  final SummarySharer sharer;
  final DateTime Function() clock;

  @override
  State<DoctorSummaryScreen> createState() => _DoctorSummaryScreenState();
}

class _DoctorSummaryScreenState extends State<DoctorSummaryScreen> {
  Stream<List<MedicalDocument>>? _documents;
  Stream<List<Person>>? _people;
  Stream<List<MedicationPlan>>? _plans;
  Stream<List<DoseEntry>>? _doses;
  bool _sharing = false;
  final _shareButtonKey = GlobalKey();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _documents ??= scope.documents.watchSummaries();
    _people ??= scope.people?.watchAll();
    // Doses marked in the last 30 days (only when the dose log exists).
    if (scope.doseLog != null && scope.medicines != null && _doses == null) {
      final today = dateOnly(widget.clock());
      _plans = scope.medicines!.watchPlans();
      _doses = scope.doseLog!.watchBetween(
        DateTime(today.year, today.month, today.day - (DoctorSummary.doseWindowDays - 1)),
        DateTime(today.year, today.month, today.day + 1),
      );
    }
  }

  (DoseCounts?, List<SummaryMissedDoses>) _doseCounts(List<MedicationPlan>? plans, List<DoseEntry>? entries) {
    if (plans == null || entries == null) return (null, const []);
    final now = widget.clock();
    final mine = plans.where((p) => widget.subject.matchesPersonId(p.personId)).toList();
    final counts = DoseSchedule.countsOf(
      DoseSchedule.history(mine, entries, now, days: DoctorSummary.doseWindowDays),
      now,
    );
    final missed = [
      for (final row in DoseTrends.perPlan(mine, entries, now, days: DoctorSummary.doseWindowDays))
        if (row.counts.missed > 0)
          SummaryMissedDoses(name: row.plan.medicineName, missed: row.counts.missed, total: row.counts.total),
    ];
    return (counts, missed);
  }

  Future<void> _share(DoctorSummary summary) async {
    final messenger = ScaffoldMessenger.of(context);
    final box = _shareButtonKey.currentContext?.findRenderObject() as RenderBox?;
    final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    setState(() => _sharing = true);
    try {
      final bytes = await buildDoctorSummaryPdf(summary, fonts: await SummaryPdfFonts.loadBundled());
      final d = summary.generatedAt;
      String two(int n) => n.toString().padLeft(2, '0');
      await widget.sharer.share(
        bytes,
        fileName: 'Health-summary-${d.year}-${two(d.month)}-${two(d.day)}.pdf',
        origin: origin,
      );
      AppLogger.event('summary_shared');
    } catch (e) {
      AppLogger.error('summary_share', e);
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not create the PDF. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<MedicationPlan>>(
      stream: _plans,
      builder: (context, plansSnap) => StreamBuilder<List<DoseEntry>>(
        stream: _doses,
        builder: (context, dosesSnap) {
          final (counts, missed) = _doseCounts(plansSnap.data, dosesSnap.data);
          return _build(context, counts, missed);
        },
      ),
    );
  }

  Widget _build(BuildContext context, DoseCounts? doses, List<SummaryMissedDoses> missedDoses) {
    return StreamBuilder<List<Person>>(
      stream: _people,
      builder: (context, peopleSnap) {
        final people = peopleSnap.data;
        return StreamBuilder<List<MedicalDocument>>(
          stream: _documents,
          builder: (context, snapshot) {
            Widget body;
            DoctorSummary? summary;
            if (snapshot.hasError) {
              AppLogger.error('summary_load', snapshot.error!);
              body = const ErrorState(message: 'Unable to load your records.');
            } else if (snapshot.data == null || (_people != null && people == null)) {
              body = const LoadingState();
            } else {
              final person = widget.subject.personId == null
                  ? null
                  : people?.where((p) => p.id == widget.subject.personId).firstOrNull;
              summary = DoctorSummary.build(
                documents: snapshot.data!,
                subject: widget.subject,
                person: person,
                now: widget.clock(),
                doses: doses,
                missedDoses: missedDoses,
              );
              body = summary.isEmpty
                  ? EmptyState(
                      icon: Icons.description_outlined,
                      title: 'No records for ${summary.name}',
                      message: 'Add a record or assign existing records to '
                          '${summary.name} to make a summary.',
                    )
                  : _SummaryPreview(summary: summary, canShare: widget.sharer.canShare);
            }
            final ready = summary != null && !summary.isEmpty;
            return Scaffold(
              appBar: AppBar(title: const Text('Share with doctor')),
              body: body,
              bottomNavigationBar: ready && widget.sharer.canShare
                  ? SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        child: PrimaryButton(
                          key: _shareButtonKey,
                          label: 'Share PDF',
                          icon: Icons.ios_share,
                          loading: _sharing,
                          loadingLabel: 'Preparing PDF…',
                          onPressed: () => _share(summary!),
                        ),
                      ),
                    )
                  : null,
            );
          },
        );
      },
    );
  }
}

class _SummaryPreview extends StatelessWidget {
  const _SummaryPreview({required this.summary, required this.canShare});

  final DoctorSummary summary;
  final bool canShare;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = summary;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        _InfoBox(
          children: [
            Text(
              'The PDF will include:',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
            ),
            const SizedBox(height: 4),
            for (final item in includedItems(s))
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ExcludeSemantics(child: Text('•  ')),
                    Expanded(child: Text(item, style: theme.textTheme.bodyMedium)),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            Text('The original files are not attached.', style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            Text(
              canShare
                  ? 'Nothing is uploaded. Share PDF opens your phone’s share menu, and you choose '
                      'who receives it.'
                  : 'Sharing is not available on this device. This preview shows what the '
                      'summary contains.',
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Semantics(
          header: true,
          child: Text(
            s.title,
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 4),
        Text(generatedLine(s), style: muted),
        const SizedBox(height: 4),
        Text(summaryIntro, style: muted),
        const SizedBox(height: 20),

        const SectionHeader('Patient'),
        _SummaryCard(children: [
          _Field('Name', s.name),
          if (s.relation != null) _Field('Relation', s.relation!),
          _Field('Age', s.age == null ? 'Not written in the documents' : writtenValueText(s.age!)),
          _Field('Gender', s.sex == null ? 'Not written in the documents' : writtenValueText(s.sex!)),
          _Field('Records dated', recordsRangeText(s) ?? 'No dated documents'),
        ]),
        const SizedBox(height: 20),

        const SectionHeader('Recent test results'),
        if (s.labTests.isEmpty)
          const _SummaryCard(children: [_None('No test results in dated reports.')])
        else ...[
          for (final t in s.labTests) ...[_LabTestCard(test: t), const SizedBox(height: 8)],
          Text(
            'Flag: High / Low only where the value and the printed range are plain numbers. '
            'Ranges are from the latest report; they can differ between labs.',
            style: muted,
          ),
        ],
        if (s.undatedLabReports > 0) ...[
          const SizedBox(height: 4),
          Text(undatedLabNote(s.undatedLabReports), style: muted),
        ],
        const SizedBox(height: 20),

        const SectionHeader('Medicines prescribed recently'),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            'From prescriptions dated in the last ${DoctorSummary.medicineWindowDays} days. '
            'This does not show whether they are still being taken.',
            style: muted,
          ),
        ),
        if (s.medicines.isEmpty)
          const _SummaryCard(children: [
            _None('No medicines on prescriptions from the last '
                '${DoctorSummary.medicineWindowDays} days.'),
          ])
        else
          _SummaryCard(children: [
            for (final (i, m) in s.medicines.indexed) ...[
              if (i > 0) const Divider(height: 20),
              MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.name,
                        style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                    if (medicineDetails(m).isNotEmpty)
                      Text(medicineDetails(m), style: theme.textTheme.bodyMedium),
                    Text(prescribedLine(m), style: muted),
                  ],
                ),
              ),
            ],
          ]),
        if (s.undatedPrescriptions > 0) ...[
          const SizedBox(height: 4),
          Text(undatedPrescriptionNote(s.undatedPrescriptions), style: muted),
        ],
        if (s.doses case final d?) ...[
          const SizedBox(height: 8),
          Text(summaryDoseLine(d, days: DoctorSummary.doseWindowDays),
              style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
          if (s.missedDoses.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(summaryMissedHeading, style: AppTheme.fieldLabel),
            for (final m in s.missedDoses)
              Text(summaryMissedLine(m.name, m.missed, m.total), style: theme.textTheme.bodyLarge),
          ],
          Text(doseSourceNote, style: muted),
        ],
        const SizedBox(height: 20),

        const SectionHeader('Diagnoses written in documents'),
        _SummaryCard(children: [
          if (s.diagnoses.isEmpty) const _None('No diagnosis is written in the saved documents.'),
          for (final (i, d) in s.diagnoses.indexed) ...[
            if (i > 0) const Divider(height: 20),
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.text, style: theme.textTheme.bodyLarge),
                  Text('${summaryDate(d.date)} · ${d.source}', style: muted),
                ],
              ),
            ),
          ],
        ]),
        const SizedBox(height: 20),

        const SectionHeader('Documents included'),
        _SummaryCard(children: [
          for (final (i, d) in s.documents.indexed) ...[
            if (i > 0) const Divider(height: 20),
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.title,
                      style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                  Text('${summaryDate(d.date)} · ${documentSourceText(d)}', style: muted),
                ],
              ),
            ),
          ],
        ]),
        const SizedBox(height: 20),
        Text(
          summaryDisclaimer,
          style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        const MedicalDisclaimer(),
      ],
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ExcludeSemantics(child: Icon(Icons.lock_outline, color: AppColors.primary)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: theme.textTheme.labelLarge?.copyWith(color: AppColors.textSecondary)),
            Text(value, style: theme.textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}

class _None extends StatelessWidget {
  const _None(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: Theme.of(context)
            .textTheme
            .bodyLarge
            ?.copyWith(color: AppColors.textSecondary),
      );
}

class _LabTestCard extends StatelessWidget {
  const _LabTestCard({required this.test});

  final SummaryLabTest test;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final position = test.latest.position;
    return _SummaryCard(children: [
      MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(test.name,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(test.latestWithUnit,
                    style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                Text(formatShortDate(test.latest.date), style: theme.textTheme.bodyMedium),
                if (position != null && position != RangePosition.within) RangeBadge(position),
              ],
            ),
            if (test.latest.referenceRange != null)
              Text('Range: ${test.latest.referenceRange}', style: muted),
            if (test.previous.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('Previous: ${previousValuesText(test)}', style: muted),
            ],
          ],
        ),
      ),
    ]);
  }
}

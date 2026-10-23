import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/metadata_row.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../l10n/l10n.dart';
import '../../../records/presentation/record_labels.dart' show diagnosisStageLabel;
import '../../domain/medical_details.dart';
import '../../domain/medical_document.dart';
import '../details_display.dart';
import 'expandable_text.dart';

/// "Clinical summary" of a discharge summary (v19), in reading order:
/// ward and admission / discharge dates, brief history, presenting
/// complaints, past history, diagnoses, procedures, examination and vital
/// signs, investigations (ECG, ECHO and any other kind), course in hospital
/// and condition at discharge. Patient, hospital and doctor are in the
/// screen header; lab results, medicines at discharge and the follow-up
/// come after this section. Empty parts are not shown; stored text is
/// shown in full (long text behind "Show more").
class DischargeSummarySection extends StatelessWidget {
  const DischargeSummarySection({super.key, required this.document, required this.details});

  final MedicalDocument document;
  final DischargeSummaryDetails details;

  static bool _has(String? s) => s != null && s.trim().isNotEmpty;

  /// Kinds shown as their own parts; every other kind (ECG, ECHO, other
  /// investigations and any added later) is an investigation card.
  static const _notInvestigations = {
    DischargeItemKind.diagnosis,
    DischargeItemKind.procedure,
    DischargeItemKind.followUpInstruction,
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = details;
    final top = [
      if (_has(d.ward)) MetadataRow(label: l.dsWard, value: d.ward),
      if (d.admissionDate != null) MetadataRow(label: l.dsAdmissionDate, value: formatLongDate(d.admissionDate!)),
      if (d.dischargeDate != null) MetadataRow(label: l.dsDischargeDate, value: formatLongDate(d.dischargeDate!)),
    ];
    final diagnoses = d.of(DischargeItemKind.diagnosis);
    final procedures = d.of(DischargeItemKind.procedure);
    final investigations = [
      for (final i in d.items)
        if (!_notInvestigations.contains(i.kind) && i.text.trim().isNotEmpty) i,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (top.isNotEmpty) _Part(title: l.dsClinicalSummary, children: top),
        if (_has(d.briefHistory)) _Part(title: l.dsBriefHistory, children: [_Long(d.briefHistory!)]),
        if (_has(d.presentingComplaints))
          _Part(title: l.dsPresentingComplaints, children: [_Long(d.presentingComplaints!)]),
        if (_has(d.pastHistory)) _Part(title: l.dsPastHistory, children: [_Long(d.pastHistory!)]),
        if (diagnoses.isNotEmpty) _Part(title: l.dsDiagnoses, children: [for (final i in diagnoses) _Item(i)]),
        if (procedures.isNotEmpty)
          _Part(title: l.dsProcedures, children: _spaced([for (final i in procedures) ItemCard(item: i)])),
        if (_has(d.examination)) _Part(title: l.dsExamination, children: [ExaminationView(text: d.examination!)]),
        if (_has(d.vitals)) _Part(title: l.dsVitals, children: [VitalsView(text: d.vitals!)]),
        if (investigations.isNotEmpty)
          _Part(title: l.detInvestigations, children: _spaced([for (final i in investigations) ItemCard(item: i)])),
        if (_has(d.hospitalCourse)) _Part(title: l.dsHospitalCourse, children: [_Long(d.hospitalCourse!)]),
        if (_has(d.dischargeCondition)) _Part(title: l.dsDischargeCondition, children: [_Long(d.dischargeCondition!)]),
      ],
    );
  }
}

List<Widget> _spaced(List<Widget> cards) => [
      for (final (i, c) in cards.indexed) ...[if (i > 0) const SizedBox(height: AppSpacing.md), c],
    ];

class _Part extends StatelessWidget {
  const _Part({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xxl),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [SectionHeader(title), ...children]),
      );
}

/// Long text: a preview with "Show more".
class _Long extends StatelessWidget {
  const _Long(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: ExpandableText(text),
      );
}

/// The one card level inside a part: a soft tinted box, no outline.
class _Box extends StatelessWidget {
  const _Box({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        child: child,
      );
}

/// One diagnosis: as written, then its kind / date and findings.
class _Item extends StatelessWidget {
  const _Item(this.item);

  final DischargeItem item;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final meta = [
      if (item.stage case final s?) diagnosisStageLabel(s, l),
      if (item.date case final d?) formatLongDate(d),
    ].join(' · ');
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.text, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
            if (meta.isNotEmpty) Text(meta, style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary)),
            if (item.detail case final d? when d.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(d, style: theme.textTheme.bodyLarge),
            ],
          ],
        ),
      ),
    );
  }
}

/// A procedure or an investigation as a card: its kind (ECG / ECHO, when
/// the name does not already say so), name, date and findings.
class ItemCard extends StatelessWidget {
  const ItemCard({super.key, required this.item});

  final DischargeItem item;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final kind = switch (item.kind) {
      DischargeItemKind.ecg => l.detKindEcg,
      DischargeItemKind.echo => l.detKindEcho,
      _ => null,
    };
    final showKind = kind != null && !item.text.trim().toLowerCase().startsWith(kind.toLowerCase());
    final date = item.date;
    final detail = item.detail?.trim();
    return Semantics(
      container: true,
      child: _Box(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showKind)
              Text(kind, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600)),
            Text(item.text, style: theme.textTheme.titleMedium?.copyWith(color: AppColors.navy)),
            if (date != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(formatLongDate(date), style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
            ],
            if (detail != null && detail.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              ExpandableText(detail),
            ],
          ],
        ),
      ),
    );
  }
}

/// Examination text: general findings as a paragraph, then findings by
/// system (CVS, RS, CNS, P/A) as labelled rows when the text is written
/// that way ([parseExamination]); otherwise the text as written.
class ExaminationView extends StatelessWidget {
  const ExaminationView({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final layout = parseExamination(text);
    String label(ExamSystem s) => switch (s) {
          ExamSystem.cvs => l.detExamCvs,
          ExamSystem.rs => l.detExamRs,
          ExamSystem.cns => l.detExamCns,
          ExamSystem.abdomen => l.detExamAbdomen,
        };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (layout.general case final g?) _Long(g),
        if (layout.systems.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          _Box(
            child: Column(
              key: const ValueKey('exam-systems'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, f) in layout.systems.indexed) ...[
                  if (i > 0) const Divider(height: AppSpacing.lg, color: AppColors.hairline),
                  MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label(f.system), style: AppTheme.fieldLabel),
                        const SizedBox(height: AppSpacing.xs),
                        Text(f.finding, style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.text)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Vital signs as small tiles (two or three a row), each with its reading
/// as written ([parseVitals]); text that is not a reading follows below.
/// When nothing can be read, the text as written.
class VitalsView extends StatelessWidget {
  const VitalsView({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final layout = parseVitals(text);
    if (layout.readings.isEmpty) return _Long(text.trim());
    String label(VitalKind k) => switch (k) {
          VitalKind.pulse => l.detVitalPulse,
          VitalKind.bloodPressure => l.detVitalBp,
          VitalKind.temperature => l.detVitalTemp,
          VitalKind.respiratoryRate => l.detVitalRr,
          VitalKind.spo2 => l.detVitalSpo2,
          VitalKind.weight => l.detVitalWeight,
          VitalKind.height => l.detVitalHeight,
        };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = AppSpacing.sm;
            final columns = constraints.maxWidth >= 520 ? 3 : 2;
            final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final r in layout.readings)
                  Semantics(
                    label: l.detVitalSemantics(label(r.kind), r.value),
                    excludeSemantics: true,
                    child: SizedBox(
                      key: ValueKey('vital-${r.kind.name}'),
                      width: width,
                      child: _Box(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(label(r.kind), style: AppTheme.fieldLabel),
                            const SizedBox(height: AppSpacing.xs),
                            Text(r.value, style: AppTheme.fieldValue),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        if (layout.remainder case final rest?) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(rest, style: theme.textTheme.bodyLarge),
        ],
      ],
    );
  }
}

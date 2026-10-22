import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/metadata_row.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../l10n/l10n.dart';
import '../../../records/presentation/record_labels.dart' show diagnosisStageLabel;
import '../../domain/medical_details.dart';
import '../../domain/medical_document.dart';

/// "Clinical summary" of a discharge summary (v19), in reading order:
/// patient and ward, admission and discharge dates, brief history,
/// presenting complaints, past history, diagnoses, procedures, examination
/// and vitals, ECG and ECHO, other investigations. Lab results, medicines
/// at discharge and the follow-up (its instructions, one per line) follow
/// on the details screen. Empty
/// parts are not shown.
class DischargeSummarySection extends StatelessWidget {
  const DischargeSummarySection({super.key, required this.document, required this.details});

  final MedicalDocument document;
  final DischargeSummaryDetails details;

  static bool _has(String? s) => s != null && s.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = details;
    final ecg = d.of(DischargeItemKind.ecg), echo = d.of(DischargeItemKind.echo);
    final top = [
      if (_has(document.patientName)) MetadataRow(label: l.detPatient, value: document.patientName),
      if (_has(document.department)) MetadataRow(label: l.detDepartment, value: document.department),
      if (_has(d.ward)) MetadataRow(label: l.dsWard, value: d.ward),
      if (d.admissionDate != null) MetadataRow(label: l.dsAdmissionDate, value: formatLongDate(d.admissionDate!)),
      if (d.dischargeDate != null) MetadataRow(label: l.dsDischargeDate, value: formatLongDate(d.dischargeDate!)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (top.isNotEmpty) _Part(title: l.dsClinicalSummary, children: top),
        if (_has(d.briefHistory)) _Part(title: l.dsBriefHistory, children: [_Text(d.briefHistory!)]),
        if (_has(d.presentingComplaints))
          _Part(title: l.dsPresentingComplaints, children: [_Text(d.presentingComplaints!)]),
        if (_has(d.pastHistory)) _Part(title: l.dsPastHistory, children: [_Text(d.pastHistory!)]),
        if (d.of(DischargeItemKind.diagnosis).isNotEmpty)
          _Part(title: l.dsDiagnoses, children: [for (final i in d.of(DischargeItemKind.diagnosis)) _Item(i)]),
        if (d.of(DischargeItemKind.procedure).isNotEmpty)
          _Part(title: l.dsProcedures, children: [for (final i in d.of(DischargeItemKind.procedure)) _Item(i)]),
        if (_has(d.examination) || _has(d.vitals))
          _Part(title: l.dsExamination, children: [
            if (_has(d.examination)) _Text(d.examination!),
            if (_has(d.vitals)) _Labelled(label: l.dsVitals, text: d.vitals!),
          ]),
        if (ecg.isNotEmpty || echo.isNotEmpty)
          _Part(title: l.dsEcgEcho, children: [for (final i in [...ecg, ...echo]) _Item(i)]),
        if (d.of(DischargeItemKind.investigation).isNotEmpty)
          _Part(title: l.dsInvestigations, children: [for (final i in d.of(DischargeItemKind.investigation)) _Item(i)]),
        if (_has(d.hospitalCourse)) _Part(title: l.dsHospitalCourse, children: [_Text(d.hospitalCourse!)]),
        if (_has(d.dischargeCondition)) _Part(title: l.dsDischargeCondition, children: [_Text(d.dischargeCondition!)]),
      ],
    );
  }
}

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

class _Text extends StatelessWidget {
  const _Text(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
      );
}

class _Labelled extends StatelessWidget {
  const _Labelled({required this.label, required this.text});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTheme.fieldLabel),
              const SizedBox(height: 4),
              Text(text, style: Theme.of(context).textTheme.bodyLarge),
            ],
          ),
        ),
      );
}

/// One listed item: as written, then its kind / date and findings.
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

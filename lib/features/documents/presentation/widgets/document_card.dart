import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_format.dart';
import '../../domain/document_type.dart';
import '../../../trends/domain/lab_values.dart';
import '../../domain/medical_details.dart';
import '../../domain/medical_document.dart';

extension DocumentTypeIcon on DocumentType {
  IconData get icon => switch (this) {
    DocumentType.prescription => Icons.medication_outlined,
    DocumentType.labReport => Icons.science_outlined,
    DocumentType.doctorVisit => Icons.medical_services_outlined,
    DocumentType.scan => Icons.document_scanner_outlined,
    DocumentType.dischargeSummary => Icons.local_hospital_outlined,
    DocumentType.appointment => Icons.event_outlined,
    DocumentType.invoice => Icons.receipt_long_outlined,
    DocumentType.vaccination => Icons.vaccines_outlined,
    DocumentType.referral => Icons.forward_to_inbox_outlined,
    DocumentType.other => Icons.description_outlined,
  };
}

extension DocumentFileKindLabel on DocumentFileKind {
  String get label => switch (this) {
    DocumentFileKind.pdf => 'PDF',
    DocumentFileKind.image => 'Image',
  };
}

/// A test name as printed ("UREA. , SERUM", ".eGFR - ESTIMATED GLOMERULAR
/// FILTRATION RATE") made readable for a card ("Urea", "eGFR"). Display
/// only: the saved value is never changed.
String displayTestName(String name) {
  var n = name.trim().replaceFirst(RegExp(r'^[.\-:,\s]+'), '');
  n = n.replaceFirst(RegExp(r'[\s,(\-]+(whole blood|serum|plasma|blood|urine)\)?\s*$', caseSensitive: false), '');
  n = n.replaceAll(RegExp(r'\s+(?=[.,])'), '').replaceAll(RegExp(r'\.(?=,|$)'), '').trim();
  // "eGFR - ESTIMATED ..." -> the short name before the dash.
  final dash = RegExp(r'^(\S{2,7})\s+-\s+').firstMatch(n);
  if (dash != null) n = dash[1]!;
  final letters = n.replaceAll(RegExp('[^A-Za-z]'), '');
  final caps = letters.replaceAll(RegExp('[^A-Z]'), '').length;
  if (letters.isEmpty || caps / letters.length <= 0.8) return n;
  // Title-case shouted names, keeping short codes (BUN, TSH, A/G, HDL).
  return n.splitMapJoin(
    RegExp(r'[A-Za-z][A-Za-z0-9/]*'),
    onMatch: (m) {
      final w = m[0]!;
      if (w.length <= 3 || w.contains('/') || RegExp(r'\d').hasMatch(w)) return w;
      return w[0] + w.substring(1).toLowerCase();
    },
  );
}

/// A test row for a card: readable name, value with unit, and High/Low only
/// when the printed range can be read.
typedef CardLabRow = ({String name, String value, RangePosition? position});

/// Up to [max] different tests (repeats in other panels skipped) and how
/// many more different tests the report has.
({List<CardLabRow> rows, int more}) cardLabRows(MedicalDocument document, {int max = 3}) {
  final repeats = repeatedRowIndexes(document.labResults);
  final seen = <String>{};
  final distinct = <LabResult>[];
  for (final (i, r) in document.labResults.indexed) {
    if (repeats[i] != null) continue;
    if (seen.add(normalizeTestName(r.testName))) distinct.add(r);
  }
  final rows = [
    for (final r in distinct.take(max))
      (name: displayTestName(r.testName), value: r.valueWithUnit, position: rangePositionOf(r)),
  ];
  return (rows: rows, more: distinct.length - rows.length);
}

String _moreTests(int n) => '+$n more ${n == 1 ? 'test' : 'tests'}';

/// Short lines of useful medical information for a card, built only from
/// data the document actually has. Never placeholders.
List<String> documentSummaryLines(MedicalDocument document) {
  final lines = <String>[];
  final followUp = document.followUpDate;

  if (document.labResults.isNotEmpty) {
    final lab = cardLabRows(document);
    for (final r in lab.rows) {
      lines.add(r.value.isEmpty ? r.name : '${r.name}: ${r.value}');
    }
    if (lab.more > 0) lines.add(_moreTests(lab.more));
  } else if (document.medicines.isNotEmpty) {
    final n = document.medicines.length;
    lines.add(n == 1 ? '1 medicine' : '$n medicines');
    if (followUp != null) lines.add('Follow-up: ${formatLongDate(followUp)}');
  } else if (document.imaging != null && !document.imaging!.isEmpty) {
    final imaging = document.imaging!;
    final impression = imaging.impression?.trim();
    if (impression != null && impression.isNotEmpty) {
      lines.add(impression);
    } else {
      final scan = [?imaging.scanType, ?imaging.bodyPart].join(' ');
      if (scan.isNotEmpty) lines.add(scan);
    }
  } else if (document.bill?.totalAmount != null) {
    lines.add('Total: ${document.bill!.totalAmount}');
  } else if (followUp != null) {
    lines.add('Follow-up: ${formatLongDate(followUp)}');
  }
  return lines.take(4).toList();
}

/// "Dr.SELF", "Self", "-": a referral to oneself, not a doctor to show.
bool _isRealDoctor(String? doctor) {
  final d = doctor?.replaceAll(RegExp(r'^dr\.?\s*', caseSensitive: false), '').trim().toLowerCase();
  return d != null && d.isNotEmpty && !const {'self', '-', 'na', 'n/a', 'nil', 'none'}.contains(d);
}

/// One record in a list (timeline or search results). Shows only metadata
/// that actually exists: no placeholder doctor or hospital.
class DocumentCard extends StatelessWidget {
  const DocumentCard({super.key, required this.document, required this.onTap, this.personName});

  final MedicalDocument document;
  final VoidCallback onTap;

  /// Name of the family member the record belongs to, when assigned.
  final String? personName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final documentDate = document.documentDate;
    final date = documentDate == null ? 'Date not specified' : formatLongDate(documentDate);
    // A generic title ("Lab Report") only repeats the type: lead with the
    // hospital instead, which is how people recognise a report.
    final genericTitle = document.title.trim().toLowerCase() == document.type.label.toLowerCase();
    final hospital = document.hospital?.trim();
    final hasHospital = hospital != null && hospital.isNotEmpty;
    final title = genericTitle && hasHospital ? hospital : document.title;
    final doctor = _isRealDoctor(document.doctor) ? document.doctor!.trim() : null;
    final details = [if (!genericTitle && hasHospital) hospital, ?doctor].join(' · ');
    final lab = cardLabRows(document);
    final summary = document.labResults.isEmpty ? documentSummaryLines(document) : const <String>[];

    final semanticLabel = [
      document.type.label,
      title,
      date,
      if (details.isNotEmpty) details,
      ...documentSummaryLines(document),
      if (personName != null) 'Family member: $personName',
    ].join(', ');

    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        label: semanticLabel,
        hint: 'Opens record details',
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Type and date on one quiet line.
                Row(
                  children: [
                    Icon(document.type.icon, size: 18, color: scheme.primary),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        document.type.label.toUpperCase(),
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        date,
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                        style: muted?.copyWith(fontStyle: documentDate == null ? FontStyle.italic : null),
                      ),
                    ),
                    Icon(Icons.chevron_right, color: scheme.primary),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
                ),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(details, maxLines: 2, overflow: TextOverflow.ellipsis, style: muted),
                ],
                if (lab.rows.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  for (final r in lab.rows) _LabLine(row: r),
                  if (lab.more > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        _moreTests(lab.more),
                        style: theme.textTheme.bodySmall?.copyWith(color: scheme.primary, fontWeight: FontWeight.w600),
                      ),
                    ),
                ] else if (summary.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  for (final line in summary)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        line,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.text, fontWeight: FontWeight.w500),
                      ),
                    ),
                ],
                if (personName != null) ...[const SizedBox(height: 10), _Tag(personName!, icon: Icons.person_outline)],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Name on the left, value on the right, High/Low in words (not colour only).
class _LabLine extends StatelessWidget {
  const _LabLine({required this.row});

  final CardLabRow row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final flag = switch (row.position) {
      RangePosition.high => ' ↑ High',
      RangePosition.low => ' ↓ Low',
      _ => '',
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(row.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyMedium),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              '${row.value}$flag',
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: flag.isEmpty ? AppColors.navy : AppColors.errorStrong,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, {this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

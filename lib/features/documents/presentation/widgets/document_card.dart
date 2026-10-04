import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_format.dart';
import '../../domain/document_type.dart';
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

/// Short lines of useful medical information for a card, built only from
/// data the document actually has. Never placeholders.
List<String> documentSummaryLines(MedicalDocument document) {
  final lines = <String>[];
  final followUp = document.followUpDate;

  if (document.labResults.isNotEmpty) {
    for (final r in document.labResults.take(2)) {
      final value = r.valueWithUnit;
      lines.add(value.isEmpty ? r.testName : '${r.testName}: $value');
    }
    final more = document.labResults.length - 2;
    if (more > 0) lines.add('+$more more');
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
  return lines.take(3).toList();
}

/// One record in a list (timeline or search results). Shows only metadata
/// that actually exists: no placeholder doctor or hospital.
class DocumentCard extends StatelessWidget {
  const DocumentCard({
    super.key,
    required this.document,
    required this.onTap,
    this.personName,
  });

  final MedicalDocument document;
  final VoidCallback onTap;

  /// Name of the family member the record belongs to, when assigned.
  final String? personName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final documentDate = document.documentDate;
    final date = documentDate == null
        ? 'Date not specified'
        : formatLongDate(documentDate);
    final source = [?document.hospital, ?document.doctor].join(' · ');
    final summary = documentSummaryLines(document);

    final semanticLabel = [
      document.title,
      if (document.title != document.type.label) document.type.label,
      date,
      if (source.isNotEmpty) source,
      ...summary,
      if (personName != null) 'Family member: $personName',
      document.fileKind.label,
    ].join(', ');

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
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(document.type.icon, color: scheme.primary),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        document.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        date,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontStyle:
                              documentDate == null ? FontStyle.italic : null,
                        ),
                      ),
                      if (source.isNotEmpty)
                        Text(
                          source,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium,
                        ),
                      if (summary.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.lightBlue,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final line in summary)
                                Text(
                                  line,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: AppColors.navy,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _Tag(document.type.label),
                          if (personName != null) _Tag(personName!, icon: Icons.person_outline),
                          _Tag(document.fileKind.label),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Icon(Icons.chevron_right, color: scheme.primary),
                ),
              ],
            ),
          ),
        ),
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
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

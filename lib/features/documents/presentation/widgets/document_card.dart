import '../../../../core/config/app_features.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/clock_time.dart';
import '../../../../core/widgets/icon_well.dart';
import 'page_thumbnail.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/follow_up.dart';
import '../../domain/doctor_name.dart';
import '../../domain/document_type.dart';
import '../../domain/medical_document.dart';
import '../../domain/medicine_readable.dart';
import '../../../records/domain/record_category.dart';
import '../../../records/presentation/record_labels.dart';
import '../analyze_document_flow.dart';

extension DocumentTypeIcon on DocumentType {
  IconData get icon => switch (this) {
    DocumentType.prescription => AppIcons.medication,
    DocumentType.labReport => AppIcons.science,
    DocumentType.doctorVisit => AppIcons.medicalServices,
    DocumentType.scan => AppIcons.documentScanner,
    DocumentType.dischargeSummary => AppIcons.localHospital,
    DocumentType.appointment => AppIcons.event,
    DocumentType.invoice => AppIcons.receiptLong,
    DocumentType.vaccination => AppIcons.vaccines,
    DocumentType.referral => AppIcons.forwardToInbox,
    DocumentType.other => AppIcons.description,
  };
}

extension DocumentFileKindLabel on DocumentFileKind {
  String get label => switch (this) {
    DocumentFileKind.pdf => 'PDF',
    DocumentFileKind.image => currentL10n.docFileImage,
  };
}

/// Short lines of useful medical information for a card, built only from
/// data the document actually has. Never placeholders. A lab report gets
/// none: its values are in Health Insights and its details, so the card
/// stays about the document.
List<String> documentSummaryLines(MedicalDocument document) {
  final lines = <String>[];
  final followUp = document.followUpDate;
  // "Follow-up: Review after 4 weeks": an interval is document information
  // only, never an appointment on the timeline.
  final info = document.followUp;
  final interval = followUp == null && info.kind == FollowUpKind.interval && info.hasInterval
      ? currentL10n.docFollowUpLine(intervalSentence(info))
      : null;

  if (document.labResults.isNotEmpty) {
    // No test values on a Records card.
  } else if (document.medicines.isNotEmpty) {
    lines.add(medicinesSummaryLine(document.medicines));
    if (followUp != null) lines.add(currentL10n.docFollowUpLine('${formatLongDate(followUp)}${_at(document.followUpTime)}'));
    if (interval != null) lines.add(interval);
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
    lines.add(currentL10n.docTotalLine(document.bill!.totalAmount!));
  } else if (followUp != null) {
    lines.add(currentL10n.docFollowUpLine('${formatLongDate(followUp)}${_at(document.followUpTime)}'));
  } else if (interval != null) {
    lines.add(interval);
  }
  return lines.take(4).toList();
}

bool _isRealDoctor(String? doctor) => isRealDoctor(doctor);

/// Everything a [DocumentCard] shows that is derived from the document.
/// Computed once per document object and reused on every rebuild (scrolling
/// back, switching person or filter): the lab rows and test names are
/// regex-heavy. A changed record arrives as a new object from the
/// repository, so a cached value is never stale.
@immutable
class DocumentCardContent {
  const DocumentCardContent._(this._locale, {
    required this.title,
    required this.details,
    required this.date,
    required this.eventDate,
    required this.uploaded,
    required this.summary,
    required this.semanticLabel,
    this.aiRead = false,
  });

  factory DocumentCardContent.of(MedicalDocument document) {
    final cached = _cache[document];
    // Texts depend on the language: recompute after a language change.
    if (cached != null && cached._locale == _cacheKey) return cached;
    return _cache[document] = DocumentCardContent._compute(document);
  }

  static final _cache = Expando<DocumentCardContent>('DocumentCardContent');

  static String get _cacheKey => '$currentLocaleName|${AppFeatures.fileOnlyRecords}';

  factory DocumentCardContent._compute(MedicalDocument document) {
    if (AppFeatures.fileOnlyRecords) return DocumentCardContent._fileOnly(document);
    // When it happened (never the upload date), and which date that is.
    final relevant = relevantDateOfDocument(document);
    final eventDate = relevant.date;
    final date = eventDate == null
        ? currentL10n.recDateUnknown
        : '${formatLongDate(eventDate)} · ${dateKindLabel(relevant.kind, currentL10n)}';
    final uploaded = currentL10n.recAddedOn(formatShortDate(document.createdAt));
    // A generic title ("Lab Report") only repeats the type: lead with the
    // hospital instead, which is how people recognise a report.
    final genericTitle = document.title.trim().toLowerCase() == document.type.label.toLowerCase();
    final hospital = document.hospital?.trim();
    final hasHospital = hospital != null && hospital.isNotEmpty;
    final title = genericTitle && hasHospital ? hospital : document.type.displayTitle(document.title);
    final doctor = _isRealDoctor(document.doctor) ? document.doctor!.trim() : null;
    final details = [if (!genericTitle && hasHospital) hospital, ?doctor].join(' · ');
    final summaryLines = documentSummaryLines(document);
    return DocumentCardContent._(
      _cacheKey,
      title: title,
      details: details,
      date: date,
      eventDate: eventDate,
      uploaded: uploaded,
      summary: summaryLines,
      semanticLabel: [
        document.type.displayLabel,
        title,
        date,
        if (details.isNotEmpty) details,
        if (document.pageCount > 1) currentL10n.pagesCount(document.pageCount),
        ...summaryLines,
        uploaded,
      ].join(', '),
    );
  }

  /// File-only records: what the file is, when, and when it was added.
  factory DocumentCardContent._fileOnly(MedicalDocument document) {
    final eventDate = relevantDateOfDocument(document).date;
    final date = eventDate == null ? currentL10n.recDateUnknown : formatLongDate(eventDate);
    final uploaded = currentL10n.recAddedOn(formatShortDate(document.createdAt));
    final aiRead = showsAiReadLabel(document);
    return DocumentCardContent._(
      _cacheKey,
      title: document.type.displayLabel,
      details: '',
      date: date,
      eventDate: eventDate,
      uploaded: uploaded,
      summary: const [],
      aiRead: aiRead,
      semanticLabel: [
        document.type.displayLabel,
        date,
        if (aiRead) currentL10n.foAiRead,
        if (document.pageCount > 1) currentL10n.pagesCount(document.pageCount),
        uploaded,
      ].join(', '),
    );
  }

  final String _locale;

  /// The type or date shown was read by AI, and is labelled so.
  final bool aiRead;

  final String title;

  /// Hospital and doctor, when they exist ("" otherwise).
  final String details;

  /// "12 March 2026 · Report date", or "Date not known".
  final String date;

  /// The day the medical event happened ([relevantDateOfDocument]); null
  /// when the record has no stored date.
  final DateTime? eventDate;

  /// "Uploaded on 2 Oct 2026": secondary, never the event date.
  final String uploaded;
  /// Summary lines ([documentSummaryLines]; none for a lab report).
  final List<String> summary;

  /// Screen-reader label, without the family member.
  final String semanticLabel;
}

/// A file-only record has something read by AI to label: a type or a date.
bool showsAiReadLabel(MedicalDocument document) =>
    document.type != DocumentType.other || relevantDateOfDocument(document).date != null;

/// One record in a list (timeline or search results). Shows only metadata
/// that actually exists: no placeholder doctor or hospital.
class DocumentCard extends StatelessWidget {
  const DocumentCard({
    super.key,
    required this.document,
    required this.onTap,
    this.personName,
    this.showUnconfirmed = false,
  });

  final MedicalDocument document;
  final VoidCallback onTap;

  /// Name of the family member the record belongs to, when assigned.
  final String? personName;

  /// Lists that know the family: an unassigned record (no person, as saved
  /// when the document's name matched no single member) is tagged
  /// "Patient not confirmed".
  final bool showUnconfirmed;

  static final _shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radius));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final content = DocumentCardContent.of(document);
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final personName = this.personName;
    final eventDate = content.eventDate;
    // "Today", "3 days ago"… next to the full date, for recent records.
    final relative = eventDate == null ? null : relativePastDay(eventDate);
    final date = Text(
      relative == null ? content.date : '$relative · ${content.date}',
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: eventDate == null
          ? muted
          : theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.text,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
    );

    return PressScale(
      child: Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
      Semantics(
        button: true,
        label: personName != null
            ? context.l10n.docCardSemanticsPerson(content.semanticLabel, personName)
            : showUnconfirmed && document.personId == null
                ? '${content.semanticLabel}, ${context.l10n.idPatientNotConfirmed}'
                : content.semanticLabel,
        hint: context.l10n.docCardHint,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          // The ripple follows the card's rounded corners without clipping
          // the whole card into a layer.
          customBorder: _shape,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.md, AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // What it is and when: the two things people scan for.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // A plain icon: the type in words sits next to it. A
                    // record of several photos shows its first page.
                    if (document.pageCount > 1 && document.fileKind == DocumentFileKind.image)
                      PageThumbnail(documentId: document.id, icon: document.type.icon, revision: document.fileRef)
                    else
                      IconWell(icon: document.type.icon),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            document.type.displayLabel,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          date,
                          if (content.aiRead) Text(context.l10n.foAiRead, key: const ValueKey('aiReadLabel'), style: muted),
                        ],
                      ),
                    ),
                    Icon(AppIcons.chevronRight, color: scheme.primary),
                  ],
                ),
                if (!AppFeatures.fileOnlyRecords) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    content.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
                  ),
                ],
                if (content.details.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(content.details, maxLines: 2, overflow: TextOverflow.ellipsis, style: muted),
                ],
                if (document.pageCount > 1) ...[
                  const SizedBox(height: 2),
                  Text(context.l10n.pagesCount(document.pageCount), style: muted),
                ],
                if (content.summary.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  for (final line in content.summary)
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
                if (personName != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _Tag(personName, icon: AppIcons.person),
                ] else if (showUnconfirmed && document.personId == null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _Tag(context.l10n.idPatientNotConfirmed, icon: AppIcons.help),
                ],
                const SizedBox(height: AppSpacing.xs),
                Text(content.uploaded, maxLines: 2, overflow: TextOverflow.ellipsis, style: muted),
              ],
            ),
          ),
        ),
      ),
      DocumentAnalysisBar(
        document: document,
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.md, AppSpacing.md),
      ),
        ],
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
    // Plain text with a small icon: no box, so the card stays calm.
    return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600),
            ),
          ),
        ],
    );
  }
}

String _at(String? time) => normalizeClockTime(time) == null ? '' : ', ${formatClockTime12(time!)}';

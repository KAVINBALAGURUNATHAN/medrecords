import 'dart:async';

import '../../../core/config/app_features.dart';
import '../../processing/presentation/debug/hybrid_debugger_screen.dart';
import '../domain/cloud_check_records.dart';
import 'analyze_document_flow.dart';
import 'cloud_check_panel.dart';
import '../domain/field_review.dart';
import 'field_review_card.dart';
import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../processing/application/document_reading_job.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../appointments/presentation/follow_up_section.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/medical_disclaimer.dart';
import '../../../core/widgets/metadata_row.dart';
import '../../../core/widgets/section_header.dart';
import '../domain/doctor_name.dart';
import '../domain/document_type.dart';
import '../domain/medical_details.dart';
import '../domain/medical_document.dart';
import '../../medicines/presentation/document_reminder_actions.dart';
import '../../people/domain/person.dart';
import '../../people/presentation/identity_widgets.dart';
import '../../people/presentation/person_widgets.dart';
import '../../trends/domain/test_summary.dart' show testKeyOf;
import '../../trends/presentation/trends_screen.dart';
import 'combine_records_flow.dart';
import 'document_viewer_screen.dart';
import 'read_text_screen.dart';
import '../../processing/domain/text_extraction.dart';
import 'review_document_screen.dart';
import 'widgets/discharge_summary_section.dart';
import 'widgets/document_card.dart';
import 'widgets/lab_results_table.dart';
import 'widgets/reference_info_section.dart';
import 'widgets/prescription_medicine_card.dart';
import '../../../l10n/l10n.dart';
import '../../records/domain/record_category.dart';
import '../../records/presentation/record_labels.dart' show documentDateKindLabel;
import '../../records/presentation/visit_flows.dart';
import '../../translate/presentation/translation_widgets.dart';

/// Opens the complete record [id] only when it still belongs to [owner]
/// (the person it was listed for; [PersonFilter.all] in Everyone mode
/// skips the check). When it is missing or now belongs to someone else,
/// "Unable to open this document." is shown and nothing is opened: never
/// a different record or another person's. [highlightLabIndex]: a lab row
/// (its position in the stored rows) to mark and scroll to; [page]: the
/// page of the original that row was read from, opened by "View original".
Future<void> openOwnedDocument(BuildContext context, int id, PersonFilter owner, {int? highlightLabIndex, int? page}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  MedicalDocument? doc;
  try {
    doc = await AppScope.of(context).documents.findOwned(id, owner);
  } catch (e) {
    AppLogger.error('document_open', e);
  }
  if (!context.mounted) return;
  if (doc == null) {
    messenger?.showSnackBar(SnackBar(content: Text(context.l10n.viewerOpenError)));
    return;
  }
  final found = doc;
  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DocumentDetailsScreen(document: found, highlightLabIndex: highlightLabIndex, page: page)));
}

/// Shows the user-verified medical information stored for one document.
/// Empty sections are hidden; nothing is ever filled with placeholder values.
class DocumentDetailsScreen extends StatefulWidget {
  const DocumentDetailsScreen({super.key, required this.document, this.highlightLabIndex, this.page});

  final MedicalDocument document;

  /// A lab row (position in the stored rows) opened from Health: marked
  /// and scrolled to. Display only.
  final int? highlightLabIndex;

  /// Page of the original the highlighted row was read from (1-based),
  /// when known: "View original" opens there ([DocumentViewerScreen.page]).
  final int? page;

  @override
  State<DocumentDetailsScreen> createState() => _DocumentDetailsScreenState();
}

class _DocumentDetailsScreenState extends State<DocumentDetailsScreen> {
  bool _deleting = false;

  /// Replaced after an edit so the screen shows the saved changes.
  late MedicalDocument _doc = widget.document;

  /// Lists pass records without the extracted text; the complete record
  /// is loaded once when the screen opens.
  Future<void>? _fullRecord;

  /// File-only: the background reading of type and date, followed so the
  /// header shows them as soon as they are read.
  DocumentReadingJob? _reading;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _fullRecord ??= _loadFullRecord();
    final job = AppFeatures.fileOnlyRecords ? AppScope.of(context).documentReading : null;
    if (job != _reading) {
      _reading?.removeListener(_readingChanged);
      _reading = job?..addListener(_readingChanged);
    }
  }

  @override
  void dispose() {
    _reading?.removeListener(_readingChanged);
    super.dispose();
  }

  void _readingChanged() {
    if (DocumentReadingJob.waiting(_doc)) unawaited(_loadFullRecord());
  }

  Future<void> _loadFullRecord() async {
    final documents = AppScope.of(context).documents;
    try {
      // Only while it still belongs to the person it was opened for; else
      // the listed summary of this same record stays on screen.
      final full = await documents.findOwned(_doc.id, PersonFilter.forDocument(_doc));
      if (full != null && mounted) setState(() => _doc = full);
    } catch (e) {
      AppLogger.error('document_details_load', e);
    }
  }

  Future<void> _edit() async {
    final documents = AppScope.of(context).documents;
    // The edit screen shows the extracted text: wait for the full record.
    await _fullRecord;
    if (!mounted) return;
    final saved = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => ReviewDocumentScreen.edit(existing: _doc)));
    if (saved != true || !mounted) return;
    // The edit form saves the family member (kept unless the user changed it).
    final result = await documents.findById(_doc.id);
    if (result != null && mounted) {
      setState(() => _doc = result);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.detChangesSaved)));
    }
  }

  Future<void> _changePerson() async {
    final scope = AppScope.of(context);
    final people = scope.people;
    if (people == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final choice = await showPersonPicker(
      context,
      repository: people,
      current: PersonFilter.forDocument(_doc),
      // Matching members are only suggested; the printed name is shown so
      // the user can check it. Nothing is chosen for them.
      documentName: _doc.patientName,
      confirming: AppFeatures.fileOnlyRecords && _doc.patientName != null,
    );
    if (choice == null || !mounted || choice.personId == _doc.personId) return;
    final everyone = await people.watchAll().first;
    if (!mounted) return;
    // A different name on the record needs the same two steps as an import.
    final identity = await resolveReassignment(
      context,
      patientNames: [_doc.patientName],
      person: everyone.where((p) => p.id == choice.personId).firstOrNull,
    );
    if (identity == null || !mounted) return;
    try {
      await scope.documents.assignPerson(_doc.id, choice.personId, identity: identity);
      final updated = await scope.documents.findById(_doc.id);
      if (updated != null && mounted) setState(() => _doc = updated);
    } catch (e) {
      AppLogger.error('document_assign_person', e);
      messenger.showSnackBar(SnackBar(content: Text(currentL10n.detPersonChangeFailed)));
    }
  }

  /// Appends another record's pages to this one, after the user confirms.
  Future<void> _combine() async {
    await _fullRecord;
    if (!mounted) return;
    final combined = await combineRecordsFlow(context, _doc);
    if (combined != null && mounted) setState(() => _doc = combined);
  }

  /// Opens the original; pages may be rotated or reordered there.
  Future<void> _viewOriginal() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => DocumentViewerScreen(document: _doc, page: widget.page)));
    if (!mounted || _doc.pageCount < 2) return;
    final updated = await AppScope.of(context).documents.findById(_doc.id);
    if (updated != null && mounted) setState(() => _doc = updated);
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showConfirmationDialog(
      context,
      title: context.l10n.detDeleteTitle,
      message:
          context.l10n.detDeleteMessage,
      confirmLabel: context.l10n.delete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _deleting = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).documents.delete(_doc);
      if (mounted) Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(currentL10n.detDeleted)));
    } catch (e) {
      AppLogger.error('document_delete', e);
      if (!mounted) return;
      setState(() => _deleting = false);
      messenger.showSnackBar(SnackBar(content: Text(currentL10n.detDeleteFailed)));
    }
  }

  /// Developer view of [MedicalDocument.extractedText] (identifiers
  /// already removed when it was saved).
  /// DEVELOPER ONLY: the extraction runs kept with this record.
  void _showDebugger() {
    final store = AppScope.of(context).debugRuns;
    if (store == null) return;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => HybridDebuggerScreen(store: store, documentId: _doc.id),
    ));
  }

  void _showReadText() {
    final doc = _doc;
    final text = doc.extractedText ?? '';
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ReadTextScreen(
        text: text,
        stored: true,
        method: switch (doc.extractionSource) {
          ExtractionSource.pdfText => ExtractionMethod.pdfText,
          ExtractionSource.ocr => ExtractionMethod.ocr,
          ExtractionSource.manual || null => null,
        },
        quality: text.trim().isEmpty ? null : textQuality(text),
      ),
    ));
  }

  Widget _fileOnlyBody(MedicalDocument doc) => ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xxl),
        children: [
          _FileOnlyHeader(doc: doc),
          DocumentAnalysisBar(
            document: doc,
            padding: const EdgeInsets.only(top: AppSpacing.md),
            onAnalyzed: () async {
              final updated = await AppScope.of(context).documents.findById(_doc.id);
              if (updated != null && mounted) setState(() => _doc = updated);
            },
          ),
          if (AppScope.of(context).people case final people?) ...[
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: Alignment.centerLeft,
              child: _PersonChip(doc: doc, people: people.watchAll(), onChange: _changePerson),
            ),
          ],
        ],
      );

  @override
  Widget build(BuildContext context) {
    final fileOnly = AppFeatures.fileOnlyRecords;
    final doc = _doc;
    final imaging = doc.imaging;
    final bill = doc.bill;
    final reminders = AppScope.of(context).medicines != null;
    // A discharge summary with its details shows its clinical summary
    // first; its medicines (at discharge) come after the investigations.
    final discharge = doc.type == DocumentType.dischargeSummary ? doc.discharge : null;
    final medicinesFirst = _medicinesFirstTypes.contains(doc.type) && discharge == null;
    // One plain white page: a summary at the top, the main content (results,
    // medicines, scan report) straight after it, a one-line follow-up, and
    // everything else folded under "More details". Sections are separated
    // by whitespace and a bold heading, not by boxes.
    return Scaffold(
      backgroundColor: AppColors.card,
      // No app bar title: the summary below shows the record's title. Edit
      // is a labelled button; Delete sits in the ⋮ menu, out of the way.
      appBar: AppBar(
        backgroundColor: AppColors.card,
        actions: [
          if (_deleting)
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else ...[
            if (!fileOnly) Tooltip(
              message: context.l10n.detEditRecord,
              excludeFromSemantics: true,
              child: TextButton.icon(
                onPressed: _edit,
                icon: const Icon(AppIcons.edit),
                label: Semantics(label: context.l10n.detEditRecord, excludeSemantics: true, child: Text(context.l10n.edit)),
              ),
            ),
            PopupMenuButton<String>(
              tooltip: context.l10n.detMoreOptions,
              icon: const Icon(AppIcons.moreVert, color: AppColors.primary),
              onSelected: (value) => switch (value) {
                'readText' => _showReadText(),
                'debugger' => _showDebugger(),
                'combine' => _combine(),
                _ => _confirmDelete(),
              },
              itemBuilder: (context) => [
                // Hidden developer options only: the text saved with the record.
                if (!fileOnly && (AppScope.of(context).developer?.enabled ?? false))
                  PopupMenuItem<String>(
                    value: 'readText',
                    child: Row(
                      children: [
                        const Icon(AppIcons.developerMode, color: AppColors.primary),
                        const SizedBox(width: AppSpacing.md),
                        Flexible(child: Text(context.l10n.devShowReadText)),
                      ],
                    ),
                  ),
                if (!fileOnly && (AppScope.of(context).developer?.enabled ?? false) && AppScope.of(context).debugRuns != null)
                  PopupMenuItem<String>(
                    value: 'debugger',
                    child: Row(
                      children: [
                        const Icon(AppIcons.manageSearch, color: AppColors.primary),
                        const SizedBox(width: AppSpacing.md),
                        Flexible(child: Text(context.l10n.hdTitle)),
                      ],
                    ),
                  ),
                if (canCombineRecords(context))
                  PopupMenuItem<String>(
                    value: 'combine',
                    child: Row(
                      children: [
                        const Icon(AppIcons.callMerge, color: AppColors.primary),
                        const SizedBox(width: AppSpacing.md),
                        Flexible(child: Text(context.l10n.combineAction)),
                      ],
                    ),
                  ),
                PopupMenuItem<String>(
                  value: 'delete',
                  child: Row(
                    children: [
                      const Icon(AppIcons.delete, color: AppColors.errorStrong),
                      const SizedBox(width: AppSpacing.md),
                      Flexible(child: Text(context.l10n.detDeleteRecord, style: const TextStyle(color: AppColors.errorStrong))),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      body: fileOnly ? _fileOnlyBody(doc) : ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xxl),
        children: [
          _Header(doc: doc),
          DocumentAnalysisBar(
            document: doc,
            padding: const EdgeInsets.only(top: AppSpacing.md),
            onAnalyzed: () async {
              final updated = await AppScope.of(context).documents.findById(_doc.id);
              if (updated != null && mounted) setState(() => _doc = updated);
            },
          ),
          CloudCheckPanel(
            doc: doc,
            records: switch (AppScope.of(context).documents) {
              final CloudCheckRecords r => r,
              _ => null,
            },
            onChanged: () async {
              final updated = await AppScope.of(context).documents.findById(_doc.id);
              if (updated != null && mounted) setState(() => _doc = updated);
            },
          ),
          if (AppScope.of(context).people case final people?) ...[
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: Alignment.centerLeft,
              child: _PersonChip(doc: doc, people: people.watchAll(), onChange: _changePerson),
            ),
          ],
          if (AppScope.of(context).hospitalVisits != null) ...[
            const SizedBox(height: AppSpacing.sm),
            RecordVisitSection(
              key: ValueKey('visitSection-${doc.id}-${doc.personId}'),
              target: VisitTarget.document(
                doc.id,
                personId: doc.personId,
                hospitalId: doc.hospitalId,
                date: relevantDateOfDocument(doc).date,
              ),
            ),
          ],
          if (doc.medicines.isNotEmpty && medicinesFirst)
            PrescriptionMedicinesSection(document: doc, showReminders: reminders),
          if (discharge != null) DischargeSummarySection(document: doc, details: discharge),
          if (_hasText(doc.diagnosis) && (discharge == null || discharge.of(DischargeItemKind.diagnosis).isEmpty))
            _Section(title: context.l10n.detDiagnosis, children: [_Paragraph(doc.diagnosis!), ShowInTamil(text: doc.diagnosis!, document: doc)]),
          if (doc.labResults.isNotEmpty)
            _Section(
              title: context.l10n.detTestResults,
              children: [
                // Each test opens its history in Health (all of this
                // person's reports); the history links back here.
                LabResultsTable(
                  results: doc.labResults,
                  highlightIndex: widget.highlightLabIndex,
                  onOpenHistory: (i) => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => TestResultDetailScreen(
                      testKey: testKeyOf(doc.labResults[i]),
                      person: PersonFilter.forDocument(doc),
                    ),
                  )),
                ),
                const Divider(),
                const MedicalDisclaimer(),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    TextButton.icon(
                      icon: const Icon(AppIcons.showChart),
                      label: Text(context.l10n.detSeeTrends),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => TrendsScreen(initialPerson: PersonFilter.forDocument(doc))),
                      ),
                    ),
                    // For the whole report: one reminder to repeat it.
                    if (reminders)
                      MedicinesWatcher(
                        builder: (context, _, list) => RepeatTestReminderAction(document: doc, reminders: list),
                      ),
                  ],
                ),
              ],
            ),
          // Left unresolved on review: shown here only, never in Test
          // results, charts or summaries.
          if (doc.unresolvedLabResults.isNotEmpty)
            _Section(
              key: const ValueKey('unresolvedResults'),
              title: context.l10n.frUnresolvedResults,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ReviewStateBadge(FieldReviewStatus.needsReview),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: Text(context.l10n.frUnresolvedResultsHint)),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                LabResultsTable(results: doc.unresolvedLabResults),
              ],
            ),
          // Printed by the lab for comparison: outside Test results, closed.
          if (doc.referenceSections.isNotEmpty) ReferenceInfoSection(sections: doc.referenceSections),
          if (doc.medicines.isNotEmpty && !medicinesFirst)
            PrescriptionMedicinesSection(document: doc, showReminders: reminders),
          if (imaging != null && !imaging.isEmpty)
            _Section(
              title: context.l10n.detImaging,
              children: [
                // The conclusion first: what most people want to know.
                if (_hasText(imaging.impression)) ...[
                  _LabelledParagraph(label: context.l10n.detImpression, text: imaging.impression!),
                  ShowInTamil(text: imaging.impression!, document: doc),
                ],
                if (_hasText(imaging.findings)) _LabelledParagraph(label: context.l10n.detFindings, text: imaging.findings!),
                if (_hasText(imaging.scanType)) MetadataRow(label: context.l10n.detScanType, value: imaging.scanType),
                if (_hasText(imaging.bodyPart)) MetadataRow(label: context.l10n.detBodyPart, value: imaging.bodyPart),
              ],
            ),
          if (bill != null && !bill.isEmpty) _Section(title: context.l10n.detBill, children: _billRows(context.l10n, bill)),
          if (_hasText(doc.testsOrdered)) _Section(title: context.l10n.detTestsOrdered, children: [_Paragraph(doc.testsOrdered!)]),
          if (_hasText(doc.notes)) _Section(title: context.l10n.detNotes, children: [_Paragraph(doc.notes!), ShowInTamil(text: doc.notes!, document: doc)]),
          // Printed labelled details no field holds, as written.
          if (doc.otherDetails.isNotEmpty)
            _Section(title: context.l10n.odOtherDetails, children: [
              for (final o in doc.otherDetails) _LabelledParagraph(label: o.label, text: o.value),
            ]),
          // Always shown, as one compact block: what the document says about
          // the next visit, and Schedule (never changes the record).
          const SizedBox(height: AppSpacing.xl),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),
          FollowUpSection(document: doc),
          const SizedBox(height: AppSpacing.sm),
          const Divider(),
          _MoreDetails(doc: doc),
          ReviewHistoryCard(
            reviews: doc.fieldReviews,
            docField: (f) => switch (f) {
              'date' => context.l10n.rvDocumentDate,
              'doctor' => context.l10n.detDoctor,
              'hospital' => context.l10n.detHospital,
              'patientName' => context.l10n.rvPatientName,
              'patientAge' => context.l10n.detAge,
              'facilityLocation' => context.l10n.detLocation,
              'department' => context.l10n.detDepartment,
              'diagnosis' => context.l10n.detDiagnosis,
              'notes' => context.l10n.detNotes,
              'reportDate' => context.l10n.detReportDate,
              'testsOrdered' => context.l10n.detTestsOrdered,
              'followUpInstructions' => context.l10n.rvFollowUpInstructions,
              _ => f,
            },
          ),
        ],
      ),
      // Pinned so the main action stays visible on short screens and with
      // large text.
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: AppColors.card,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: PrimaryButton(
            label: context.l10n.detViewOriginal,
            icon: AppIcons.openInNew,
            onPressed: _deleting ? null : _viewOriginal,
          ),
        ),
      ),
    );
  }
}

bool _hasText(String? s) => s != null && s.trim().isNotEmpty;

/// File-only records: what the file is, when, and how many pages.
class _FileOnlyHeader extends StatelessWidget {
  const _FileOnlyHeader({required this.doc});

  final MedicalDocument doc;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final secondary = theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary);
    final date = relevantDateOfDocument(doc).date;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            doc.type.displayLabel,
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(date == null ? l.recDateUnknown : formatLongDate(date), style: secondary),
        if (showsAiReadLabel(doc)) Text(l.foAiRead, key: const ValueKey('aiReadLabel'), style: secondary),
        if (doc.pageCount > 1) Text(l.pagesCount(doc.pageCount), style: secondary),
        Text(l.recAddedOn(formatShortDate(doc.createdAt)), style: secondary),
      ],
    );
  }
}

/// Records read mainly for their medicines.
const _medicinesFirstTypes = {DocumentType.prescription, DocumentType.doctorVisit, DocumentType.dischargeSummary};

String _sourceText(AppLocalizations l, ExtractionSource source, ExtractionEngine? engine) {
  final read = switch (source) {
    ExtractionSource.pdfText => l.detReadPdf,
    ExtractionSource.ocr => l.detReadOcr,
    ExtractionSource.manual => null,
  };
  if (read == null) return l.detEnteredManually;
  final by = switch (engine) {
    ExtractionEngine.onDeviceAi => l.detByOnDeviceAi,
    ExtractionEngine.cloudAi => l.detByCloudAi,
    ExtractionEngine.rules => l.detByRules,
    ExtractionEngine.hybrid => l.detByHybrid,
    null => '',
  };
  return l.detSourceSentence(read, by);
}

List<Widget> _divided(List<Widget> rows) => [
  for (final (i, row) in rows.indexed) ...[if (i > 0) const Divider(), row],
];

List<Widget> _billRows(AppLocalizations l, MedicalBill bill) => _divided([
  if (_hasText(bill.billNumber)) MetadataRow(label: l.detBillNumber, value: bill.billNumber),
  for (final item in bill.items) _AmountRow(label: item.description, amount: item.amount),
  if (_hasText(bill.totalAmount)) _AmountRow(label: l.detTotal, amount: bill.totalAmount, bold: true),
]);

/// What kind of date the document date is ("Collection date"; "Date on
/// document" for a plain "Date:"), only when known. Never the upload date.
String? _kindLabel(MedicalDocument doc, AppLocalizations l10n) =>
    doc.documentDate == null || doc.documentDateKind == null ? null : documentDateKindLabel(doc.documentDateKind!, l10n);

/// What, when, where and who: "Lab Report · 2 days ago · 30 Sep 2026 ·
/// Collection date", the title in large type, then the hospital and doctor.
class _Header extends StatelessWidget {
  const _Header({required this.doc});

  final MedicalDocument doc;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = doc.documentDate;
    final secondary = theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary);
    final showType = doc.title.trim().toLowerCase() != doc.type.label.toLowerCase();
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              if (showType)
                TextSpan(
                  text: '${doc.type.displayLabel} · ',
                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
                ),
              TextSpan(
                text: date == null
                    ? l10n.docDateNotSpecified
                    : [?relativePastDay(date), formatLongDate(date), ?_kindLabel(doc, l10n)].join(' · '),
                style: date == null ? null : const TextStyle(color: AppColors.text, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Semantics(
          header: true,
          child: Text(
            doc.type.displayTitle(doc.title),
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
          ),
        ),
        if (_hasText(doc.hospital)) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(doc.hospital!.trim(), style: AppTheme.fieldValue.copyWith(fontWeight: FontWeight.w500, color: AppColors.text)),
        ],
        if (isRealDoctor(doc.doctor)) Text(doc.doctor!.trim(), style: secondary),
      ],
    );
  }
}

/// A heading and its content on the page; no box around it. Only built
/// when it has content.
class _Section extends StatelessWidget {
  const _Section({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [SectionHeader(title), ...children],
      ),
    );
  }
}

class _Paragraph extends StatelessWidget {
  const _Paragraph(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
  );
}

class _LabelledParagraph extends StatelessWidget {
  const _LabelledParagraph({required this.label, required this.text});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTheme.fieldLabel),
            const SizedBox(height: 4),
            Text(text, style: theme.textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({required this.label, this.amount, this.bold = false});

  final String label;
  final String? amount;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: bold ? FontWeight.w600 : null);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(label, style: style)),
            if (_hasText(amount)) ...[const SizedBox(width: 16), Text(amount!, style: style, textAlign: TextAlign.end)],
          ],
        ),
      ),
    );
  }
}

/// Everything that is not the main content, folded away: the record's
/// fields (type, dates, doctor, hospital, patient as printed), hospital ID
/// numbers, file type, the date it was added, how the details were read,
/// and the full text read from the document. Empty fields are left out.
class _MoreDetails extends StatelessWidget {
  const _MoreDetails({required this.doc});

  final MedicalDocument doc;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = doc.extractedText;
    final source = doc.extractionSource;
    final l10n = context.l10n;
    final documentDate = doc.documentDate;
    return Theme(
      // No divider lines drawn by the tile itself when it opens.
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        minTileHeight: 64,
        title: Text(context.l10n.detMoreDetails, style: AppTheme.sectionTitle),
        subtitle: Text(
          context.l10n.detMoreDetailsHint,
          style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        childrenPadding: const EdgeInsets.only(bottom: AppSpacing.lg),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ..._divided([
            MetadataRow(label: l10n.detType, value: doc.type.displayLabel),
            // Kept even when missing: an unknown date matters.
            MetadataRow(
              label: l10n.detDate,
              value: documentDate == null
                  ? null
                  : [formatLongDate(documentDate), ?_kindLabel(doc, l10n)].join(' · '),
            ),
            if (doc.reportDate case final d?) MetadataRow(label: l10n.detReportDate, value: formatLongDate(d)),
            // "Dr.SELF" (a self-referral) is stored as written but not shown.
            if (isRealDoctor(doc.doctor))
              MetadataRow(
                label: doc.doctorRole == null || doc.doctorRole == 'Doctor' ? l10n.detDoctor : l10n.detDoctorWithRole(doc.doctorRole!),
                value: doc.doctor,
              ),
            if (_hasText(doc.hospital)) MetadataRow(label: l10n.detHospital, value: doc.hospital),
            if (_hasText(doc.facilityLocation))
              MetadataRow(label: l10n.detLocation, value: doc.facilityLocation),
            if (_hasText(doc.department)) MetadataRow(label: l10n.detDepartment, value: doc.department),
            if (_hasText(doc.patientName)) MetadataRow(label: l10n.detPatient, value: doc.patientName),
            if (_hasText(doc.patientAge)) MetadataRow(label: l10n.detAge, value: doc.patientAge),
            if (_hasText(doc.patientSex)) MetadataRow(label: l10n.detGender, value: doc.patientSex),
            MetadataRow(label: l10n.detFileType, value: doc.fileKind.label),
            MetadataRow(label: l10n.detAddedOn, value: formatLongDate(doc.createdAt)),
            if (source != null) MetadataRow(label: l10n.detHowRead, value: _sourceText(l10n, source, doc.extractionEngine)),
          ]),
          if (_hasText(text)) ...[
            const Divider(),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.detExtractedText, style: AppTheme.fieldLabel),
            const SizedBox(height: AppSpacing.xs),
            SelectableText(
              text!,
              style: theme.textTheme.bodyMedium?.copyWith(fontFamily: 'monospace', color: AppColors.text),
            ),
          ],
        ],
      ),
    );
  }
}

/// Who the record belongs to, as a small tappable chip: "For: Amma ▸",
/// or "Who is this for? ▸" when nobody is chosen yet.
class _PersonChip extends StatefulWidget {
  const _PersonChip({required this.doc, required this.people, required this.onChange});

  final MedicalDocument doc;
  final Stream<List<Person>> people;
  final VoidCallback onChange;

  @override
  State<_PersonChip> createState() => _PersonChipState();
}

class _PersonChipState extends State<_PersonChip> {
  late final Stream<List<Person>> _people = widget.people;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return StreamBuilder<List<Person>>(
      stream: _people,
      builder: (context, snapshot) {
        final id = widget.doc.personId;
        final person = snapshot.data?.where((p) => p.id == id).firstOrNull;
        final name = id == null ? null : (person?.displayName ?? '');
        final label = name == null ? context.l10n.detWhoFor : context.l10n.detForName(name);
        return Semantics(
          button: true,
          label: context.l10n.detPersonSemantics(name ?? context.l10n.detUnassigned),
          excludeSemantics: true,
          child: Material(
            color: AppColors.lightBlue,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onChange,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(AppIcons.person, size: 20, color: AppColors.primary),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        child: Text(
                          label,
                          style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, color: AppColors.navy),
                        ),
                      ),
                      const Icon(AppIcons.chevronRight, color: AppColors.primary),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

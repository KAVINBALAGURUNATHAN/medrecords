import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/utils/clock_time.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/medical_disclaimer.dart';
import '../../../core/widgets/metadata_row.dart';
import '../../../core/widgets/section_header.dart';
import '../domain/doctor_name.dart';
import '../domain/document_type.dart';
import '../domain/medical_details.dart';
import '../domain/medical_document.dart';
import '../../medicines/presentation/document_reminder_actions.dart';
import '../../medicines/presentation/reminder_flows.dart' show followUpVisitDate;
import '../../people/domain/person.dart';
import '../../people/presentation/person_widgets.dart';
import '../../trends/presentation/trends_screen.dart';
import 'document_viewer_screen.dart';
import 'review_document_screen.dart';
import 'widgets/document_card.dart';
import 'widgets/lab_results_table.dart';
import 'widgets/prescription_medicine_card.dart';

/// Shows the user-verified medical information stored for one document.
/// Empty sections are hidden; nothing is ever filled with placeholder values.
class DocumentDetailsScreen extends StatefulWidget {
  const DocumentDetailsScreen({super.key, required this.document});

  final MedicalDocument document;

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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _fullRecord ??= _loadFullRecord();
  }

  Future<void> _loadFullRecord() async {
    final documents = AppScope.of(context).documents;
    try {
      final full = await documents.findById(_doc.id);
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
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Changes saved.')));
    }
  }

  Future<void> _changePerson() async {
    final scope = AppScope.of(context);
    final people = scope.people;
    if (people == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final choice = await showPersonPicker(context, repository: people, current: PersonFilter.forDocument(_doc));
    if (choice == null || !mounted) return;
    try {
      await scope.documents.assignPerson(_doc.id, choice.personId);
      final updated = await scope.documents.findById(_doc.id);
      if (updated != null && mounted) setState(() => _doc = updated);
    } catch (e) {
      AppLogger.error('document_assign_person', e);
      messenger.showSnackBar(const SnackBar(content: Text('Unable to change the family member. Please try again.')));
    }
  }

  /// "Add next visit date": a date picker that saves only the follow-up
  /// date. No appointment or reminder is created here.
  Future<void> _addNextVisitDate() async {
    final scope = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: today,
      firstDate: DateTime(today.year - 5),
      lastDate: DateTime(today.year + 10),
      helpText: 'Next visit date',
      confirmText: 'Save',
    );
    if (picked == null || !mounted) return;
    try {
      await scope.documents.setFollowUpDate(_doc.id, picked);
      final updated = await scope.documents.findById(_doc.id);
      if (updated != null && mounted) setState(() => _doc = updated);
      messenger.showSnackBar(SnackBar(content: Text('Next visit set for ${formatLongDate(picked)}.')));
    } catch (e) {
      AppLogger.error('document_follow_up_set', e);
      messenger.showSnackBar(const SnackBar(content: Text('Unable to save the next visit date. Please try again.')));
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Delete this record?',
      message:
          'This will remove the record from your medical-record timeline '
          'and permanently delete the copy of the document stored in this '
          'app. This cannot be undone.\n\n'
          'Any file you originally imported from elsewhere on your device '
          'is not affected.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _deleting = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).documents.delete(_doc);
      if (mounted) Navigator.of(context).pop();
      messenger.showSnackBar(const SnackBar(content: Text('Record deleted')));
    } catch (e) {
      AppLogger.error('document_delete', e);
      if (!mounted) return;
      setState(() => _deleting = false);
      messenger.showSnackBar(const SnackBar(content: Text('Unable to delete this record. Please try again.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final doc = _doc;
    final imaging = doc.imaging;
    final bill = doc.bill;
    final documentDate = doc.documentDate;
    final followUpDate = doc.followUpDate;
    final reminders = AppScope.of(context).medicines != null;
    // A prescription is read for its medicines: they come first, the
    // document information last.
    final medicinesFirst = doc.medicines.isNotEmpty && _medicinesFirstTypes.contains(doc.type);
    final documentInfo = <Widget>[
      const SectionHeader('Document information'),
      _SectionCard(
        children: _divided([
          MetadataRow(label: 'Type', value: doc.type.label),
          MetadataRow(label: 'Date', value: documentDate == null ? null : formatLongDate(documentDate)),
          if (doc.reportDate case final d?) MetadataRow(label: 'Report date', value: formatLongDate(d)),
          MetadataRow(
            label: doc.doctorRole == null || doc.doctorRole == 'Doctor' ? 'Doctor' : 'Doctor (${doc.doctorRole})',
            // "Dr.SELF" (a self-referral) is stored as written but not shown.
            value: isRealDoctor(doc.doctor) ? doc.doctor : null,
          ),
          MetadataRow(label: 'Hospital', value: doc.hospital),
          if (_hasText(doc.facilityLocation))
            MetadataRow(label: 'Hospital / Lab location', value: doc.facilityLocation),
          if (_hasText(doc.department)) MetadataRow(label: 'Department', value: doc.department),
          if (_hasText(doc.patientName)) MetadataRow(label: 'Patient', value: doc.patientName),
          if (_hasText(doc.patientAge)) MetadataRow(label: 'Age', value: doc.patientAge),
          if (_hasText(doc.patientSex)) MetadataRow(label: 'Gender', value: doc.patientSex),
          if (_hasText(doc.patientIdNumber)) MetadataRow(label: 'UHID / MR number', value: doc.patientIdNumber),
          if (_hasText(doc.visitId)) MetadataRow(label: 'Visit ID', value: doc.visitId),
          MetadataRow(label: 'File', value: doc.fileKind.label),
          MetadataRow(label: 'Added to app (import date)', value: formatLongDate(doc.createdAt)),
        ]),
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.card,
      // No app bar title: the header below shows the record's title and
      // type, so they are not repeated.
      appBar: AppBar(
        backgroundColor: AppColors.card,
        actions: [
          if (_deleting)
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else ...[
            if (doc.labResults.isNotEmpty)
              IconButton(
                tooltip: 'Trends',
                color: AppColors.primary,
                icon: const Icon(Icons.show_chart),
                onPressed: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => TrendsScreen(initialPerson: PersonFilter.forDocument(doc)))),
              ),
            IconButton(
              tooltip: 'Edit record',
              color: AppColors.primary,
              icon: const Icon(Icons.edit_outlined),
              onPressed: _edit,
            ),
            IconButton(
              tooltip: 'Delete record',
              color: AppColors.error,
              icon: const Icon(Icons.delete_outline),
              onPressed: _confirmDelete,
            ),
          ],
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _Header(doc: doc),
          if (AppScope.of(context).people case final people?) ...[
            const SizedBox(height: 16),
            _PersonTile(doc: doc, people: people.watchAll(), onChange: _changePerson),
          ],
          if (medicinesFirst)
            PrescriptionMedicinesSection(document: doc, showReminders: reminders)
          else ...[const SizedBox(height: 32), ...documentInfo],
          if (_hasText(doc.diagnosis)) _Section(title: 'Diagnosis', children: [_Paragraph(doc.diagnosis!)]),
          if (doc.labResults.isNotEmpty)
            _Section(
              title: 'Test results',
              children: [
                LabResultsTable(results: doc.labResults),
                const MedicalDisclaimer(),
              ],
            ),
          // For the whole report, so it sits apart from the last test.
          if (doc.labResults.isNotEmpty && reminders)
            _Section(
              title: 'Repeat these tests',
              children: [
                MedicinesWatcher(
                  builder: (context, _, list) => RepeatTestReminderAction(document: doc, reminders: list),
                ),
              ],
            ),
          if (doc.medicines.isNotEmpty && !medicinesFirst)
            PrescriptionMedicinesSection(document: doc, showReminders: reminders),
          if (imaging != null && !imaging.isEmpty)
            _Section(
              title: 'Imaging',
              children: _divided([
                if (_hasText(imaging.scanType)) MetadataRow(label: 'Scan type', value: imaging.scanType),
                if (_hasText(imaging.bodyPart)) MetadataRow(label: 'Body part', value: imaging.bodyPart),
                if (_hasText(imaging.findings)) _LabelledParagraph(label: 'Findings', text: imaging.findings!),
                if (_hasText(imaging.impression)) _LabelledParagraph(label: 'Impression', text: imaging.impression!),
              ]),
            ),
          if (bill != null && !bill.isEmpty) _Section(title: 'Bill', children: _billRows(bill)),
          // Always shown: most reports print no follow-up date, and the user
          // still needs a place to add their next visit.
          _Section(
            title: 'Next doctor visit',
            children: _divided([
              if (followUpDate != null)
                MetadataRow(label: 'Next visit', value: formatVisitDateTime(followUpDate, doc.followUpTime))
              else ...[
                const MetadataRow(label: 'Next visit', value: 'Not set'),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: SecondaryButton(
                    label: 'Add next visit date',
                    icon: Icons.event_outlined,
                    onPressed: _deleting ? null : _addNextVisitDate,
                  ),
                ),
              ],
              if (_hasText(doc.followUpInstructions))
                _LabelledParagraph(label: 'Instructions', text: doc.followUpInstructions!),
              if (reminders && followUpVisitDate(doc) != null)
                MedicinesWatcher(
                  builder: (context, _, list) => FollowUpReminderAction(document: doc, reminders: list),
                ),
            ]),
          ),
          if (_hasText(doc.testsOrdered)) _Section(title: 'Tests ordered', children: [_Paragraph(doc.testsOrdered!)]),
          if (_hasText(doc.notes)) _Section(title: 'Notes', children: [_Paragraph(doc.notes!)]),
          if (medicinesFirst) ...[const SizedBox(height: 24), ...documentInfo],
          if (_hasText(doc.extractedText)) ...[const SizedBox(height: 24), _ExtractedText(text: doc.extractedText!)],
          if (doc.extractionSource != null) ...[
            const SizedBox(height: 24),
            Text(
              _sourceText(doc.extractionSource!, doc.extractionEngine),
              style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
      // Pinned so the main action stays visible on short screens and
      // with large text.
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: AppColors.card,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: PrimaryButton(
            label: 'Open Original',
            icon: Icons.open_in_new,
            onPressed: _deleting
                ? null
                : () =>
                      Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => DocumentViewerScreen(document: doc))),
          ),
        ),
      ),
    );
  }
}

bool _hasText(String? s) => s != null && s.trim().isNotEmpty;

/// Records read mainly for their medicines.
const _medicinesFirstTypes = {DocumentType.prescription, DocumentType.doctorVisit, DocumentType.dischargeSummary};

String _sourceText(ExtractionSource source, ExtractionEngine? engine) {
  final read = switch (source) {
    ExtractionSource.pdfText => 'read from the PDF text',
    ExtractionSource.ocr => 'read with on-device OCR',
    ExtractionSource.manual => null,
  };
  if (read == null) return 'Details entered manually.';
  final by = switch (engine) {
    ExtractionEngine.onDeviceAi => ', suggested by on-device AI',
    ExtractionEngine.cloudAi => ', suggested by cloud AI',
    ExtractionEngine.rules => ', suggested by built-in rules',
    ExtractionEngine.hybrid => ', suggested by built-in rules and on-device AI',
    null => '',
  };
  return 'Details $read$by, and verified by you.';
}

List<Widget> _divided(List<Widget> rows) => [
  for (final (i, row) in rows.indexed) ...[if (i > 0) const Divider(), row],
];

List<Widget> _billRows(MedicalBill bill) => _divided([
  if (_hasText(bill.billNumber)) MetadataRow(label: 'Bill number', value: bill.billNumber),
  for (final item in bill.items) _AmountRow(label: item.description, amount: item.amount),
  if (_hasText(bill.totalAmount)) _AmountRow(label: 'Total', amount: bill.totalAmount, bold: true),
]);

class _Header extends StatelessWidget {
  const _Header({required this.doc});

  final MedicalDocument doc;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final date = doc.documentDate;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(doc.type.icon, color: theme.colorScheme.primary),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (doc.title.trim().toLowerCase() != doc.type.label.toLowerCase()) ...[
                Text(
                  doc.type.label,
                  style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
                ),
                const SizedBox(height: 2),
              ],
              Semantics(
                header: true,
                child: Text(
                  doc.title,
                  style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600, color: AppColors.navy),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                date == null ? 'Date not specified' : formatLongDate(date),
                style: date == null ? muted?.copyWith(fontStyle: FontStyle.italic) : muted,
              ),
              if (_hasText(doc.hospital)) Text(doc.hospital!, style: muted),
              if (isRealDoctor(doc.doctor)) Text(doc.doctor!.trim(), style: muted),
            ],
          ),
        ),
      ],
    );
  }
}

/// A titled section card; only built when it has content.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(title),
          _SectionCard(children: children),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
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
            Text(label, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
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

class _ExtractedText extends StatelessWidget {
  const _ExtractedText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        title: const Text('Extracted text'),
        subtitle: const Text('Raw text from the document, for reference'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(
            text,
            style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace', color: AppColors.text),
          ),
        ],
      ),
    );
  }
}

/// Who the record belongs to, with a button to change it.
class _PersonTile extends StatefulWidget {
  const _PersonTile({required this.doc, required this.people, required this.onChange});

  final MedicalDocument doc;
  final Stream<List<Person>> people;
  final VoidCallback onChange;

  @override
  State<_PersonTile> createState() => _PersonTileState();
}

class _PersonTileState extends State<_PersonTile> {
  late final Stream<List<Person>> _people = widget.people;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return StreamBuilder<List<Person>>(
      stream: _people,
      builder: (context, snapshot) {
        final id = widget.doc.personId;
        final person = snapshot.data?.where((p) => p.id == id).firstOrNull;
        final name = id == null ? 'Unassigned' : (person?.displayName ?? '');
        return Container(
          padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const ExcludeSemantics(child: Icon(Icons.person_outline, color: AppColors.primary)),
              const SizedBox(width: 12),
              Expanded(
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Family member',
                        style: theme.textTheme.labelMedium?.copyWith(color: AppColors.textSecondary),
                      ),
                      Text(
                        name,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          fontStyle: id == null ? FontStyle.italic : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              TextButton(
                onPressed: widget.onChange,
                child: Semantics(label: 'Change family member', excludeSemantics: true, child: const Text('Change')),
              ),
            ],
          ),
        );
      },
    );
  }
}

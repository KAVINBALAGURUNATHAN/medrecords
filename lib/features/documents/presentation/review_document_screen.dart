import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/section_header.dart';
import '../../processing/application/document_processing_service.dart';
import '../../processing/domain/extracted_record.dart';
import '../../processing/domain/llm_client.dart';
import '../../processing/domain/source_locator.dart';
import '../../processing/domain/text_extraction.dart';
import '../../processing/presentation/cloud_consent_dialog.dart';
import '../data/document_picker.dart';
import '../domain/document_repository.dart';
import '../domain/document_type.dart';
import '../domain/medical_details.dart';
import '../domain/medical_document.dart';
import 'document_details_screen.dart';
import 'document_viewer_screen.dart';

/// Verification step between extraction and the database.
///
/// RAW EXTRACTION (found / missing / uncertain) -> USER VERIFICATION ->
/// VERIFIED RECORD. Nothing is saved until the user taps Save Record, and
/// Save is blocked while any uncertain value is unconfirmed. Blank fields
/// are saved as NULL, never as placeholder text.
/// Pops with true once the record is saved.
class ReviewDocumentScreen extends StatefulWidget {
  /// Import: extract information from a newly picked file, then review.
  const ReviewDocumentScreen({super.key, required PickedDocument this.document}) : existing = null;

  /// Edit a saved record. Nothing is re-extracted; the stored original file
  /// is never changed.
  const ReviewDocumentScreen.edit({super.key, required MedicalDocument this.existing}) : document = null;

  final PickedDocument? document;
  final MedicalDocument? existing;

  @override
  State<ReviewDocumentScreen> createState() => _ReviewDocumentScreenState();
}

enum _Phase { processing, review }

class _ReviewDocumentScreenState extends State<ReviewDocumentScreen> {
  final _formKey = GlobalKey<FormState>();
  late DocumentPicker _picker;
  DocumentProcessingService? _processing;
  bool _started = false;

  _Phase _phase = _Phase.processing;
  ProcessingStage _stage = ProcessingStage.importing;
  String? _stageDetail;
  ProcessingOutcome? _outcome;
  String? _contentHash;
  bool _saving = false;

  bool _cloudBusy = false;

  /// True only when text was actually read and analysed. Without it, the
  /// screen must not claim a value is "Not found in document".
  bool get _extracted => _outcome != null && _outcome!.problem == null;

  // ---- editable state, seeded from the raw extraction ----
  DocumentType _type = DocumentType.other;
  bool _typeNeedsReview = false;
  String? _typeReason;
  bool _titleEdited = false;
  final _title = TextEditingController();
  late _DateState _date;
  late _DateState _followUpDate;
  late _DateState _reportDate;

  /// Doctor's role and label exactly as the document states them; null
  /// when the document gives no role (never inferred).
  String? _doctorRole;
  String? _doctorSourceLabel;
  late Map<_F, _TextState> _text;
  bool _seeded = false;
  final _labs = <_LabRowState>[];
  final _meds = <_MedRowState>[];
  late _GroupState _imagingGroup;
  late _GroupState _billGroup;
  final _billItems = <_BillItemState>[];

  @override
  void initState() {
    super.initState();
    if (widget.existing case final doc?) {
      _seed(_recordFrom(doc), typeFromRecord: true);
      _phase = _Phase.review;
      _started = true; // nothing to process
    } else {
      _seed(const ExtractedRecord.empty(), typeFromRecord: false);
    }
  }

  bool get _editing => widget.existing != null;

  /// While the on-device AI reads: when it started (for the timer).
  DateTime? _aiStartedAt;
  Timer? _aiTicker;

  /// A saved record as the starting point for editing: every saved value,
  /// nothing flagged (the user verified it when saving).
  static ExtractedRecord _recordFrom(MedicalDocument d) => ExtractedRecord(
        type: ExtractedField.found(d.type),
        title: ExtractedField.of(d.title),
        date: ExtractedField.of(d.documentDate),
        reportDate: ExtractedField.of(d.reportDate),
        doctor: ExtractedField.of(d.doctor),
        doctorRole: d.doctorRole,
        doctorSourceLabel: d.doctorSourceLabel,
        hospital: ExtractedField.of(d.hospital),
        facilityLocation: ExtractedField.of(d.facilityLocation),
        patientName: ExtractedField.of(d.patientName),
        patientAge: ExtractedField.of(d.patientAge),
        patientSex: ExtractedField.of(d.patientSex),
        patientIdNumber: ExtractedField.of(d.patientIdNumber),
        visitId: ExtractedField.of(d.visitId),
        department: ExtractedField.of(d.department),
        diagnosis: ExtractedField.of(d.diagnosis),
        notes: ExtractedField.of(d.notes),
        followUpDate: ExtractedField.of(d.followUpDate),
        followUpInstructions: ExtractedField.of(d.followUpInstructions),
        testsOrdered: ExtractedField.of(d.testsOrdered),
        labResults: [for (final l in d.labResults) ExtractedItem(l)],
        medicines: [for (final m in d.medicines) ExtractedItem(m)],
        imaging: ExtractedField.of(d.imaging),
        bill: ExtractedField.of(d.bill),
      );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _picker = scope.picker;
    _processing = scope.processing;
    if (!_started) {
      _started = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _process());
    }
  }

  @override
  void dispose() {
    _title.dispose();
    for (final s in _text.values) {
      s.dispose();
    }
    for (final r in _labs) {
      r.dispose();
    }
    for (final r in _meds) {
      r.dispose();
    }
    for (final r in _billItems) {
      r.dispose();
    }
    _aiTicker?.cancel();
    // Saved or cancelled, the picker's temporary copy is no longer needed.
    if (widget.document case final d?) _picker.discard(d);
    super.dispose();
  }

  // ------------------------------------------------------------ processing

  void _setStage(ProcessingStage stage, [String? detail]) {
    if (!mounted) return;
    setState(() {
      _stage = stage;
      _stageDetail = detail;
    });
  }

  Future<void> _process() async {
    final processing = _processing;
    if (processing == null) {
      _seed(const ExtractedRecord.empty(), typeFromRecord: false);
      setState(() => _phase = _Phase.review);
      return;
    }

    _setStage(ProcessingStage.importing);
    try {
      _contentHash = await processing.fingerprint(widget.document!.path);
      final existing = await processing.findDuplicate(_contentHash!);
      if (existing != null && mounted) {
        final proceed = await _askAboutDuplicate(existing);
        if (!proceed) return;
      }
    } catch (e) {
      // Duplicate detection is a convenience; never block the import on it.
      AppLogger.error('duplicate_check', e);
    }

    final ProcessingOutcome outcome;
    try {
      outcome = await processing.analyze(
        widget.document!.path,
        widget.document!.kind,
        onProgress: _setStage,
        onAiStarted: () {
          if (!mounted) return;
          setState(() => _aiStartedAt = DateTime.now());
          _aiTicker = Timer.periodic(const Duration(seconds: 1), (_) {
            if (mounted) setState(() {});
          });
        },
      );
    } finally {
      _aiTicker?.cancel();
      _aiTicker = null;
      _aiStartedAt = null;
    }
    if (!mounted) return;
    _setStage(ProcessingStage.ready);
    setState(() {
      _outcome = outcome;
      _seed(outcome.record, typeFromRecord: true);
      _phase = _Phase.review;
    });
  }

  /// Returns true to continue importing.
  Future<bool> _askAboutDuplicate(MedicalDocument existing) async {
    final choice = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.content_copy_outlined, color: AppColors.primary),
        title: const Text('Possible duplicate document found.'),
        content: Text(
          'This file is identical to "${existing.title}"'
          '${existing.documentDate == null ? '' : ' (${formatLongDate(existing.documentDate!)})'}'
          ', which is already in your records.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, 'cancel'), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, 'view'), child: const Text('View Existing')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Navigator.pop(context, 'import'),
            child: const Text('Import Anyway'),
          ),
        ],
      ),
    );
    if (!mounted) return false;
    switch (choice) {
      case 'import':
        return true;
      case 'view':
        Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => DocumentDetailsScreen(document: existing),
        ));
        return false;
      default:
        Navigator.of(context).pop(false);
        return false;
    }
  }

  void _seed(ExtractedRecord r, {required bool typeFromRecord}) {
    _type = r.type.value ?? DocumentType.other;
    _typeNeedsReview = r.type.isUncertain;
    _typeReason = r.type.reason;
    if (!typeFromRecord) {
      _type = DocumentType.other;
      _typeNeedsReview = false;
    }
    _title.text = r.title.value ?? _type.label;
    _titleEdited = r.title.value != null;
    _date = _DateState(r.date);
    _followUpDate = _DateState(r.followUpDate);
    _reportDate = _DateState(r.reportDate);
    _doctorRole = r.doctorRole;
    _doctorSourceLabel = r.doctorSourceLabel;

    if (_seeded) {
      for (final s in _text.values) {
        s.dispose();
      }
      for (final r in _labs) {
        r.dispose();
      }
      for (final r in _meds) {
        r.dispose();
      }
      for (final r in _billItems) {
        r.dispose();
      }
    }
    _seeded = true;
    _text = {
      _F.doctor: _TextState(r.doctor),
      _F.hospital: _TextState(r.hospital),
      _F.location: _TextState(r.facilityLocation),
      _F.patient: _TextState(r.patientName),
      _F.age: _TextState(r.patientAge),
      _F.sex: _TextState(r.patientSex),
      _F.patientId: _TextState(r.patientIdNumber),
      _F.visitId: _TextState(r.visitId),
      _F.department: _TextState(r.department),
      _F.diagnosis: _TextState(r.diagnosis),
      _F.notes: _TextState(r.notes),
      _F.followUp: _TextState(r.followUpInstructions),
      _F.testsOrdered: _TextState(r.testsOrdered),
      _F.scanType: _TextState(ExtractedField.of(r.imaging.value?.scanType)),
      _F.bodyPart: _TextState(ExtractedField.of(r.imaging.value?.bodyPart)),
      _F.findings: _TextState(ExtractedField.of(r.imaging.value?.findings)),
      _F.impression: _TextState(ExtractedField.of(r.imaging.value?.impression)),
      _F.billNumber: _TextState(ExtractedField.of(r.bill.value?.billNumber)),
      _F.billTotal: _TextState(ExtractedField.of(r.bill.value?.totalAmount)),
    };
    _imagingGroup = _GroupState(r.imaging.reason);
    _billGroup = _GroupState(r.bill.reason);
    _labs
      ..clear()
      ..addAll(r.labResults.map(_LabRowState.fromExtracted));
    _meds
      ..clear()
      ..addAll(r.medicines.map(_MedRowState.fromExtracted));
    _billItems
      ..clear()
      ..addAll((r.bill.value?.items ?? const []).map(_BillItemState.fromItem));
  }

  // ------------------------------------------------------------ type rules

  bool get _showsLabs => _type == DocumentType.labReport;
  bool get _showsMeds => const {
        DocumentType.prescription,
        DocumentType.doctorVisit,
        DocumentType.dischargeSummary,
      }.contains(_type);
  bool get _showsImaging => _type == DocumentType.scan;
  bool get _showsBill => _type == DocumentType.invoice;

  /// Report date and hospital identifiers: shown for reports, or whenever
  /// the document has them.
  bool get _showsIds =>
      _showsLabs ||
      _showsImaging ||
      _type == DocumentType.dischargeSummary ||
      _reportDate.value != null ||
      !_text[_F.patientId]!.isEmpty ||
      !_text[_F.visitId]!.isEmpty;
  bool get _showsTestsOrdered =>
      _type == DocumentType.doctorVisit || !_text[_F.testsOrdered]!.isEmpty;

  /// Unconfirmed uncertain values that apply to the chosen type.
  int get _pending {
    var n = _typeNeedsReview ? 1 : 0;
    n += _date.needsReview ? 1 : 0;
    n += _followUpDate.needsReview ? 1 : 0;
    for (final e in _text.entries) {
      if (_isImagingField(e.key) || _isBillField(e.key)) continue;
      if (e.value.needsReview) n++;
    }
    if (_showsLabs) n += _labs.where((r) => r.needsReview).length;
    if (_showsMeds) n += _meds.where((r) => r.needsReview).length;
    if (_showsImaging && _imagingGroup.needsReview) n++;
    if (_showsBill && _billGroup.needsReview) n++;
    return n;
  }

  static bool _isImagingField(_F f) =>
      const {_F.scanType, _F.bodyPart, _F.findings, _F.impression}.contains(f);
  static bool _isBillField(_F f) => const {_F.billNumber, _F.billTotal}.contains(f);

  void _setType(DocumentType type) {
    setState(() {
      _type = type;
      _typeNeedsReview = false;
      if (!_titleEdited) _title.text = type.label;
    });
  }

  Future<void> _pickDate(_DateState state, {required String help}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: state.value ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      helpText: help,
    );
    if (picked != null) {
      setState(() {
        state.value = picked;
        state.confirmed = true;
      });
    }
  }

  // ---------------------------------------------------------------- saving

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      _snack('Some required values are empty. Please complete the highlighted fields.');
      return;
    }
    final pending = _pending;
    if (pending > 0) {
      _snack(pending == 1
          ? 'Please confirm or correct the highlighted item before saving.'
          : 'Please confirm or correct the $pending highlighted items before saving.');
      return;
    }

    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    try {
      final documents = AppScope.of(context).documents;
      if (widget.existing case final doc?) {
        await documents.updateDocument(doc, _buildMetadata());
      } else {
        await documents.importDocument(sourcePath: widget.document!.path, metadata: _buildMetadata());
      }
      navigator.pop(true);
    } on UnsupportedDocumentFormatException {
      if (!mounted) return;
      setState(() => _saving = false);
      await showErrorDialog(
        context,
        title: 'Unable to import this file.',
        message: 'Only PDF files and images (JPG, PNG or WebP) are supported.',
        canRetry: false,
      );
    } catch (e) {
      AppLogger.error('document_save', e);
      if (!mounted) return;
      setState(() => _saving = false);
      final retry = await showErrorDialog(
        context,
        title: 'Unable to import this file.',
        message: 'The record was not saved. Please try again.',
      );
      if (retry && mounted) await _save();
    }
  }

  /// Saves only the original file (plus its text, for search) without
  /// reviewing details. Nothing unconfirmed is stored; details can be added
  /// later with Edit.
  Future<void> _saveFileOnly() async {
    final ok = await showConfirmationDialog(
      context,
      title: 'Save without details?',
      message: 'Only the file, its type and its title are saved. None of the suggested details are kept. '
          'You can add details later with Edit.',
      confirmLabel: 'Save file only',
    );
    if (!ok || !mounted) return;
    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    try {
      await AppScope.of(context).documents.importDocument(
            sourcePath: widget.document!.path,
            metadata: NewDocumentMetadata(
              type: _typeNeedsReview ? DocumentType.other : _type,
              title: _title.text.trim().isEmpty ? _type.label : _title.text.trim(),
              extractedText: _outcome?.extraction?.text,
              extractionSource: ExtractionSource.manual,
              contentHash: _contentHash,
            ),
          );
      navigator.pop(true);
    } catch (e) {
      AppLogger.error('save_file_only', e);
      if (!mounted) return;
      setState(() => _saving = false);
      _snack('The file could not be saved. Please try again.');
    }
  }

  NewDocumentMetadata _buildMetadata() {
    String? t(_F f) => _blankToNull(_text[f]!.controller.text);
    final outcome = _outcome;
    return NewDocumentMetadata(
      type: _type,
      title: _title.text,
      documentDate: _date.value,
      doctor: t(_F.doctor),
      doctorRole: t(_F.doctor) == null ? null : _doctorRole,
      doctorSourceLabel: t(_F.doctor) == null ? null : _doctorSourceLabel,
      hospital: t(_F.hospital),
      facilityLocation: t(_F.location),
      patientName: t(_F.patient),
      patientAge: t(_F.age),
      patientSex: t(_F.sex),
      patientIdNumber: t(_F.patientId),
      visitId: t(_F.visitId),
      reportDate: _reportDate.value,
      department: t(_F.department),
      diagnosis: t(_F.diagnosis),
      notes: t(_F.notes),
      followUpDate: _followUpDate.value,
      followUpInstructions: t(_F.followUp),
      testsOrdered: _showsTestsOrdered ? t(_F.testsOrdered) : null,
      extractedText: widget.existing?.extractedText ?? outcome?.extraction?.text,
      extractionSource: widget.existing != null
          ? widget.existing!.extractionSource
          : outcome?.source ?? ExtractionSource.manual,
      extractionEngine: widget.existing != null
          ? widget.existing!.extractionEngine
          : (outcome == null || outcome.problem != null || outcome.record.fieldCount == 0)
              ? null
              : outcome.engine,
      contentHash: _contentHash,
      // Editing keeps the record's family member.
      personId: widget.existing?.personId,
      labResults: _showsLabs ? [for (final r in _labs) if (!r.isBlank) r.toResult()] : const [],
      medicines: _showsMeds ? [for (final r in _meds) if (!r.isBlank) r.toMedicine()] : const [],
      imaging: _showsImaging
          ? ImagingReport(
              scanType: t(_F.scanType),
              bodyPart: t(_F.bodyPart),
              findings: t(_F.findings),
              impression: t(_F.impression),
            )
          : null,
      bill: _showsBill
          ? MedicalBill(
              billNumber: t(_F.billNumber),
              totalAmount: t(_F.billTotal),
              items: [for (final i in _billItems) if (!i.isBlank) i.toItem()],
            )
          : null,
    );
  }

  static String? _blankToNull(String s) => s.trim().isEmpty ? null : s.trim();

  /// What "Read with cloud AI" would send, or null when it is not offered.
  /// Offered only for a new import, when this build has cloud reading, and
  /// when it could help: the document is a photo, important details are
  /// missing or uncertain, or the text is poor.
  CloudInput? get _cloudOffer {
    final o = _outcome;
    final processing = _processing;
    final picked = widget.document;
    if (o == null || picked == null || processing == null || !processing.cloudAvailable) return null;
    if (o.engine == ExtractionEngine.cloudAi) return null;
    final input = processing.cloudInputFor(o, picked.kind);
    if (input == null) return null;
    final r = o.record;
    final helps = picked.kind == DocumentFileKind.image ||
        o.problem != null ||
        o.poorQuality ||
        r.fieldCount == 0 ||
        r.uncertainCount > 0 ||
        !r.date.isFound ||
        (!r.doctor.isFound && !r.hospital.isFound);
    return helps ? input : null;
  }

  /// Per-document, explicit consent every time, naming what is sent (the
  /// extracted text, or the photo when the text is unusable). Replaces the
  /// current suggestions on success; never saves.
  Future<void> _useCloud() async {
    final outcome = _outcome!;
    final picked = widget.document!;
    final input = _cloudOffer;
    if (input == null) return;
    final consent = await showCloudConsentDialog(
      context,
      input: input,
      characterCount: outcome.extraction?.text.length ?? 0,
    );
    if (!consent || !mounted) return;
    setState(() => _cloudBusy = true);
    try {
      final updated = await _processing!.analyzeWithCloud(outcome, path: picked.path, kind: picked.kind);
      if (!mounted) return;
      setState(() {
        _outcome = updated;
        _seed(updated.record, typeFromRecord: true);
        _cloudBusy = false;
      });
      _snack('Updated with cloud AI suggestions. Please verify them before saving.');
    } on LlmException catch (e) {
      if (!mounted) return;
      setState(() => _cloudBusy = false);
      await showErrorDialog(
        context,
        title: 'Cloud AI could not read this document.',
        message: '${e.message}. Your current suggestions are unchanged.',
        canRetry: false,
      );
    } catch (e) {
      AppLogger.error('cloud_llm', e);
      if (!mounted) return;
      setState(() => _cloudBusy = false);
      await showErrorDialog(
        context,
        title: 'Cloud AI could not read this document.',
        message: 'Your current suggestions are unchanged.',
        canRetry: false,
      );
    }
  }

  void _snack(String message) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  // ----------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final busy = _saving || _phase == _Phase.processing;
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: AppColors.card,
        appBar: AppBar(
          backgroundColor: AppColors.card,
          title: Text(_editing ? 'Edit Medical Record' : 'Review Medical Record'),
          leading: IconButton(
            tooltip: 'Cancel',
            icon: const Icon(Icons.close),
            onPressed: _saving ? null : () => Navigator.pop(context, false),
          ),
        ),
        body: _phase == _Phase.processing
            ? _ProgressView(
                stage: _stage,
                detail: _stageDetail,
                aiElapsed: _aiStartedAt == null ? null : DateTime.now().difference(_aiStartedAt!),
                onUseRules: _processing?.skipAi,
              )
            : Form(key: _formKey, child: _buildForm()),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            decoration: const BoxDecoration(
              color: AppColors.card,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    label: 'Cancel',
                    onPressed: _saving ? null : () => Navigator.pop(context, false),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: PrimaryButton(
                    label: _editing ? 'Save changes' : 'Save Record',
                    loadingLabel: 'Saving…',
                    loading: _saving,
                    onPressed: busy ? null : _save,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    final pending = _pending;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        if (_editing)
          const _InfoLine('Editing a saved record. Changes are saved only when you tap Save changes.')
        else
          _VerifyBanner(outcome: _outcome, pending: pending),
        if (_cloudOffer != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: _cloudBusy
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                      SizedBox(width: 12),
                      Text('Reading with cloud AI…'),
                    ]),
                  )
                : TextButton.icon(
                    onPressed: _saving ? null : _useCloud,
                    icon: const Icon(Icons.cloud_outlined),
                    label: const Text('Read with cloud AI'),
                  ),
          ),
        ],
        const SizedBox(height: 16),
        if (widget.document case final picked?) ...[
          _Preview(document: picked, picker: _picker),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => _PickedOriginalScreen(document: picked, picker: _picker),
              )),
              icon: const Icon(Icons.open_in_new),
              label: Text(picked.kind == DocumentFileKind.pdf ? 'View PDF' : 'View image'),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _saving ? null : _saveFileOnly,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Save file only, add details later'),
            ),
          ),
        ] else if (widget.existing case final doc?)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => DocumentViewerScreen(document: doc),
              )),
              icon: const Icon(Icons.open_in_new),
              label: const Text('View original'),
            ),
          ),
        const SizedBox(height: 16),
        const SectionHeader('Document'),
        _StatusFrame(
          label: 'Document type',
          status: _typeNeedsReview ? ExtractionStatus.uncertain : null,
          reason: _typeReason,
          uncertainTitle: 'Other / Needs review',
          onConfirm: () => setState(() => _typeNeedsReview = false),
          confirmLabel: 'Keep as Other',
          child: DropdownButtonFormField<DocumentType>(
            initialValue: _type,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Type'),
            items: [
              for (final t in DocumentType.values) DropdownMenuItem(value: t, child: Text(t.label)),
            ],
            onChanged: _saving ? null : (t) => _setType(t!),
          ),
        ),
        _gap,
        TextFormField(
          controller: _title,
          enabled: !_saving,
          maxLength: 200,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Title'),
          onChanged: (_) => _titleEdited = true,
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
        ),
        _gap,
        _textField(_F.hospital, 'Hospital / Clinic', addLabel: 'Add hospital'),
        _gap,
        _textField(_F.location, 'Hospital / Lab location'),
        _gap,
        _textField(_F.department, 'Department'),
        _gap,
        _textField(_F.patient, 'Patient name'),
        _gap,
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: _textField(_F.age, 'Age')),
          const SizedBox(width: 12),
          Expanded(child: _textField(_F.sex, 'Gender')),
        ]),
        _gap,
        _textField(
          _F.doctor,
          _doctorRole == null || _doctorRole == 'Doctor' ? 'Doctor' : 'Doctor / $_doctorRole',
          addLabel: 'Add doctor',
        ),
        if (!_text[_F.doctor]!.isEmpty)
          _InfoLine(
            _doctorSourceLabel != null
                ? 'Source label: $_doctorSourceLabel'
                : 'Role not specified in the document',
          ),
        _gap,
        _dateField(_showsLabs ? 'Date / Collection date' : 'Date', _date, help: 'Document date'),
        if (_showsIds) ...[
          _gap,
          _dateField('Report date', _reportDate, help: 'Report date'),
          _gap,
          _textField(_F.patientId, 'UHID / MR number'),
          _gap,
          _textField(_F.visitId, 'Visit ID'),
        ],
        if (_showsLabs) ..._labSection(),
        if (_showsMeds) ..._medSection(),
        if (_showsImaging) ..._imagingSection(),
        if (_showsBill) ..._billSection(),
        const SizedBox(height: 24),
        const SectionHeader('Notes and follow-up'),
        _textField(_F.diagnosis, 'Diagnosis (only if written in the document)', multiline: true),
        _gap,
        if (_showsTestsOrdered) ...[
          _textField(_F.testsOrdered, 'Tests ordered', multiline: true),
          _gap,
        ],
        _dateField('Follow-up date', _followUpDate, help: 'Follow-up date'),
        _gap,
        _textField(_F.followUp, 'Follow-up instructions', multiline: true),
        _gap,
        _textField(_F.notes, 'Notes', multiline: true),
      ],
    );
  }

  static const _gap = SizedBox(height: 16);

  Widget _textField(_F f, String label, {String? addLabel, bool multiline = false}) {
    final s = _text[f]!;
    return _StatusFrame(
      label: label,
      status: _extracted ? s.status : null,
      reason: s.reason,
      confirmed: s.confirmed,
      onConfirm: () => setState(() => s.confirmed = true),
      child: TextFormField(
        controller: s.controller,
        enabled: !_saving,
        minLines: 1,
        maxLines: multiline ? 5 : 1,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: label,
          hintText: 'Not specified',
          suffixIcon: _sourceButton(label, s.controller),
        ),
        onChanged: (_) => setState(() => s.confirmed = true),
      ),
    );
  }

  // ------------------------------------------------------------ evidence

  /// The document text the values were read from (import or saved record).
  String? get _sourceText => widget.existing?.extractedText ?? _outcome?.extraction?.text;

  /// "Where is this in the document?" for a filled field.
  Widget? _sourceButton(String label, TextEditingController c) {
    final text = _sourceText;
    if (text == null || text.trim().isEmpty || c.text.trim().isEmpty) return null;
    return IconButton(
      tooltip: 'Show where "$label" is in the document',
      icon: const Icon(Icons.find_in_page_outlined, color: AppColors.primary),
      onPressed: () => _showSource(label, c.text.trim(), text),
    );
  }

  Future<void> _showSource(String label, String value, String text) {
    final matches = SourceLocator(text).find(value);
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => _SourceSheet(label: label, value: value, matches: matches),
    );
  }

  Widget _dateField(String label, _DateState s, {required String help}) {
    return _StatusFrame(
      label: label,
      status: _extracted ? s.status : null,
      reason: s.reason,
      confirmed: s.confirmed,
      onConfirm: () => setState(() => s.confirmed = true),
      child: InkWell(
        onTap: _saving ? null : () => _pickDate(s, help: help),
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            suffixIcon: s.value == null
                ? const Icon(Icons.calendar_today_outlined)
                : IconButton(
                    tooltip: 'Clear $label',
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() {
                      s.value = null;
                      s.confirmed = true;
                    }),
                  ),
          ),
          child: Text(
            s.value == null ? 'Not specified' : formatLongDate(s.value!),
            style: TextStyle(
              color: s.value == null ? AppColors.textSecondary : AppColors.text,
              fontSize: 16,
            ),
          ),
        ),
      ),
    );
  }

  /// Index of an earlier row with the same test (ignoring a ", SERUM"-type
  /// suffix and punctuation), result and unit. Reports often repeat a test
  /// in several panels; both rows are kept, and the repeat is labelled.
  int? _repeatOf(int i) {
    String key(_LabRowState r) => [
          r.name.text
              .toLowerCase()
              .replaceAll(RegExp(r',?\s*(serum|plasma|blood|urine)\s*$'), '')
              .replaceAll(RegExp(r'[^a-z0-9]+'), ''),
          r.value.text.trim(),
          r.unit.text.trim().toLowerCase(),
        ].join('|');
    final k = key(_labs[i]);
    if (_labs[i].value.text.trim().isEmpty) return null;
    for (var j = 0; j < i; j++) {
      if (key(_labs[j]) == k) return j;
    }
    return null;
  }

  List<Widget> _labSection() => [
        const SizedBox(height: 24),
        const SectionHeader('Test results'),
        if (_labs.isEmpty) const _EmptyListHint('No test results were found. Add them if needed.'),
        for (final (i, row) in _labs.indexed)
          _RowCard(
            title: switch (_repeatOf(i)) {
              final j? => 'Test ${i + 1} · repeated (same as Test ${j + 1})',
              null => 'Test ${i + 1}',
            },
            uncertainReason: row.uncertainReason,
            confirmed: row.confirmed,
            onConfirm: () => setState(() => row.confirmed = true),
            onRemove: () => setState(() => _labs.removeAt(i).dispose()),
            children: [
              _rowField(row.name, 'Test name', required: true, onEdit: () => row.confirmed = true, showSource: true),
              Row(children: [
                Expanded(child: _rowField(row.value, 'Result', required: true, onEdit: () => row.confirmed = true)),
                const SizedBox(width: 8),
                Expanded(child: _rowField(row.unit, 'Unit', onEdit: () => row.confirmed = true)),
              ]),
              _rowField(row.range, 'Reference range', onEdit: () => row.confirmed = true),
              _rowField(row.method, 'Method', onEdit: () => row.confirmed = true),
            ],
          ),
        _AddButton(label: 'Add test result', onPressed: () => setState(() => _labs.add(_LabRowState.blank()))),
      ];

  List<Widget> _medSection() => [
        const SizedBox(height: 24),
        const SectionHeader('Medicines'),
        if (_meds.isEmpty) const _EmptyListHint('No medicines were found. Add them if needed.'),
        for (final (i, row) in _meds.indexed)
          _RowCard(
            title: 'Medicine ${i + 1}',
            uncertainReason: row.uncertainReason,
            confirmed: row.confirmed,
            onConfirm: () => setState(() => row.confirmed = true),
            onRemove: () => setState(() => _meds.removeAt(i).dispose()),
            children: [
              _rowField(row.name, 'Medicine name', required: true, onEdit: () => row.confirmed = true),
              Row(children: [
                Expanded(child: _rowField(row.dosage, 'Dosage', onEdit: () => row.confirmed = true)),
                const SizedBox(width: 8),
                Expanded(child: _rowField(row.duration, 'Duration', onEdit: () => row.confirmed = true)),
              ]),
              _rowField(row.frequency, 'Frequency', onEdit: () => row.confirmed = true),
              _rowField(row.instructions, 'Instructions', onEdit: () => row.confirmed = true),
            ],
          ),
        _AddButton(label: 'Add medicine', onPressed: () => setState(() => _meds.add(_MedRowState.blank()))),
      ];

  List<Widget> _imagingSection() => [
        const SizedBox(height: 24),
        const SectionHeader('Imaging report'),
        _GroupFrame(
          group: _imagingGroup,
          onConfirm: () => setState(() => _imagingGroup.confirmed = true),
          children: [
            _textField(_F.scanType, 'Scan type'),
            _gap,
            _textField(_F.bodyPart, 'Body part'),
            _gap,
            _textField(_F.findings, 'Findings', multiline: true),
            _gap,
            _textField(_F.impression, 'Impression', multiline: true),
          ],
        ),
      ];

  List<Widget> _billSection() => [
        const SizedBox(height: 24),
        const SectionHeader('Bill'),
        _GroupFrame(
          group: _billGroup,
          onConfirm: () => setState(() => _billGroup.confirmed = true),
          children: [
            _textField(_F.billNumber, 'Bill number'),
            _gap,
            for (final (i, item) in _billItems.indexed)
              _RowCard(
                title: 'Item ${i + 1}',
                onRemove: () => setState(() => _billItems.removeAt(i).dispose()),
                children: [
                  _rowField(item.description, 'Description', required: true),
                  _rowField(item.amount, 'Amount'),
                ],
              ),
            _AddButton(label: 'Add item', onPressed: () => setState(() => _billItems.add(_BillItemState.blank()))),
            _gap,
            _textField(_F.billTotal, 'Total amount'),
          ],
        ),
      ];

  Widget _rowField(
    TextEditingController c,
    String label, {
    bool required = false,
    VoidCallback? onEdit,
    bool showSource = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: TextFormField(
        controller: c,
        enabled: !_saving,
        decoration: InputDecoration(
          labelText: required ? '$label *' : label,
          isDense: true,
          suffixIcon: showSource ? _sourceButton(label, c) : null,
        ),
        onChanged: (_) => setState(() => onEdit?.call()),
        validator: required ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null : null,
      ),
    );
  }
}

// ---------------------------------------------------------------- state

enum _F {
  doctor, hospital, location, patient, age, sex, patientId, visitId, department, diagnosis, notes, followUp, testsOrdered,
  scanType, bodyPart, findings, impression, billNumber, billTotal,
}

class _TextState {
  _TextState(ExtractedField<String> f)
      : controller = TextEditingController(text: f.value ?? ''),
        status = f.status,
        reason = f.reason;

  final TextEditingController controller;
  final ExtractionStatus status;
  final String? reason;

  /// The user explicitly confirmed or edited the value.
  bool confirmed = false;

  bool get needsReview => status == ExtractionStatus.uncertain && !confirmed;
  bool get isEmpty => controller.text.trim().isEmpty;
  void dispose() => controller.dispose();
}

class _DateState {
  _DateState(ExtractedField<DateTime> f)
      : value = f.value,
        status = f.status,
        reason = f.reason;

  DateTime? value;
  final ExtractionStatus status;
  final String? reason;
  bool confirmed = false;

  bool get needsReview => status == ExtractionStatus.uncertain && !confirmed;
}

class _GroupState {
  _GroupState(this.uncertainReason);
  final String? uncertainReason;
  bool confirmed = false;
  bool get needsReview => uncertainReason != null && !confirmed;
}

class _LabRowState {
  _LabRowState(LabResult r, this.uncertainReason, {this.flag})
      : name = TextEditingController(text: r.testName),
        value = TextEditingController(text: r.value ?? ''),
        unit = TextEditingController(text: r.unit ?? ''),
        range = TextEditingController(text: r.referenceRange ?? ''),
        method = TextEditingController(text: r.method ?? '');

  factory _LabRowState.fromExtracted(ExtractedItem<LabResult> i) =>
      _LabRowState(i.value, i.uncertainReason, flag: i.value.flag);

  factory _LabRowState.blank() => _LabRowState(const LabResult(testName: ''), null)..confirmed = true;

  final TextEditingController name, value, unit, range, method;
  final String? flag;
  final String? uncertainReason;
  bool confirmed = false;

  bool get needsReview => uncertainReason != null && !confirmed;
  bool get isBlank => name.text.trim().isEmpty && value.text.trim().isEmpty;

  LabResult toResult() => LabResult(
        testName: name.text.trim(),
        value: _orNull(value),
        unit: _orNull(unit),
        referenceRange: _orNull(range),
        flag: flag,
        method: _orNull(method),
      );

  void dispose() {
    for (final c in [name, value, unit, range, method]) {
      c.dispose();
    }
  }
}

class _MedRowState {
  _MedRowState(Medicine m, this.uncertainReason)
      : name = TextEditingController(text: m.name),
        dosage = TextEditingController(text: m.dosage ?? ''),
        frequency = TextEditingController(text: m.frequency ?? ''),
        duration = TextEditingController(text: m.duration ?? ''),
        instructions = TextEditingController(text: m.instructions ?? '');

  factory _MedRowState.fromExtracted(ExtractedItem<Medicine> i) =>
      _MedRowState(i.value, i.uncertainReason);

  factory _MedRowState.blank() => _MedRowState(const Medicine(name: ''), null)..confirmed = true;

  final TextEditingController name, dosage, frequency, duration, instructions;
  final String? uncertainReason;
  bool confirmed = false;

  bool get needsReview => uncertainReason != null && !confirmed;
  bool get isBlank => name.text.trim().isEmpty;

  Medicine toMedicine() => Medicine(
        name: name.text.trim(),
        dosage: _orNull(dosage),
        frequency: _orNull(frequency),
        duration: _orNull(duration),
        instructions: _orNull(instructions),
      );

  void dispose() {
    for (final c in [name, dosage, frequency, duration, instructions]) {
      c.dispose();
    }
  }
}

class _BillItemState {
  _BillItemState(BillItem i)
      : description = TextEditingController(text: i.description),
        amount = TextEditingController(text: i.amount ?? '');

  factory _BillItemState.fromItem(BillItem i) => _BillItemState(i);
  factory _BillItemState.blank() => _BillItemState(const BillItem(description: ''));

  final TextEditingController description, amount;
  bool get isBlank => description.text.trim().isEmpty;
  BillItem toItem() => BillItem(description: description.text.trim(), amount: _orNull(amount));

  void dispose() {
    description.dispose();
    amount.dispose();
  }
}

String? _orNull(TextEditingController c) {
  final t = c.text.trim();
  return t.isEmpty ? null : t;
}

// -------------------------------------------------------------- widgets

/// Calm amber for "please check", never error red.
const _uncertainBg = Color(0xFFFFF8E8);
const _uncertainBorder = Color(0xFFEBCB8B);
const _uncertainText = Color(0xFF6B4A00);

/// Wraps a field with its extraction status:
/// found -> small blue check; missing -> neutral "Not found" note;
/// uncertain -> amber box with reason and a Confirm button.
class _StatusFrame extends StatelessWidget {
  const _StatusFrame({
    required this.label,
    required this.status,
    required this.child,
    required this.onConfirm,
    this.reason,
    this.confirmed = false,
    this.uncertainTitle = 'Needs verification',
    this.confirmLabel = 'Confirm',
  });

  final String label;
  final ExtractionStatus? status;
  final String? reason;
  final bool confirmed;
  final String uncertainTitle;
  final String confirmLabel;
  final VoidCallback onConfirm;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    switch (status) {
      case ExtractionStatus.uncertain when !confirmed:
        return Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _uncertainBg,
            border: Border.all(color: _uncertainBorder),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              child,
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(Icons.help_outline, size: 18, color: _uncertainText),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Text.rich(
                        TextSpan(children: [
                          TextSpan(
                            text: '$uncertainTitle. ',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          if (reason != null) TextSpan(text: reason),
                        ]),
                        style: small?.copyWith(color: _uncertainText),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onConfirm,
                    child: Text(confirmLabel, semanticsLabel: '$confirmLabel $label'),
                  ),
                ],
              ),
            ],
          ),
        );
      case ExtractionStatus.uncertain:
        return _withNote(child, Icons.check, 'Confirmed by you', AppColors.primary, small);
      case ExtractionStatus.found:
        return _withNote(child, Icons.check_circle_outline, 'Found in document', AppColors.primary, small);
      case ExtractionStatus.missing:
        return _withNote(child, Icons.remove_circle_outline, 'Not found in document', AppColors.textSecondary, small);
      case null:
        return child;
    }
  }

  static Widget _withNote(Widget child, IconData icon, String note, Color color, TextStyle? style) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          child,
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Row(children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Flexible(child: Text(note, style: style?.copyWith(color: color))),
            ]),
          ),
        ],
      );
}

class _GroupFrame extends StatelessWidget {
  const _GroupFrame({required this.group, required this.onConfirm, required this.children});

  final _GroupState group;
  final VoidCallback onConfirm;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (group.needsReview)
          _ReviewNote(reason: group.uncertainReason!, onConfirm: onConfirm, label: 'this section'),
        ...children,
      ],
    );
  }
}

class _ReviewNote extends StatelessWidget {
  const _ReviewNote({required this.reason, required this.onConfirm, required this.label});

  final String reason;
  final VoidCallback onConfirm;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(8, 4, 4, 4),
      decoration: BoxDecoration(
        color: _uncertainBg,
        border: Border.all(color: _uncertainBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.help_outline, size: 18, color: _uncertainText),
          const SizedBox(width: 8),
          Expanded(
            child: Text('Needs verification. $reason',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: _uncertainText)),
          ),
          TextButton(
            onPressed: onConfirm,
            child: Text('Confirm', semanticsLabel: 'Confirm $label'),
          ),
        ],
      ),
    );
  }
}

class _RowCard extends StatelessWidget {
  const _RowCard({
    required this.title,
    required this.children,
    required this.onRemove,
    this.uncertainReason,
    this.confirmed = false,
    this.onConfirm,
  });

  final String title;
  final List<Widget> children;
  final VoidCallback onRemove;
  final String? uncertainReason;
  final bool confirmed;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    final needsReview = uncertainReason != null && !confirmed;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
      decoration: BoxDecoration(
        color: needsReview ? _uncertainBg : AppColors.card,
        border: Border.all(color: needsReview ? _uncertainBorder : AppColors.border),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.textSecondary)),
              ),
              IconButton(
                tooltip: 'Remove $title',
                icon: const Icon(Icons.delete_outline, color: AppColors.textSecondary),
                onPressed: onRemove,
              ),
            ],
          ),
          if (needsReview)
            _ReviewNote(reason: uncertainReason!, onConfirm: onConfirm!, label: title),
          ...children,
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(onPressed: onPressed, icon: const Icon(Icons.add), label: Text(label)),
      );
}

/// A small factual note under a field ("Source label: Ref Doctor").
class _InfoLine extends StatelessWidget {
  const _InfoLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6, left: 4),
        child: Row(children: [
          const Icon(Icons.info_outline, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
          ),
        ]),
      );
}

/// The document lines a value was read from, with the value highlighted.
class _SourceSheet extends StatelessWidget {
  const _SourceSheet({required this.label, required this.value, required this.matches});

  final String label;
  final String value;
  final List<SourceMatch> matches;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mono = theme.textTheme.bodyLarge?.copyWith(fontFamily: 'monospace', height: 1.4);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Where "$label" comes from', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            if (matches.isEmpty)
              Text(
                'This exact text is not in the document text. It may have been typed in, read across '
                'several lines, or read differently by the scan. Compare it with the original.',
                style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              )
            else
              for (final m in matches)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Line ${m.lineNumber} of the document text',
                        style: theme.textTheme.labelMedium?.copyWith(color: AppColors.textSecondary)),
                    const SizedBox(height: 4),
                    Text.rich(
                      TextSpan(style: mono, children: [
                        TextSpan(text: m.line.substring(0, m.start)),
                        TextSpan(
                          text: m.line.substring(m.start, m.end),
                          style: const TextStyle(
                            backgroundColor: AppColors.lightBlue,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                        TextSpan(text: m.line.substring(m.end)),
                      ]),
                    ),
                  ]),
                ),
          ],
        ),
      ),
    );
  }
}

class _EmptyListHint extends StatelessWidget {
  const _EmptyListHint(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 4),
        child: Text(text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
      );
}

class _VerifyBanner extends StatelessWidget {
  const _VerifyBanner({required this.outcome, required this.pending});

  final ProcessingOutcome? outcome;
  final int pending;

  String? get _problemText => switch (outcome?.problem) {
        ProcessingProblem.unreadable =>
          'Could not automatically extract information. This file could not be read as a PDF; '
              'it may be damaged or password-protected. You can still save it and enter the details yourself.',
        ProcessingProblem.empty =>
          'Could not automatically extract information. This PDF has no pages.',
        ProcessingProblem.noText =>
          'Could not automatically extract information. No readable text was found. Please enter the details manually.',
        ProcessingProblem.ocrFailed =>
          'Could not automatically extract information. Text recognition failed or is not available on this device. '
              'Please enter the details manually.',
        ProcessingProblem.extractionFailed =>
          'Could not automatically extract information. Please enter the details manually.',
        null => null,
      };

  String? get _sourceText {
    final o = outcome;
    if (o == null || o.problem != null) return null;
    final ex = o.extraction;
    final model = o.cloudModel == null ? '' : ' (${o.cloudModel})';
    final parts = [
      if (o.cloudInput == CloudInput.image)
        'Details read by cloud AI$model from the photo you chose to send. '
            'Each one must be checked against the original.'
      else ...[
        if (ex != null)
          ex.method == ExtractionMethod.ocr
              ? 'Read with on-device text recognition (OCR).'
              : 'Read from the PDF text.',
        switch (o.engine) {
          ExtractionEngine.onDeviceAi => 'Details suggested by on-device AI; nothing left this phone.',
          ExtractionEngine.cloudAi =>
            'Details read by cloud AI$model from the text you chose to send, and checked against it.',
        ExtractionEngine.rules => 'Details suggested by built-in rules.',
        ExtractionEngine.hybrid => 'Details suggested by built-in rules and on-device AI, '
            'checked against the document; nothing left this phone.',
          null => '',
        },
        ?o.aiFallbackReason,
        if (o.rejectedAiValues > 0)
          '${o.rejectedAiValues} AI suggestion${o.rejectedAiValues == 1 ? ' was' : 's were'} discarded because '
              '${o.rejectedAiValues == 1 ? 'it is' : 'they are'} not written in the document.',
        if (o.truncated) 'The document was long, so only its beginning was read by the AI.',
        if (o.poorQuality) 'The scan is hard to read, so values need careful checking.',
        if (ex?.pagesProcessed != null) 'Only the first ${ex!.pagesProcessed} of ${ex.pageCount} pages were read.',
      ],
      if (o.record.fieldCount == 0) 'No details could be recognised; please enter them manually.',
    ];
    return parts.join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final problem = _problemText;
    final source = _sourceText;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.fact_check_outlined, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Please verify the extracted information before saving.',
                  style: theme.textTheme.titleSmall?.copyWith(color: AppColors.navy, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          if (problem != null || source != null) ...[
            const SizedBox(height: 8),
            Text(problem ?? source!, style: theme.textTheme.bodyMedium),
          ],
          if (pending > 0) ...[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                pending == 1 ? '1 item needs your confirmation.' : '$pending items need your confirmation.',
                style: theme.textTheme.bodyMedium?.copyWith(color: _uncertainText, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProgressView extends StatelessWidget {
  const _ProgressView({required this.stage, this.detail, this.aiElapsed, this.onUseRules});

  /// How long the on-device AI has been reading; null when it is not.
  final Duration? aiElapsed;

  /// Stop waiting for the AI and use the built-in rules.
  final VoidCallback? onUseRules;

  final ProcessingStage stage;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Semantics(
            liveRegion: true,
            label: detail ?? stage.label,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final s in ProcessingStage.values)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        SizedBox.square(
                          dimension: 24,
                          child: s.index < stage.index
                              ? const Icon(Icons.check_circle, color: AppColors.primary)
                              : s == stage
                                  ? const Padding(
                                      padding: EdgeInsets.all(2),
                                      child: CircularProgressIndicator(strokeWidth: 2.5),
                                    )
                                  : const Icon(Icons.radio_button_unchecked, color: AppColors.border),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.label,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: s.index <= stage.index ? AppColors.navy : AppColors.textSecondary,
                                  fontWeight: s == stage ? FontWeight.w600 : null,
                                ),
                              ),
                              if (s == stage && detail != null)
                                Text(detail!, style: theme.textTheme.bodySmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                if (aiElapsed case final t?) ...[
                  const SizedBox(height: 16),
                  Text(
                    'On-device AI reading… ${t.inMinutes}:${(t.inSeconds % 60).toString().padLeft(2, '0')}',
                    style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  SecondaryButton(label: 'Use built-in rules now', onPressed: onUseRules),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.document, required this.picker});

  final PickedDocument document;
  final DocumentPicker picker;

  @override
  Widget build(BuildContext context) {
    final content = switch (document.kind) {
      DocumentFileKind.pdf => PdfDocumentViewBuilder.file(
          document.path,
          builder: (context, pdf) => pdf == null
              ? const Center(child: CircularProgressIndicator())
              : PdfPageView(document: pdf, pageNumber: 1),
          errorBuilder: (context, error, _) {
            AppLogger.error('document_preview', error);
            return const _PreviewUnavailable();
          },
        ),
      DocumentFileKind.image => Image(
          image: picker.imagePreview(document),
          fit: BoxFit.contain,
          errorBuilder: (context, error, _) {
            AppLogger.error('document_preview', error);
            return const _PreviewUnavailable();
          },
        ),
    };
    return Semantics(
      label: document.kind == DocumentFileKind.pdf
          ? 'Preview of the first page of the selected PDF'
          : 'Preview of the selected image',
      image: true,
      child: Container(
        height: 200,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          border: Border.all(color: AppColors.border),
        ),
        child: ExcludeSemantics(child: content),
      ),
    );
  }
}

class _PreviewUnavailable extends StatelessWidget {
  const _PreviewUnavailable();

  @override
  Widget build(BuildContext context) => Center(
        child: Text('Preview not available', style: Theme.of(context).textTheme.bodyMedium),
      );
}

/// Full-screen view of the selected (not yet saved) original file.
class _PickedOriginalScreen extends StatelessWidget {
  const _PickedOriginalScreen({required this.document, required this.picker});

  final PickedDocument document;
  final DocumentPicker picker;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Original document')),
      body: switch (document.kind) {
        DocumentFileKind.pdf => PdfViewer.file(
            document.path,
            params: PdfViewerParams(
              backgroundColor: AppColors.background,
              errorBannerBuilder: (context, error, _, _) {
                AppLogger.error('document_render', error);
                return const _PreviewUnavailable();
              },
            ),
          ),
        DocumentFileKind.image => InteractiveViewer(
            minScale: 0.5,
            maxScale: 8,
            child: Center(child: Image(image: picker.imagePreview(document))),
          ),
      },
    );
  }
}

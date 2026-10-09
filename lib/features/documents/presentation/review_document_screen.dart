import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/clock_time.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/section_header.dart';
import '../../medicines/presentation/document_reminders_sheet.dart' show offerRemindersAfterSave;
import '../../people/domain/person.dart';
import '../../people/presentation/person_widgets.dart';
import '../../processing/application/document_processing_service.dart';
import '../../processing/domain/evidence_box.dart';
import '../../processing/domain/extracted_record.dart';
import '../../processing/domain/llm_client.dart';
import '../../processing/domain/medicine_name_matcher.dart';
import '../../processing/domain/multi_document_hint.dart';
import '../../processing/domain/source_locator.dart';
import '../../processing/domain/text_extraction.dart';
import '../../processing/presentation/cloud_consent_dialog.dart';
import '../../processing/presentation/handwriting_consent_sheet.dart';
import '../data/document_picker.dart';
import '../domain/document_repository.dart';
import '../domain/document_type.dart';
import '../domain/medical_details.dart';
import '../domain/medical_document.dart';
import '../../trends/domain/lab_values.dart';
import 'document_details_screen.dart';
import 'document_viewer_screen.dart';
import 'evidence_thumbnail.dart';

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

  /// Tests only: the medicine-name list to use instead of the bundled asset.
  @visibleForTesting
  static MedicineNameMatcher? debugMedicineNames;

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

  /// The person agreed (on the consent sheet) to send this document's page
  /// images; asked once per document.
  bool _imagesConsented = false;

  /// Bundled medicine names for "Did you mean ...?" (loaded once).
  static Future<MedicineNameMatcher>? _matcherLoad;
  MedicineNameMatcher? _matcher;

  /// True only when text was actually read and analysed. Without it, the
  /// screen must not claim a value is "Not found in document".
  bool get _extracted => _outcome != null && _outcome!.problem == null;

  /// The pages of the imported PDF look like separate documents (cached
  /// per outcome).
  bool get _severalDocuments {
    final ex = _outcome?.extraction;
    if (ex == null) return false;
    if (!identical(_severalFor, ex)) {
      _severalFor = ex;
      _several = looksLikeSeveralDocuments(ex.text, ex.pageStartLines);
    }
    return _several;
  }

  TextExtractionResult? _severalFor;
  bool _several = false;

  /// Shown, never blocking, when [_severalDocuments].
  static const severalDocumentsHint =
      'This PDF may contain several documents. You can save it as one record, or add the pages separately later.';

  // ---- editable state, seeded from the raw extraction ----
  DocumentType _type = DocumentType.other;
  bool _typeNeedsReview = false;
  String? _typeReason;
  bool _titleEdited = false;
  final _title = TextEditingController();
  late _DateState _date;
  late _DateState _followUpDate;
  late _TimeState _followUpTime;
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

  /// The family member the record is saved for; null = unassigned.
  int? _personId;
  Stream<List<Person>>? _people;

  /// Scroll position of the form (for "Next item to check").
  final _scroll = ScrollController();

  /// The document type's place in the form when it needs checking.
  final _typeTarget = _Target('Document type');

  /// The item "Next" last moved to.
  _Target? _lastVisited;

  @override
  void initState() {
    super.initState();
    _personId = widget.existing?.personId;
    if (widget.existing case final doc?) {
      _seed(_recordFrom(doc), typeFromRecord: true);
      _phase = _Phase.review;
      _started = true; // nothing to process
    } else {
      _seed(const ExtractedRecord.empty(), typeFromRecord: false);
    }
  }

  bool get _editing => widget.existing != null;

  void _loadMatcher() {
    if (_matcher != null) return;
    if (ReviewDocumentScreen.debugMedicineNames case final m?) {
      _matcher = m;
      return;
    }
    final bundle = DefaultAssetBundle.of(context);
    _matcherLoad ??= bundle
        .loadString(MedicineNameMatcher.assetPath)
        .then(MedicineNameMatcher.fromListText)
        .catchError((Object e) {
      AppLogger.error('medicine_names_load', e);
      _matcherLoad = null;
      return MedicineNameMatcher(const []);
    });
    _matcherLoad!.then((m) {
      if (mounted && m.length > 0) setState(() => _matcher = m);
    });
  }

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
        followUpTime: ExtractedField.of(d.followUpTime),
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
    _people ??= scope.people?.watchAll();
    _loadMatcher();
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
    _scroll.dispose();
    _typeTarget.dispose();
    _date.dispose();
    _followUpDate.dispose();
    _followUpTime.dispose();
    _reportDate.dispose();
    _imagingGroup.dispose();
    _billGroup.dispose();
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

    final outcome = await processing.analyze(
      widget.document!.path,
      widget.document!.kind,
      onProgress: _setStage,
    );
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
        title: const Text('This document may already be saved'),
        content: Text(
          'This file is identical to "${existing.title}"'
          '${existing.documentDate == null ? '' : ' (${formatLongDate(existing.documentDate!)})'}'
          ', which is already in your records.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, 'cancel'), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, 'view'), child: const Text('Open saved record')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Navigator.pop(context, 'import'),
            child: const Text('Add anyway'),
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
    if (_seeded) {
      // The old fields may still be attached to widgets in this frame:
      // release their controllers and focus nodes once it is done.
      final old = <void Function()>[
        for (final s in _text.values) s.dispose,
        for (final r in _labs) r.dispose,
        for (final r in _meds) r.dispose,
        for (final r in _billItems) r.dispose,
        _date.dispose,
        _followUpDate.dispose,
        _followUpTime.dispose,
        _reportDate.dispose,
        _imagingGroup.dispose,
        _billGroup.dispose,
      ];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final d in old) {
          d();
        }
      });
    }
    _lastVisited = null;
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
    _followUpTime = _TimeState(r.followUpTime);
    _reportDate = _DateState(r.reportDate);
    _doctorRole = r.doctorRole;
    _doctorSourceLabel = r.doctorSourceLabel;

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
    final evidence = _evidence;
    for (final row in _meds) {
      row.box = evidence.medicine(row.name.text);
    }
    for (final row in _labs) {
      row.box = evidence.lab(row.name.text);
    }
    _billItems
      ..clear()
      ..addAll((r.bill.value?.items ?? const []).map(_BillItemState.fromItem));
    _baseline = _snapshot();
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

  /// The visit time goes with a follow-up date.
  bool get _showsVisitTime => _followUpDate.value != null;

  /// Unconfirmed uncertain values that apply to the chosen type.
  int get _pending => _reviewOrder.where((e) => e.$2).length;

  /// Everything that can need checking, in the order it appears on screen.
  List<(_Target, bool)> get _reviewOrder {
    (_Target, bool) text(_F f) => (_text[f]!.target, _text[f]!.needsReview);
    return [
      (_typeTarget, _typeNeedsReview),
      (_date.target, _date.needsReview),
      for (final f in const [_F.patient, _F.age, _F.sex, _F.patientId, _F.visitId]) text(f),
      for (final f in const [_F.doctor, _F.hospital, _F.location, _F.department]) text(f),
      if (_showsLabs)
        for (final r in _labs) (r.target, r.needsReview),
      if (_showsMeds)
        for (final r in _meds) (r.target, r.needsReview),
      if (_showsImaging) (_imagingGroup.target, _imagingGroup.needsReview),
      if (_showsBill) (_billGroup.target, _billGroup.needsReview),
      text(_F.diagnosis),
      text(_F.testsOrdered),
      (_followUpDate.target, _followUpDate.needsReview),
      if (_showsVisitTime) (_followUpTime.target, _followUpTime.needsReview),
      text(_F.followUp),
      text(_F.notes),
    ];
  }

  /// Scrolls to the next item that needs checking (after the one visited
  /// last, wrapping round) and moves focus to its Confirm button.
  Future<void> _goToNext() async {
    final order = _reviewOrder;
    final pending = [
      for (final (i, (t, needs)) in order.indexed)
        if (needs && t.key.currentContext != null) (i, t),
    ];
    if (pending.isEmpty) return;
    final last = _lastVisited == null ? -1 : order.indexWhere((e) => e.$1 == _lastVisited);
    final (_, target) = pending.firstWhere((p) => p.$1 > last, orElse: () => pending.first);
    _lastVisited = target;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    await Scrollable.ensureVisible(
      target.key.currentContext!,
      alignment: 0.15,
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
    if (mounted) target.focus.requestFocus();
  }

  /// Releases a removed row once the frame that still shows it is done.
  void _disposeLater(VoidCallback dispose) =>
      WidgetsBinding.instance.addPostFrameCallback((_) => dispose());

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
      initialDate: state.value ?? appNow(),
      firstDate: DateTime(1900),
      lastDate: appNow().add(const Duration(days: 3650)),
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
      final MedicalDocument saved;
      if (widget.existing case final doc?) {
        saved = await documents.updateDocument(doc, _buildMetadata());
      } else {
        saved = await documents.importDocument(sourcePath: widget.document!.path, metadata: _buildMetadata());
      }
      // The record is saved; reminders are offered on top (never block).
      if (mounted) {
        try {
          await offerRemindersAfterSave(context, saved, before: widget.existing);
        } catch (e) {
          AppLogger.error('document_reminders_offer', e);
        }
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
      message: 'Only the file, its type, its title and the family member are saved. '
          'None of the suggested details are kept. '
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
              personId: _personId,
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
      followUpTime: _followUpDate.value == null ? null : _followUpTime.value,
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
      // Pre-selected from the saved record when editing.
      personId: _personId,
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

  // ------------------------------------------------------- leaving unsaved

  /// Everything the user can change, as one comparable string.
  String _snapshot() {
    final m = _buildMetadata();
    return [
      m.type, m.title, m.documentDate, m.reportDate, m.doctor, m.hospital, m.facilityLocation,
      m.patientName, m.patientAge, m.patientSex, m.patientIdNumber, m.visitId, m.department, m.diagnosis,
      m.notes, m.followUpDate, m.followUpTime, m.followUpInstructions, m.testsOrdered, m.personId,
      for (final r in m.labResults) [r.testName, r.value, r.unit, r.referenceRange, r.flag],
      for (final r in m.medicines) [r.name, r.dosage, r.frequency, r.duration, r.instructions],
      m.imaging?.scanType, m.imaging?.bodyPart, m.imaging?.findings, m.imaging?.impression,
      m.bill?.billNumber, m.bill?.totalAmount,
      for (final i in m.bill?.items ?? const <BillItem>[]) [i.description, i.amount],
      for (final (_, needs) in _reviewOrder) needs,
    ].join('\u0001');
  }

  /// [_snapshot] right after the form was filled (from the document or the
  /// saved record).
  String? _baseline;

  /// Leaving now would throw away something: details read from the
  /// document (new import, once reading finished) or the user's changes.
  /// Nothing is lost while the document is still being read.
  bool get _wouldLoseWork {
    if (_saving || _phase == _Phase.processing) return false;
    if (!_editing && _extracted && _outcome!.record.fieldCount > 0) return true;
    return _baseline != null && _snapshot() != _baseline;
  }

  /// Close, Cancel and system Back: asks first when [_wouldLoseWork].
  Future<void> _cancel() async {
    if (_saving) return;
    if (_wouldLoseWork) {
      final discard = await showConfirmationDialog(
        context,
        title: 'Discard this record?',
        message: _editing
            ? 'Your changes will not be saved.'
            : 'The details read from this document and any changes you made will not be saved.',
        cancelLabel: 'Keep editing',
        confirmLabel: 'Discard',
        destructive: true,
      );
      if (!discard || !mounted) return;
    }
    Navigator.of(context).pop(false);
  }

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

  /// Per-document, explicit consent, naming what is sent. Text: the
  /// consent dialog every time. Page images (photo / scanned pages,
  /// handwriting likely): the consent sheet once per document, unless the
  /// person chose "Don't ask again" (then the tap on "Read handwriting with
  /// cloud AI" itself is the go-ahead for this document). Replaces the
  /// current suggestions on success; never saves.
  Future<void> _useCloud() async {
    final outcome = _outcome!;
    final picked = widget.document!;
    final processing = _processing!;
    final input = _cloudOffer;
    if (input == null) return;
    if (input.sendsImages) {
      if (!_imagesConsented && await processing.cloudConsent.load()) {
        if (!mounted) return;
        setState(() => _cloudBusy = true);
        final provider = await processing.cloudProviderName().timeout(
          const Duration(seconds: 5),
          onTimeout: () => null,
        );
        if (!mounted) return;
        setState(() => _cloudBusy = false);
        final pages = processing.cloudPageCount(outcome);
        final consent = await showHandwritingConsentSheet(
          context,
          input: input,
          pagesSent: pages.sent,
          totalPages: pages.total,
          provider: provider,
        );
        if (consent == null || !mounted) return;
        if (!consent.askEveryTime) await processing.cloudConsent.setAskEveryTime(false);
        if (!mounted) return;
      }
      _imagesConsented = true;
    } else {
      final consent = await showCloudConsentDialog(
        context,
        input: input,
        characterCount: outcome.extraction?.text.length ?? 0,
      );
      if (!consent || !mounted) return;
    }
    setState(() => _cloudBusy = true);
    try {
      final updated = await _processing!.analyzeWithCloud(outcome, path: picked.path, kind: picked.kind);
      if (!mounted) return;
      setState(() {
        _outcome = updated;
        _seed(updated.record, typeFromRecord: true);
        _cloudBusy = false;
      });
      final omitted = updated.cloudInput == CloudInput.pages ? processing.cloudPageCount(outcome) : null;
      _snack(
        omitted != null && omitted.total > omitted.sent
            ? 'Updated from the first ${omitted.sent} of ${omitted.total} pages. Check the other pages yourself, and verify everything before saving.'
            : 'Updated with cloud AI suggestions. Please verify them before saving.',
      );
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
    final pending = _phase == _Phase.review ? _pending : 0;
    return PopScope(
      // Back asks first when something would be lost (see [_cancel]).
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_editing ? 'Edit Medical Record' : 'Review Medical Record'),
          leading: IconButton(
            tooltip: 'Cancel',
            icon: const Icon(Icons.close),
            onPressed: _saving ? null : _cancel,
          ),
        ),
        body: _phase == _Phase.processing
            ? _ProgressView(stage: _stage, detail: _stageDetail)
            : Form(key: _formKey, child: _buildForm()),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            color: AppColors.card,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (pending > 0) _PendingBar(count: pending, onNext: _goToNext),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: SecondaryButton(
                          label: 'Cancel',
                          onPressed: _saving ? null : _cancel,
                        ),
                      ),
                      const SizedBox(width: 12),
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    final cloudOffer = _cloudOffer;
    return SingleChildScrollView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_editing)
            const _InfoLine('Editing a saved record. Changes are saved only when you tap Save changes.')
          else
            _VerifyBanner(outcome: _outcome),
          if (!_editing && _severalDocuments) const _InfoLine(severalDocumentsHint),
          const SizedBox(height: 12),
          _sourceCard(),
          if (cloudOffer != null) ...[
            const SizedBox(height: 12),
            _CloudOfferCard(
              busy: _cloudBusy,
              handwriting: cloudOffer.sendsImages,
              asksFirst: !cloudOffer.sendsImages || !_imagesConsented && (_processing?.cloudConsent.askEveryTime ?? true),
              onPressed: _saving ? null : _useCloud,
            ),
          ],
          const SizedBox(height: 16),
          _SectionCard(
            title: 'Document',
            icon: Icons.description_outlined,
            children: [
              _StatusFrame(
                label: 'Document type',
                target: _typeTarget,
                status: _typeNeedsReview ? ExtractionStatus.uncertain : null,
                reason: _typeReason,
                uncertainTitle: _type == DocumentType.other ? 'Other / Needs review' : 'Check the document type',
                onConfirm: () => setState(() => _typeNeedsReview = false),
                confirmLabel: 'Keep as ${_type.label}',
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
              TextFormField(
                controller: _title,
                enabled: !_saving,
                maxLength: 200,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Title'),
                onChanged: (_) => _titleEdited = true,
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
              ),
              _dateField(_showsLabs ? 'Date / Collection date' : 'Date', _date, help: 'Document date'),
              if (_showsIds) _dateField('Report date', _reportDate, help: 'Report date'),
            ],
          ),
          _SectionCard(
            title: 'Patient',
            icon: Icons.person_outline,
            children: [
              if (_people != null) _familyMemberField(),
              _textField(_F.patient, 'Patient name'),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: _textField(_F.age, 'Age')),
                const SizedBox(width: 12),
                Expanded(child: _textField(_F.sex, 'Gender')),
              ]),
              if (_showsIds) ...[
                _textField(_F.patientId, 'UHID / MR number'),
                _textField(_F.visitId, 'Visit ID'),
              ],
            ],
          ),
          _SectionCard(
            title: 'Doctor & hospital',
            icon: Icons.local_hospital_outlined,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                ],
              ),
              _textField(_F.hospital, 'Hospital / Clinic', addLabel: 'Add hospital'),
              _textField(_F.location, 'Hospital / Lab location'),
              _textField(_F.department, 'Department'),
            ],
          ),
          if (_showsLabs) _labSection(),
          if (_showsMeds) _medSection(),
          if (_showsImaging) _imagingSection(),
          if (_showsBill) _billSection(),
          _SectionCard(
            title: 'Notes & next visit',
            icon: Icons.event_note_outlined,
            children: [
              _textField(_F.diagnosis, 'Diagnosis (only if written in the document)', multiline: true),
              if (_showsTestsOrdered) _textField(_F.testsOrdered, 'Tests ordered', multiline: true),
              _dateField('Next doctor visit (follow-up date)', _followUpDate, help: 'Next doctor visit'),
              if (_showsVisitTime) _timeField('Visit time', _followUpTime),
              _textField(_F.followUp, 'Follow-up instructions', multiline: true),
              _textField(_F.notes, 'Notes', multiline: true),
            ],
          ),
        ],
      ),
    );
  }

  /// A small preview of the chosen file with "View original" and, for a new
  /// import, "Save file only".
  Widget _sourceCard() {
    final picked = widget.document;
    final existing = widget.existing;
    final isPdf = (picked?.kind ?? existing?.fileKind) == DocumentFileKind.pdf;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (picked != null)
                _Preview(document: picked, picker: _picker)
              else
                _PreviewIcon(isPdf: isPdf),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isPdf ? 'PDF document' : 'Photo',
                      style: theme.textTheme.titleSmall?.copyWith(color: AppColors.navy, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      'Compare the details below with the original.',
                      style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => picked != null
                            ? _PickedOriginalScreen(document: picked, picker: _picker)
                            : DocumentViewerScreen(document: existing!),
                      )),
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('View original'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (picked != null) ...[
            const Divider(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _saving ? null : _saveFileOnly,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Save file only, add details later'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Who the record belongs to: a family member, a new one, or unassigned.
  Widget _familyMemberField() {
    return StreamBuilder<List<Person>>(
      stream: _people,
      builder: (context, snapshot) {
        final people = snapshot.data ?? const <Person>[];
        final person = people.where((p) => p.id == _personId).firstOrNull;
        final value = person?.displayName ?? 'Unassigned';
        return Semantics(
          button: true,
          label: 'Family member: $value. Change',
          excludeSemantics: true,
          child: InkWell(
            onTap: _saving ? null : _choosePerson,
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Family member',
                prefixIcon: Icon(Icons.family_restroom_outlined),
                suffixIcon: Icon(Icons.expand_more),
              ),
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  color: person == null ? AppColors.textSecondary : AppColors.text,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _choosePerson() async {
    final repo = AppScope.of(context).people;
    if (repo == null) return;
    final choice = await showPersonPicker(
      context,
      repository: repo,
      current: _personId == null ? PersonFilter.unassigned : PersonFilter.person(_personId!),
    );
    if (choice == null || !mounted) return;
    setState(() => _personId = choice.personId);
  }

  Widget _textField(_F f, String label, {String? addLabel, bool multiline = false}) {
    final s = _text[f]!;
    s.target.name = label;
    return _StatusFrame(
      label: label,
      target: s.target,
      status: _extracted ? s.status : null,
      reason: s.reason,
      confirmed: s.confirmed,
      onConfirm: () => setState(() => s.confirmed = true),
      child: _withEvidence(
        TextFormField(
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
        _evidence.fields[_replyKeys[f]],
        label,
      ),
    );
  }

  // --------------------------------------------- evidence from page images

  /// Reply field of each text field (cloud reply schema).
  static const _replyKeys = {
    _F.doctor: 'doctor',
    _F.hospital: 'hospital',
    _F.location: 'facility_location',
    _F.patient: 'patient',
    _F.age: 'patient_age',
    _F.sex: 'patient_sex',
    _F.patientId: 'patient_id_number',
    _F.visitId: 'visit_id',
    _F.department: 'department',
    _F.diagnosis: 'diagnosis',
    _F.notes: 'advice',
    _F.followUp: 'follow_up_interval',
  };

  /// Boxes of values cloud AI read from page images (empty otherwise).
  EvidenceIndex get _evidence {
    final o = _outcome;
    if (_editing || o == null || o.cloudInput?.sendsImages != true || o.cloudPages.isEmpty) {
      return EvidenceIndex.empty;
    }
    return o.evidence;
  }

  /// [field] with a "From the document:" crop below it when [box] is a
  /// valid box on a page that was sent; [field] alone otherwise.
  Widget _withEvidence(Widget field, EvidenceBox? box, String label) {
    final pages = _outcome?.cloudPages ?? const [];
    if (box == null || box.page > pages.length) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        field,
        EvidenceThumbnail(page: pages[box.page - 1], box: box, label: label),
      ],
    );
  }

  /// "Did you mean ...?" under an unconfirmed, uncertain medicine name whose
  /// spelling is close to (but not) a name in the bundled list. Tapping
  /// puts that name in the field; the row still has to be confirmed.
  Widget _medicineSuggestion(_MedRowState row) {
    final matcher = _matcher;
    if (matcher == null || row.uncertainReason == null || row.confirmed) return const SizedBox.shrink();
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: row.name,
      builder: (context, value, _) {
        final suggestion = matcher.suggest(value.text);
        if (suggestion == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Align(
            alignment: Alignment.centerLeft,
            child: ActionChip(
              avatar: const Icon(Icons.spellcheck, size: 18),
              label: Text('Did you mean ${suggestion.name}?'),
              tooltip: 'Use the name "${suggestion.name}". You still need to confirm it.',
              onPressed: _saving
                  ? null
                  : () {
                      row.name.text = suggestion.name;
                      setState(() => row.suggestionApplied = suggestion.name);
                    },
            ),
          ),
        );
      },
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
    s.target.name = label;
    return _StatusFrame(
      label: label,
      target: s.target,
      status: _extracted ? s.status : null,
      reason: s.reason,
      confirmed: s.confirmed,
      onConfirm: () => setState(() => s.confirmed = true),
      child: _withEvidence(Semantics(
        button: true,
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
      ), _evidence.fields[identical(s, _date) ? 'document_date' : identical(s, _reportDate) ? 'report_date' : 'follow_up_date'], label),
    );
  }

  Future<void> _pickTime(_TimeState state) async {
    final current = parseClockTime(state.value);
    final picked = await showTimePicker(
      context: context,
      initialTime: current == null
          ? const TimeOfDay(hour: 10, minute: 0)
          : TimeOfDay(hour: current.hour, minute: current.minute),
      helpText: 'Time of the doctor visit',
    );
    if (picked != null) {
      setState(() {
        state.value = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
        state.confirmed = true;
      });
    }
  }

  Widget _timeField(String label, _TimeState s) {
    s.target.name = label;
    return _StatusFrame(
      label: label,
      target: s.target,
      status: _extracted ? s.status : null,
      reason: s.reason,
      confirmed: s.confirmed,
      onConfirm: () => setState(() => s.confirmed = true),
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: _saving ? null : () => _pickTime(s),
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              suffixIcon: s.value == null
                  ? const Icon(Icons.schedule_outlined)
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
              s.value == null ? 'Not specified' : formatClockTime12(s.value!),
              style: TextStyle(
                color: s.value == null ? AppColors.textSecondary : AppColors.text,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Index of an earlier row this one repeats exactly (same test and
  /// specimen, result, unit, and range/method when both are printed; see
  /// isSameLabResult). Reports often repeat a test in several panels; both
  /// rows are kept, and the repeat is labelled.
  int? _repeatOf(int i) => repeatedRowIndexes([for (final r in _labs) r.toResult()])[i];

  Widget _labSection() => _SectionCard(
        title: 'Test results',
        icon: Icons.science_outlined,
        children: [
          if (_labs.isEmpty) const _EmptyListHint('No test results were found. Add them if needed.'),
          for (final (i, row) in _labs.indexed)
            _RowCard(
              title: switch (_repeatOf(i)) {
                final j? => 'Test ${i + 1} · repeated (same as Test ${j + 1})',
                null => 'Test ${i + 1}',
              },
              target: row.target..name = 'Test ${i + 1}',
              uncertainReason: row.uncertainReason,
              confirmed: row.confirmed,
              onConfirm: () => setState(() => row.confirmed = true),
              onRemove: () => setState(() => _disposeLater(_labs.removeAt(i).dispose)),
              children: [
                _withEvidence(
                  _rowField(row.name, 'Test name', required: true, onEdit: () => row.confirmed = true, showSource: true),
                  row.box,
                  'Test ${i + 1}',
                ),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: _rowField(row.value, 'Result', required: true, onEdit: () => row.confirmed = true)),
                  const SizedBox(width: 8),
                  Expanded(child: _rowField(row.unit, 'Unit', onEdit: () => row.confirmed = true)),
                ]),
                _rowField(row.range, 'Range on report', onEdit: () => row.confirmed = true),
                _rowField(row.method, 'Method', onEdit: () => row.confirmed = true),
              ],
            ),
          _AddButton(label: 'Add test result', onPressed: () => setState(() => _labs.add(_LabRowState.blank()))),
        ],
      );

  Widget _medSection() => _SectionCard(
        title: 'Medicines',
        icon: Icons.medication_outlined,
        children: [
          if (_meds.isEmpty) const _EmptyListHint('No medicines were found. Add them if needed.'),
          for (final (i, row) in _meds.indexed)
            _RowCard(
              title: 'Medicine ${i + 1}',
              target: row.target..name = 'Medicine ${i + 1}',
              uncertainReason: row.uncertainReason,
              confirmed: row.confirmed,
              onConfirm: () => setState(() => row.confirmed = true),
              onRemove: () => setState(() => _disposeLater(_meds.removeAt(i).dispose)),
              children: [
                _rowField(row.name, 'Medicine name', required: true, onEdit: () => row.confirmed = true),
                _medicineSuggestion(row),
                if (row.box case final box?) _withEvidence(const SizedBox.shrink(), box, 'Medicine ${i + 1}'),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: _rowField(row.dosage, 'Dosage', onEdit: () => row.confirmed = true)),
                  const SizedBox(width: 8),
                  Expanded(child: _rowField(row.duration, 'Duration', onEdit: () => row.confirmed = true)),
                ]),
                _rowField(row.frequency, 'Frequency', onEdit: () => row.confirmed = true),
                _rowField(row.instructions, 'Instructions', onEdit: () => row.confirmed = true),
              ],
            ),
          _AddButton(label: 'Add medicine', onPressed: () => setState(() => _meds.add(_MedRowState.blank()))),
        ],
      );

  Widget _imagingSection() => _SectionCard(
        title: 'Imaging report',
        icon: Icons.monitor_heart_outlined,
        children: [
          _GroupFrame(
            group: _imagingGroup,
            onConfirm: () => setState(() => _imagingGroup.confirmed = true),
            children: [
              _textField(_F.scanType, 'Scan type'),
              _textField(_F.bodyPart, 'Body part'),
              _textField(_F.findings, 'Findings', multiline: true),
              _textField(_F.impression, 'Impression', multiline: true),
            ],
          ),
        ],
      );

  Widget _billSection() => _SectionCard(
        title: 'Bill',
        icon: Icons.receipt_long_outlined,
        children: [
          _GroupFrame(
            group: _billGroup,
            onConfirm: () => setState(() => _billGroup.confirmed = true),
            children: [
              _textField(_F.billNumber, 'Bill number'),
              for (final (i, item) in _billItems.indexed)
                _RowCard(
                  title: 'Item ${i + 1}',
                  onRemove: () => setState(() => _disposeLater(_billItems.removeAt(i).dispose)),
                  children: [
                    _rowField(item.description, 'Description', required: true),
                    _rowField(item.amount, 'Amount'),
                  ],
                ),
              _AddButton(label: 'Add item', onPressed: () => setState(() => _billItems.add(_BillItemState.blank()))),
              _textField(_F.billTotal, 'Total amount'),
            ],
          ),
        ],
      );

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

/// Where an item that may need checking sits in the form ("Next" scrolls
/// to [key] and focuses its Confirm button through [focus]).
class _Target {
  _Target(String name) : focus = FocusNode(debugLabel: 'Check: $name');

  final key = GlobalKey();
  final FocusNode focus;

  set name(String value) => focus.debugLabel = 'Check: $value';

  void dispose() => focus.dispose();
}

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

  final target = _Target('field');

  bool get needsReview => status == ExtractionStatus.uncertain && !confirmed;
  bool get isEmpty => controller.text.trim().isEmpty;
  void dispose() {
    controller.dispose();
    target.dispose();
  }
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
  final target = _Target('date');

  bool get needsReview => status == ExtractionStatus.uncertain && !confirmed;
  void dispose() => target.dispose();
}

/// A time of day ("HH:mm") being reviewed, like [_DateState].
class _TimeState {
  _TimeState(ExtractedField<String> f)
      : value = normalizeClockTime(f.value),
        status = f.status,
        reason = f.reason;

  String? value;
  final ExtractionStatus status;
  final String? reason;
  bool confirmed = false;
  final target = _Target('time');

  bool get needsReview => status == ExtractionStatus.uncertain && !confirmed;
  void dispose() => target.dispose();
}

class _GroupState {
  _GroupState(this.uncertainReason);
  final String? uncertainReason;
  bool confirmed = false;
  final target = _Target('this section');
  bool get needsReview => uncertainReason != null && !confirmed;
  void dispose() => target.dispose();
}

class _LabRowState {
  _LabRowState(LabResult r, this.uncertainReason, {this.flag})
      : page = r.page,
        name = TextEditingController(text: r.testName),
        value = TextEditingController(text: r.value ?? ''),
        unit = TextEditingController(text: r.unit ?? ''),
        range = TextEditingController(text: r.referenceRange ?? ''),
        method = TextEditingController(text: r.method ?? '');

  factory _LabRowState.fromExtracted(ExtractedItem<LabResult> i) =>
      _LabRowState(i.value, i.uncertainReason, flag: i.value.flag);

  factory _LabRowState.blank() => _LabRowState(const LabResult(testName: ''), null)..confirmed = true;

  final TextEditingController name, value, unit, range, method;
  final String? flag;
  final int? page;
  final String? uncertainReason;
  bool confirmed = false;
  final target = _Target('test');

  /// Where cloud AI read this row on a page image, if known.
  EvidenceBox? box;

  bool get needsReview => uncertainReason != null && !confirmed;
  bool get isBlank => name.text.trim().isEmpty && value.text.trim().isEmpty;

  LabResult toResult() => LabResult(
        testName: name.text.trim(),
        value: _orNull(value),
        unit: _orNull(unit),
        referenceRange: _orNull(range),
        flag: flag,
        method: _orNull(method),
        page: page,
      );

  void dispose() {
    for (final c in [name, value, unit, range, method]) {
      c.dispose();
    }
    target.dispose();
  }
}

class _MedRowState {
  _MedRowState(Medicine m, this.uncertainReason)
      : page = m.page,
        name = TextEditingController(text: m.name),
        dosage = TextEditingController(text: m.dosage ?? ''),
        frequency = TextEditingController(text: m.frequency ?? ''),
        duration = TextEditingController(text: m.duration ?? ''),
        instructions = TextEditingController(text: m.instructions ?? '');

  factory _MedRowState.fromExtracted(ExtractedItem<Medicine> i) =>
      _MedRowState(i.value, i.uncertainReason);

  factory _MedRowState.blank() => _MedRowState(const Medicine(name: ''), null)..confirmed = true;

  final TextEditingController name, dosage, frequency, duration, instructions;
  final int? page;
  final String? uncertainReason;
  bool confirmed = false;
  final target = _Target('medicine');

  /// Where cloud AI read this row on a page image, if known.
  EvidenceBox? box;

  /// The list name the person chose from "Did you mean ...?" (not saved).
  String? suggestionApplied;

  bool get needsReview => uncertainReason != null && !confirmed;
  bool get isBlank => name.text.trim().isEmpty;

  Medicine toMedicine() => Medicine(
        name: name.text.trim(),
        dosage: _orNull(dosage),
        frequency: _orNull(frequency),
        duration: _orNull(duration),
        instructions: _orNull(instructions),
        page: page,
      );

  void dispose() {
    for (final c in [name, dosage, frequency, duration, instructions]) {
      c.dispose();
    }
    target.dispose();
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
const _uncertainChip = Color(0xFFFFEFC7);

/// A white card holding one group of fields, with a small heading.
class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.icon, required this.children});

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(child: Icon(icon, size: 18, color: AppColors.primary)),
              const SizedBox(width: 6),
              Expanded(child: SectionHeader(title)),
            ],
          ),
          const SizedBox(height: 4),
          for (final child in children)
            Padding(padding: const EdgeInsets.only(bottom: 12), child: child),
        ],
      ),
    );
  }
}

/// A compact status pill: icon + text, so colour is never the only signal.
class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.icon,
    required this.label,
    required this.foreground,
    required this.background,
    required this.border,
  });

  const _StatusChip.found()
      : this(
          icon: Icons.check_circle_outline,
          label: 'Found in document',
          foreground: AppColors.primary,
          background: AppColors.lightBlue,
          border: AppColors.border,
        );

  const _StatusChip.confirmed()
      : this(
          icon: Icons.check,
          label: 'Confirmed by you',
          foreground: AppColors.primary,
          background: AppColors.lightBlue,
          border: AppColors.border,
        );

  const _StatusChip.missing()
      : this(
          icon: Icons.remove_circle_outline,
          label: 'Not found in document',
          foreground: AppColors.textSecondary,
          background: AppColors.background,
          border: AppColors.border,
        );

  const _StatusChip.check()
      : this(
          icon: Icons.warning_amber_rounded,
          label: 'Check this',
          foreground: _uncertainText,
          background: _uncertainChip,
          border: _uncertainBorder,
        );

  final IconData icon;
  final String label;
  final Color foreground;
  final Color background;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(color: foreground, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Check this" chip, Confirm button, and the reason below them.
class _CheckPrompt extends StatelessWidget {
  const _CheckPrompt({
    required this.label,
    required this.confirmLabel,
    required this.onConfirm,
    this.focusNode,
    this.title,
    this.reason,
  });

  final String label;
  final String confirmLabel;
  final VoidCallback onConfirm;
  final FocusNode? focusNode;
  final String? title;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Flexible(child: _StatusChip.check()),
            const Spacer(),
            TextButton(
              focusNode: focusNode,
              onPressed: onConfirm,
              child: Text(confirmLabel, semanticsLabel: '$confirmLabel $label'),
            ),
          ],
        ),
        if (title != null || reason != null)
          Padding(
            padding: const EdgeInsets.only(left: 4, right: 4, bottom: 2),
            child: Semantics(
              liveRegion: true,
              child: Text.rich(
                TextSpan(children: [
                  if (title != null)
                    TextSpan(text: '$title. ', style: const TextStyle(fontWeight: FontWeight.w700)),
                  if (reason != null) TextSpan(text: reason),
                ]),
                style: small?.copyWith(color: _uncertainText),
              ),
            ),
          ),
      ],
    );
  }
}

/// Wraps a field with its extraction status chip:
/// found -> blue "Found in document"; missing -> grey "Not found in document";
/// uncertain -> amber box, "Check this", the reason and a Confirm button.
/// The field always stays the first child of the same Column, so editing an
/// uncertain value keeps the keyboard focus when the frame changes.
class _StatusFrame extends StatelessWidget {
  const _StatusFrame({
    required this.label,
    required this.status,
    required this.child,
    required this.onConfirm,
    required this.target,
    this.reason,
    this.confirmed = false,
    this.uncertainTitle,
    this.confirmLabel = 'Confirm',
  });

  final String label;
  final ExtractionStatus? status;
  final String? reason;
  final bool confirmed;
  final String? uncertainTitle;
  final String confirmLabel;
  final VoidCallback onConfirm;
  final _Target target;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final needsReview = status == ExtractionStatus.uncertain && !confirmed;
    final Widget? note = switch (status) {
      ExtractionStatus.uncertain when !confirmed => _CheckPrompt(
          label: label,
          confirmLabel: confirmLabel,
          onConfirm: onConfirm,
          focusNode: target.focus,
          title: uncertainTitle,
          reason: reason,
        ),
      ExtractionStatus.uncertain => const _StatusChip.confirmed(),
      ExtractionStatus.found => const _StatusChip.found(),
      ExtractionStatus.missing => const _StatusChip.missing(),
      null => null,
    };
    return Container(
      key: target.key,
      padding: needsReview ? const EdgeInsets.all(8) : EdgeInsets.zero,
      decoration: needsReview
          ? BoxDecoration(
              color: _uncertainBg,
              border: Border.all(color: _uncertainBorder),
              borderRadius: BorderRadius.circular(12),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          child,
          if (note != null)
            Padding(
              padding: EdgeInsets.only(top: needsReview ? 4 : 6),
              child: needsReview ? note : Align(alignment: Alignment.centerLeft, child: note),
            ),
        ],
      ),
    );
  }
}

class _GroupFrame extends StatelessWidget {
  const _GroupFrame({required this.group, required this.onConfirm, required this.children});

  final _GroupState group;
  final VoidCallback onConfirm;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: group.target.key,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (group.needsReview)
          _ReviewNote(
            reason: group.uncertainReason!,
            onConfirm: onConfirm,
            label: 'this section',
            focusNode: group.target.focus,
          ),
        for (final child in children)
          Padding(padding: const EdgeInsets.only(bottom: 12), child: child),
      ],
    );
  }
}

class _ReviewNote extends StatelessWidget {
  const _ReviewNote({required this.reason, required this.onConfirm, required this.label, this.focusNode});

  final String reason;
  final VoidCallback onConfirm;
  final String label;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(8, 4, 4, 6),
      decoration: BoxDecoration(
        color: _uncertainBg,
        border: Border.all(color: _uncertainBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: _CheckPrompt(
        label: label,
        confirmLabel: 'Confirm',
        onConfirm: onConfirm,
        focusNode: focusNode,
        reason: reason,
      ),
    );
  }
}

class _RowCard extends StatelessWidget {
  const _RowCard({
    required this.title,
    required this.children,
    required this.onRemove,
    this.target,
    this.uncertainReason,
    this.confirmed = false,
    this.onConfirm,
  });

  final String title;
  final List<Widget> children;
  final VoidCallback onRemove;
  final _Target? target;
  final String? uncertainReason;
  final bool confirmed;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    final needsReview = uncertainReason != null && !confirmed;
    return Container(
      key: target?.key,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
      decoration: BoxDecoration(
        color: needsReview ? _uncertainBg : AppColors.background,
        border: Border.all(color: needsReview ? _uncertainBorder : AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title,
                    style: Theme.of(context)
                        .textTheme
                        .labelLarge
                        ?.copyWith(color: AppColors.navy, fontWeight: FontWeight.w600)),
              ),
              IconButton(
                tooltip: 'Remove $title',
                icon: const Icon(Icons.delete_outline, color: AppColors.textSecondary),
                onPressed: onRemove,
              ),
            ],
          ),
          if (needsReview)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _CheckPrompt(
                label: title,
                confirmLabel: 'Confirm',
                onConfirm: onConfirm!,
                focusNode: target?.focus,
                reason: uncertainReason,
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ],
      ),
    );
  }
}

/// Sticky summary above Save: how many items still need checking, and a
/// button that takes the user to the next one.
class _PendingBar extends StatelessWidget {
  const _PendingBar({required this.count, required this.onNext});

  final int count;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final text = count == 1 ? '1 item to check' : '$count items to check';
    return Container(
      color: _uncertainBg,
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: _uncertainText),
          const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                text,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(color: _uncertainText, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          TextButton.icon(
            onPressed: onNext,
            icon: const Icon(Icons.arrow_downward),
            label: const Text('Next', semanticsLabel: 'Go to the next item to check'),
          ),
        ],
      ),
    );
  }
}

/// Offer to read the document with cloud AI (consent is asked on tap).
class _CloudOfferCard extends StatelessWidget {
  const _CloudOfferCard({
    required this.busy,
    required this.onPressed,
    this.handwriting = false,
    this.asksFirst = true,
  });

  final bool busy;
  final VoidCallback? onPressed;

  /// Page images would be sent (photo or scanned pages).
  final bool handwriting;

  /// The consent screen will be shown before anything is sent.
  final bool asksFirst;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ExcludeSemantics(child: Icon(Icons.cloud_outlined, color: AppColors.primary)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  handwriting
                      ? 'This looks handwritten or scanned, and this phone cannot read handwriting. Read it with cloud AI?'
                      : 'Some details are missing or unclear. Read with cloud AI?',
                  style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.navy),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 36),
            child: Text(
              asksFirst
                  ? 'Nothing is sent unless you agree on the next screen.'
                  : 'Tapping the button sends the page pictures (you chose not to be asked each time; change this in Settings).',
              style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: busy
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                      SizedBox(width: 12),
                      Flexible(child: Text('Reading with cloud AI…')),
                    ]),
                  )
                : TextButton.icon(
                    onPressed: onPressed,
                    icon: Icon(handwriting ? Icons.draw_outlined : Icons.cloud_outlined),
                    label: Text(handwriting ? 'Read handwriting with cloud AI' : 'Read with cloud AI'),
                  ),
          ),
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
        padding: EdgeInsets.fromLTRB(16, 0, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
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

/// One line saying what to do, plus a "Details" expander with how the
/// document was read. A failed reading says so in the headline.
class _VerifyBanner extends StatefulWidget {
  const _VerifyBanner({required this.outcome});

  final ProcessingOutcome? outcome;

  @override
  State<_VerifyBanner> createState() => _VerifyBannerState();
}

class _VerifyBannerState extends State<_VerifyBanner> {
  bool _open = false;

  ProcessingOutcome? get outcome => widget.outcome;

  /// What went wrong, after the "Could not automatically extract
  /// information." headline.
  String? get _problemText => switch (outcome?.problem) {
        ProcessingProblem.unreadable => 'This file could not be read as a PDF; '
            'it may be damaged or password-protected. You can still save it and enter the details yourself.',
        ProcessingProblem.empty => 'This PDF has no pages.',
        ProcessingProblem.noText => 'No readable text was found. Please enter the details manually.',
        ProcessingProblem.ocrFailed => 'Text recognition failed or is not available on this device. '
            'Please enter the details manually.',
        ProcessingProblem.extractionFailed => 'Please enter the details manually.',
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
          // onDeviceAi / hybrid: only on records read by older versions.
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
    return parts.where((p) => p.isNotEmpty).join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final problem = _problemText;
    final details = problem ?? _sourceText;
    final failed = outcome?.problem != null;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Icon(
                  failed ? Icons.info_outline : Icons.fact_check_outlined,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    failed
                        ? 'Could not automatically extract information.'
                        : 'Please verify the extracted information before saving.',
                    style: theme.textTheme.titleSmall?.copyWith(color: AppColors.navy, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              if (details != null && details.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() => _open = !_open),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(
                      'Details',
                      semanticsLabel: _open ? 'Hide reading details' : 'Show reading details',
                    ),
                    Icon(_open ? Icons.expand_less : Icons.expand_more, size: 20),
                  ]),
                ),
            ],
          ),
          if (_open && details != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 0, 8, 8),
              child: Text(details, style: theme.textTheme.bodyMedium),
            ),
        ],
      ),
    );
  }
}

/// Short, plain-language note for the step in progress.
String _stageHint(ProcessingStage stage) => switch (stage) {
      ProcessingStage.importing => 'Making a private copy on this phone.',
      ProcessingStage.extractingText => 'Finding the words on each page.',
      ProcessingStage.analyzing => 'Looking for dates, doctors, results and medicines.',
      ProcessingStage.preparing => 'Filling in the form for you to check.',
      ProcessingStage.ready => 'Ready for you to check.',
    };

class _ProgressView extends StatelessWidget {
  const _ProgressView({required this.stage, this.detail});

  final ProcessingStage stage;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Reading your document',
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Nothing is saved until you check the details and tap Save.',
                style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                  border: Border.all(color: AppColors.border),
                ),
                child: Semantics(
                  liveRegion: true,
                  label: detail ?? stage.label,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final s in ProcessingStage.values)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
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
                                    if (s == stage)
                                      Text(
                                        detail ?? _stageHint(s),
                                        style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Thumbnail of the selected photo or the PDF's first page.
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
              ? const Center(child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)))
              : PdfPageView(document: pdf, pageNumber: 1),
          errorBuilder: (context, error, _) {
            AppLogger.error('document_preview', error);
            return _PreviewIcon.inner(isPdf: true);
          },
        ),
      DocumentFileKind.image => Image(
          image: picker.imagePreview(document),
          fit: BoxFit.cover,
          errorBuilder: (context, error, _) {
            AppLogger.error('document_preview', error);
            return _PreviewIcon.inner(isPdf: false);
          },
        ),
    };
    return Semantics(
      label: document.kind == DocumentFileKind.pdf
          ? 'Preview of the first page of the selected PDF'
          : 'Preview of the selected image',
      image: true,
      child: Container(
        width: 72,
        height: 96,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: ExcludeSemantics(child: content),
      ),
    );
  }
}

/// A file-type icon in place of a thumbnail.
class _PreviewIcon extends StatelessWidget {
  const _PreviewIcon({required this.isPdf});

  final bool isPdf;

  static Widget inner({required bool isPdf}) => Center(
        child: Icon(
          isPdf ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
          color: AppColors.primary,
          size: 32,
        ),
      );

  @override
  Widget build(BuildContext context) => Container(
        width: 72,
        height: 96,
        decoration: BoxDecoration(
          color: AppColors.lightBlue,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: ExcludeSemantics(child: inner(isPdf: isPdf)),
      );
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

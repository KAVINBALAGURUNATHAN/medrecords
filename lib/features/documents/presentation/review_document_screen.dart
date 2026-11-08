import 'dart:async';
import 'dart:io' show FileSystemException;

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
import '../../../core/widgets/label_above.dart';
import '../../../core/widgets/section_header.dart';
import '../../medicines/presentation/document_reminders_sheet.dart' show offerRemindersAfterSave;
import '../../people/domain/patient_identity.dart';
import '../../people/domain/person.dart';
import '../../people/presentation/active_person_widgets.dart';
import '../../people/presentation/identity_widgets.dart';
import '../../people/presentation/person_widgets.dart';
import '../../processing/application/document_processing_service.dart';
import '../../processing/application/page_verification_service.dart';
import '../../processing/data/page_image_set.dart';
import '../../processing/domain/page_verification.dart';
import '../../processing/domain/evidence_box.dart';
import '../../processing/domain/extracted_record.dart';
import '../domain/field_review.dart';
import 'field_review_card.dart';
import '../../processing/domain/llm_client.dart';
import '../../processing/domain/medicine_name_matcher.dart';
import '../../processing/domain/multi_document_hint.dart';
import '../../../l10n/l10n.dart';
import '../../records/presentation/hospital_picker.dart';
import '../../records/presentation/record_labels.dart' show diagnosisStageLabel, documentDateKindLabel;
import '../../processing/domain/source_locator.dart';
import '../../processing/domain/grounding_validator.dart';
import '../../processing/domain/record_checks.dart';
import '../../processing/domain/section_classifier.dart';
import '../../processing/domain/text_extraction.dart';
import '../../processing/domain/debug/hybrid_debug.dart';
import '../../processing/domain/verification/rule_first.dart';
import '../../processing/domain/verification/field_verification.dart';
import '../../processing/presentation/cloud_consent_dialog.dart';
import '../../processing/presentation/handwriting_consent_sheet.dart';
import '../data/document_picker.dart';
import '../domain/document_date_kind.dart';
import '../domain/document_pages.dart';
import '../../processing/domain/page_grouping.dart';
import '../domain/document_repository.dart';
import '../domain/document_type.dart';
import '../domain/medical_details.dart';
import '../domain/medical_document.dart';
import '../../trends/domain/lab_values.dart';
import 'document_details_screen.dart';
import 'document_viewer_screen.dart';
import 'evidence_thumbnail.dart';
import 'read_text_screen.dart';
import 'widgets/reference_info_section.dart';
import '../../../core/widgets/motion.dart';

/// Verification step between extraction and the database.
///
/// RAW EXTRACTION (found / missing / uncertain) -> USER VERIFICATION ->
/// VERIFIED RECORD. Nothing is saved until the user taps Save Record, and
/// Save is blocked while any uncertain value is unconfirmed. Blank fields
/// are saved as NULL, never as placeholder text.
/// Pops with true once the record is saved.
class ReviewDocumentScreen extends StatefulWidget {
  /// Import: extract information from a newly picked file, then review.
  /// [initialPerson] is the app's active person: a family member is
  /// preselected ("For: Kanimozhi · Change"); with everyone or unassigned
  /// shown, the screen asks "Who is this for?" first. [onSaved] hears the
  /// saved record.
  const ReviewDocumentScreen({
    super.key,
    required PickedDocument this.document,
    this.morePages = const [],
    this.initialPerson,
    this.onSaved,
    this.onSaveSeparately,
    this.discardOnClose = true,
    this.onAnalysisResult,
  }) : existing = null;

  /// Edit a saved record. Nothing is re-extracted; the stored original file
  /// is never changed.
  const ReviewDocumentScreen.edit({super.key, required MedicalDocument this.existing})
      : document = null,
        morePages = const [],
        initialPerson = null,
        onSaved = null,
        onSaveSeparately = null,
        onAnalysisResult = null,
        discardOnClose = true;

  /// Analyze a saved record: [document] and [morePages] are temporary copies
  /// of its pages, read and reviewed like a new file; what is confirmed is
  /// saved onto [existing]. The stored original file is never changed.
  const ReviewDocumentScreen.analyze({
    super.key,
    required MedicalDocument this.existing,
    required PickedDocument this.document,
    this.morePages = const [],
    this.onAnalysisResult,
  })  : initialPerson = null,
        onSaved = null,
        onSaveSeparately = null,
        discardOnClose = true;

  /// [ReviewDocumentScreen.analyze]: whether the latest reading failed.
  final ValueChanged<bool>? onAnalysisResult;

  final PickedDocument? document;

  /// Pages 2, 3, ... of a record made of several photos ([document] is
  /// page 1). Each is read separately and saved as its own encrypted file.
  final List<PickedDocument> morePages;

  /// Offered when the pages look like separate documents: the user chose
  /// "Save as separate documents". Receives the pages (the screen then
  /// closes without saving and without deleting them). Null hides the choice.
  final ValueChanged<List<PickedDocument>>? onSaveSeparately;

  /// Delete the picked temporary files when the screen closes. False when
  /// the caller reviews several picks in turn and cleans up itself.
  final bool discardOnClose;
  final MedicalDocument? existing;
  final PersonFilter? initialPerson;
  final ValueChanged<MedicalDocument>? onSaved;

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

  /// The cloud check of this import (v22): null when none ran.
  CloudCheckRun? _cloudRun;

  /// DEVELOPER ONLY: cloud readings that failed (saved with the record
  /// next to the outcome's runs, for the debugger).
  final _failedDebugRuns = <DebugRun>[];

  /// Set while the cloud check runs before review (Skip cancels it).
  VerificationCancel? _cloudCancel;
  ProcessingStage _stage = ProcessingStage.importing;
  String? _stageDetail;
  ProcessingOutcome? _outcome;
  String? _contentHash;
  bool _saving = false;

  /// The picked pages in order (page 1 first); empty when editing.
  late final List<PickedDocument> _pages = [?widget.document, ...widget.morePages];

  /// SHA-256 per page of [_pages]; empty when it could not be worked out.
  List<String> _pageHashes = [];

  /// Pages the user removed (repeats); their files are cleaned up on close.
  final _removedPages = <PickedDocument>[];

  /// The pages went to [ReviewDocumentScreen.onSaveSeparately].
  bool _handedOff = false;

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

  // Shown, never blocking, when [_severalDocuments]: rvSeveralDocumentsHint.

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

  /// What kind of date [_date] is: read from the label printed next to it,
  /// or chosen by the user. Cleared when the user changes the date (the
  /// printed label no longer applies) unless they choose a kind again.
  DocumentDateKind? _dateKind;

  /// [_dateKind] was read from the document in this review (shown as
  /// "... (as printed)"), not chosen by the user or loaded from a save.
  bool _dateKindPrinted = false;

  /// Doctor's role and label exactly as the document states them; null
  /// when the document gives no role (never inferred).
  String? _doctorRole;
  String? _doctorSourceLabel;
  late Map<_F, _TextState> _text;
  bool _seeded = false;
  final _labs = <_LabRowState>[];

  /// Review drafts by field key: from reconciliation (a new import) or the
  /// saved review trail (editing). Automatic corrections among them are
  /// shown with Undo; each value's decision is saved with the record.
  Map<String, FieldReview> _drafts = const {};

  /// Reference information printed by the lab (not results).
  final _refs = <_RefSectionState>[];
  final _meds = <_MedRowState>[];
  late _GroupState _imagingGroup;
  late _GroupState _billGroup;
  final _billItems = <_BillItemState>[];

  /// Discharge summary details (v19). Kept whatever type is chosen, so a
  /// corrected type shows them again unchanged; saved only for a
  /// discharge summary.
  late _DateState _admissionDate;
  late _DateState _dischargeDate;
  final _dItems = <_DischargeItemState>[];

  /// "Other details found": printed labelled values no field holds, for
  /// any type. [_othersTouched] once the person added, edited or removed
  /// one: a later reading keeps them.
  final _others = <_OtherDetailState>[];
  bool _othersTouched = false;

  /// The person chose the type, or changed the discharge items or the
  /// medicines: a later reading (cloud AI) keeps them.
  bool _typeChosen = false;
  bool _dItemsTouched = false;
  bool _medsTouched = false;

  /// The family member the record is saved for; null = unassigned.
  int? _personId;

  /// Chosen in the hospital picker; null = filed by the printed name.
  int? _chosenHospitalId;
  Stream<List<Person>>? _people;

  /// Whose record this is has been settled: preselected from the active
  /// person, chosen in "Who is this for?", or an existing record.
  bool _personAnswered = false;

  /// Family members, for the patient-name check (null until loaded).
  List<Person>? _peopleNow;
  StreamSubscription<List<Person>>? _peopleSub;

  /// The patient name as read from the document (or saved record), before
  /// any edit; [_docNameFound] when it was read without doubt.
  String? _docName;
  bool _docNameFound = false;

  /// What the user decided about whose record this is: for one person and
  /// the names as they were then. A change of either asks again.
  ({int? personId, String names, IdentityDecision decision})? _identityAck;

  /// Scroll position of the form (for "Next item to check").
  final _scroll = ScrollController();

  /// The document type's place in the form when it needs checking.
  final _typeTarget = _Target('Document type');

  /// The item "Next" last moved to.
  _Target? _lastVisited;

  /// A save is under way (from the first tap, before [_saving] is shown):
  /// a second tap does nothing.
  bool _saveInFlight = false;

  /// The preselected (active) person still has to be found in the family
  /// list. One that no longer exists (removed, or data lost) is never kept:
  /// "Who is this for?" asks instead.
  bool _checkInitialPerson = false;

  /// The owner was set by the app from the printed patient name
  /// ([autoOwner]), not chosen by the user: the matching member, or
  /// Unassigned ("patient not confirmed"). Cleared when the user chooses.
  bool _autoOwner = false;
  bool _autoOwnerDone = false;

  /// The one family member the printed name matches, proposed but not yet
  /// assigned: the record stays unassigned and Save waits until the user
  /// answers "Yes, (member)" or chooses someone in the picker.
  Person? _proposedOwner;

  /// The user opened the empty Vital signs field ("Add vital signs").
  bool _vitalsOpen = false;

  @override
  void initState() {
    super.initState();
    _personId = widget.existing?.personId ?? widget.initialPerson?.personId;
    _personAnswered = _editing || _personId != null;
    _checkInitialPerson = !_editing && _personId != null;
    if (_editing) {
      final doc = widget.existing!;
      _seed(_recordFrom(doc), typeFromRecord: true);
      for (final row in _labs.skip(doc.labResults.length)) {
        row.leftUnresolved = true;
      }
      // Notes and prose left unresolved were not saved as values: the
      // reading comes back, still to check.
      for (final f in _proseFields) {
        final d = _drafts[FieldKeys.doc(_docKeys[f]!)];
        if (d == null || d.userAction != FieldReviewAction.leftUnresolved || !d.status.isOpen) continue;
        if (!_text[f]!.isEmpty || d.originalValue == null) continue;
        final old = _text[f]!;
        _text[f] = _TextState(ExtractedField.uncertain(
          d.originalValue!,
          reason: currentL10n.frCheckValue,
          alternative: d.suggestedValue,
          alternativeSource: d.suggestionSource,
          unreadable: d.status == FieldReviewStatus.unreadable,
        ))
          ..leftUnresolved = true;
        _disposeLater(old.dispose);
      }
      _dateKindPrinted = false; // saved value: may have been chosen by the user
      _phase = _Phase.review;
      _started = true; // nothing to process
    } else {
      _seed(const ExtractedRecord.empty(), typeFromRecord: false);
    }
  }

  bool get _editing => widget.existing != null && widget.document == null;

  /// Reading a saved record ([ReviewDocumentScreen.analyze]): like a new
  /// import, except that it is saved onto that record.
  bool get _analyzing => widget.existing != null && widget.document != null;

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
        dateKind: d.documentDate == null ? null : d.documentDateKind,
        reportDate: ExtractedField.of(d.reportDate),
        doctor: ExtractedField.of(d.doctor),
        doctorRole: d.doctorRole,
        doctorSourceLabel: d.doctorSourceLabel,
        hospital: ExtractedField.of(d.hospital),
        facilityLocation: ExtractedField.of(d.facilityLocation),
        patientName: ExtractedField.of(d.patientName),
        patientAge: ExtractedField.of(d.patientAge),
        patientSex: ExtractedField.of(d.patientSex),
        department: ExtractedField.of(d.department),
        diagnosis: ExtractedField.of(d.diagnosis),
        notes: ExtractedField.of(d.notes),
        followUpDate: ExtractedField.of(d.followUpDate),
        followUpTime: ExtractedField.of(d.followUpTime),
        followUpInstructions: ExtractedField.of(d.followUpInstructions),
        testsOrdered: ExtractedField.of(d.testsOrdered),
        labResults: [
          for (final l in d.labResults) ExtractedItem(l),
          // Left unresolved before: still to check (v21).
          for (final l in d.unresolvedLabResults) ExtractedItem(l, uncertainReason: currentL10n.frCheckValue),
        ],
        referenceSections: [for (final s in d.referenceSections) ExtractedItem(s)],
        medicines: [for (final m in d.medicines) ExtractedItem(m)],
        imaging: ExtractedField.of(d.imaging),
        bill: ExtractedField.of(d.bill),
        discharge: _dischargeFrom(d),
        otherDetails: [for (final o in d.otherDetails) ExtractedItem(o)],
      );

  /// A saved record's discharge details for editing. A discharge summary
  /// saved before v19 (no listed items) lists its saved diagnosis and
  /// follow-up instructions one per line, as the user wrote them.
  static ExtractedDischarge _dischargeFrom(MedicalDocument d) {
    final x = d.discharge;
    final saved = x?.items ?? const <DischargeItem>[];
    List<DischargeItem> lines(DischargeItemKind kind, String? text) => [
          for (final l in (text ?? '').split('\n'))
            if (l.trim().isNotEmpty) DischargeItem(kind: kind, text: l.trim()),
        ];
    final legacy = d.type == DocumentType.dischargeSummary
        ? [
            if (!saved.any((i) => i.kind == DischargeItemKind.diagnosis))
              ...lines(DischargeItemKind.diagnosis, d.diagnosis),
            if (!saved.any((i) => i.kind == DischargeItemKind.followUpInstruction))
              ...lines(DischargeItemKind.followUpInstruction, d.followUpInstructions),
          ]
        : const <DischargeItem>[];
    return ExtractedDischarge(
      admissionDate: ExtractedField.of(x?.admissionDate),
      dischargeDate: ExtractedField.of(x?.dischargeDate),
      ward: ExtractedField.of(x?.ward),
      briefHistory: ExtractedField.of(x?.briefHistory),
      presentingComplaints: ExtractedField.of(x?.presentingComplaints),
      pastHistory: ExtractedField.of(x?.pastHistory),
      hospitalCourse: ExtractedField.of(x?.hospitalCourse),
      examination: ExtractedField.of(x?.examination),
      vitals: ExtractedField.of(x?.vitals),
      dischargeCondition: ExtractedField.of(x?.dischargeCondition),
      items: [for (final i in [...saved, ...legacy]) ExtractedItem(i)],
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _picker = scope.picker;
    _processing = scope.processing;
    _people ??= scope.people?.watchAll();
    _peopleSub ??= scope.people?.watchAll().listen((p) {
      if (!mounted) return;
      setState(() {
        _peopleNow = p;
        if (_checkInitialPerson) {
          _checkInitialPerson = false;
          if (_identityAck == null && !p.any((x) => x.id == _personId)) {
            _personId = null;
            _personAnswered = false;
          }
        }
        // A proposed member who was removed, or renamed so the name on the
        // document no longer matches, is no longer proposed (Unassigned).
        if (_proposedOwner case final o?) {
          final now = p.where((x) => x.id == o.id).firstOrNull;
          _proposedOwner = now != null && personNamesMatch(_docName, now.name) ? now : null;
        }
        _applyAutoOwner();
      });
    });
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
    for (final r in _refs) {
      r.dispose();
    }
    for (final r in _meds) {
      r.dispose();
    }
    for (final r in _billItems) {
      r.dispose();
    }
    for (final r in _dItems) {
      r.dispose();
    }
    for (final r in _others) {
      r.dispose();
    }
    _admissionDate.dispose();
    _dischargeDate.dispose();
    _peopleSub?.cancel();
    _scroll.dispose();
    _typeTarget.dispose();
    _date.dispose();
    _followUpDate.dispose();
    _followUpTime.dispose();
    _reportDate.dispose();
    _imagingGroup.dispose();
    _billGroup.dispose();
    // Saved or cancelled, the picker's temporary copy is no longer needed.
    if (widget.discardOnClose && !_handedOff) {
      for (final d in [..._pages, ..._removedPages]) {
        _picker.discard(d);
      }
    }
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
    // A saved record was checked for duplicates when its file was stored.
    if (!_analyzing) {
      try {
        _pageHashes = [for (final p in _pages) await processing.fingerprint(p.path)];
        // One page: its file hash, as always; several: all pages together.
        _contentHash = combinedPagesHash(_pageHashes);
        final copies = await processing.findDuplicates(_contentHash!);
        if (copies.isNotEmpty && mounted) {
          final proceed = await _askAboutDuplicate(copies);
          if (!proceed) {
            // Stopped here: nothing was read or saved.
            if (mounted && ModalRoute.of(context)?.isCurrent == true) Navigator.of(context).pop(false);
            return;
          }
        }
      } catch (e) {
        // Duplicate detection is a convenience; never block the import on it
        // (the repository checks again when saving).
        AppLogger.error('duplicate_check', e);
      }
    }

    ProcessingOutcome outcome;
    try {
      if (_pages.length > 1) {
        // Several photos: each is read on its own, then checked (repeated
        // pages, pages of different documents) before the details are read
        // from all pages together. The pages of a saved record stay as saved.
        final read = await processing.readPages([for (final p in _pages) p.path], onProgress: _setStage);
        if (!mounted) return;
        if (!_analyzing && (!await _checkPages(read) || !mounted)) return;
        outcome = await processing.analyzeExtraction(
          read.length == 1 ? read.single : DocumentProcessingService.joinExtractions(read),
          onProgress: _setStage,
        );
      } else {
        outcome = await processing.analyze(
          widget.document!.path,
          widget.document!.kind,
          onProgress: _setStage,
        );
      }
    } catch (e) {
      if (!_analyzing) rethrow;
      AppLogger.error('document_analyze', e);
      if (mounted) await _analysisFailed(context.l10n.anzFailedBody);
      return;
    }
    if (!mounted) return;
    outcome = await _cloudCheck(outcome);
    if (!mounted) return;
    if (_analyzing) {
      final problem = outcome.problem;
      widget.onAnalysisResult?.call(problem != null);
      if (problem != null) {
        _outcome = outcome;
        // Reading with cloud AI may still help: that stays on the form.
        if (_cloudOffer == null) {
          await _analysisFailed(_problemTextOf(context.l10n, problem));
          return;
        }
      }
    }
    _setStage(ProcessingStage.ready);
    setState(() {
      _outcome = outcome;
      _seed(outcome.record, typeFromRecord: true);
      _phase = _Phase.review;
      _applyAutoOwner();
    });
  }

  /// The reading of a saved record failed: the error, with Try Again. The
  /// record and its original stay as they are.
  Future<void> _analysisFailed(String message) async {
    widget.onAnalysisResult?.call(true);
    final retry = await showErrorDialog(context, title: context.l10n.anzFailed, message: message);
    if (!mounted) return;
    if (retry) {
      await _process();
    } else {
      Navigator.of(context).pop(false);
    }
  }

  // ------------------------------------------------------------ pages

  /// Repeated pages are offered for removal; pages that may be separate
  /// documents are never kept together without the user's choice. False
  /// when the screen closed (the pages went to "Save as separate").
  Future<bool> _checkPages(List<TextExtractionResult> read) async {
    var grouping = analyzePageGrouping([for (final r in read) r.text], pageHashes: _pageHashes);
    // Later pages first, so earlier page numbers stay valid.
    for (final (page, same) in grouping.duplicates.reversed) {
      if (!mounted) return false;
      final remove = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text(context.l10n.pagesDuplicateTitle),
          content: Text(context.l10n.pagesDuplicateBody(page, same)),
          actionsOverflowDirection: VerticalDirection.up,
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.l10n.pagesKeepBoth)),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.l10n.pagesRemoveDuplicate)),
          ],
        ),
      );
      if (remove == true) {
        _removedPages.add(_pages.removeAt(page - 1));
        read.removeAt(page - 1);
        if (_pageHashes.length > page - 1) _pageHashes.removeAt(page - 1);
      }
    }
    if (_pageHashes.length == _pages.length) _contentHash = combinedPagesHash(_pageHashes);
    if (_pages.length < 2 || !mounted) return mounted;
    grouping = analyzePageGrouping([for (final r in read) r.text], pageHashes: _pageHashes);
    if (!grouping.mustAsk) return true;
    final separate = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.pagesGroupTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.l10n.pagesGroupBody),
              const SizedBox(height: 8),
              for (final r in grouping.reasons)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('• ${_groupingReason(context, r)}'),
                ),
            ],
          ),
        ),
        actionsOverflowDirection: VerticalDirection.up,
        actions: [
          if (widget.onSaveSeparately != null)
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.pagesSaveSeparately),
            ),
          FilledButton(onPressed: () => Navigator.pop(context, false), child: Text(context.l10n.pagesKeepOne)),
        ],
      ),
    );
    if (separate == true && mounted) {
      _handedOff = true;
      widget.onSaveSeparately!(List.of(_pages));
      Navigator.of(context).pop(false);
      return false;
    }
    return mounted;
  }

  static String _groupingReason(BuildContext context, PageGroupingReason r) => switch (r) {
        PageGroupingReason.differentPatients => context.l10n.pagesReasonPatients,
        PageGroupingReason.differentHospitals => context.l10n.pagesReasonHospitals,
        PageGroupingReason.differentDates => context.l10n.pagesReasonDates,
        PageGroupingReason.differentTypes => context.l10n.pagesReasonTypes,
        PageGroupingReason.pageNumbers => context.l10n.pagesReasonPageNumbers,
        PageGroupingReason.eachComplete => context.l10n.pagesReasonEachComplete,
        PageGroupingReason.unclear => context.l10n.pagesReasonUnclear,
      };

  /// Saves a new import: one file, or every page as its own file.
  Future<MedicalDocument> _importNew(DocumentRepository documents, NewDocumentMetadata metadata) {
    if (_pages.length > 1 && documents is DocumentPagesRepository) {
      return (documents as DocumentPagesRepository).importPages(
        pages: [
          for (final (i, p) in _pages.indexed)
            NewPage(sourcePath: p.path, contentHash: i < _pageHashes.length ? _pageHashes[i] : null),
        ],
        metadata: metadata,
      );
    }
    return documents.importDocument(sourcePath: _pages.first.path, metadata: metadata);
  }

  /// The cloud check before review: at most
  /// [PageVerificationService.inlineBudget], with Skip. What it finds is
  /// shown for review (critical values as suggestions); pages not finished
  /// are finished after saving, in the background.
  Future<ProcessingOutcome> _cloudCheck(ProcessingOutcome outcome) async {
    final scope = AppScope.of(context);
    final service = scope.verification;
    final extraction = outcome.extraction;
    if (service == null || extraction == null || outcome.problem != null) return outcome;
    if (!service.available) {
      _cloudRun = const CloudCheckRun.nothingSent(DocumentVerificationStatus.unavailable);
      return outcome;
    }
    // Nothing is sent before the person agreed (the setup step).
    if (!(scope.cloudCheck?.agreed ?? false)) return outcome;
    final cancel = VerificationCancel();
    setState(() => _cloudCancel = cancel);
    _setStage(ProcessingStage.preparing, context.l10n.cvChecking);
    final pages = FilePageImageSet([for (final p in _pages) PageFile.path(p.path, p.kind)]);
    try {
      final run = await service.checkRecord(
        extraction: extraction,
        record: outcome.record,
        reviews: outcome.reviews,
        pages: pages,
        cancel: cancel,
        onPlanned: (n) => _setStage(ProcessingStage.preparing, currentL10n.cvCheckingPages(n)),
      );
      _cloudRun = run;
      final result = run.result;
      if (result == null) return outcome;
      return outcome.withCloudCheck(result.record, result.reviews);
    } catch (e) {
      AppLogger.error('cloud_check', e);
      return outcome;
    } finally {
      await pages.close();
      if (mounted) setState(() => _cloudCancel = null);
    }
  }

  // ------------------------------------------------------------ duplicates

  /// The user saw that this exact file is saved for someone else (or
  /// unassigned) and chose to save it anyway.
  bool _sharedFileConfirmed = false;

  /// The user chose "Save anyway" on "This looks like a document you
  /// already saved" for this person, type and date.
  String? _nearDuplicateAckKey;

  String get _nearDuplicateKey => '$_personId|${_type.name}|${_date.value}';

  /// The name of family member [id] for the duplicate prompts.
  Future<String> _ownerName(int? id) async {
    final unassigned = context.l10n.peopleUnassigned;
    if (id == null) return unassigned;
    var people = _peopleNow;
    if (people == null) {
      try {
        people = await AppScope.of(context).people?.watchAll().first;
      } catch (_) {}
    }
    return people?.where((p) => p.id == id).firstOrNull?.name ?? unassigned;
  }

  /// A copy of the file already saved for the person this record is for.
  /// Two unassigned copies (no person on either) count as the same person.
  /// Before saving ([saving]) the record goes to [_personId] even when no
  /// one was chosen.
  MedicalDocument? _samePersonCopy(List<MedicalDocument> copies, {bool saving = false}) =>
      !_personAnswered && !saving ? null : copies.where((c) => c.personId == _personId).firstOrNull;

  /// Called when the file is opened and again before saving. The same
  /// person already has this exact file: blocked (Open existing record or
  /// Cancel, never "Add anyway"). Someone else (or no one) has it: a
  /// warning that needs "Add anyway". Returns true to continue.
  Future<bool> _askAboutDuplicate(List<MedicalDocument> copies, {bool saving = false}) async {
    if (_samePersonCopy(copies, saving: saving) case final same?) {
      await _showAlreadySaved(same);
      return false;
    }
    if (_sharedFileConfirmed) return true;
    final existing = copies.first;
    final owner = existing.personId == null ? null : await _ownerName(existing.personId);
    if (!mounted) return false;
    final choice = await showAppDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        key: const ValueKey('duplicateOtherOwner'),
        icon: const Icon(AppIcons.contentCopy, color: AppColors.primary),
        title: Text(context.l10n.rvDuplicateTitle),
        content: SingleChildScrollView(
          child: Text(
            owner != null
                ? context.l10n.dupSavedForOther(owner)
                : existing.documentDate == null
                    ? context.l10n.rvDuplicateBody(existing.type.displayTitle(existing.title))
                    : context.l10n.rvDuplicateBodyDated(existing.type.displayTitle(existing.title), formatLongDate(existing.documentDate!)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, 'cancel'), child: Text(context.l10n.cancel)),
          TextButton(onPressed: () => Navigator.pop(context, 'view'), child: Text(context.l10n.rvOpenSavedRecord)),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Navigator.pop(context, 'import'),
            child: Text(context.l10n.rvAddAnyway),
          ),
        ],
      ),
    );
    if (!mounted) return false;
    switch (choice) {
      case 'import':
        _sharedFileConfirmed = true;
        return true;
      case 'view':
        _openExisting(existing);
        return false;
      default:
        return false;
    }
  }

  /// "This file is already saved for (person)": no way to save it again.
  Future<void> _showAlreadySaved(MedicalDocument existing) async {
    final owner = await _ownerName(existing.personId);
    if (!mounted) return;
    final open = await showAppDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const ValueKey('duplicateSamePerson'),
        icon: const Icon(AppIcons.contentCopy, color: AppColors.primary),
        title: Text(context.l10n.dupAlreadySavedTitle),
        // One PDF may hold several documents: saving pages separately is
        // the way to keep them apart.
        content: SingleChildScrollView(
          child: Text(widget.document?.kind == DocumentFileKind.pdf
              ? '${context.l10n.dupAlreadySavedFor(owner)}\n\n${context.l10n.rvSeveralDocumentsHint}'
              : context.l10n.dupAlreadySavedFor(owner)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.l10n.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.dupOpenExisting),
          ),
        ],
      ),
    );
    if (open == true && mounted) _openExisting(existing);
  }

  void _openExisting(MedicalDocument existing) => Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => DocumentDetailsScreen(document: existing),
      ));

  /// Before a new record is saved, for the person, type and date chosen
  /// now: the exact file again ([_askAboutDuplicate]), then a document
  /// whose text looks the same (a re-scan or another photo; a warning
  /// only). Returns true to save.
  Future<bool> _duplicateGateBeforeSave({bool nearDuplicates = true}) async {
    if (_editing) return true;
    final documents = AppScope.of(context).documents;
    final hash = _contentHash;
    try {
      // Null when analyzing: the record's own file is not a duplicate.
      if (hash != null) {
        final copies = await documents.findAllByContentHash(hash);
        if (!mounted) return false;
        if (copies.isNotEmpty && !await _askAboutDuplicate(copies, saving: true)) return false;
      }
      final text = _outcome?.extraction?.text;
      if (!nearDuplicates || text == null || _nearDuplicateAckKey == _nearDuplicateKey || !mounted) return true;
      final similar = [
        for (final d in await documents.findNearDuplicates(
          personId: _personId,
          type: _type,
          documentDate: _date.value,
          text: text,
        ))
          if ((hash == null || d.contentHash != hash) && d.id != widget.existing?.id) d,
      ];
      if (similar.isEmpty || !mounted) return mounted;
      final existing = similar.first;
      final choice = await showAppDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          key: const ValueKey('nearDuplicate'),
          icon: const Icon(AppIcons.contentCopy, color: AppColors.primary),
          title: Text(context.l10n.dupNearTitle),
          content: SingleChildScrollView(
            child: Text(context.l10n.dupNearBody(
              formatLongDate(existing.documentDate ?? existing.createdAt),
              existing.type.displayTitle(existing.title),
            )),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, 'view'), child: Text(context.l10n.dupOpenExisting)),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
              onPressed: () => Navigator.pop(context, 'save'),
              child: Text(context.l10n.dupSaveAnyway),
            ),
          ],
        ),
      );
      if (!mounted) return false;
      if (choice == 'view') _openExisting(existing);
      if (choice != 'save') return false;
      _nearDuplicateAckKey = _nearDuplicateKey;
      return true;
    } catch (e) {
      // The lookups are a convenience; the repository refuses an exact
      // duplicate itself.
      AppLogger.error('duplicate_gate', e);
      return mounted;
    }
  }

  void _seed(ExtractedRecord r, {required bool typeFromRecord}) {
    if (_seeded) {
      // The old fields may still be attached to widgets in this frame:
      // release their controllers and focus nodes once it is done.
      final old = <void Function()>[
        for (final s in _text.values) s.dispose,
        for (final r in _labs) r.dispose,
        for (final r in _refs) r.dispose,
        for (final r in _meds) r.dispose,
        for (final r in _billItems) r.dispose,
        for (final r in _dItems) r.dispose,
        for (final r in _others) r.dispose,
        _admissionDate.dispose,
        _dischargeDate.dispose,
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
    _docName = r.patientName.value;
    _docNameFound = r.patientName.isFound;
    _type = r.type.value ?? DocumentType.other;
    _typeNeedsReview = r.type.isUncertain;
    _typeReason = r.type.reason;
    if (!typeFromRecord) {
      _type = DocumentType.other;
      _typeNeedsReview = false;
    }
    _title.text = _type.displayTitle(r.title.value ?? _type.label);
    _titleEdited = r.title.value != null;
    _date = _DateState(r.date);
    _dateKind = r.date.value == null ? null : r.dateKind;
    _dateKindPrinted = _dateKind != null;
    _followUpDate = _DateState(r.followUpDate);
    _followUpTime = _TimeState(r.followUpTime);
    _reportDate = _DateState(r.reportDate);
    _admissionDate = _DateState(r.discharge.admissionDate);
    _dischargeDate = _DateState(r.discharge.dischargeDate);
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
      _F.ward: _TextState(r.discharge.ward),
      _F.briefHistory: _TextState(r.discharge.briefHistory),
      _F.complaints: _TextState(r.discharge.presentingComplaints),
      _F.pastHistory: _TextState(r.discharge.pastHistory),
      _F.examination: _TextState(r.discharge.examination),
      _F.vitals: _TextState(r.discharge.vitals),
      _F.hospitalCourse: _TextState(r.discharge.hospitalCourse),
      _F.dischargeCondition: _TextState(r.discharge.dischargeCondition),
    };
    _imagingGroup = _GroupState(r.imaging.reason);
    _billGroup = _GroupState(r.bill.reason);
    _drafts = _editing
        ? {for (final x in widget.existing!.fieldReviews) x.fieldKey: x}
        : _outcome?.reviews ?? const {};
    _labs
      ..clear()
      ..addAll(r.labResults.map(_LabRowState.fromExtracted));
    for (final (i, key) in FieldKeys.labRowKeys(_labs.map((l) => l.name.text)).indexed) {
      final row = _labs[i]..rowKey = key;
      for (final part in const ['value', 'unit']) {
        final d = _drafts[FieldKeys.lab(key, part)];
        if (d != null && d.status == FieldReviewStatus.autoCorrected && d.userAction == null) row.autoFixes[part] = d;
      }
      // A saved second reading of a row still to check is offered again.
      final open = _drafts[FieldKeys.lab(key, 'value')];
      if (open != null && open.status.isOpen && open.suggestedValue != null && row.alternatives.isEmpty) {
        row
          ..alternatives = {'value': open.suggestedValue!}
          ..alternativeSource = open.suggestionSource;
      }
    }
    _refs
      ..clear()
      ..addAll(r.referenceSections.map(_RefSectionState.fromExtracted));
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
    _dItems
      ..clear()
      ..addAll(r.discharge.items.map(_DischargeItemState.fromExtracted));
    _others
      ..clear()
      ..addAll(r.otherDetails.map(_OtherDetailState.fromExtracted));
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

  /// Discharge summary sections; the single diagnosis and follow-up text
  /// fields are then shown as lists.
  bool get _showsDischarge => _type == DocumentType.dischargeSummary;

  static const _dischargeTextFields = [
    _F.ward, _F.briefHistory, _F.complaints, _F.pastHistory, _F.examination, _F.vitals, _F.hospitalCourse,
    _F.dischargeCondition,
  ];

  /// Report date and hospital identifiers: shown for reports, or whenever
  /// the document has them.
  bool get _showsIds =>
      _showsLabs ||
      _showsImaging ||
      _type == DocumentType.dischargeSummary ||
      _reportDate.value != null;
  bool get _showsTestsOrdered =>
      _type == DocumentType.doctorVisit || !_text[_F.testsOrdered]!.isEmpty;

  /// The visit time goes with a follow-up date.
  bool get _showsVisitTime => _followUpDate.value != null;

  /// Unconfirmed uncertain values that apply to the chosen type.
  int get _pending => _reviewOrder.where((e) => e.$2).length;

  /// Everything that can need checking, in the order it appears on screen.
  List<(_Target, bool)> get _reviewOrder {
    (_Target, bool) text(_F f) => (_text[f]!.target, _text[f]!.needsReview || _text[f]!.pendingSuggestion);
    (_Target, bool) date(_DateState d) => (d.target, d.needsReview || d.pendingSuggestion);
    return [
      (_typeTarget, _typeNeedsReview),
      date(_date),
      for (final f in const [_F.patient, _F.age, _F.sex]) text(f),
      for (final f in const [_F.doctor, _F.hospital, _F.location, _F.department]) text(f),
      if (_showsDischarge) ...[
        date(_admissionDate),
        date(_dischargeDate),
        for (final f in _dischargeTextFields) text(f),
        for (final kind in DischargeItemKind.values)
          for (final r in _dItems)
            if (r.kind == kind) (r.target, r.needsReview),
      ],
      if (_showsLabs)
        for (final r in _labs) (r.target, r.needsReview),
      if (_showsLabs)
        for (final r in _refs) (r.target, r.needsReview),
      if (_showsMeds)
        for (final r in _meds) (r.target, r.needsReview),
      if (_showsImaging) (_imagingGroup.target, _imagingGroup.needsReview),
      if (_showsBill) (_billGroup.target, _billGroup.needsReview),
      if (!_showsDischarge) text(_F.diagnosis),
      text(_F.testsOrdered),
      date(_followUpDate),
      if (_showsVisitTime) (_followUpTime.target, _followUpTime.needsReview),
      if (!_showsDischarge) text(_F.followUp),
      text(_F.notes),
      for (final r in _others) (r.target, r.needsReview),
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
      duration: reduceMotion ? Duration.zero : AppMotion.page,
      curve: AppMotion.exit,
    );
    if (mounted) target.focus.requestFocus();
  }

  /// Releases a removed row once the frame that still shows it is done.
  void _disposeLater(VoidCallback dispose) =>
      WidgetsBinding.instance.addPostFrameCallback((_) => dispose());

  void _setType(DocumentType type) {
    setState(() {
      _type = type;
      _typeChosen = true;
      _typeNeedsReview = false;
      if (!_titleEdited) _title.text = type.displayLabel;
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
        if (identical(state, _date)) _dateChanged(picked);
        state.value = picked;
        state.confirmed = true;
      });
    }
  }

  /// The document date is being set to [to] by hand: a different day
  /// drops the kind (the printed label was for the old date); the same
  /// day keeps it.
  void _dateChanged(DateTime? to) {
    final from = _date.value;
    final same = from != null && to != null && from.year == to.year && from.month == to.month && from.day == to.day;
    if (!same) {
      _dateKind = null;
      _dateKindPrinted = false;
    }
  }

  // ------------------------------------------------- whose record is this

  /// The patient name as it will be saved (the user may have edited it).
  String? get _fieldName => _blankToNull(_text[_F.patient]!.controller.text);

  /// The name field was read unclearly and is not yet confirmed.
  bool get _nameUncertain => _text[_F.patient]!.needsReview;

  /// The name read without doubt (new import) or the saved name of a record
  /// that is moved to someone else (edit): what the check is made against,
  /// besides [_fieldName]. An edit of the field never hides it.
  String? get _checkedDocName {
    if (_editing) return widget.existing!.personId != _personId ? widget.existing!.patientName : null;
    return _docNameFound ? _docName : null;
  }

  List<String?> get _identityNames => [_checkedDocName, _fieldName];

  String get _namesKey => [for (final n in _identityNames) normalizePersonName(n)].join('|');

  /// The family member chosen, once the people list is loaded.
  Person? get _selectedPerson => _peopleNow?.where((p) => p.id == _personId).firstOrNull;

  /// Null when there is nothing to check: no people feature, or an edit
  /// that changes neither the person nor the patient name (settled when it
  /// was saved).
  IdentityStatus? get _identity {
    if (_people == null) return null;
    if (_editing) {
      final e = widget.existing!;
      if (e.personId == _personId && normalizePersonName(e.patientName) == normalizePersonName(_fieldName)) return null;
    }
    // People list still loading: not settled yet.
    if (_personId != null && _selectedPerson == null) return IdentityStatus.unverified;
    return checkIdentityAll(_identityNames, uncertain: _nameUncertain, person: _selectedPerson);
  }

  /// What the save carries for the repository's check, or null while the
  /// user still has to settle whose record this is.
  IdentityResolution? get _identityResolution {
    // A matching member is proposed: nothing is settled until the user answers.
    if (_proposedOwner != null) return null;
    final status = _identity;
    IdentityResolution r(IdentityDecision d) => IdentityResolution(
          d,
          personId: _personId,
          documentName: _checkedDocName ?? _fieldName,
          nameUncertain: _nameUncertain,
        );
    final ack = _identityAck;
    final acked = ack != null && ack.personId == _personId && ack.names == _namesKey ? ack.decision : null;
    switch (status) {
      case null:
        return r(acked ?? IdentityDecision.userChoseOtherPerson);
      case IdentityStatus.match:
        return r(IdentityDecision.verifiedMatch);
      case IdentityStatus.noPerson:
        if (_autoOwner) return r(IdentityDecision.autoUnassigned);
        return _personAnswered ? r(acked ?? IdentityDecision.userChoseOtherPerson) : null;
      case IdentityStatus.unverified:
        if (_personId != null && _selectedPerson == null) return null;
        final hasName = _identityNames.any((n) => normalizePersonName(n).isNotEmpty);
        return acked != null && decisionCovers(acked, IdentityStatus.unverified, documentHasName: hasName)
            ? r(acked)
            : null;
      case IdentityStatus.mismatch:
        return acked == IdentityDecision.userConfirmedDespiteMismatch ? r(acked!) : null;
    }
  }

  bool get _identityBlocksSave => _identityResolution == null;

  /// Once the document has been read and the family is known: whose record
  /// this is follows the printed name alone (never the app's active person,
  /// which stays as it is). One matching member is only proposed (the user
  /// confirms it before Save, see [_proposedOwner]); otherwise the record is
  /// Unassigned and the patient not confirmed (Save allowed).
  void _applyAutoOwner() {
    if (_editing || _autoOwnerDone || _outcome == null || _people == null) return;
    final people = _peopleNow;
    if (people == null) return;
    _autoOwnerDone = true;
    // A saved record already filed for someone stays with them: reading it
    // never moves it. [_identity] still checks the printed name against them
    // and Save waits for the user if it differs or could not be read.
    if (_analyzing && widget.existing!.personId != null) return;
    _checkInitialPerson = false;
    _proposedOwner = autoOwner(_docName, people, uncertain: !_docNameFound);
    _personId = null;
    _personAnswered = true;
    _autoOwner = true;
    _identityAck = null;
  }

  /// The user chose [id] themself (picker or "Who is this for?").
  /// Changes only this record, never the app's active person.
  void _personChosen(int? id) => setState(() {
        _proposedOwner = null;
        _personId = id;
        _personAnswered = true;
        _autoOwner = false;
        _identityAck = (personId: id, names: _namesKey, decision: IdentityDecision.userChoseOtherPerson);
      });

  /// "Yes, (member)" on the proposal: saved for them as a verified match
  /// (the names are checked again on save).
  void _acceptProposedOwner(Person person) => setState(() {
        _proposedOwner = null;
        _personId = person.id;
        _personAnswered = true;
        _autoOwner = true;
        _identityAck = null;
      });

  void _ackIdentity(IdentityDecision decision) =>
      setState(() => _identityAck = (personId: _personId, names: _namesKey, decision: decision));

  /// The name on the record that is not [person]'s.
  String? _mismatchedName(Person person) =>
      _identityNames.where((n) => checkIdentity(n, person: person) == IdentityStatus.mismatch).firstOrNull;

  Future<void> _confirmDespiteMismatch() async {
    final person = _selectedPerson;
    if (person == null) return;
    final sure = await confirmIdentityDespiteMismatch(
      context,
      documentName: _mismatchedName(person) ?? '',
      personName: person.name,
    );
    if (sure && mounted) _ackIdentity(IdentityDecision.userConfirmedDespiteMismatch);
  }

  /// "Add family member": the usual add dialog with an empty name (never
  /// filled in from the document); then the user chooses who it is for.
  Future<void> _addMemberForIdentity() async {
    final repo = AppScope.of(context).people;
    if (repo == null) return;
    final person = await addPersonFlow(context, repo);
    if (person == null || !mounted) return;
    await _choosePerson();
  }

  Widget _identitySection() {
    final status = _identity;
    final person = _selectedPerson;
    if (status == null || status == IdentityStatus.noPerson) return const SizedBox.shrink();
    if (_personId != null && person == null) return const SizedBox.shrink();
    // The automatic-assignment note already shows the name on the document.
    if (_autoOwner && status == IdentityStatus.match) return const SizedBox.shrink();
    final shownName = status == IdentityStatus.mismatch && person != null
        ? _mismatchedName(person)
        : _fieldName ?? _checkedDocName;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: IdentityCheckCard(
        status: status,
        documentName: shownName,
        uncertain: _nameUncertain,
        person: person,
        resolved: _identityResolution != null,
        // The file is already saved during Analyze: nothing is "imported".
        editing: _editing || _analyzing,
        enabled: !_saving,
        onChooseAnother: _choosePerson,
        onAddMember: _addMemberForIdentity,
        onCancel: _cancel,
        onConfirmDespite: _confirmDespiteMismatch,
        onConfirmPerson: () => _ackIdentity(
          _extracted ? IdentityDecision.userConfirmedUnverified : IdentityDecision.manualEntry,
        ),
        // Members the document's name belongs to (names only, never a
        // hospital number); switching sets this record's person only.
        candidates: status == IdentityStatus.mismatch ? identityCandidates(shownName, _peopleNow ?? const []) : const [],
        onSwitchTo: (p) => _personChosen(p.id),
      ),
    );
  }

  // ---------------------------------------------------------------- saving

  /// Why Save cannot go ahead yet: whose record this is still has to be
  /// chosen or checked. Null when nothing about the person blocks it.
  String? get _identityBlockReason {
    if (!_identityBlocksSave) return null;
    if (_proposedOwner != null) return context.l10n.idOwnerConfirmNeeded;
    return !_personAnswered ? context.l10n.rvChooseWhoFor : context.l10n.idSaveBlocked;
  }

  /// Takes the user to "Who is this for?" / the identity card (top of the
  /// form).
  Future<void> _goToIdentity() async {
    if (!_scroll.hasClients) return;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) {
      _scroll.jumpTo(0);
    } else {
      await _scroll.animateTo(0, duration: AppMotion.page, curve: AppMotion.exit);
    }
  }

  /// One save at a time: a second tap while the first is still checking or
  /// saving does nothing.
  Future<void> _save() async {
    if (_saveInFlight || _saving) return;
    _saveInFlight = true;
    try {
      await _saveNow();
    } finally {
      _saveInFlight = false;
    }
  }

  Future<void> _saveNow({bool retried = false}) async {
    if (!_formKey.currentState!.validate()) {
      _snack(context.l10n.rvRequiredEmpty);
      return;
    }
    final pending = _pending;
    if (pending > 0) {
      _snack(context.l10n.rvPendingBeforeSave(pending));
      unawaited(_goToNext());
      return;
    }
    if (_identityBlockReason case final reason?) {
      _snack(reason);
      unawaited(_goToIdentity());
      return;
    }
    if (!await _duplicateGateBeforeSave() || !mounted) return;

    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    try {
      final documents = AppScope.of(context).documents;
      final verification = AppScope.of(context).verification;
      final cloudJob = AppScope.of(context).cloudCheckJob;
      final debugStore = AppScope.of(context).debugRuns;
      final MedicalDocument saved;
      if (widget.existing case final doc?) {
        saved = await documents.updateDocument(doc, _buildMetadata());
      } else {
        saved = await _importNew(documents, _buildMetadata());
      }
      if (!_editing) {
        if ((verification, _cloudRun) case (final service?, final run?)) {
          // Finished pages become the cache; the rest are queued and
          // finished in the background (never changing saved values).
          unawaited(() async {
            try {
              await service.recordRun(saved.id, run);
              if (run.pending.isNotEmpty) await cloudJob?.run();
            } catch (e) {
              AppLogger.error('cloud_check_record', e);
            }
          }());
        }
      }
      _saved = true;
      // Developer options: the extraction runs of this reading are kept
      // with the record (encrypted database; never in backups).
      final runs = [...?_outcome?.debugRuns, ..._failedDebugRuns];
      if (debugStore != null && runs.isNotEmpty && !_editing) {
        unawaited(debugStore.saveRuns(saved.id, runs).then((_) {}, onError: (Object e) {
          AppLogger.error('debug_runs_save', e);
        }));
      }
      widget.onSaved?.call(saved);
      // The record is saved; reminders are offered on top (never block).
      if (mounted) {
        try {
          await offerRemindersAfterSave(context, saved, before: widget.existing);
        } catch (e) {
          AppLogger.error('document_reminders_offer', e);
        }
      }
      navigator.pop(true);
      return;
    } on DuplicateDocumentException {
      // Saved meanwhile (another import of the same file): ask again with
      // what is in the database now.
      if (!mounted) return;
      setState(() => _saving = false);
      if (!retried) {
        await _saveNow(retried: true);
        return;
      }
      // Refused again: say so instead of doing nothing.
      await showErrorDialog(
        context,
        title: context.l10n.rvDuplicateTitle,
        message: context.l10n.rvNotSavedTryAgain,
        canRetry: false,
      );
    } on UnsupportedDocumentFormatException {
      if (!mounted) return;
      setState(() => _saving = false);
      await showErrorDialog(
        context,
        title: context.l10n.addRecordImportFailed,
        message: context.l10n.addRecordUnsupportedFormat,
        canRetry: false,
      );
    } on IdentityNotResolvedException catch (e) {
      // The repository's own check refused it: whose record this is has to
      // be settled on the form.
      AppLogger.error('document_save_identity', e);
      if (!mounted) return;
      setState(() => _saving = false);
      _snack(context.l10n.idSaveBlocked);
      unawaited(_goToIdentity());
    } catch (e) {
      AppLogger.error('document_save', e);
      if (!mounted) return;
      setState(() => _saving = false);
      final retry = await showErrorDialog(
        context,
        title: context.l10n.addRecordImportFailed,
        message: e is FileSystemException ? context.l10n.rvSaveStorageFailed : context.l10n.rvNotSavedTryAgain,
      );
      if (retry && mounted) await _saveNow();
    } finally {
      // Never left showing "Saving…" after a failure.
      if (mounted && _saving && !_saved) setState(() => _saving = false);
    }
  }

  /// The record was saved and the screen is closing.
  bool _saved = false;

  /// Saves only the original file (plus its text, for search) without
  /// reviewing details. Nothing unconfirmed is stored; details can be added
  /// later with Edit.
  Future<void> _saveFileOnly() async {
    if (_saveInFlight || _saving) return;
    _saveInFlight = true;
    try {
      await _saveFileOnlyNow();
    } finally {
      _saveInFlight = false;
      if (mounted && _saving && !_saved) setState(() => _saving = false);
    }
  }

  Future<void> _saveFileOnlyNow() async {
    final ok = await showConfirmationDialog(
      context,
      title: context.l10n.rvSaveWithoutDetailsTitle,
      message: context.l10n.rvSaveWithoutDetailsBody,
      confirmLabel: context.l10n.rvSaveFileOnly,
    );
    if (!ok || !mounted) return;
    if (_identityBlockReason case final reason?) {
      _snack(reason);
      unawaited(_goToIdentity());
      return;
    }
    if (!await _duplicateGateBeforeSave(nearDuplicates: false) || !mounted) return;
    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    try {
      final saved = await _importNew(
            AppScope.of(context).documents,
            NewDocumentMetadata(
              type: _typeNeedsReview ? DocumentType.other : _type,
              title: _title.text.trim().isEmpty || _title.text.trim() == _type.displayLabel ? _type.label : _title.text.trim(),
              extractedText: _outcome?.extraction?.text,
              extractionSource: ExtractionSource.manual,
              contentHash: _contentHash,
              personId: _personId,
              identity: _identityResolution,
              sharedFileConfirmed: _sharedFileConfirmed,
            ),
          );
      _saved = true;
      widget.onSaved?.call(saved);
      navigator.pop(true);
    } catch (e) {
      AppLogger.error('save_file_only', e);
      if (!mounted) return;
      setState(() => _saving = false);
      _snack(context.l10n.rvFileNotSaved);
    }
  }

  /// Review-trail key of each text field (record field names).
  static const _docKeys = {
    _F.doctor: 'doctor', _F.hospital: 'hospital', _F.location: 'facilityLocation', _F.patient: 'patientName', //
    _F.age: 'patientAge', _F.sex: 'patientSex', _F.department: 'department', _F.diagnosis: 'diagnosis',
    _F.notes: 'notes', _F.followUp: 'followUpInstructions', _F.testsOrdered: 'testsOrdered',
    _F.scanType: 'scanType', _F.bodyPart: 'bodyPart', _F.findings: 'findings', _F.impression: 'impression',
    _F.billNumber: 'billNumber', _F.billTotal: 'billTotal', _F.ward: 'ward', _F.briefHistory: 'briefHistory',
    _F.complaints: 'presentingComplaints', _F.pastHistory: 'pastHistory', _F.examination: 'examination',
    _F.vitals: 'vitals', _F.hospitalCourse: 'hospitalCourse', _F.dischargeCondition: 'dischargeCondition',
  };

  /// Text fields that may be left unresolved: notes and prose only.
  /// Identity, the document type and medicines must always be settled.
  static const _proseFields = {
    _F.notes, _F.diagnosis, _F.testsOrdered, _F.findings, _F.impression, _F.briefHistory, _F.complaints,
    _F.pastHistory, _F.examination, _F.vitals, _F.hospitalCourse, _F.dischargeCondition,
  };

  /// The user's decision on every value that was flagged, corrected
  /// automatically or changed, for the review trail. The value first read
  /// is kept as the original (the repository never overwrites a saved one).
  List<FieldReview> _reviewsToSave() {
    final now = appNow();
    final out = <String, FieldReview>{};

    FieldReview decide({
      required String key,
      required bool flagged,
      required String? read,
      required String? value,
      required bool leftUnresolved,
      String? alternative,
      SuggestionSource? alternativeSource,
      FieldReviewAction? chosen,
      bool unreadable = false,
      int? page,
    }) {
      final draft = _drafts[key];
      final open = draft?.status.isOpen == true ? draft!.status : null;
      final base = FieldReview(
        fieldKey: key,
        status: FieldReviewStatus.needsReview,
        // The first reading (null when nothing was read before cloud AI).
        originalValue: draft != null ? draft.originalValue : read,
        suggestedValue: alternative ?? draft?.suggestedValue,
        suggestionSource: alternative != null ? alternativeSource : draft?.suggestionSource,
        evidenceText: draft?.evidenceText,
        page: draft?.page ?? page,
        reason: draft?.reason,
        method: draft?.method,
        decidedAt: now,
      );
      if (leftUnresolved) {
        return base.copyWith(
          status: open ??
              (unreadable
                  ? FieldReviewStatus.unreadable
                  : alternative != null
                      ? FieldReviewStatus.conflicting
                      : FieldReviewStatus.needsReview),
          userAction: FieldReviewAction.leftUnresolved,
        );
      }
      // A value read by cloud AI (from the page images) and kept by the
      // user: the user accepted the cloud's suggestion.
      final acceptedCloud = base.suggestionSource == SuggestionSource.cloud &&
          base.suggestedValue != null &&
          value == base.suggestedValue &&
          (base.originalValue ?? '') != (value ?? '');
      final changed = (value ?? '') != (read ?? '') || acceptedCloud;
      final action = chosen ??
          (acceptedCloud
              ? FieldReviewAction.acceptedSuggestion
              : changed
              ? FieldReviewAction.edited
              : (base.suggestedValue != null && base.suggestedValue != value
                  ? FieldReviewAction.rejectedSuggestion
                  : FieldReviewAction.confirmed));
      return FieldReview(
        fieldKey: key,
        status: changed ? FieldReviewStatus.userCorrected : FieldReviewStatus.userVerified,
        originalValue: base.originalValue,
        suggestedValue: base.suggestedValue,
        suggestionSource: base.suggestionSource,
        finalValue: value,
        evidenceText: base.evidenceText,
        page: base.page,
        reason: base.reason,
        method: base.method,
        userAction: flagged || changed ? action : FieldReviewAction.confirmed,
        decidedAt: now,
      );
    }

    // Lab rows.
    if (_showsLabs) {
      final used = {for (final r in _labs) ?r.rowKey};
      for (final row in _labs) {
        if (row.isBlank) continue;
        var key = row.rowKey;
        if (key == null) {
          var n = 0;
          while (used.contains(FieldKeys.labRow(row.name.text, n))) {
            n++;
          }
          key = FieldKeys.labRow(row.name.text, n);
          used.add(key);
        }
        final value = _blankToNull(row.value.text), unit = _blankToNull(row.unit.text);
        // Automatic corrections: kept (with the value saved), or undone.
        for (final MapEntry(key: part, value: fix) in row.autoFixes.entries) {
          final current = part == 'unit' ? unit : value;
          if (row.undone.contains(part)) {
            out[fix.fieldKey] = FieldReview(
              fieldKey: fix.fieldKey,
              status: FieldReviewStatus.userVerified,
              originalValue: fix.originalValue,
              suggestedValue: fix.finalValue,
              suggestionSource: SuggestionSource.rules,
              finalValue: current,
              evidenceText: fix.evidenceText,
              page: fix.page,
              reason: fix.reason,
              method: fix.method,
              userAction: FieldReviewAction.rejectedSuggestion,
              decidedAt: now,
            );
          } else if (current != fix.finalValue) {
            out[fix.fieldKey] = fix.copyWith(
              status: FieldReviewStatus.userCorrected,
              finalValue: current,
              userAction: FieldReviewAction.edited,
              decidedAt: now,
            );
          } else {
            out[fix.fieldKey] = fix;
          }
        }
        final vKey = FieldKeys.lab(key, 'value');
        if (out.containsKey(vKey)) continue;
        final flagged = row.uncertainReason != null;
        final changed = (value ?? '') != (row.readValue ?? '');
        if (!flagged && !changed && !row.leftUnresolved) continue;
        // A flagged row the user did not settle cannot be saved (the gate);
        // left unresolved, it is saved apart with its review.
        out[vKey] = decide(
          key: vKey,
          flagged: flagged,
          read: row.readValue,
          value: value,
          leftUnresolved: row.leftUnresolved,
          alternative: row.alternatives['value'],
          alternativeSource: row.alternativeSource,
          chosen: row.chosen,
          unreadable: row.unreadable,
          page: row.page,
        );
      }
    }

    // Text fields shown on the form.
    for (final MapEntry(key: f, value: st) in _text.entries) {
      final name = _docKeys[f];
      if (name == null) continue;
      final value = _blankToNull(st.controller.text);
      final flagged = st.status == ExtractionStatus.uncertain;
      final changed = (value ?? '') != (st.read ?? '');
      if (!flagged && !changed && !st.leftUnresolved) continue;
      // An unchanged value nobody looked at (a field not shown) is skipped.
      if (flagged && !st.confirmed && !st.leftUnresolved) continue;
      out[FieldKeys.doc(name)] = decide(
        key: FieldKeys.doc(name),
        flagged: flagged,
        read: st.read,
        value: st.leftUnresolved ? null : value,
        leftUnresolved: st.leftUnresolved,
        alternative: st.alternative,
        alternativeSource: st.alternativeSource,
        chosen: st.chosen,
        unreadable: st.unreadable,
      );
    }

    // Dates.
    String? day(DateTime? d) => d == null
        ? null
        : '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    for (final (name, st) in [('date', _date), ('followUpDate', _followUpDate), ('reportDate', _reportDate)]) {
      final flagged = st.status == ExtractionStatus.uncertain;
      final changed = day(st.value) != day(st.read);
      if (!(flagged && st.confirmed) && !changed) continue;
      out[FieldKeys.doc(name)] = decide(
        key: FieldKeys.doc(name),
        flagged: flagged,
        read: day(st.read),
        value: day(st.value),
        leftUnresolved: false,
        alternative: st.alternative == null ? null : day(st.alternative),
        alternativeSource: st.alternativeSource,
      );
    }
    // Cloud check drafts not decided above: values cloud AI read the same
    // (checked by cloud AI), text it found that the phone missed (still
    // to check, on the record), and corrections kept as made.
    for (final d in _drafts.values) {
      if (d.method == ruleFirstMethod && !out.containsKey(d.fieldKey)) {
        // Rule-first verification: "checked by cloud AI" is kept; a
        // suggestion for an empty field the user did not take is recorded
        // as dismissed; other open drafts stay as they are.
        if (d.status == FieldReviewStatus.geminiVerified) {
          out[d.fieldKey] = d;
        } else if (d.originalValue == null && d.suggestedValue != null) {
          out[d.fieldKey] = d.copyWith(
            status: FieldReviewStatus.notFound,
            userAction: FieldReviewAction.rejectedSuggestion,
            decidedAt: now,
          );
        }
        continue;
      }
      if (d.method != 'cloud_check' || out.containsKey(d.fieldKey)) continue;
      if (FieldKeys.isPageFinding(d.fieldKey) || d.status == FieldReviewStatus.geminiVerified) {
        out[d.fieldKey] = d;
      } else if (d.status == FieldReviewStatus.autoCorrected) {
        out[d.fieldKey] = d;
      } else if (d.status.isOpen && (FieldKeys.isLab(d.fieldKey) || FieldKeys.isMed(d.fieldKey))) {
        // The row was settled through the review gate.
        out[d.fieldKey] = d.copyWith(
          status: FieldReviewStatus.userVerified,
          userAction: FieldReviewAction.confirmed,
          decidedAt: now,
        );
      }
    }
    return out.values.toList();
  }

  NewDocumentMetadata _buildMetadata() {
    // A value left unresolved is not saved as the record's value; it is
    // kept only in the review trail.
    String? t(_F f) => _text[f]!.leftUnresolved ? null : _blankToNull(_text[f]!.controller.text);
    final outcome = _outcome;
    return NewDocumentMetadata(
      type: _type,
      title: _title.text,
      documentDate: _date.value,
      documentDateKind: _date.value == null ? null : _dateKind,
      doctor: t(_F.doctor),
      doctorRole: t(_F.doctor) == null ? null : _doctorRole,
      doctorSourceLabel: t(_F.doctor) == null ? null : _doctorSourceLabel,
      hospital: t(_F.hospital),
      hospitalId: _chosenHospitalId,
      facilityLocation: t(_F.location),
      patientName: t(_F.patient),
      patientAge: t(_F.age),
      patientSex: t(_F.sex),
      reportDate: _reportDate.value,
      department: t(_F.department),
      // A discharge summary's diagnoses and instructions are its lists
      // (one per line), kept apart from the other fields.
      diagnosis: _showsDischarge ? _joined(DischargeItemKind.diagnosis) : t(_F.diagnosis),
      notes: t(_F.notes),
      followUpDate: _followUpDate.value,
      followUpTime: _followUpDate.value == null ? null : _followUpTime.value,
      followUpInstructions: _showsDischarge ? _joined(DischargeItemKind.followUpInstruction) : t(_F.followUp),
      testsOrdered: _showsTestsOrdered ? t(_F.testsOrdered) : null,
      replacesReading: _analyzing,
      extractedText: _editing ? widget.existing!.extractedText ?? outcome?.extraction?.text : outcome?.extraction?.text,
      extractionSource: _editing
          ? widget.existing!.extractionSource
          : outcome?.source ?? ExtractionSource.manual,
      extractionEngine: _editing
          ? widget.existing!.extractionEngine
          : (outcome == null || outcome.problem != null || outcome.record.fieldCount == 0)
              ? null
              : outcome.engine,
      contentHash: _contentHash,
      verificationStatus: _editing ? null : _cloudRun?.status,
      // Pre-selected from the saved record when editing.
      personId: _personId,
      identity: _identityResolution,
      sharedFileConfirmed: _sharedFileConfirmed,
      labResults: _showsLabs ? [for (final r in _labs) if (!r.isBlank && !r.leftUnresolved) r.toResult()] : const [],
      unresolvedLabResults: _showsLabs ? [for (final r in _labs) if (!r.isBlank && r.leftUnresolved) r.toResult()] : const [],
      fieldReviews: _reviewsToSave(),
      referenceSections: _showsLabs ? [for (final r in _refs) r.section] : const [],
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
      discharge: _showsDischarge
          ? DischargeSummaryDetails(
              admissionDate: _admissionDate.value,
              dischargeDate: _dischargeDate.value,
              ward: t(_F.ward),
              briefHistory: t(_F.briefHistory),
              presentingComplaints: t(_F.complaints),
              pastHistory: t(_F.pastHistory),
              hospitalCourse: t(_F.hospitalCourse),
              examination: t(_F.examination),
              vitals: t(_F.vitals),
              dischargeCondition: t(_F.dischargeCondition),
              items: [for (final r in _dItems) if (!r.isBlank && !(r.suggested && !r.confirmed)) r.toItem()],
            )
          : null,
      otherDetails: [for (final r in _others) if (!r.isBlank && !(r.suggested && !r.confirmed)) r.toDetail()],
    );
  }

  /// The listed items of [kind], one per line; null when there are none.
  String? _joined(DischargeItemKind kind) {
    final lines = [
      for (final r in _dItems)
        if (r.kind == kind && !r.isBlank) r.text.text.trim(),
    ];
    return lines.isEmpty ? null : lines.join('\n');
  }

  static String? _blankToNull(String s) => s.trim().isEmpty ? null : s.trim();

  // ------------------------------------------------------- leaving unsaved

  /// Everything the user can change, as one comparable string.
  String _snapshot() {
    final m = _buildMetadata();
    return [
      m.type, m.title, m.documentDate, m.documentDateKind, m.reportDate, m.doctor, m.hospital, m.facilityLocation,
      m.patientName, m.patientAge, m.patientSex, m.department, m.diagnosis,
      m.notes, m.followUpDate, m.followUpTime, m.followUpInstructions, m.testsOrdered, m.personId,
      for (final r in m.labResults) [r.testName, r.value, r.unit, r.referenceRange, r.flag],
      for (final r in m.referenceSections) [r.title, r.body],
      for (final r in m.medicines) [r.name, r.dosage, r.frequency, r.duration, r.instructions],
      m.imaging?.scanType, m.imaging?.bodyPart, m.imaging?.findings, m.imaging?.impression,
      m.bill?.billNumber, m.bill?.totalAmount,
      for (final i in m.bill?.items ?? const <BillItem>[]) [i.description, i.amount],
      for (final r in m.medicines) r.route,
      m.discharge?.admissionDate, m.discharge?.dischargeDate, m.discharge?.ward, m.discharge?.briefHistory,
      m.discharge?.presentingComplaints, m.discharge?.pastHistory, m.discharge?.hospitalCourse,
      m.discharge?.examination, m.discharge?.vitals, m.discharge?.dischargeCondition,
      for (final i in m.discharge?.items ?? const <DischargeItem>[]) [i.kind, i.text, i.detail, i.date, i.stage],
      for (final o in m.otherDetails) [o.label, o.value],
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
        title: context.l10n.rvDiscardTitle,
        message: _editing || _analyzing
            ? context.l10n.rvDiscardEditBody
            : context.l10n.rvDiscardNewBody,
        cancelLabel: context.l10n.rvKeepEditing,
        confirmLabel: context.l10n.rvDiscard,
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

  /// [_seed] from a new reading of the same document, keeping everything
  /// the person already confirmed or edited: confirmed text fields and
  /// dates, a type they chose, and the discharge items or medicines once
  /// they changed them. Only values they have not touched are replaced.
  void _reseedKeepingUserValues(ExtractedRecord r) {
    final texts = {
      for (final MapEntry(:key, :value) in _text.entries)
        if (value.confirmed) key: value.controller.text,
    };
    final dates = <String, DateTime?>{
      for (final (name, s) in [
        ('date', _date),
        ('followUp', _followUpDate),
        ('report', _reportDate),
        ('admission', _admissionDate),
        ('discharge', _dischargeDate),
      ])
        if (s.confirmed) name: s.value,
    };
    final dateKind = _date.confirmed ? (_dateKind, _dateKindPrinted) : null;
    final type = _typeChosen ? _type : null;
    // Lists the person changed are taken out before the old rows are
    // released, and put back after.
    // A reading without discharge details (the AI reply has none) keeps
    // the ones read before from the printed labels.
    final keptItems = _dItemsTouched || _dItems.any((i) => i.confirmed) || r.discharge.items.isEmpty
        ? List.of(_dItems)
        : null;
    final earlier = {
      for (final f in _dischargeTextFields)
        if (!_text[f]!.isEmpty && !_text[f]!.confirmed) f: _text[f]!,
    };
    final earlierDates = (admission: _admissionDate, discharge: _dischargeDate);
    if (keptItems != null) _dItems.clear();
    final keptMeds = _medsTouched || _meds.any((m) => m.confirmed) ? List.of(_meds) : null;
    if (keptMeds != null) _meds.clear();
    // Other details come only from the printed labels: a reading without
    // them (the AI reply) or the person's changes keep the ones shown.
    final keptOthers =
        _othersTouched || _others.any((o) => o.confirmed) || r.otherDetails.isEmpty ? List.of(_others) : null;
    if (keptOthers != null) _others.clear();

    _seed(r, typeFromRecord: true);

    for (final MapEntry(:key, :value) in earlier.entries) {
      if (_text[key]!.isEmpty) _text[key]!.controller.text = value.controller.text;
    }
    _admissionDate.value ??= earlierDates.admission.value;
    _dischargeDate.value ??= earlierDates.discharge.value;
    for (final MapEntry(:key, :value) in texts.entries) {
      _text[key]!
        ..controller.text = value
        ..confirmed = true;
    }
    for (final MapEntry(:key, :value) in dates.entries) {
      final s = switch (key) {
        'date' => _date,
        'followUp' => _followUpDate,
        'report' => _reportDate,
        'admission' => _admissionDate,
        _ => _dischargeDate,
      };
      s
        ..value = value
        ..confirmed = true;
    }
    if (dateKind != null) {
      _dateKind = dateKind.$1;
      _dateKindPrinted = dateKind.$2;
    }
    if (type != null) {
      _type = type;
      _typeNeedsReview = false;
      _typeChosen = true;
    }
    if (keptItems != null) {
      final fresh = List.of(_dItems);
      _dItems
        ..clear()
        ..addAll(keptItems);
      _disposeLater(() {
        for (final i in fresh) {
          i.dispose();
        }
      });
      _dItemsTouched = true;
    }
    if (keptOthers != null) {
      final fresh = List.of(_others);
      _others
        ..clear()
        ..addAll(keptOthers);
      _disposeLater(() {
        for (final o in fresh) {
          o.dispose();
        }
      });
      _othersTouched = _othersTouched || keptOthers.isNotEmpty;
    }
    if (keptMeds != null) {
      final fresh = List.of(_meds);
      _meds
        ..clear()
        ..addAll(keptMeds);
      _disposeLater(() {
        for (final m in fresh) {
          m.dispose();
        }
      });
      _medsTouched = true;
    }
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
      final updated = await _processing!.analyzeWithCloud(
        outcome,
        path: picked.path,
        kind: picked.kind,
        morePaths: [for (final p in _pages.skip(1)) p.path],
      );
      if (!mounted) return;
      setState(() {
        _outcome = updated;
        _reseedKeepingUserValues(updated.record);
        _cloudBusy = false;
      });
      final omitted = updated.cloudInput == CloudInput.pages ? processing.cloudPageCount(outcome) : null;
      final rf = updated.ruleFirst;
      _snack(
        rf != null
            ? (rf.sent.isEmpty
                ? context.l10n.rfNothingToCheck
                : context.l10n.rfSummary(
                    rf.sent.length,
                    rf.count(VerificationDecision.confirmed),
                    rf.toReview,
                    rf.count(VerificationDecision.missingValueFound),
                  ))
            : omitted != null && omitted.total > omitted.sent
                ? context.l10n.rvCloudUpdatedPartial(omitted.sent, omitted.total)
                : context.l10n.rvCloudUpdated,
      );
    } on LlmException catch (e) {
      if (processing.lastFailedCloudRun case final failed?) _failedDebugRuns.add(failed);
      if (!mounted) return;
      setState(() => _cloudBusy = false);
      await showErrorDialog(
        context,
        title: context.l10n.rvCloudFailedTitle,
        message: context.l10n.rvCloudFailedReason(e.message),
        canRetry: false,
      );
    } catch (e) {
      AppLogger.error('cloud_llm', e);
      if (!mounted) return;
      setState(() => _cloudBusy = false);
      await showErrorDialog(
        context,
        title: context.l10n.rvCloudFailedTitle,
        message: context.l10n.rvSuggestionsUnchanged,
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
    // Shown above Save while it is held back, so a greyed-out button is
    // never left unexplained; tapping it goes to what needs a decision.
    final blockedBy = _phase == _Phase.review && !_saving ? _identityBlockReason : null;
    return PopScope(
      // Back asks first when something would be lost (see [_cancel]).
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_editing ? context.l10n.rvEditTitle : context.l10n.rvReviewTitle),
          leading: IconButton(
            tooltip: context.l10n.cancel,
            icon: const Icon(AppIcons.close),
            onPressed: _saving ? null : _cancel,
          ),
        ),
        body: _phase == _Phase.processing
            ? _ProgressView(stage: _stage, detail: _stageDetail, onSkip: _cloudCancel?.cancel)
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
                if (blockedBy != null)
                  _PendingBar(
                    key: const ValueKey('saveBlockedReason'),
                    text: blockedBy,
                    onNext: _goToIdentity,
                    actionLabel: context.l10n.rvShowMe,
                    icon: AppIcons.arrowUpward,
                  ),
                if (pending > 0) _PendingBar(text: context.l10n.rvItemsToCheck(pending), onNext: _goToNext),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: SecondaryButton(
                          label: context.l10n.cancel,
                          onPressed: _saving ? null : _cancel,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: PrimaryButton(
                          label: _editing ? context.l10n.rvSaveChanges : context.l10n.rvSaveRecord,
                          loadingLabel: context.l10n.rvSaving,
                          loading: _saving,
                          onPressed: busy || _identityBlocksSave ? null : _save,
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

  /// What the cloud check did, in honest words ("checked by cloud AI",
  /// never "verified correct"), and the text it found that the phone
  /// missed.
  Widget? _cloudBanner() {
    final run = _cloudRun;
    if (run == null) return null;
    final l = context.l10n;
    final open = _drafts.values.where((d) => d.method == 'cloud_check' && d.status.isOpen).length;
    final text = switch (run.status) {
      DocumentVerificationStatus.cloudChecked => open > 0 ? '${l.cvReviewChecked} ${l.cvReviewFindings(open)}' : l.cvReviewChecked,
      DocumentVerificationStatus.pending => l.cvReviewPending,
      DocumentVerificationStatus.unavailable || DocumentVerificationStatus.failed => l.cvReviewUnavailable,
      _ => null,
    };
    final findings = [
      for (final d in _drafts.values)
        if (FieldKeys.isPageFinding(d.fieldKey) && d.suggestedValue != null)
          d.originalValue == null
              ? l.cvMissingItem(d.page ?? 1, d.suggestedValue!)
              : l.cvRowDiffersItem(d.page ?? 1, d.originalValue!, d.suggestedValue!),
    ];
    if (text == null && findings.isEmpty) return null;
    return Padding(
      key: const ValueKey('cloudCheckBanner'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (text != null) _InfoLine(text),
          if (findings.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(l.cvMissingTitle, style: Theme.of(context).textTheme.titleSmall),
            for (final f in findings)
              Padding(padding: const EdgeInsets.only(top: 4), child: Text(f)),
          ],
        ],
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
          if (!_editing && _people != null) ...[
            if (_proposedOwner case final proposed?)
              _ownerConfirmCard(proposed)
            else if (_autoOwner)
              _autoOwnerNote(),
            // Kept in the tree (its one subscription) while the proposal asks.
            Visibility(
              key: const ValueKey('forPersonVisibility'),
              visible: _proposedOwner == null,
              maintainState: true,
              child: _forPersonSection(),
            ),
            const SizedBox(height: 12),
          ],
          if (_personAnswered) _identitySection(),
          if (!_editing) ?_cloudBanner(),
          if (_editing)
            _InfoLine(context.l10n.rvEditingInfo)
          else
            _VerifyBanner(outcome: _outcome),
          if (!_editing && _severalDocuments) _InfoLine(context.l10n.rvSeveralDocumentsHint),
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
            title: context.l10n.rvSectionDocument,
            icon: AppIcons.description,
            children: [
              _StatusFrame(
                label: context.l10n.tlDocumentType,
                target: _typeTarget,
                status: _typeNeedsReview ? ExtractionStatus.uncertain : null,
                reason: _typeReason,
                uncertainTitle: _type == DocumentType.other ? context.l10n.rvOtherNeedsReview : context.l10n.rvCheckType,
                onConfirm: () => setState(() => _typeNeedsReview = false),
                confirmLabel: context.l10n.rvKeepAs(_type.displayLabel),
                child: LabelAbove(
                  top: 0,
                  label: context.l10n.detType,
                  child: DropdownButtonFormField<DocumentType>(
                    initialValue: _type,
                    isExpanded: true,
                    items: [
                      for (final t in DocumentType.values) DropdownMenuItem(value: t, child: Text(t.displayLabel)),
                    ],
                    onChanged: _saving ? null : (t) => _setType(t!),
                  ),
                ),
              ),
              LabelAbove(
                top: 0,
                label: context.l10n.rvTitleLabel,
                child: TextFormField(
                  controller: _title,
                  enabled: !_saving,
                  maxLength: 200,
                  // Long printed titles wrap instead of being cut off.
                  minLines: 1,
                  maxLines: null,
                  keyboardType: TextInputType.text,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) => _titleEdited = true,
                  validator: (v) => (v == null || v.trim().isEmpty) ? context.l10n.rvEnterTitle : null,
                ),
              ),
              _dateField(_showsLabs ? context.l10n.rvDateCollection : context.l10n.detDate, _date, help: context.l10n.rvDocumentDate),
              if (_date.value != null) _dateKindField(),
              if (_showsIds) _dateField(context.l10n.detReportDate, _reportDate, help: context.l10n.detReportDate),
            ],
          ),
          _SectionCard(
            title: context.l10n.detPatient,
            icon: AppIcons.person,
            children: [
              // New records: chosen at the top ("For: ...").
              if (_people != null && _editing) LabelAbove(top: 0, label: context.l10n.rvFamilyMember, child: _familyMemberField()),
              _textField(_F.patient, context.l10n.rvPatientName),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: _textField(_F.age, context.l10n.detAge)),
                const SizedBox(width: 12),
                Expanded(child: _textField(_F.sex, context.l10n.detGender)),
              ]),
            ],
          ),
          _SectionCard(
            title: context.l10n.rvSectionDoctor,
            icon: AppIcons.localHospital,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _textField(
                    _F.doctor,
                    _doctorRole == null || _doctorRole == 'Doctor' ? context.l10n.detDoctor : context.l10n.rvDoctorSlashRole(_doctorRole!),
                    addLabel: context.l10n.rvAddDoctor,
                  ),
                  if (!_text[_F.doctor]!.isEmpty)
                    _InfoLine(
                      _doctorSourceLabel != null
                          ? context.l10n.rvSourceLabel(_doctorSourceLabel!)
                          : context.l10n.rvRoleNotSpecified,
                    ),
                ],
              ),
              _textField(_F.hospital, context.l10n.rvHospitalClinic, addLabel: context.l10n.rvAddHospital),
              if (AppScope.of(context).hospitals != null)
                HospitalPickerField(
                  textController: _text[_F.hospital]!.controller,
                  initialHospitalId: widget.existing?.hospitalId,
                  enabled: !_saving,
                  onChosen: (id) => setState(() {
                    _chosenHospitalId = id;
                    _text[_F.hospital]!.confirmed = true;
                  }),
                ),
              _textField(_F.location, context.l10n.detLocation),
              _textField(_F.department, context.l10n.detDepartment),
            ],
          ),
          if (_showsDischarge) ..._dischargeSections(),
          if (_showsLabs) _labSection(),
          if (_showsLabs && _refs.isNotEmpty) _referenceSection(),
          if (_showsMeds) _medSection(),
          if (_showsImaging) _imagingSection(),
          if (_showsBill) _billSection(),
          _SectionCard(
            title: context.l10n.rvSectionNotes,
            icon: AppIcons.eventNote,
            children: [
              if (!_showsDischarge) _textField(_F.diagnosis, context.l10n.rvDiagnosisLabel, multiline: true),
              if (_showsTestsOrdered) _textField(_F.testsOrdered, context.l10n.detTestsOrdered, multiline: true),
              _dateField(context.l10n.rvNextVisitLabel, _followUpDate, help: context.l10n.rvNextVisitHelp),
              if (_showsVisitTime) _timeField(context.l10n.rvVisitTime, _followUpTime),
              if (!_showsDischarge) _textField(_F.followUp, context.l10n.rvFollowUpInstructions, multiline: true),
              _textField(_F.notes, context.l10n.detNotes, multiline: true),
            ],
          ),
          if (_others.isNotEmpty) _otherDetailsSection(),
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
        boxShadow: AppShadows.card,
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
                      _pages.length > 1
                          ? context.l10n.pagesCount(_pages.length)
                          : isPdf
                              ? context.l10n.rvPdfDocument
                              : context.l10n.rvPhoto,
                      style: theme.textTheme.titleSmall?.copyWith(color: AppColors.navy, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      context.l10n.rvCompareBelow,
                      style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => picked != null
                            ? _PickedOriginalScreen(pages: List.of(_pages), picker: _picker)
                            : DocumentViewerScreen(document: existing!),
                      )),
                      icon: const Icon(AppIcons.openInNew),
                      label: Text(context.l10n.rvViewOriginal),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (picked != null && !_analyzing) ...[
            const Divider(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _saving || _identityBlocksSave ? null : _saveFileOnly,
                icon: const Icon(AppIcons.save),
                label: Text(context.l10n.rvSaveFileOnlyLater),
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
        final value = person?.displayName ?? context.l10n.detUnassigned;
        return Semantics(
          button: true,
          label: context.l10n.rvPersonSemantics(value),
          excludeSemantics: true,
          child: InkWell(
            onTap: _saving ? null : _choosePerson,
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: const InputDecoration(
                prefixIcon: Icon(AppIcons.familyRestroom),
                suffixIcon: Icon(AppIcons.expandMore),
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
      documentName: _checkedDocName ?? _fieldName,
    );
    if (choice == null || !mounted) return;
    _personChosen(choice.personId);
  }

  /// Top of a new record's form when one member's name matches the printed
  /// name: "This report is for X. Save it under Y (relation)?" with "Yes, Y"
  /// and "Choose another person". Nothing is assigned until answered.
  Widget _ownerConfirmCard(Person person) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final docName = _blankToNull(_docName ?? '') ?? person.name;
    return Container(
      key: const ValueKey('ownerConfirmCard'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.primary, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ExcludeSemantics(child: Icon(AppIcons.help, color: AppColors.primary)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l.idOwnerConfirmQuestion(docName, person.displayName),
                  style: theme.textTheme.titleMedium?.copyWith(color: AppColors.navy),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: l.idOwnerConfirmYes(person.name),
            onPressed: _saving ? null : () => _acceptProposedOwner(person),
          ),
          const SizedBox(height: 8),
          SecondaryButton(label: l.idOwnerChooseAnother, onPressed: _saving ? null : _choosePerson),
        ],
      ),
    );
  }

  /// Top of a new record's form after the app chose the owner from the
  /// printed name: "Assigned to X — name on document: Y · Change", or
  /// "Saved as Unassigned — patient not confirmed (...)" with "Choose
  /// person" / "Add family member".
  Widget _autoOwnerNote() {
    final l = context.l10n;
    final theme = Theme.of(context);
    final person = _selectedPerson;
    final docName = _blankToNull(_docName ?? '');
    final text = person != null
        ? l.idAutoAssigned(person.name, docName ?? '')
        : docName != null
            ? l.idAutoUnassigned(docName)
            : l.idAutoUnassignedNoName;
    Widget action(String label, VoidCallback onTap) => TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: _saving ? null : onTap,
          child: Text(label),
        );
    return Padding(
      key: const ValueKey('autoOwnerNote'),
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Icon(person != null ? AppIcons.info : AppIcons.help, size: 20, color: AppColors.primary),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.navy))),
            ],
          ),
          Wrap(
            spacing: 4,
            children: [
              if (person != null)
                action(l.change, _choosePerson)
              else ...[
                action(l.idChoosePerson, _choosePerson),
                action(l.peopleAddTitle, _addMemberForIdentity),
              ],
            ],
          ),
        ],
      ),
    );
  }

  /// Top of a new record's form: "For: Kanimozhi · Change" once it is
  /// settled, otherwise "Who is this for?" with every family member,
  /// "Add family member" and "Not sure — decide later" (unassigned).
  Widget _forPersonSection() {
    return StreamBuilder<List<Person>>(
      // Keyed: it keeps its one subscription when the note above comes or goes.
      key: const ValueKey('forPersonSection'),
      stream: _people,
      builder: (context, snapshot) {
        final people = snapshot.data ?? const <Person>[];
        final l = context.l10n;
        final theme = Theme.of(context);
        if (_personAnswered) {
          final person = people.where((p) => p.id == _personId).firstOrNull;
          final name = person?.name ?? l.peopleUnassigned;
          return Semantics(
            button: true,
            label: l.peopleForSemantics(name),
            excludeSemantics: true,
            child: Material(
              key: const ValueKey('reviewForPerson'),
              color: AppColors.lightBlue,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radius),
                side: const BorderSide(color: AppColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: _saving ? null : _choosePerson,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    child: Row(
                      children: [
                        if (person != null)
                          PersonAvatar(name: person.name)
                        else
                          const ExcludeSemantics(child: Icon(AppIcons.help, color: AppColors.primary, size: 32)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            l.peopleForPerson(name),
                            style: theme.textTheme.titleMedium?.copyWith(color: AppColors.navy, fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          l.change,
                          style: theme.textTheme.labelLarge?.copyWith(color: AppColors.primary, fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }
        void answer(int? id) => _personChosen(id);
        Widget choice({required Widget leading, required String label, required VoidCallback onTap, bool first = false}) =>
            ListTile(
              autofocus: first,
              minTileHeight: 56,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              leading: leading,
              title: Text(label, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
              onTap: _saving ? null : onTap,
            );
        return Material(
          key: const ValueKey('reviewWhoFor'),
          color: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radius),
            side: const BorderSide(color: AppColors.primary, width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                child: Semantics(
                  header: true,
                  child: Text(l.peopleWhoIsThisFor, style: theme.textTheme.titleLarge?.copyWith(color: AppColors.navy)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 2, 12, 4),
                child: Text(l.peopleWhoIsThisForHint, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
              ),
              for (final (i, p) in people.indexed)
                choice(
                  first: i == 0,
                  leading: PersonAvatar(name: p.name),
                  label: p.displayName,
                  onTap: () => answer(p.id),
                ),
              choice(
                first: people.isEmpty,
                leading: const Icon(AppIcons.personAdd, color: AppColors.primary),
                label: l.peopleAddTitle,
                onTap: () async {
                  final repo = AppScope.of(context).people;
                  if (repo == null) return;
                  final person = await addPersonFlow(context, repo);
                  if (person != null && mounted) answer(person.id);
                },
              ),
              choice(
                leading: const Icon(AppIcons.help, color: AppColors.primary),
                label: l.peopleDecideLater,
                onTap: () => answer(null),
              ),
            ],
            ),
          ),
        );
      },
    );
  }

  /// Fields that hold a short value (age, sex, amounts) stay on one line;
  /// every other text value grows to show all of it.
  static const _shortFields = {_F.age, _F.sex, _F.billNumber, _F.billTotal};

  Widget _textField(_F f, String label, {String? addLabel, bool multiline = false}) {
    final s = _text[f]!;
    s.target.name = label;
    final short = _shortFields.contains(f);
    final alternative = s.alternative;
    final review = _docKeys[f] == null ? null : _drafts[FieldKeys.doc(_docKeys[f]!)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _textFieldFrame(f, s, label, short: short, multiline: multiline),
        if (review != null &&
            review.status == FieldReviewStatus.autoCorrected &&
            review.method == 'cloud_check' &&
            review.userAction == null &&
            s.controller.text == review.finalValue)
          AutoCorrectedNote(
            key: ValueKey('autoFix:${review.fieldKey}'),
            review: review,
            message: context.l10n.cvAutoCorrected(review.originalValue ?? '', review.finalValue ?? ''),
            onUndo: _saving
                ? null
                : () => setState(() {
                      s.controller.text = review.originalValue ?? '';
                      _snack(context.l10n.frUndoDone);
                    }),
          ),
        if (s.needsReview && alternative != null && alternative != s.controller.text)
          ReadingChoices(
            current: s.read ?? '',
            alternative: alternative,
            alternativeSource: s.alternativeSource,
            onUse: (v) => setState(() {
              s.controller.text = v;
              s.confirmed = true;
              s.chosen = v == alternative ? FieldReviewAction.acceptedSuggestion : FieldReviewAction.rejectedSuggestion;
            }),
          ),
        if (s.pendingSuggestion)
          CloudSuggestionCard(
            key: ValueKey('suggest:${_docKeys[f] ?? f.name}'),
            value: alternative!,
            onAccept: _saving
                ? null
                : () => setState(() {
                      s.controller.text = alternative;
                      s.confirmed = true;
                      s.chosen = FieldReviewAction.acceptedSuggestion;
                    }),
            onDismiss: _saving ? null : () => setState(() => s.dismissed = true),
          ),
        if (_geminiVerified(review) && !s.needsReview)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: ReviewStateBadge(FieldReviewStatus.geminiVerified, key: ValueKey('verified:${review!.fieldKey}')),
            ),
          ),
        if (s.needsReview && _proseFields.contains(f))
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () => setState(() => s.leftUnresolved = true),
              child: Text(context.l10n.frLeaveUnresolved, semanticsLabel: '${context.l10n.frLeaveUnresolved}: $label'),
            ),
          ),
        if (s.leftUnresolved) UnresolvedNote(onCheckNow: () => setState(() => s.leftUnresolved = false)),
        if (s.needsReview && review != null) ReviewDetails(review: review),
      ],
    );
  }

  Widget _textFieldFrame(_F f, _TextState s, String label, {required bool short, required bool multiline}) {
    return _StatusFrame(
      label: label,
      fieldLabel: label,
      target: s.target,
      // Editing shows only a value still to check (no "found" chips).
      status: s.leftUnresolved || !(_extracted || s.status == ExtractionStatus.uncertain) ? null : s.status,
      reason: s.reason,
      confirmed: s.confirmed,
      onConfirm: () => setState(() => s.confirmed = true),
      child: _withEvidence(
        _withSourceButton(
          TextFormField(
            controller: s.controller,
            enabled: !_saving,
            minLines: 1,
            maxLines: short ? 1 : null,
            keyboardType: multiline ? TextInputType.multiline : TextInputType.text,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: context.l10n.notSpecified),
            onChanged: (_) => setState(() => s.confirmed = true),
          ),
          _sourceButton(label, s.controller),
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
              avatar: const Icon(AppIcons.spellcheck, size: 18),
              label: Text(context.l10n.rvDidYouMean(suggestion.name)),
              tooltip: context.l10n.rvUseNameTooltip(suggestion.name),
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
  String? get _sourceText => _analyzing ? _outcome?.extraction?.text : widget.existing?.extractedText ?? _outcome?.extraction?.text;

  /// "Where is this in the document?" for a filled field.
  Widget? _sourceButton(String label, TextEditingController c) {
    final text = _sourceText;
    if (text == null || text.trim().isEmpty || c.text.trim().isEmpty) return null;
    return IconButton(
      tooltip: context.l10n.rvShowWhere(label),
      icon: const Icon(AppIcons.findInPage, color: AppColors.primary),
      onPressed: () => _showSource(label, c.text.trim(), text),
    );
  }

  /// [field] with its "Where is this?" [button] beside it, pinned to the
  /// first line so it never covers or centres on wrapped text.
  Widget _withSourceButton(Widget field, Widget? button) {
    if (button == null) return field;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: field),
        Padding(padding: const EdgeInsets.only(top: 4), child: button),
      ],
    );
  }

  Future<void> _showSource(String label, String value, String text) {
    final matches = SourceLocator(text).find(value);
    return showModalBottomSheet<void>(sheetAnimationStyle: AppMotion.sheetStyle, 
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => _SourceSheet(label: label, value: value, matches: matches),
    );
  }

  /// Checked by cloud AI (rule-first verification), value unchanged.
  bool _geminiVerified(FieldReview? r) =>
      r != null && r.status == FieldReviewStatus.geminiVerified && r.method == ruleFirstMethod;

  Widget _dateField(String label, _DateState s, {required String help}) {
    final alt = s.alternative;
    final key = identical(s, _date)
        ? 'doc.date'
        : identical(s, _reportDate)
            ? 'doc.reportDate'
            : identical(s, _followUpDate)
                ? 'doc.followUpDate'
                : identical(s, _admissionDate)
                    ? 'discharge.admissionDate'
                    : 'discharge.dischargeDate';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _dateFrame(label, s, help: help),
        if (s.needsReview && alt != null && s.read != null && alt != s.value)
          ReadingChoices(
            current: formatLongDate(s.read!),
            alternative: formatLongDate(alt),
            alternativeSource: s.alternativeSource,
            onUse: (v) => setState(() {
              s.value = v == formatLongDate(alt) ? alt : s.read;
              s.confirmed = true;
              if (identical(s, _date)) _dateChanged(s.value);
            }),
          ),
        if (s.pendingSuggestion)
          CloudSuggestionCard(
            key: ValueKey('suggest:$key'),
            value: formatLongDate(alt!),
            onAccept: _saving
                ? null
                : () => setState(() {
                      s.value = alt;
                      s.confirmed = true;
                      if (identical(s, _date)) _dateChanged(alt);
                    }),
            onDismiss: _saving ? null : () => setState(() => s.dismissed = true),
          ),
        if (_geminiVerified(_drafts[key]) && !s.needsReview)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: ReviewStateBadge(FieldReviewStatus.geminiVerified, key: ValueKey('verified:$key')),
            ),
          ),
      ],
    );
  }

  Widget _dateFrame(String label, _DateState s, {required String help}) {
    s.target.name = label;
    return _StatusFrame(
      label: label,
      fieldLabel: label,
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
              suffixIcon: s.value == null
                  ? const Icon(AppIcons.calendarToday)
                  : IconButton(
                      tooltip: context.l10n.rvClearField(label),
                      icon: const Icon(AppIcons.close),
                      onPressed: () => setState(() {
                        if (identical(s, _date)) _dateChanged(null);
                        s.value = null;
                        s.confirmed = true;
                      }),
                    ),
              helperText: identical(s, _date) && s.value != null && _dateKind != null && _dateKindPrinted
                  ? context.l10n.rvDateKindAsPrinted(documentDateKindLabel(_dateKind!, context.l10n))
                  : null,
            ),
            child: Text(
              s.value == null ? context.l10n.notSpecified : formatLongDate(s.value!),
              style: TextStyle(
                color: s.value == null ? AppColors.textSecondary : AppColors.text,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ), _evidence.fields[identical(s, _date)
          ? 'document_date'
          : identical(s, _reportDate)
              ? 'report_date'
              : identical(s, _followUpDate)
                  ? 'follow_up_date'
                  : null], label),
    );
  }

  /// Optional: what kind of date the document date is. Unknown is a
  /// valid answer ("Not specified"); nothing is guessed from the type.
  Widget _dateKindField() => LabelAbove(
        top: 0,
        label: context.l10n.rvDateKindLabel,
        child: _dateKindDropdown(),
      );

  Widget _dateKindDropdown() => DropdownButtonFormField<DocumentDateKind?>(
        key: ValueKey(('date-kind', _dateKind)),
        initialValue: _dateKind,
        isExpanded: true,
        decoration: InputDecoration(
          helperText: context.l10n.rvDateKindHint,
          helperMaxLines: 2,
        ),
        items: [
          DropdownMenuItem<DocumentDateKind?>(
            value: null,
            child: Text(context.l10n.notSpecified, overflow: TextOverflow.ellipsis),
          ),
          for (final k in _dateKindChoices)
            DropdownMenuItem<DocumentDateKind?>(
              value: k,
              child: Text(documentDateKindLabel(k, context.l10n), overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: _saving
            ? null
            : (k) => setState(() {
                  _dateKind = k;
                  _dateKindPrinted = false;
                }),
      );

  static const _dateKindChoices = [
    DocumentDateKind.collection,
    DocumentDateKind.report,
    DocumentDateKind.consultation,
    DocumentDateKind.prescription,
    DocumentDateKind.bill,
    DocumentDateKind.appointment,
    DocumentDateKind.study,
    DocumentDateKind.discharge,
    DocumentDateKind.issue,
  ];

  Future<void> _pickTime(_TimeState state) async {
    final current = parseClockTime(state.value);
    final picked = await showTimePicker(
      context: context,
      initialTime: current == null
          ? const TimeOfDay(hour: 10, minute: 0)
          : TimeOfDay(hour: current.hour, minute: current.minute),
      helpText: context.l10n.rvVisitTimeHelp,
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
      fieldLabel: label,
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
              suffixIcon: s.value == null
                  ? const Icon(AppIcons.schedule)
                  : IconButton(
                      tooltip: context.l10n.rvClearField(label),
                      icon: const Icon(AppIcons.close),
                      onPressed: () => setState(() {
                        s.value = null;
                        s.confirmed = true;
                      }),
                    ),
            ),
            child: Text(
              s.value == null ? context.l10n.notSpecified : formatClockTime12(s.value!),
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
        title: context.l10n.detTestResults,
        icon: AppIcons.science,
        children: [
          if (_labs.isEmpty) _EmptyListHint(context.l10n.rvNoTestsFound),
          for (final (i, row) in _labs.indexed)
            _RowCard(
              title: switch (_repeatOf(i)) {
                final j? => context.l10n.rvTestRepeated(i + 1, j + 1),
                null => context.l10n.rvTestN(i + 1),
              },
              target: row.target..name = context.l10n.rvTestN(i + 1),
              uncertainReason: row.leftUnresolved ? null : row.uncertainReason,
              confirmed: row.confirmed,
              onConfirm: () => setState(() => row.confirmed = true),
              onRemove: () => setState(() => _disposeLater(_labs.removeAt(i).dispose)),
              children: [
                _withEvidence(
                  _rowField(row.name, context.l10n.rvTestName, required: true, onEdit: () => row.confirmed = true, showSource: true),
                  row.box,
                  context.l10n.rvTestN(i + 1),
                ),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: _rowField(row.value, context.l10n.labColResult, required: true, short: true, onEdit: () => row.confirmed = true)),
                  const SizedBox(width: 8),
                  Expanded(child: _rowField(row.unit, context.l10n.labColUnit, short: true, onEdit: () => row.confirmed = true)),
                ]),
                _rowField(row.range, context.l10n.labColRange, onEdit: () => row.confirmed = true),
                _rowField(row.method, context.l10n.labColMethod, onEdit: () => row.confirmed = true),
                ..._labReview(row),
                if (row.maybeReference)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      icon: const Icon(AppIcons.info),
                      label: Text(context.l10n.rvMoveToReference),
                      onPressed: () => setState(() => _moveToReference(i)),
                    ),
                  ),
              ],
            ),
          _AddButton(label: context.l10n.rvAddTestResult, onPressed: () => setState(() => _labs.add(_LabRowState.blank()))),
        ],
      );

  /// A lab row's review parts: automatic corrections (with Undo), the two
  /// readings to choose from, "Leave unresolved" and the details.
  List<Widget> _labReview(_LabRowState row) {
    final l = context.l10n;
    final alt = row.alternatives['value'];
    final draft = row.rowKey == null ? null : _drafts[FieldKeys.lab(row.rowKey!, 'value')];
    String fixMessage(String part, FieldReview fix) => switch (fix.reason) {
          'swapped_rows' => l.frAutoCorrectedSwap(
              row.name.text,
              _labs
                  .where((o) => !identical(o, row) && o.autoFixes['value']?.reason == 'swapped_rows' && o.autoFixes['value']?.originalValue == fix.finalValue)
                  .map((o) => o.name.text)
                  .firstOrNull ?? '',
            ),
          'unit_text' => l.frAutoCorrectedUnit(fix.originalValue ?? '', fix.finalValue ?? ''),
          _ => l.frAutoCorrectedGlyph(fix.originalValue ?? '', fix.finalValue ?? ''),
        };
    return [
      for (final MapEntry(key: part, value: fix) in row.autoFixes.entries)
        if (!row.undone.contains(part))
          AutoCorrectedNote(
            key: ValueKey('autoFix:${fix.fieldKey}'),
            review: fix,
            message: fixMessage(part, fix),
            onUndo: _saving
                ? null
                : () => setState(() {
                      (part == 'unit' ? row.unit : row.value).text = fix.originalValue ?? '';
                      row.undone.add(part);
                      _snack(l.frUndoDone);
                    }),
          ),
      if (row.needsReview && alt != null && alt != row.value.text)
        ReadingChoices(
          current: row.readValue ?? '',
          alternative: alt,
          alternativeSource: row.alternativeSource,
          onUse: (v) => setState(() {
            row.value.text = v;
            row.confirmed = true;
            row.chosen = v == alt ? FieldReviewAction.acceptedSuggestion : FieldReviewAction.rejectedSuggestion;
          }),
        ),
      for (final (part, ctrl) in [('unit', row.unit), ('range', row.range)])
        if (row.alternatives[part] case final a? when row.needsReview && a != ctrl.text)
          ReadingChoices(
            key: ValueKey('cloudReading:${row.rowKey}.$part'),
            current: ctrl.text,
            alternative: a,
            alternativeSource: row.alternativeSource,
            onUse: (v) => setState(() => ctrl.text = v),
          ),
      if (row.needsReview)
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(
            key: ValueKey('leaveUnresolved:${row.rowKey}'),
            onPressed: () => setState(() => row.leftUnresolved = true),
            child: Text(l.frLeaveUnresolved, semanticsLabel: '${l.frLeaveUnresolved}: ${row.name.text}'),
          ),
        ),
      if (row.leftUnresolved) UnresolvedNote(onCheckNow: () => setState(() => row.leftUnresolved = false)),
      if ((row.needsReview || row.leftUnresolved) && draft != null && draft.status != FieldReviewStatus.autoCorrected)
        ReviewDetails(review: draft),
    ];
  }

  /// "Move to reference information": the row leaves the results. When a
  /// reference section already holds its text, that section is kept (and
  /// counted as checked); otherwise the row's own text becomes one.
  void _moveToReference(int i) {
    final row = _labs.removeAt(i);
    final r = row.toResult();
    final holder = _refs.where((s) {
      final g = GroundingValidator(s.section.body);
      return g.inSource(r.testName) && (r.value == null || g.inSource(r.value));
    }).firstOrNull;
    if (holder != null) {
      holder.confirmed = true;
    } else {
      _refs.add(_RefSectionState(
        ReferenceSection(body: [r.testName, ?r.value, ?r.unit, ?r.referenceRange].join(' '), page: r.page),
        null,
      ));
    }
    _disposeLater(row.dispose);
  }

  /// "These are my results": only lines that read as a measured result
  /// (name, value, unit) move to Test results, each to be checked; the
  /// section is removed.
  void _theseAreMyResults(int i) {
    final ref = _refs.removeAt(i);
    for (final line in ref.section.lines) {
      final r = SectionClassifier.measuredRowOf(line);
      if (r != null) _labs.add(_LabRowState(r.withPage(ref.section.page), RecordChecks.maybeReferenceTableReason));
    }
    _disposeLater(ref.dispose);
  }

  Widget _referenceSection() {
    final text = _sourceText;
    return _SectionCard(
      title: context.l10n.rvReferenceInfo,
      icon: AppIcons.info,
      children: [
        Text(
          context.l10n.rvReferenceInfoHint,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        for (final (i, ref) in _refs.indexed)
          _RowCard(
            title: (ref.section.title?.trim().isNotEmpty ?? false) ? ref.section.title!.trim() : context.l10n.rvReferenceInfo,
            target: ref.target,
            uncertainReason: ref.uncertainReason,
            confirmed: ref.confirmed,
            confirmLabel: context.l10n.rvKeepAsReference,
            onConfirm: () => setState(() => ref.confirmed = true),
            onRemove: () => setState(() => _disposeLater(_refs.removeAt(i).dispose)),
            children: [
              ReferenceSectionView(section: ReferenceSection(body: ref.section.body, page: ref.section.page)),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton(
                    onPressed: ref.section.lines.any((l) => SectionClassifier.measuredRowOf(l) != null)
                        ? () => setState(() => _theseAreMyResults(i))
                        : null,
                    child: Text(context.l10n.rvTheseAreMyResults),
                  ),
                  if (text != null && text.trim().isNotEmpty && ref.section.lines.isNotEmpty)
                    IconButton(
                      tooltip: context.l10n.rvShowWhere(context.l10n.rvReferenceInfo),
                      icon: const Icon(AppIcons.findInPage, color: AppColors.primary),
                      onPressed: () => _showSource(context.l10n.rvReferenceInfo, ref.section.lines.last, text),
                    ),
                ],
              ),
            ],
          ),
      ],
    );
  }

  Widget _medSection() => _SectionCard(
        title: _showsDischarge ? context.l10n.dsMedicinesAtDischarge : context.l10n.rvMedicines,
        icon: AppIcons.medication,
        children: [
          if (_meds.isEmpty) _EmptyListHint(context.l10n.rvNoMedicinesFound),
          for (final (i, row) in _meds.indexed)
            _RowCard(
              title: context.l10n.rvMedicineN(i + 1),
              target: row.target..name = context.l10n.rvMedicineN(i + 1),
              uncertainReason: row.uncertainReason,
              confirmed: row.confirmed,
              onConfirm: () => setState(() => row.confirmed = true),
              onRemove: () => setState(() {
                _medsTouched = true;
                _disposeLater(_meds.removeAt(i).dispose);
              }),
              children: [
                _rowField(row.name, context.l10n.rvMedicineName, required: true, onEdit: () => row.confirmed = true),
                _medicineSuggestion(row),
                if (row.box case final box?) _withEvidence(const SizedBox.shrink(), box, context.l10n.rvMedicineN(i + 1)),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: _rowField(row.dosage, context.l10n.rvDosage, short: true, onEdit: () => row.confirmed = true)),
                  const SizedBox(width: 8),
                  Expanded(child: _rowField(row.duration, context.l10n.rvDuration, short: true, onEdit: () => row.confirmed = true)),
                ]),
                _rowField(row.frequency, context.l10n.rvFrequency, onEdit: () => row.confirmed = true),
                _rowField(row.instructions, context.l10n.rvInstructions, onEdit: () => row.confirmed = true),
                if (_showsDischarge || row.route.text.isNotEmpty)
                  _rowField(row.route, context.l10n.dsRoute, onEdit: () => row.confirmed = true),
              ],
            ),
          _AddButton(
            label: context.l10n.rvAddMedicine,
            onPressed: () => setState(() {
              _medsTouched = true;
              _meds.add(_MedRowState.blank());
            }),
          ),
        ],
      );

  Widget _imagingSection() => _SectionCard(
        title: context.l10n.rvImagingReport,
        icon: AppIcons.monitorHeart,
        children: [
          _GroupFrame(
            group: _imagingGroup,
            onConfirm: () => setState(() => _imagingGroup.confirmed = true),
            children: [
              _textField(_F.scanType, context.l10n.detScanType),
              _textField(_F.bodyPart, context.l10n.detBodyPart),
              _textField(_F.findings, context.l10n.detFindings, multiline: true),
              _textField(_F.impression, context.l10n.detImpression, multiline: true),
            ],
          ),
        ],
      );

  Widget _billSection() => _SectionCard(
        title: context.l10n.detBill,
        icon: AppIcons.receiptLong,
        children: [
          _GroupFrame(
            group: _billGroup,
            onConfirm: () => setState(() => _billGroup.confirmed = true),
            children: [
              _textField(_F.billNumber, context.l10n.detBillNumber),
              for (final (i, item) in _billItems.indexed)
                _RowCard(
                  title: context.l10n.rvItemN(i + 1),
                  onRemove: () => setState(() => _disposeLater(_billItems.removeAt(i).dispose)),
                  children: [
                    _rowField(item.description, context.l10n.rvDescription, required: true),
                    _rowField(item.amount, context.l10n.rvAmount, short: true),
                  ],
                ),
              _AddButton(label: context.l10n.rvAddItem, onPressed: () => setState(() => _billItems.add(_BillItemState.blank()))),
              _textField(_F.billTotal, context.l10n.rvTotalAmount),
            ],
          ),
        ],
      );

  // ------------------------------------------------- discharge summary

  /// Clinical summary, diagnoses, procedures, ECG and ECHO, other
  /// investigations and follow-up instructions of a discharge summary.
  /// Every part is optional: nothing here is needed to save.
  List<Widget> _dischargeSections() {
    final l = context.l10n;
    // Once shown, the Vital signs field stays while it is edited (cleared).
    if (!_text[_F.vitals]!.isEmpty) _vitalsOpen = true;
    return [
      _SectionCard(
        title: l.dsClinicalSummary,
        icon: AppIcons.medicalInformation,
        children: [
          _dateField(l.dsAdmissionDate, _admissionDate, help: l.dsAdmissionDate),
          _dateField(l.dsDischargeDate, _dischargeDate, help: l.dsDischargeDate),
          _textField(_F.ward, l.dsWard),
          _textField(_F.briefHistory, l.dsBriefHistory, multiline: true),
          _textField(_F.complaints, l.dsPresentingComplaints, multiline: true),
          _textField(_F.pastHistory, l.dsPastHistory, multiline: true),
          _textField(_F.examination, l.dsExamination, multiline: true),
          // Vital signs only when the document prints a Vitals heading (or
          // the user adds them): readings under "On examination" stay there.
          if (_vitalsOpen)
            _textField(_F.vitals, l.dsVitals, multiline: true)
          else
            _AddButton(label: l.dsAddVitals, onPressed: () => setState(() => _vitalsOpen = true)),
          _textField(_F.hospitalCourse, l.dsHospitalCourse, multiline: true),
          _textField(_F.dischargeCondition, l.dsDischargeCondition, multiline: true),
        ],
      ),
      _itemsCard(l.dsDiagnoses, AppIcons.factCheck, [(DischargeItemKind.diagnosis, l.dsDiagnosisN, l.dsAddDiagnosis)]),
      _itemsCard(l.dsProcedures, AppIcons.medicalServices, [(DischargeItemKind.procedure, l.dsProcedureN, l.dsAddProcedure)]),
      _itemsCard(l.dsEcgEcho, AppIcons.monitorHeart, [
        (DischargeItemKind.ecg, l.dsEcgN, l.dsAddEcg),
        (DischargeItemKind.echo, l.dsEchoN, l.dsAddEcho),
      ]),
      _itemsCard(l.dsInvestigations, AppIcons.science,
          [(DischargeItemKind.investigation, l.dsInvestigationN, l.dsAddInvestigation)]),
      _itemsCard(l.dsFollowUpInstructions, AppIcons.eventNote,
          [(DischargeItemKind.followUpInstruction, l.dsInstructionN, l.dsAddInstruction)]),
    ];
  }

  /// A card listing the items of each kind in [kinds] (with its row title
  /// and add label); rows can be added, edited, confirmed and removed.
  Widget _itemsCard(String title, IconData icon, List<(DischargeItemKind, String Function(int), String)> kinds) {
    final l = context.l10n;
    final any = _dItems.any((r) => kinds.any((k) => k.$1 == r.kind));
    return _SectionCard(
      title: title,
      icon: icon,
      children: [
        if (!any) _EmptyListHint(l.dsNoneFound),
        for (final (kind, rowTitle, addLabel) in kinds) ...[
          for (final (i, row) in [for (final r in _dItems) if (r.kind == kind) r].indexed)
            _RowCard(
              title: rowTitle(i + 1),
              target: row.target..name = rowTitle(i + 1),
              uncertainReason: row.uncertainReason,
              confirmed: row.confirmed,
              onConfirm: () => setState(() => row.confirmed = true),
              onRemove: () => setState(() {
                _dItemsTouched = true;
                _dItems.remove(row);
                _disposeLater(row.dispose);
              }),
              children: [
                if (row.suggested && !row.confirmed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(l.rfFoundTitle,
                        key: ValueKey('suggestedItem:${kind.dbValue}:$i'),
                        style: const TextStyle(color: AppColors.amber, fontWeight: FontWeight.w600)),
                  ),
                _rowField(row.text, l.dsAsWritten, onEdit: () => _itemEdited(row), showSource: true),
                ..._itemChoices(row, 'text', row.text),
                if (kind == DischargeItemKind.diagnosis) _stageField(row),
                if (kind != DischargeItemKind.diagnosis && kind != DischargeItemKind.followUpInstruction) ...[
                  _rowField(row.detail, l.dsFindings, onEdit: () => _itemEdited(row)),
                  ..._itemChoices(row, 'detail', row.detail),
                  _itemDateField(row),
                ],
                if (!row.needsReview && _geminiVerified(_drafts['discharge.${kind.dbValue}#$i.detail'] ??
                    _drafts['discharge.${kind.dbValue}#$i.text']))
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: ReviewStateBadge(FieldReviewStatus.geminiVerified,
                        key: ValueKey('verified:discharge.${kind.dbValue}#$i')),
                  ),
              ],
            ),
          _AddButton(
            label: addLabel,
            onPressed: () => setState(() {
              _dItemsTouched = true;
              _dItems.add(_DischargeItemState.blank(kind));
            }),
          ),
        ],
      ],
    );
  }

  /// Phone vs cloud AI reading of one part of a discharge item.
  List<Widget> _itemChoices(_DischargeItemState row, String part, TextEditingController c) {
    final alt = row.alternatives[part];
    if (alt == null || !row.needsReview || alt == c.text) return const [];
    final read = part == 'text' ? row.readText : row.readDetail;
    return [
      ReadingChoices(
        current: read ?? '',
        alternative: alt,
        alternativeSource: SuggestionSource.cloud,
        onUse: (v) => setState(() {
          c.text = v;
          row.confirmed = true;
        }),
      ),
    ];
  }

  /// "Other details found": shown only when the document has some.
  /// Each row is editable and removable; an unrecognised label waits for
  /// the person to confirm it.
  Widget _otherDetailsSection() {
    final l = context.l10n;
    void touched() => _othersTouched = true;
    return _SectionCard(
      title: l.odOtherDetails,
      icon: AppIcons.notes,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(l.odOtherDetailsHelp, style: Theme.of(context).textTheme.bodyMedium),
        ),
        for (final row in _others)
          _RowCard(
            title: row.label.text.trim().isEmpty ? l.odOtherDetails : row.label.text.trim(),
            target: row.target,
            uncertainReason: row.uncertainReason,
            confirmed: row.confirmed,
            onConfirm: () => setState(() => row.confirmed = true),
            onRemove: () => setState(() {
              touched();
              _others.remove(row);
              _disposeLater(row.dispose);
            }),
            children: [
              if (row.suggested && !row.confirmed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(l.rfFoundTitle, style: const TextStyle(color: AppColors.amber, fontWeight: FontWeight.w600)),
                ),
              _rowField(row.label, l.odLabel, onEdit: () {
                row.confirmed = true;
                touched();
              }),
              _rowField(row.value, l.odValue, onEdit: () {
                row.confirmed = true;
                touched();
              }, showSource: true),
            ],
          ),
        _AddButton(
          label: l.odAdd,
          onPressed: () => setState(() {
            touched();
            _others.add(_OtherDetailState.blank());
          }),
        ),
      ],
    );
  }

  void _itemEdited(_DischargeItemState row) {
    row.confirmed = true;
    _dItemsTouched = true;
  }

  /// Admission / provisional / final, as printed; "Not specified" is a
  /// valid answer.
  Widget _stageField(_DischargeItemState row) => LabelAbove(
        label: context.l10n.dsStageLabel,
        child: DropdownButtonFormField<DiagnosisStage?>(
          key: ValueKey(('stage', row, row.stage)),
          initialValue: row.stage,
          isExpanded: true,
          decoration: const InputDecoration(isDense: true),
          items: [
            DropdownMenuItem<DiagnosisStage?>(value: null, child: Text(context.l10n.notSpecified)),
            for (final s in DiagnosisStage.values) DropdownMenuItem(value: s, child: Text(diagnosisStageLabel(s, context.l10n))),
          ],
          onChanged: _saving
              ? null
              : (s) => setState(() {
                    row.stage = s;
                    _itemEdited(row);
                  }),
        ),
      );

  /// The date printed with an item (procedure / investigation date).
  Widget _itemDateField(_DischargeItemState row) {
    final label = context.l10n.dsItemDate;
    return LabelAbove(
      label: label,
      child: Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: _saving
              ? null
              : () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: row.date ?? appNow(),
                    firstDate: DateTime(1900),
                    lastDate: appNow().add(const Duration(days: 3650)),
                    helpText: label,
                  );
                  if (picked != null) {
                    setState(() {
                      row.date = picked;
                      _itemEdited(row);
                    });
                  }
                },
          child: InputDecorator(
            decoration: InputDecoration(
              isDense: true,
              suffixIcon: row.date == null
                  ? const Icon(AppIcons.calendarToday)
                  : IconButton(
                      tooltip: context.l10n.rvClearField(label),
                      icon: const Icon(AppIcons.close),
                      onPressed: () => setState(() {
                        row.date = null;
                        _itemEdited(row);
                      }),
                    ),
            ),
            child: Text(
              row.date == null ? context.l10n.notSpecified : formatLongDate(row.date!),
              style: TextStyle(color: row.date == null ? AppColors.textSecondary : AppColors.text, fontSize: 16),
            ),
          ),
        ),
      ),
    );
  }

  Widget _rowField(
    TextEditingController c,
    String label, {
    bool required = false,
    VoidCallback? onEdit,
    bool showSource = false,
    bool short = false,
  }) {
    return LabelAbove(
      label: required ? '$label *' : label,
      child: _withSourceButton(
        TextFormField(
          controller: c,
          enabled: !_saving,
          // Names, findings and instructions wrap; [short] values (result,
          // unit, dose, amount) stay on one line.
          minLines: 1,
          maxLines: short ? 1 : null,
          keyboardType: TextInputType.text,
          decoration: const InputDecoration(isDense: true),
          onChanged: (_) => setState(() => onEdit?.call()),
          validator: required ? (v) => (v == null || v.trim().isEmpty) ? context.l10n.rvRequired : null : null,
        ),
        showSource ? _sourceButton(label, c) : null,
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
  doctor, hospital, location, patient, age, sex, department, diagnosis, notes, followUp, testsOrdered,
  scanType, bodyPart, findings, impression, billNumber, billTotal,
  // Discharge summary (v19).
  ward, briefHistory, complaints, pastHistory, examination, vitals, hospitalCourse, dischargeCondition,
}

class _TextState {
  _TextState(ExtractedField<String> f)
      : controller = TextEditingController(text: f.value ?? ''),
        status = f.status,
        reason = f.reason,
        read = f.value,
        alternative = f.alternative,
        alternativeSource = f.alternativeSource,
        unreadable = f.unreadable;

  final TextEditingController controller;
  final ExtractionStatus status;
  final String? reason;

  /// The value as read (or as saved, when editing).
  final String? read;

  /// A second written reading, shown next to the value (never picked).
  final String? alternative;
  final SuggestionSource? alternativeSource;
  final bool unreadable;

  /// The user explicitly confirmed or edited the value.
  bool confirmed = false;

  /// The user chose "Leave unresolved" (notes and prose only).
  bool leftUnresolved = false;

  /// Which reading the user picked, when there were two.
  FieldReviewAction? chosen;

  /// The user dismissed cloud AI's suggestion for an empty field.
  bool dismissed = false;

  final target = _Target('field');

  bool get needsReview => status == ExtractionStatus.uncertain && !confirmed && !leftUnresolved;
  bool get isEmpty => controller.text.trim().isEmpty;

  /// Not read on the phone; cloud AI found a value the user has not yet
  /// accepted or dismissed (rule-first verification).
  bool get pendingSuggestion =>
      status == ExtractionStatus.missing && alternative != null && !dismissed && !confirmed && isEmpty;
  void dispose() {
    controller.dispose();
    target.dispose();
  }
}

class _DateState {
  _DateState(ExtractedField<DateTime> f)
      : value = f.value,
        read = f.value,
        alternative = f.alternative,
        alternativeSource = f.alternativeSource,
        status = f.status,
        reason = f.reason;

  DateTime? value;

  /// The date as read (or saved) and a second written reading.
  final DateTime? read;
  final DateTime? alternative;
  final SuggestionSource? alternativeSource;
  final ExtractionStatus status;
  final String? reason;
  bool confirmed = false;

  /// The user dismissed cloud AI's suggestion for an empty date.
  bool dismissed = false;
  final target = _Target('date');

  /// Not read on the phone; cloud AI found a date (rule-first).
  bool get pendingSuggestion =>
      status == ExtractionStatus.missing && alternative != null && !dismissed && !confirmed && value == null;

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
  _LabRowState(
    LabResult r,
    this.uncertainReason, {
    this.flag,
    this.alternatives = const {},
    this.alternativeSource,
    this.unreadable = false,
  })  : page = r.page,
        readValue = r.value,
        name = TextEditingController(text: r.testName),
        value = TextEditingController(text: r.value ?? ''),
        unit = TextEditingController(text: r.unit ?? ''),
        range = TextEditingController(text: r.referenceRange ?? ''),
        method = TextEditingController(text: r.method ?? '');

  factory _LabRowState.fromExtracted(ExtractedItem<LabResult> i) => _LabRowState(
        i.value,
        i.uncertainReason,
        flag: i.value.flag,
        alternatives: i.alternatives,
        alternativeSource: i.alternativeSource,
        unreadable: i.unreadable,
      );

  /// Review key of the row ('lab:hb#0'); null for a row the user added.
  String? rowKey;

  /// The result as read (or saved).
  final String? readValue;

  /// Second written readings by part, and who read them.
  Map<String, String> alternatives;
  SuggestionSource? alternativeSource;
  final bool unreadable;

  /// Automatic corrections by part ('value', 'unit'), and the parts the
  /// user undid.
  final autoFixes = <String, FieldReview>{};
  final undone = <String>{};

  /// "Leave unresolved": saved apart, never used in Test Results.
  bool leftUnresolved = false;

  /// Which reading the user picked, when there were two.
  FieldReviewAction? chosen;

  /// Flagged as maybe from a reference table: offers "Move to reference
  /// information".
  bool get maybeReference => uncertainReason != null && uncertainReason == RecordChecks.maybeReferenceTableReason;

  factory _LabRowState.blank() => _LabRowState(const LabResult(testName: ''), null)..confirmed = true;

  final TextEditingController name, value, unit, range, method;
  final String? flag;
  final int? page;
  final String? uncertainReason;
  bool confirmed = false;
  final target = _Target('test');

  /// Where cloud AI read this row on a page image, if known.
  EvidenceBox? box;

  bool get needsReview => uncertainReason != null && !confirmed && !leftUnresolved;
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

/// A reference section on the review screen.
class _RefSectionState {
  _RefSectionState(this.section, this.uncertainReason);

  factory _RefSectionState.fromExtracted(ExtractedItem<ReferenceSection> i) =>
      _RefSectionState(i.value, i.uncertainReason);

  final ReferenceSection section;
  final String? uncertainReason;

  /// Kept as reference by the user.
  bool confirmed = false;
  final target = _Target('reference information');

  bool get needsReview => uncertainReason != null && !confirmed;
  void dispose() => target.dispose();
}

class _MedRowState {
  _MedRowState(Medicine m, this.uncertainReason)
      : page = m.page,
        name = TextEditingController(text: m.name),
        dosage = TextEditingController(text: m.dosage ?? ''),
        frequency = TextEditingController(text: m.frequency ?? ''),
        duration = TextEditingController(text: m.duration ?? ''),
        instructions = TextEditingController(text: m.instructions ?? ''),
        route = TextEditingController(text: m.route ?? '');

  factory _MedRowState.fromExtracted(ExtractedItem<Medicine> i) =>
      _MedRowState(i.value, i.uncertainReason);

  factory _MedRowState.blank() => _MedRowState(const Medicine(name: ''), null)..confirmed = true;

  final TextEditingController name, dosage, frequency, duration, instructions, route;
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
        route: _orNull(route),
      );

  void dispose() {
    for (final c in [name, dosage, frequency, duration, instructions, route]) {
      c.dispose();
    }
    target.dispose();
  }
}

/// One listed item of a discharge summary being reviewed.
class _DischargeItemState {
  _DischargeItemState(DischargeItem i, this.uncertainReason, {this.alternatives = const {}, this.suggested = false})
      : kind = i.kind,
        stage = i.stage,
        date = i.date,
        page = i.page,
        text = TextEditingController(text: i.text),
        detail = TextEditingController(text: i.detail ?? ''),
        readText = i.text,
        readDetail = i.detail;

  /// As read, before any edit.
  final String readText;
  final String? readDetail;

  factory _DischargeItemState.fromExtracted(ExtractedItem<DischargeItem> i) => _DischargeItemState(
        i.value,
        i.uncertainReason,
        alternatives: i.alternativeSource == SuggestionSource.cloud ? i.alternatives : const {},
        suggested: i.suggested,
      );

  /// Cloud AI's reading of 'text' / 'detail', shown next to the phone's.
  final Map<String, String> alternatives;

  /// A row the phone did not read, found by cloud AI; kept only when
  /// accepted (confirmed).
  final bool suggested;

  factory _DischargeItemState.blank(DischargeItemKind kind) =>
      _DischargeItemState(DischargeItem(kind: kind, text: ''), null)..confirmed = true;

  final DischargeItemKind kind;
  final TextEditingController text, detail;
  DiagnosisStage? stage;
  DateTime? date;
  final int? page;
  final String? uncertainReason;
  bool confirmed = false;
  final target = _Target('discharge item');

  bool get needsReview => uncertainReason != null && !confirmed;
  bool get isBlank => text.text.trim().isEmpty;

  DischargeItem toItem() => DischargeItem(
        kind: kind,
        text: text.text.trim(),
        detail: _orNull(detail),
        date: date,
        stage: kind == DischargeItemKind.diagnosis ? stage : null,
        page: page,
      );

  void dispose() {
    text.dispose();
    detail.dispose();
    target.dispose();
  }
}

/// One "Other details found" row being reviewed.
class _OtherDetailState {
  _OtherDetailState(OtherDetail o, this.uncertainReason, {this.suggested = false})
      : page = o.page,
        section = o.section,
        label = TextEditingController(text: o.label),
        value = TextEditingController(text: o.value) {
    // The check's name follows the label as it is edited.
    target.name = o.label;
    label.addListener(() => target.name = label.text);
  }

  factory _OtherDetailState.fromExtracted(ExtractedItem<OtherDetail> i) =>
      _OtherDetailState(i.value, i.uncertainReason, suggested: i.suggested);

  factory _OtherDetailState.blank() =>
      _OtherDetailState(const OtherDetail(label: '', value: ''), null)..confirmed = true;

  final TextEditingController label, value;
  final int? page;
  final String? section;
  final bool suggested;
  final String? uncertainReason;
  bool confirmed = false;
  final target = _Target('other detail');

  bool get needsReview => uncertainReason != null && !confirmed;
  bool get isBlank => label.text.trim().isEmpty || value.text.trim().isEmpty;

  OtherDetail toDetail() => OtherDetail(label: label.text.trim(), value: value.text.trim(), page: page, section: section);

  void dispose() {
    label.dispose();
    value.dispose();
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
        boxShadow: AppShadows.card,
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
          icon: AppIcons.checkCircle,
          label: 'found', // l10n-ignore: key, translated in build
          foreground: AppColors.primary,
          background: AppColors.lightBlue,
          border: AppColors.border,
        );

  const _StatusChip.confirmed()
      : this(
          icon: AppIcons.check,
          label: 'confirmed', // l10n-ignore: key, translated in build
          foreground: AppColors.primary,
          background: AppColors.lightBlue,
          border: AppColors.border,
        );

  const _StatusChip.missing()
      : this(
          icon: AppIcons.skipCircle,
          label: 'missing', // l10n-ignore: key, translated in build
          foreground: AppColors.textSecondary,
          background: AppColors.background,
          border: AppColors.border,
        );

  const _StatusChip.check()
      : this(
          icon: AppIcons.warning,
          label: 'check', // l10n-ignore: key, translated in build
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
              switch (label) {
                'found' => context.l10n.rvChipFound,
                'confirmed' => context.l10n.rvChipConfirmed,
                'missing' => context.l10n.rvChipMissing,
                _ => context.l10n.rvChipCheck,
              },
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
        // Chip and Confirm share a line when they fit; with long words or
        // large text, Confirm moves under the chip instead of squeezing it.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            const _StatusChip.check(),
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
                  if (reason != null)
                    TextSpan(text: reason == ExtractedRecord.unknownTypeReason ? context.l10n.rvReasonUnknownType : reason),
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
    this.confirmLabel,
    this.fieldLabel,
  });

  final String label;

  /// Shown above the field's box ([LabelAbove]); null when [child] already
  /// carries its own label.
  final String? fieldLabel;
  final ExtractionStatus? status;
  final String? reason;
  final bool confirmed;
  final String? uncertainTitle;
  final String? confirmLabel;
  final VoidCallback onConfirm;
  final _Target target;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final needsReview = status == ExtractionStatus.uncertain && !confirmed;
    final Widget? note = switch (status) {
      ExtractionStatus.uncertain when !confirmed => _CheckPrompt(
          label: label,
          confirmLabel: confirmLabel ?? context.l10n.rvConfirm,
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
      // The chip sits close under its own box, with a wider gap below it, so
      // it reads as part of this field and not the next one.
      margin: note == null ? null : const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (fieldLabel != null) LabelAbove(top: 0, label: fieldLabel!, child: child) else child,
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
            label: context.l10n.rvThisSection,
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
        confirmLabel: context.l10n.rvConfirm,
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
    this.confirmLabel,
  });

  final String title;
  final List<Widget> children;
  final VoidCallback onRemove;

  /// Label of the confirm button (default "Confirm").
  final String? confirmLabel;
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
                tooltip: context.l10n.rvRemoveItem(title),
                icon: const Icon(AppIcons.delete, color: AppColors.textSecondary),
                onPressed: onRemove,
              ),
            ],
          ),
          if (needsReview)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _CheckPrompt(
                label: title,
                confirmLabel: confirmLabel ?? context.l10n.rvConfirm,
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
  const _PendingBar({super.key, required this.text, required this.onNext, this.actionLabel, this.icon});

  final String text;
  final VoidCallback onNext;

  /// Defaults to "Next" (next item to check).
  final String? actionLabel;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _uncertainBg,
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      child: Row(
        children: [
          const Icon(AppIcons.warning, color: _uncertainText),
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
            icon: Icon(icon ?? AppIcons.arrowDownward),
            label: actionLabel != null
                ? Text(actionLabel!)
                : Text(context.l10n.next, semanticsLabel: context.l10n.rvGoToNext),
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
              const ExcludeSemantics(child: Icon(AppIcons.cloud, color: AppColors.primary)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  handwriting
                      ? context.l10n.rvCloudOfferHandwriting
                      : context.l10n.rvCloudOfferMissing,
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
                  ? context.l10n.rvCloudAsksFirst
                  : context.l10n.rvCloudSendsDirectly,
              style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: busy
                ? Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                      const SizedBox(width: 12),
                      Flexible(child: Text(context.l10n.rvReadingWithCloud)),
                    ]),
                  )
                : TextButton.icon(
                    onPressed: onPressed,
                    icon: Icon(handwriting ? AppIcons.draw : AppIcons.cloud),
                    label: Text(handwriting ? context.l10n.rvReadHandwriting : context.l10n.rvReadWithCloud),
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
        child: TextButton.icon(onPressed: onPressed, icon: const Icon(AppIcons.add), label: Text(label)),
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
          const Icon(AppIcons.info, size: 16, color: AppColors.textSecondary),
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
            Text(context.l10n.rvWhereFrom(label), style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            if (matches.isEmpty)
              Text(
                context.l10n.rvNotInDocumentText,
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
                    Text(context.l10n.rvLineOfText(m.lineNumber),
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
String _problemTextOf(AppLocalizations l, ProcessingProblem problem) => switch (problem) {
      ProcessingProblem.unreadable => l.rvProblemUnreadable,
      ProcessingProblem.empty => l.rvProblemEmpty,
      ProcessingProblem.noText => l.rvProblemNoText,
      ProcessingProblem.ocrFailed => l.rvProblemOcrFailed,
      ProcessingProblem.extractionFailed => l.rvEnterManually,
    };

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
        final problem? => _problemTextOf(context.l10n, problem),
        null => null,
      };

  String? get _sourceText {
    final o = outcome;
    if (o == null || o.problem != null) return null;
    final ex = o.extraction;
    final model = o.cloudModel == null ? '' : ' (${o.cloudModel})';
    final l = context.l10n;
    final parts = [
      if (o.cloudInput == CloudInput.image)
        l.rvSourceCloudPhoto(model)
      else ...[
        if (ex != null)
          ex.method == ExtractionMethod.ocr
              ? l.rvSourceOcr
              : l.rvSourcePdf,
        switch (o.engine) {
          // onDeviceAi / hybrid: only on records read by older versions.
          ExtractionEngine.onDeviceAi => l.rvSourceOnDeviceAi,
          ExtractionEngine.cloudAi =>
            l.rvSourceCloudText(model),
          ExtractionEngine.rules => l.rvSourceRules,
          ExtractionEngine.hybrid => l.rvSourceHybrid,
          null => '',
        },
        ?o.aiFallbackReason,
        if (o.rejectedAiValues > 0)
          l.rvRejectedAiValues(o.rejectedAiValues),
        if (o.truncated) l.rvTruncated,
        if (o.poorQuality) l.rvPoorQuality,
        if (ex?.pagesProcessed != null) l.rvPagesRead(ex!.pagesProcessed!, ex.pageCount),
      ],
      if (o.record.fieldCount == 0) l.rvNoDetails,
    ];
    return parts.where((p) => p.isNotEmpty).join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final problem = _problemText;
    final details = problem ?? _sourceText;
    final failed = outcome?.problem != null;
    final extraction = outcome?.extraction;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Icon(
                  failed ? AppIcons.info : AppIcons.factCheck,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    failed
                        ? context.l10n.rvExtractFailedHeadline
                        : context.l10n.rvVerifyHeadline,
                    style: theme.textTheme.titleSmall?.copyWith(color: AppColors.navy, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              if (details != null && details.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() => _open = !_open),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(
                      context.l10n.rvDetails,
                      semanticsLabel: _open ? context.l10n.rvHideDetails : context.l10n.rvShowDetails,
                    ),
                    Icon(_open ? AppIcons.expandLess : AppIcons.expandMore, size: 20),
                  ]),
                ),
            ],
          ),
          if (_open && details != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 0, 8, 8),
              child: Text(details, style: theme.textTheme.bodyMedium),
            ),
          // Hidden developer options only: the raw text that was read.
          if (_open && extraction != null && (AppScope.of(context).developer?.enabled ?? false))
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 8, 8),
              child: TextButton.icon(
                key: const ValueKey('devShowReadText'),
                onPressed: () => Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => ReadTextScreen.fromExtraction(extraction))),
                icon: const Icon(AppIcons.developerMode),
                label: Text(context.l10n.devShowReadText),
              ),
            ),
        ],
      ),
    );
  }
}

/// Short, plain-language note for the step in progress.
String _stageHint(AppLocalizations l, ProcessingStage stage) => switch (stage) {
      ProcessingStage.importing => l.rvHintImporting,
      ProcessingStage.extractingText => l.rvHintExtracting,
      ProcessingStage.analyzing => l.rvHintAnalyzing,
      ProcessingStage.preparing => l.rvHintPreparing,
      ProcessingStage.ready => l.rvHintReady,
    };

class _ProgressView extends StatelessWidget {
  const _ProgressView({required this.stage, this.detail, this.onSkip});

  final ProcessingStage stage;
  final String? detail;

  /// Skip the cloud check (shown only while it runs).
  final VoidCallback? onSkip;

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
                  context.l10n.rvReadingDocument,
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                context.l10n.rvNothingSavedUntil,
                style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                  boxShadow: AppShadows.card,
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
                                    ? const Icon(AppIcons.checkCircle, color: AppColors.primary)
                                    : s == stage
                                        ? const Padding(
                                            padding: EdgeInsets.all(2),
                                            child: CircularProgressIndicator(strokeWidth: 2.5),
                                          )
                                        : const Icon(AppIcons.radioButtonUnchecked, color: AppColors.border),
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
                                        detail ?? _stageHint(context.l10n, s),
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
              if (onSkip case final skip?) ...[
                const SizedBox(height: 16),
                Text(
                  context.l10n.cvSkipHint,
                  style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  key: const ValueKey('cloudCheckSkip'),
                  onPressed: skip,
                  child: Text(context.l10n.cvSkip),
                ),
              ],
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
          ? context.l10n.rvPreviewPdf
          : context.l10n.rvPreviewImage,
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
          isPdf ? AppIcons.pictureAsPdf : AppIcons.image,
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
        ),
        child: ExcludeSemantics(child: inner(isPdf: isPdf)),
      );
}

class _PreviewUnavailable extends StatelessWidget {
  const _PreviewUnavailable();

  @override
  Widget build(BuildContext context) => Center(
        child: Text(context.l10n.rvPreviewUnavailable, style: Theme.of(context).textTheme.bodyMedium),
      );
}

/// Full-screen view of the selected (not yet saved) original file.
class _PickedOriginalScreen extends StatefulWidget {
  const _PickedOriginalScreen({required this.pages, required this.picker});

  /// Page 1 first; several only for a record made of several photos.
  final List<PickedDocument> pages;
  final DocumentPicker picker;

  @override
  State<_PickedOriginalScreen> createState() => _PickedOriginalScreenState();
}

class _PickedOriginalScreenState extends State<_PickedOriginalScreen> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final pages = widget.pages;
    final picker = widget.picker;
    if (pages.length > 1) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.pagesPageOf(_page + 1, pages.length))),
        body: PageView.builder(
          itemCount: pages.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (context, i) => InteractiveViewer(
            minScale: 0.5,
            maxScale: 8,
            child: Center(child: Image(image: picker.imagePreview(pages[i]))),
          ),
        ),
      );
    }
    final document = pages.single;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.rvOriginalDocument)),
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

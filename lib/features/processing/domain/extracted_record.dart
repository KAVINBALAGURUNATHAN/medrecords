import '../../documents/domain/document_date_kind.dart';
import '../../documents/domain/document_type.dart';
import '../../documents/domain/field_review.dart';
import '../../documents/domain/medical_details.dart';

/// Outcome of looking for one piece of information in a document.
enum ExtractionStatus {
  /// Clearly present and read without doubt.
  found,

  /// Not present in the document. Value is null; saved as NULL unless the
  /// user enters something.
  missing,

  /// Something was read, but it may be wrong (unclear OCR, ambiguous date,
  /// unlabelled value). The user must confirm or correct it before saving.
  uncertain,
}

/// One extracted value plus how sure the extractor is about it.
/// This is the RAW extraction, never the verified record.
class ExtractedField<T> {
  const ExtractedField.found(T this.value, {this.confidence})
      : status = ExtractionStatus.found,
        reason = null,
        alternative = null,
        alternativeSource = null,
        unreadable = false;

  const ExtractedField.uncertain(
    T this.value, {
    required String this.reason,
    this.confidence,
    this.alternative,
    this.alternativeSource,
    this.unreadable = false,
  }) : status = ExtractionStatus.uncertain;

  const ExtractedField.missing()
      : value = null,
        status = ExtractionStatus.missing,
        confidence = null,
        reason = null,
        alternative = null,
        alternativeSource = null,
        unreadable = false;

  /// Nothing was read here on the phone, but cloud AI found [suggestion]
  /// in the document (rule-first verification, MISSING_VALUE_FOUND). The
  /// field stays MISSING until the user accepts the suggestion.
  const ExtractedField.suggestedOnly(T suggestion, {this.reason})
      : value = null,
        status = ExtractionStatus.missing,
        confidence = null,
        alternative = suggestion,
        alternativeSource = SuggestionSource.cloud,
        unreadable = false;

  /// Missing when [value] is null, otherwise found.
  const ExtractedField.of(this.value)
      : status = value == null ? ExtractionStatus.missing : ExtractionStatus.found,
        confidence = null,
        reason = null,
        alternative = null,
        alternativeSource = null,
        unreadable = false;

  /// A second reading that is also written in the document (rules vs cloud
  /// AI). Kept and shown next to [value]; never picked automatically.
  final T? alternative;

  /// Who read [alternative].
  final SuggestionSource? alternativeSource;

  /// Two readings and neither is written in the document: no reading the
  /// document supports.
  final bool unreadable;

  final T? value;
  final ExtractionStatus status;

  /// OCR engine confidence (0-1) when the engine reports one.
  final double? confidence;

  /// Why the value is uncertain, shown to the user ("Day and month could be
  /// swapped").
  final String? reason;

  bool get isFound => status == ExtractionStatus.found;
  bool get isMissing => status == ExtractionStatus.missing;
  bool get isUncertain => status == ExtractionStatus.uncertain;
}

/// A list entry (lab test, medicine) and whether it needs checking.
class ExtractedItem<T> {
  const ExtractedItem(
    this.value, {
    this.uncertainReason,
    this.alternatives = const {},
    this.alternativeSource,
    this.unreadable = false,
    this.suggested = false,
  });

  final T value;

  /// A row the phone did not read, suggested by cloud AI (rule-first
  /// verification); kept only when the user confirms it.
  final bool suggested;

  /// Second readings of parts of the row that are also written in the
  /// document, by part ('value', 'unit', 'range', 'method', 'dosage', ...).
  /// Shown next to the row's values; never picked automatically.
  final Map<String, String> alternatives;

  /// Who read [alternatives].
  final SuggestionSource? alternativeSource;

  /// Two readings of a part and neither is written in the document.
  final bool unreadable;

  /// The same row with [value] and [uncertainReason] replaced; the second
  /// readings are kept.
  ExtractedItem<T> withValue(T value, {String? uncertainReason}) => ExtractedItem(
        value,
        uncertainReason: uncertainReason,
        alternatives: alternatives,
        alternativeSource: alternativeSource,
        unreadable: unreadable,
        suggested: suggested,
      );

  /// Non-null when this row was read unclearly.
  final String? uncertainReason;

  bool get isUncertain => uncertainReason != null;
}

/// Everything found in a document's text, BEFORE the user has verified it.
class ExtractedRecord {
  const ExtractedRecord({
    required this.type,
    this.title = const ExtractedField.missing(),
    this.date = const ExtractedField.missing(),
    this.dateKind,
    this.reportDate = const ExtractedField.missing(),
    this.doctor = const ExtractedField.missing(),
    this.doctorRole,
    this.doctorSourceLabel,
    this.hospital = const ExtractedField.missing(),
    this.patientName = const ExtractedField.missing(),
    this.patientAge = const ExtractedField.missing(),
    this.patientSex = const ExtractedField.missing(),
    this.facilityLocation = const ExtractedField.missing(),
    this.department = const ExtractedField.missing(),
    this.diagnosis = const ExtractedField.missing(),
    this.notes = const ExtractedField.missing(),
    this.followUpDate = const ExtractedField.missing(),
    this.followUpTime = const ExtractedField.missing(),
    this.followUpInstructions = const ExtractedField.missing(),
    this.testsOrdered = const ExtractedField.missing(),
    this.labResults = const [],
    this.referenceSections = const [],
    this.medicines = const [],
    this.imaging = const ExtractedField.missing(),
    this.bill = const ExtractedField.missing(),
    this.discharge = const ExtractedDischarge(),
    this.otherDetails = const [],
  });

  /// Marker reason of [ExtractedRecord.empty] (a const record). The review
  /// screen shows it in the user's language (reviewReasonUnknownType).
  static const unknownTypeReason = 'Could not determine the document type'; // l10n-ignore: marker, translated on display

  /// Nothing extracted; the user fills in everything.
  const ExtractedRecord.empty()
      : this(
          type: const ExtractedField.uncertain(DocumentType.other,
              reason: unknownTypeReason),
        );

  /// Uncertain (with value Other) when classification was not confident:
  /// shown as "Other / Needs review".
  final ExtractedField<DocumentType> type;

  /// Heading of the document, e.g. "Laboratory Report - Diabetes Panel".
  final ExtractedField<String> title;
  final ExtractedField<DateTime> date;

  /// What kind of date [date] is, from the label printed next to it
  /// ("Collected on" -> collection, plain "Date:" -> issue). Null when the
  /// date was read without a label, or no date was read. Never inferred
  /// from the document type.
  final DocumentDateKind? dateKind;

  /// "Reported" date, when written separately from the document date.
  final ExtractedField<DateTime> reportDate;

  final ExtractedField<String> doctor;

  /// The doctor's role exactly as the document states it ("Referring
  /// doctor" from "Ref Doctor"); null when no role is written. Never
  /// inferred.
  final String? doctorRole;

  /// The label written before the doctor's name, as in the document.
  final String? doctorSourceLabel;
  final ExtractedField<String> hospital;
  final ExtractedField<String> patientName;

  /// Age as written ("68 Y 10 M 26 D", "34"); never calculated.
  final ExtractedField<String> patientAge;

  /// Sex as written ("F", "Male"); never inferred from a name or title.
  final ExtractedField<String> patientSex;

  /// Branch / centre location or address of the facility.
  final ExtractedField<String> facilityLocation;
  final ExtractedField<String> department;

  /// Only when the document explicitly states a diagnosis.
  final ExtractedField<String> diagnosis;
  final ExtractedField<String> notes;
  final ExtractedField<DateTime> followUpDate;

  /// Time of the next visit / appointment as "HH:mm" (24-hour). Only read
  /// when written next to (or labelled with) the follow-up date.
  final ExtractedField<String> followUpTime;
  final ExtractedField<String> followUpInstructions;
  final ExtractedField<String> testsOrdered;
  final List<ExtractedItem<LabResult>> labResults;

  /// Reference information printed by the lab (a CKD stage table, guideline
  /// categories), found by the section classifier. Uncertain when the
  /// classifier was not sure. Never the patient's results.
  final List<ExtractedItem<ReferenceSection>> referenceSections;
  final List<ExtractedItem<Medicine>> medicines;
  final ExtractedField<ImagingReport> imaging;
  final ExtractedField<MedicalBill> bill;

  /// Discharge summary details (v19), read from labelled sections of any
  /// document; used (shown, counted and saved) only when the type is a
  /// discharge summary, so a corrected type keeps them.
  final ExtractedDischarge discharge;

  /// "Other details found": printed "Label: value" lines no field holds,
  /// judged relevant (KEEP / OPTIONAL) by FieldRelevanceClassifier; never
  /// an EXCLUDE item. Uncertain when the label is not recognised or the
  /// line was read unclearly. For any document type.
  final List<ExtractedItem<OtherDetail>> otherDetails;

  bool get _isDischarge => type.value == DocumentType.dischargeSummary;

  /// The same record with the given parts replaced (used by the
  /// deterministic checks and page provenance).
  ExtractedRecord copyWith({
    ExtractedField<String>? title,
    ExtractedField<DateTime>? date,
    ExtractedField<DateTime>? reportDate,
    ExtractedField<String>? doctor,
    ExtractedField<String>? hospital,
    ExtractedField<String>? patientName,
    ExtractedField<String>? patientAge,
    ExtractedField<String>? patientSex,
    ExtractedField<String>? followUpTime,
    ExtractedField<String>? facilityLocation,
    ExtractedField<String>? department,
    ExtractedField<String>? diagnosis,
    ExtractedField<String>? notes,
    ExtractedField<DateTime>? followUpDate,
    ExtractedField<String>? followUpInstructions,
    ExtractedField<String>? testsOrdered,
    List<ExtractedItem<LabResult>>? labResults,
    List<ExtractedItem<ReferenceSection>>? referenceSections,
    List<ExtractedItem<Medicine>>? medicines,
    ExtractedDischarge? discharge,
    List<ExtractedItem<OtherDetail>>? otherDetails,
  }) => ExtractedRecord(
    type: type,
    title: title ?? this.title,
    date: date ?? this.date,
    dateKind: dateKind,
    reportDate: reportDate ?? this.reportDate,
    doctor: doctor ?? this.doctor,
    doctorRole: doctorRole,
    doctorSourceLabel: doctorSourceLabel,
    hospital: hospital ?? this.hospital,
    patientName: patientName ?? this.patientName,
    patientAge: patientAge ?? this.patientAge,
    patientSex: patientSex ?? this.patientSex,
    facilityLocation: facilityLocation ?? this.facilityLocation,
    department: department ?? this.department,
    diagnosis: diagnosis ?? this.diagnosis,
    notes: notes ?? this.notes,
    followUpDate: followUpDate ?? this.followUpDate,
    followUpTime: followUpTime ?? this.followUpTime,
    followUpInstructions: followUpInstructions ?? this.followUpInstructions,
    testsOrdered: testsOrdered ?? this.testsOrdered,
    labResults: labResults ?? this.labResults,
    referenceSections: referenceSections ?? this.referenceSections,
    medicines: medicines ?? this.medicines,
    imaging: imaging,
    bill: bill,
    discharge: discharge ?? this.discharge,
    otherDetails: otherDetails ?? this.otherDetails,
  );

  List<ExtractedField<Object>> get _scalarFields => [
        title, date, reportDate, doctor, hospital, patientName, patientAge, patientSex, facilityLocation, department, diagnosis,
        notes, followUpDate, followUpTime, followUpInstructions, testsOrdered, imaging, bill,
      ];

  /// Count of values actually found (found or uncertain).
  int get fieldCount =>
      _scalarFields.where((f) => !f.isMissing).length +
      labResults.length +
      medicines.length +
      (_isDischarge ? discharge.fieldCount : 0);

  /// Fields and rows the user has to confirm before saving.
  int get uncertainCount =>
      (type.isUncertain ? 1 : 0) +
      _scalarFields.where((f) => f.isUncertain).length +
      labResults.where((i) => i.isUncertain).length +
      referenceSections.where((i) => i.isUncertain).length +
      medicines.where((i) => i.isUncertain).length +
      otherDetails.where((i) => i.isUncertain).length +
      (_isDischarge ? discharge.uncertainCount : 0);
}

/// Discharge summary details as read, BEFORE the user verified them.
/// Every value comes from its own printed label or section heading.
class ExtractedDischarge {
  const ExtractedDischarge({
    this.admissionDate = const ExtractedField.missing(),
    this.dischargeDate = const ExtractedField.missing(),
    this.ward = const ExtractedField.missing(),
    this.briefHistory = const ExtractedField.missing(),
    this.presentingComplaints = const ExtractedField.missing(),
    this.pastHistory = const ExtractedField.missing(),
    this.hospitalCourse = const ExtractedField.missing(),
    this.examination = const ExtractedField.missing(),
    this.vitals = const ExtractedField.missing(),
    this.dischargeCondition = const ExtractedField.missing(),
    this.items = const [],
  });

  final ExtractedField<DateTime> admissionDate;
  final ExtractedField<DateTime> dischargeDate;
  final ExtractedField<String> ward;
  final ExtractedField<String> briefHistory;
  final ExtractedField<String> presentingComplaints;
  final ExtractedField<String> pastHistory;
  final ExtractedField<String> hospitalCourse;
  final ExtractedField<String> examination;
  final ExtractedField<String> vitals;
  final ExtractedField<String> dischargeCondition;

  /// Diagnoses, procedures, ECG / ECHO and other investigation findings
  /// and follow-up instructions, in printed order.
  final List<ExtractedItem<DischargeItem>> items;

  /// The same details with each text value passed through [text] and the
  /// items replaced by [items] (used by the relevance filter).
  ExtractedDischarge mapText(
    ExtractedField<String> Function(ExtractedField<String>) text, {
    List<ExtractedItem<DischargeItem>>? items,
  }) =>
      ExtractedDischarge(
        admissionDate: admissionDate,
        dischargeDate: dischargeDate,
        ward: text(ward),
        briefHistory: text(briefHistory),
        presentingComplaints: text(presentingComplaints),
        pastHistory: text(pastHistory),
        hospitalCourse: text(hospitalCourse),
        examination: text(examination),
        vitals: text(vitals),
        dischargeCondition: text(dischargeCondition),
        items: items ?? this.items,
      );

  List<ExtractedField<Object>> get scalars => [
        admissionDate, dischargeDate, ward, briefHistory, presentingComplaints, pastHistory, hospitalCourse,
        examination, vitals, dischargeCondition,
      ];

  List<ExtractedItem<DischargeItem>> of(DischargeItemKind kind) => [
        for (final i in items)
          if (i.value.kind == kind) i,
      ];

  int get fieldCount => scalars.where((f) => !f.isMissing).length + items.length;
  int get uncertainCount => scalars.where((f) => f.isUncertain).length + items.where((i) => i.isUncertain).length;
}

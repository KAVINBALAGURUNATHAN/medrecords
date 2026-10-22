// A summary of one person's saved records, to show a doctor. Everything is
// copied from the documents as written; nothing is interpreted. The only
// derived label is High / Low, and only when both the value and the printed
// reference range are plain numbers (see lab_values.dart).

import '../../documents/domain/document_type.dart';
import '../../documents/domain/medical_document.dart';
import '../../medicines/domain/dose_log.dart';
import '../../people/domain/person.dart';
import '../../records/domain/record_category.dart';
import '../../trends/domain/lab_values.dart';
import '../../trends/domain/test_summary.dart';
import '../../../l10n/l10n.dart';

/// A value as written on one document, with that document's date (null
/// when the document has no date).
class WrittenValue {
  const WrittenValue({required this.text, required this.date, required this.documentId});

  final String text;
  final DateTime? date;
  final int documentId;
}

/// One result of a test on one dated report.
class SummaryLabValue {
  const SummaryLabValue({
    required this.date,
    required this.value,
    required this.documentId,
    this.referenceRange,
    this.position,
  });

  final DateTime date;

  /// Exactly as written ("0.66", "Positive").
  final String value;
  final int documentId;

  /// As printed on that report.
  final String? referenceRange;

  /// High / Low / within, only when value and range are plainly numeric.
  final RangePosition? position;

  /// "High" / "Low", or null (within range, or not comparable).
  String? get flagLabel => switch (position) {
        RangePosition.high => currentL10n.sumFlagHigh,
        RangePosition.low => currentL10n.sumFlagLow,
        _ => null,
      };
}

/// A test (same normalised name and same unit) with its latest result and
/// up to [DoctorSummary.maxPreviousValues] earlier ones.
class SummaryLabTest {
  const SummaryLabTest({
    required this.name,
    required this.unit,
    required this.latest,
    required this.previous,
  });

  /// Name as written on the most recent report.
  final String name;

  /// Unit as written; null when the reports give none. Results with
  /// different units are separate tests (never converted).
  final String? unit;
  final SummaryLabValue latest;

  /// Earlier results, oldest first.
  final List<SummaryLabValue> previous;

  String get latestWithUnit => unit == null ? latest.value : '${latest.value} $unit';
}

/// A medicine from a recent prescription. This says what was prescribed on
/// a date, never that the patient still takes it.
/// One medicine with doses missed in the dose window: facts only.
class SummaryMissedDoses {
  const SummaryMissedDoses({required this.name, required this.missed, required this.total});

  final String name;
  final int missed;

  /// Doses counted (taken, skipped or missed).
  final int total;
}

class SummaryMedicine {
  const SummaryMedicine({
    required this.name,
    required this.prescribedOn,
    required this.documentId,
    this.dosage,
    this.frequency,
    this.duration,
    this.doctor,
  });

  final String name;
  final String? dosage;
  final String? frequency;
  final String? duration;

  /// Prescribing doctor as written on the prescription.
  final String? doctor;
  final DateTime prescribedOn;
  final int documentId;
}

/// A diagnosis exactly as written in one document.
class SummaryDiagnosis {
  const SummaryDiagnosis({
    required this.text,
    required this.date,
    required this.documentType,
    required this.documentId,
    this.hospital,
    this.doctor,
  });

  final String text;

  /// The document's date; null when it has none.
  final DateTime? date;
  final DocumentType documentType;
  final String? hospital;
  final String? doctor;
  final int documentId;

  /// "Discharge Summary, City Hospital" — where it is written.
  String get source => [documentType.label, ?hospital, ?doctor].join(', ');
}

/// A document the summary was made from.
class SummaryDocument {
  const SummaryDocument({
    required this.id,
    required this.date,
    required this.type,
    required this.title,
    this.hospital,
  });

  final int id;
  final DateTime? date;
  final DocumentType type;
  final String title;

  /// Hospital / lab as written.
  final String? hospital;
}

/// Everything shown on the preview screen and in the PDF.
class DoctorSummary {
  const DoctorSummary({
    required this.name,
    required this.relation,
    required this.generatedAt,
    required this.age,
    required this.sex,
    required this.firstDate,
    required this.lastDate,
    required this.labTests,
    required this.medicines,
    required this.diagnoses,
    required this.documents,
    required this.undatedLabReports,
    required this.undatedPrescriptions,
    this.doses,
    this.missedDoses = const [],
  });

  /// Days back from today that a prescription counts as recent.
  static const medicineWindowDays = 180;

  /// Earlier results shown next to the latest one.
  static const maxPreviousValues = 4;

  /// Shown when the records are not assigned to anyone.
  static String get unassignedName => currentL10n.sumUnassignedRecords;

  /// Shown when the app has no family members feature.
  static String get allRecordsName => currentL10n.sumAllRecords;

  final String name;

  /// As typed by the user; null when not given or the same as the name.
  final String? relation;
  final DateTime generatedAt;

  /// Latest age / sex as written, with the date of the document it is from.
  final WrittenValue? age;
  final WrittenValue? sex;

  /// Range of the dated documents; null when none is dated.
  final DateTime? firstDate;
  final DateTime? lastDate;
  final List<SummaryLabTest> labTests;

  /// Newest prescription first.
  final List<SummaryMedicine> medicines;

  /// Newest first, undated last.
  final List<SummaryDiagnosis> diagnoses;

  /// Newest first, undated last.
  final List<SummaryDocument> documents;

  /// Reports with results but no date: their values cannot be ordered, so
  /// they are not in the results table (they are in [documents]).
  final int undatedLabReports;

  /// Prescriptions with no date: it is unknown whether they are recent.
  final int undatedPrescriptions;

  /// Doses marked in the app's medicine reminders in the last
  /// [doseWindowDays] days; null when there are none to count.
  final DoseCounts? doses;

  /// Medicines with missed doses in the same window (only those with any).
  final List<SummaryMissedDoses> missedDoses;

  static const doseWindowDays = 30;

  bool get isEmpty => documents.isEmpty;

  /// "Asha (Mother)" or "Asha".
  /// The app's own relation "Me" is shown in the app's language.
  String get displayName =>
      relation == null ? name : '$name (${isMeRelation(relation) ? currentL10n.relationMe : relation})';

  String get title => currentL10n.sumTitle(displayName);

  /// Builds the summary for the records of [subject] among [documents]
  /// (already saved; nothing else is read). [person] gives the name and
  /// relation; [now] is today's date for the medicines window.
  static DoctorSummary build({
    required List<MedicalDocument> documents,
    required PersonFilter subject,
    Person? person,
    required DateTime now,
    DoseCounts? doses,
    List<SummaryMissedDoses> missedDoses = const [],
  }) {
    final docs = documents.where(subject.matches).toList()..sort(_newestFirst);
    final dated = docs.where((d) => _date(d) != null).toList();

    final relation = person?.relation?.trim();
    return DoctorSummary(
      name: person?.name ??
          (subject.isUnassigned ? unassignedName : (subject.isAll ? allRecordsName : currentL10n.peopleUnknown)),
      relation: (relation == null ||
              relation.isEmpty ||
              relation.toLowerCase() == person!.name.toLowerCase())
          ? null
          : relation,
      generatedAt: now,
      age: _latestWritten(docs, (d) => d.patientAge),
      sex: _latestWritten(docs, (d) => d.patientSex),
      firstDate: dated.isEmpty ? null : _date(dated.last),
      lastDate: dated.isEmpty ? null : _date(dated.first),
      labTests: _labTests(dated),
      medicines: _medicines(dated, now),
      diagnoses: [
        for (final d in docs)
          if (_text(d.diagnosis) case final text?)
            SummaryDiagnosis(
              text: text,
              date: _date(d),
              documentType: d.type,
              hospital: _text(d.hospital),
              doctor: _text(d.doctor),
              documentId: d.id,
            ),
      ],
      documents: [
        for (final d in docs)
          SummaryDocument(
            id: d.id,
            date: _date(d),
            type: d.type,
            title: d.title,
            hospital: _text(d.hospital),
          ),
      ],
      doses: doses == null || doses.isEmpty ? null : doses,
      missedDoses: doses == null || doses.isEmpty ? const [] : [
        for (final m in missedDoses)
          if (m.missed > 0) m,
      ],
      undatedLabReports: docs
          .where((d) => _date(d) == null && d.labResults.any((r) => _text(r.value) != null))
          .length,
      undatedPrescriptions: docs
          .where((d) =>
              _date(d) == null &&
              d.type == DocumentType.prescription &&
              d.medicines.isNotEmpty)
          .length,
    );
  }

  /// The date a document is filed under everywhere (Timeline, Records,
  /// Health): [relevantDateOfDocument], e.g. a lab report with only a
  /// report date is dated by it. Null = date not known.
  static DateTime? _date(MedicalDocument d) => relevantDateOfDocument(d).date;

  /// Newest event date first, undated last; ties by id (newest first).
  static int _newestFirst(MedicalDocument a, MedicalDocument b) {
    final da = _date(a);
    final db = _date(b);
    if (da == null && db == null) return b.id.compareTo(a.id);
    if (da == null) return 1;
    if (db == null) return -1;
    final byDate = db.compareTo(da);
    return byDate != 0 ? byDate : b.id.compareTo(a.id);
  }

  static String? _text(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  /// From the newest dated document that states it; an undated document
  /// is used only when no dated one does.
  static WrittenValue? _latestWritten(
    List<MedicalDocument> newestFirst,
    String? Function(MedicalDocument) field,
  ) {
    for (final d in newestFirst) {
      final t = _text(field(d));
      if (t != null) return WrittenValue(text: t, date: _date(d), documentId: d.id);
    }
    return null;
  }

  static List<SummaryLabTest> _labTests(List<MedicalDocument> dated) {
    final groups = <String, List<(SummaryLabValue, String name, String? unit)>>{};
    // The same report saved twice counts once.
    final copies = sameReportCopyRows(dated);
    for (final doc in dated) {
      final seenInDoc = <String>{};
      for (final (i, r) in doc.labResults.indexed) {
        final value = _text(r.value);
        if (value == null || (copies[doc.id]?.contains(i) ?? false)) continue;
        final unit = _text(r.unit);
        final unitKey = (unit ?? '').toLowerCase().replaceAll(RegExp(r'\s+'), '');
        final key = '${normalizeTestName(r.testName)}|$unitKey';
        // Reports often repeat a test in several panels: first row only.
        if (!seenInDoc.add(key)) continue;
        groups.putIfAbsent(key, () => []).add((
          SummaryLabValue(
            date: _date(doc)!,
            value: value,
            documentId: doc.id,
            referenceRange: _text(r.referenceRange),
            position: rangePositionOf(r),
          ),
          displayTestName(r.testName),
          unit,
        ));
      }
    }

    final tests = <SummaryLabTest>[];
    for (final entries in groups.values) {
      entries.sort((a, b) {
        final byDate = a.$1.date.compareTo(b.$1.date);
        return byDate != 0 ? byDate : a.$1.documentId.compareTo(b.$1.documentId);
      });
      final values = [for (final e in entries) e.$1];
      final latest = values.removeLast();
      tests.add(SummaryLabTest(
        name: entries.last.$2,
        unit: entries.last.$3,
        latest: latest,
        previous: values.length > maxPreviousValues
            ? values.sublist(values.length - maxPreviousValues)
            : values,
      ));
    }
    tests.sort((a, b) {
      final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      return byName != 0 ? byName : (a.unit ?? '').compareTo(b.unit ?? '');
    });
    return tests;
  }

  static List<SummaryMedicine> _medicines(List<MedicalDocument> datedNewestFirst, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final from = DateTime(now.year, now.month, now.day - medicineWindowDays);
    return [
      for (final d in datedNewestFirst)
        if (d.type == DocumentType.prescription &&
            !_date(d)!.isBefore(from) &&
            _date(d)!.isBefore(DateTime(today.year, today.month, today.day + 1)))
          for (final m in d.medicines)
            if (_text(m.name) case final name?)
              SummaryMedicine(
                name: name,
                dosage: _text(m.dosage),
                frequency: _text(m.frequency),
                duration: _text(m.duration),
                doctor: _text(d.doctor),
                prescribedOn: _date(d)!,
                documentId: d.id,
              ),
    ];
  }
}

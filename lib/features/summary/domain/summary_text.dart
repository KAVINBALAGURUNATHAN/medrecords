// Wording shared by the preview screen and the PDF, so both say exactly
// the same thing. All texts follow the app's language ([currentL10n]).

import '../../../core/utils/date_format.dart';
import '../../../l10n/l10n.dart';
import 'doctor_summary.dart';

String get summaryIntro => currentL10n.sumIntro;

String get summaryDisclaimer => currentL10n.sumDisclaimer;

String get dateNotWritten => currentL10n.sumDateNotWritten;

String summaryDate(DateTime? d) => d == null ? dateNotWritten : formatShortDate(d);

String generatedLine(DoctorSummary s) => currentL10n.sumGeneratedOn(formatLongDate(s.generatedAt));

/// "12 Jan 2025 – 3 Sep 2026", or null when no document is dated.
String? recordsRangeText(DoctorSummary s) {
  final first = s.firstDate;
  final last = s.lastDate;
  if (first == null || last == null) return null;
  if (first == last) return formatShortDate(first);
  return '${formatShortDate(first)} – ${formatShortDate(last)}';
}

/// "42 years (as written on 3 Sep 2026)".
String writtenValueText(WrittenValue v) => v.date == null
    ? currentL10n.sumWrittenUndated(v.text)
    : currentL10n.sumWrittenOn(v.text, formatShortDate(v.date!));

/// "0.80 (12 Mar 2026), 0.72 (3 Jun 2026)" — oldest first.
String previousValuesText(SummaryLabTest t) => t.previous.isEmpty
    ? '—'
    : t.previous.map((p) => '${p.value} (${formatShortDate(p.date)})').join(', ');

/// "1 tablet · twice a day · 5 days", from what is written.
String medicineDetails(SummaryMedicine m) => [?m.dosage, ?m.frequency, ?m.duration].join(' · ');

/// "As prescribed on 3 Sep 2026 by Dr. A" — never that it is still taken.
String prescribedLine(SummaryMedicine m) => m.doctor == null
    ? currentL10n.sumPrescribedOn(formatShortDate(m.prescribedOn))
    : currentL10n.sumPrescribedOnBy(formatShortDate(m.prescribedOn), m.doctor!);

String documentSourceText(SummaryDocument d) =>
    [d.type.label, ?d.hospital].join(', ');

/// What the PDF will contain, for the note above the Share button.
String includedNote(DoctorSummary s) {
  final l = currentL10n;
  return l.sumIncludedNote(
    l.sumCountTestResults(s.labTests.length),
    l.sumCountMedicines(s.medicines.length),
    DoctorSummary.medicineWindowDays,
    l.sumCountDiagnoses(s.diagnoses.length),
    l.sumCountDocuments(s.documents.length),
  );
}

/// The same as [includedNote], as short list items for the preview. Empty
/// parts (0 medicines, 0 diagnoses) are left out instead of listed as 0.
List<String> includedItems(DoctorSummary s) {
  final l = currentL10n;
  return [
    l.sumItemPatient,
    if (s.labTests.isNotEmpty) l.sumCountTestResults(s.labTests.length),
    if (s.medicines.isNotEmpty)
      l.sumItemMedicines(l.sumCountMedicines(s.medicines.length), DoctorSummary.medicineWindowDays),
    if (s.diagnoses.isNotEmpty) l.sumCountDiagnoses(s.diagnoses.length),
    l.sumItemRecords(l.sumCountRecords(s.documents.length)),
  ];
}

String undatedLabNote(int n) => currentL10n.sumUndatedLab(n);

String undatedPrescriptionNote(int n) => currentL10n.sumUndatedRx(n);

/// "Metformin 500 mg: 3 of 30 doses missed".
String summaryMissedLine(String name, int missed, int total) => currentL10n.sumMissedLine(name, missed, total);

/// Heading above the per-medicine missed counts.
String get summaryMissedHeading => currentL10n.sumMissedHeading;

/// Under the dose line: where the numbers come from.
String get doseSourceNote => currentL10n.sumDoseSourceNote;

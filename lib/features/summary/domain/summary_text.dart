// Wording shared by the preview screen and the PDF, so both say exactly
// the same thing.

import '../../../core/utils/date_format.dart';
import 'doctor_summary.dart';

const summaryIntro = 'Prepared from records saved in MedRecords. Values are copied from the '
    'original reports; check the originals for details.';

const summaryDisclaimer = 'Not medical advice. Discuss results with your doctor.';

const dateNotWritten = 'Date not written';

String summaryDate(DateTime? d) => d == null ? dateNotWritten : formatShortDate(d);

String generatedLine(DoctorSummary s) => 'Generated on ${formatLongDate(s.generatedAt)}';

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
    ? '${v.text} (as written on an undated document)'
    : '${v.text} (as written on ${formatShortDate(v.date!)})';

/// "0.80 (12 Mar 2026), 0.72 (3 Jun 2026)" — oldest first.
String previousValuesText(SummaryLabTest t) => t.previous.isEmpty
    ? '—'
    : t.previous.map((p) => '${p.value} (${formatShortDate(p.date)})').join(', ');

/// "1 tablet · twice a day · 5 days", from what is written.
String medicineDetails(SummaryMedicine m) => [?m.dosage, ?m.frequency, ?m.duration].join(' · ');

/// "As prescribed on 3 Sep 2026 by Dr. A" — never that it is still taken.
String prescribedLine(SummaryMedicine m) =>
    'As prescribed on ${formatShortDate(m.prescribedOn)}${m.doctor == null ? '' : ' by ${m.doctor}'}';

String documentSourceText(SummaryDocument d) =>
    [d.type.label, ?d.hospital].join(', ');

/// What the PDF will contain, for the note above the Share button.
String includedNote(DoctorSummary s) {
  String count(int n, String one, String many) => '$n ${n == 1 ? one : many}';
  return 'The PDF will include: patient details as written, '
      '${count(s.labTests.length, 'test result', 'test results')}, '
      '${count(s.medicines.length, 'medicine', 'medicines')} prescribed in the last '
      '${DoctorSummary.medicineWindowDays} days, '
      '${count(s.diagnoses.length, 'diagnosis', 'diagnoses')} written in documents, and a list of '
      '${count(s.documents.length, 'document', 'documents')}. '
      'The original files are not attached.';
}

/// The same as [includedNote], as short list items for the preview. Empty
/// parts (0 medicines, 0 diagnoses) are left out instead of listed as 0.
List<String> includedItems(DoctorSummary s) {
  String count(int n, String one, String many) => '$n ${n == 1 ? one : many}';
  return [
    'Patient details as written',
    if (s.labTests.isNotEmpty) count(s.labTests.length, 'test result', 'test results'),
    if (s.medicines.isNotEmpty)
      '${count(s.medicines.length, 'medicine', 'medicines')} prescribed in the last '
          '${DoctorSummary.medicineWindowDays} days',
    if (s.diagnoses.isNotEmpty) count(s.diagnoses.length, 'diagnosis', 'diagnoses'),
    'A list of ${count(s.documents.length, 'record', 'records')}',
  ];
}

String undatedLabNote(int n) =>
    '${n == 1 ? '1 report has' : '$n reports have'} results but no date, so '
    '${n == 1 ? 'its values are' : 'their values are'} not in this table. '
    'See "Documents included".';

String undatedPrescriptionNote(int n) =>
    '${n == 1 ? '1 prescription has' : '$n prescriptions have'} no date and '
    '${n == 1 ? 'is' : 'are'} not listed here.';

/// "Metformin 500 mg: 3 of 30 doses missed".
String summaryMissedLine(String name, int missed, int total) => '$name: $missed of $total doses missed';

/// Heading above the per-medicine missed counts.
const summaryMissedHeading = 'Missed doses by medicine';

/// Under the dose line: where the numbers come from.
const doseSourceNote = 'Counted from doses marked in the app\'s medicine reminders. A dose not marked '
    'within 2 hours of its time counts as missed.';

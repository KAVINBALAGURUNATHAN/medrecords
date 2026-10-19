import '../../documents/domain/medical_details.dart';
import '../../documents/domain/medical_document.dart';
import '../../records/domain/record_category.dart';
import 'lab_values.dart';

/// One lab row of one report, as shown in Health -> Test results.
class LabResultItem {
  const LabResultItem({required this.result, required this.index, this.timesPrinted = 1});

  final LabResult result;

  /// Position of [result] in the report's stored rows.
  final int index;

  /// How many times the report prints this exact result (1 + its exact
  /// repeats, [repeatedRowIndexes]); the repeats themselves are not listed.
  final int timesPrinted;

  /// High / Low only when the value and the printed range are both plainly
  /// numeric (see [rangePositionOf]); null otherwise.
  RangePosition? get position => rangePositionOf(result);
}

/// The lab rows of one report.
class LabReportResults {
  const LabReportResults({required this.document, required this.results});

  final MedicalDocument document;

  /// In the order printed; exact repeats ([repeatedRowIndexes]) left out.
  final List<LabResultItem> results;
}

/// Reports with lab results filed under one relevant date.
class LabResultDateGroup {
  const LabResultDateGroup({required this.date, required this.reports});

  /// The report's relevant date ([relevantDateOfDocument]); null = date
  /// not known. Never the upload date.
  final DateTime? date;
  final List<LabReportResults> reports;
}

/// All lab results in [documents] (already narrowed to one person),
/// grouped by each report's relevant date, newest first, with reports
/// without a date last. Within a date, reports keep their id order (newest
/// added first). Reports without lab rows are left out.
List<LabResultDateGroup> groupLabResultsByDate(List<MedicalDocument> documents) {
  final byDate = <DateTime?, List<LabReportResults>>{};
  for (final doc in documents) {
    if (doc.labResults.isEmpty) continue;
    final repeats = repeatedRowIndexes(doc.labResults);
    final items = [
      for (final (i, r) in doc.labResults.indexed)
        if (repeats[i] == null && r.testName.trim().isNotEmpty)
          LabResultItem(result: r, index: i, timesPrinted: 1 + repeats.where((x) => x == i).length),
    ];
    if (items.isEmpty) continue;
    final date = relevantDateOfDocument(doc).date;
    byDate.putIfAbsent(date, () => []).add(LabReportResults(document: doc, results: items));
  }
  final dates = byDate.keys.toList()
    ..sort((a, b) {
      if (a == null) return b == null ? 0 : 1;
      if (b == null) return -1;
      return b.compareTo(a);
    });
  return [
    for (final d in dates)
      LabResultDateGroup(
        date: d,
        reports: byDate[d]!..sort((a, b) => b.document.id.compareTo(a.document.id)),
      ),
  ];
}

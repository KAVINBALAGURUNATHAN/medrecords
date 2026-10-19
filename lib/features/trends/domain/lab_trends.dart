import '../../documents/domain/medical_document.dart';
import '../../records/domain/record_category.dart';
import 'lab_values.dart';

/// One saved result of a test, from one dated report.
class TrendPoint {
  const TrendPoint({
    required this.date,
    required this.value,
    required this.valueText,
    required this.documentId,
    this.referenceRange,
  });

  /// The report's relevant date ([relevantDateOfDocument]); undated
  /// reports are never plotted.
  final DateTime date;
  final double value;

  /// The value exactly as written ("0.66").
  final String valueText;
  final int documentId;

  /// The reference range as printed on that report.
  final String? referenceRange;
}

/// A test found in reports of two or more different dates, with the same
/// unit.
class LabTrend {
  const LabTrend({required this.name, required this.unit, required this.points});

  /// Name as written on the most recent report.
  final String name;

  /// Unit as written, or null when the reports give none.
  final String? unit;

  /// Oldest first.
  final List<TrendPoint> points;

  /// The most recent report's range, when it is plainly numeric. Ranges
  /// can differ between labs, so it is shown as "latest report" only.
  ReferenceRange? get latestRange {
    for (final p in points.reversed) {
      if (p.referenceRange != null && p.referenceRange!.trim().isNotEmpty) {
        return ReferenceRange.parse(p.referenceRange);
      }
    }
    return null;
  }

  String? get latestRangeText {
    for (final p in points.reversed) {
      final r = p.referenceRange?.trim();
      if (r != null && r.isNotEmpty) return r;
    }
    return null;
  }
}

/// Tests that appear, with a plain numeric result, in reports of at least
/// two different (known) dates among [documents]. The date is each
/// report's relevant date, never the upload date. Names are matched ignoring case, punctuation
/// and a ", SERUM"-type suffix; results with different units are kept
/// apart (they are never converted). Within one report only the first
/// row of a test is used.
List<LabTrend> buildLabTrends(List<MedicalDocument> documents) {
  final groups = <String, List<(TrendPoint, String name, String? unit)>>{};
  for (final doc in documents) {
    final date = relevantDateOfDocument(doc).date;
    if (date == null) continue;
    final seenInDoc = <String>{};
    for (final r in doc.labResults) {
      final value = parseLabNumber(r.value);
      if (value == null) continue;
      final unit = r.unit?.trim();
      final unitKey = (unit ?? '').toLowerCase().replaceAll(RegExp(r'\s+'), '');
      final key = '${normalizeTestName(r.testName)}|$unitKey';
      if (!seenInDoc.add(key)) continue;
      groups.putIfAbsent(key, () => []).add((
        TrendPoint(
          date: date,
          value: value,
          valueText: r.value!.trim(),
          documentId: doc.id,
          referenceRange: r.referenceRange,
        ),
        displayTestName(r.testName),
        (unit == null || unit.isEmpty) ? null : unit,
      ));
    }
  }

  final trends = <LabTrend>[];
  for (final entries in groups.values) {
    if (entries.map((e) => e.$1.date).toSet().length < 2) continue;
    entries.sort((a, b) {
      final byDate = a.$1.date.compareTo(b.$1.date);
      return byDate != 0 ? byDate : a.$1.documentId.compareTo(b.$1.documentId);
    });
    trends.add(LabTrend(
      name: entries.last.$2,
      unit: entries.last.$3,
      points: [for (final e in entries) e.$1],
    ));
  }
  trends.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return trends;
}

import '../../documents/domain/document_repository.dart';
import '../../documents/domain/medical_details.dart';
import '../../documents/domain/medical_document.dart';
import '../../people/domain/person.dart';
import '../../records/domain/record_category.dart';
import 'lab_trends.dart';
import 'lab_values.dart';
import 'test_groups.dart';

/// Which report dates Health -> Health Insights looks at.
enum TestDateFilter { all, last6Months, last12Months, custom }

/// Search text and date filter for Health -> Health Insights.
class TestResultsFilter {
  const TestResultsFilter({this.query = '', this.dates = TestDateFilter.all, this.from, this.to});

  /// Part of a test name, any case.
  final String query;
  final TestDateFilter dates;

  /// First and last day of a [TestDateFilter.custom] range.
  final DateTime? from;
  final DateTime? to;

  bool get isActive => query.trim().isNotEmpty || dates != TestDateFilter.all;

  /// Whether a report dated [date] is in the date filter on [now].
  /// Undated reports are only in [TestDateFilter.all].
  bool includesDate(DateTime? date, DateTime now) {
    if (dates == TestDateFilter.all) return true;
    if (date == null) return false;
    final day = DateTime(date.year, date.month, date.day);
    final DateTime? first;
    DateTime? last;
    switch (dates) {
      case TestDateFilter.all:
        return true;
      case TestDateFilter.last6Months:
        first = DateTime(now.year, now.month - 6, now.day);
      case TestDateFilter.last12Months:
        first = DateTime(now.year - 1, now.month, now.day);
      case TestDateFilter.custom:
        first = from == null ? null : DateTime(from!.year, from!.month, from!.day);
        last = to == null ? null : DateTime(to!.year, to!.month, to!.day);
    }
    if (first != null && day.isBefore(first)) return false;
    if (last != null && day.isAfter(last)) return false;
    return true;
  }

  bool matchesName(String testName) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return testName.toLowerCase().contains(q) || displayTestName(testName).toLowerCase().contains(q);
  }

  /// Whether the search matches the test name or the name of its body-area
  /// group ([groupName], as shown on screen; "kidney" finds every kidney
  /// test).
  bool matches(String testName, TestGroup group, String Function(TestGroup)? groupName) {
    if (matchesName(testName)) return true;
    if (groupName == null) return false;
    return groupName(group).toLowerCase().contains(query.trim().toLowerCase());
  }
}

/// One saved lab row of one report, as listed in Health.
class TestResultEntry {
  const TestResultEntry({
    required this.key,
    required this.document,
    required this.result,
    required this.index,
    required this.date,
  });

  /// The test it belongs to ([testKeyOf]).
  final String key;
  final MedicalDocument document;
  final LabResult result;

  /// Position of [result] in the report's stored rows.
  final int index;

  /// The report's relevant date ([relevantDateOfDocument]); null = not
  /// known. Never the upload date.
  final DateTime? date;

  /// The value when it is written as a plain number, else null.
  double? get number => parseLabNumber(result.value);

  /// High / Low only from a plainly numeric value and printed range.
  RangePosition? get position => rangePositionOf(result);
}

/// Direction of the latest result against the previous one.
enum TestDirection { up, down, same }

/// One test (same name, specimen and unit) across a person's reports.
class TestSummary {
  const TestSummary({
    required this.key,
    required this.name,
    required this.unit,
    this.specimen,
    this.group = TestGroup.other,
    required this.results,
  });

  final String key;

  /// Body-area group ([testGroupInReports]: the latest result's name and
  /// the panels of all the person's reports with this test).
  final TestGroup group;

  /// Name as written on the most recent report, made readable.
  final String name;

  /// Unit as written, or null.
  final String? unit;

  /// "urine" when the test is written as a urine test, else null.
  final String? specimen;

  /// Every result: dated ones newest first, then results from reports
  /// without a date (newest added first). A result printed several times
  /// in one report, or in another saved copy of the same report, is listed
  /// once ([repeatedRowIndexes], [sameReportCopyRows]).
  final List<TestResultEntry> results;

  /// The newest dated result; an undated one only when no report of this
  /// test has a date.
  TestResultEntry get latest => results.first;

  /// Results from reports without a date: listed, never charted.
  List<TestResultEntry> get undated => [for (final r in results) if (r.date == null) r];

  /// Whether [other] is the same test written in another unit: shown as a
  /// separate test, never combined with this one.
  bool isOtherUnitOf(TestSummary other) {
    if (other.key == key) return false;
    final a = key.split('|'), b = other.key.split('|');
    return a[0] == b[0] && a[1] == b[1];
  }

  /// High / Low of the [latest] result only (strict [rangePositionOf]);
  /// null when it is within its range or has no usable number or range.
  RangePosition? get latestOutOfRange {
    final p = latest.position;
    return p == RangePosition.high || p == RangePosition.low ? p : null;
  }

  /// The newest result from an EARLIER date than [latest], or null.
  TestResultEntry? get previous {
    final latestDate = latest.date;
    if (latestDate == null) return null;
    for (final r in results) {
      if (r.date != null && r.date!.isBefore(latestDate)) return r;
    }
    return null;
  }

  /// Up / down / same, only when both results are plain numbers.
  TestDirection? get direction {
    final a = latest.number, b = previous?.number;
    if (a == null || b == null) return null;
    return a > b
        ? TestDirection.up
        : a < b
            ? TestDirection.down
            : TestDirection.same;
  }

  /// Results that can be compared over time: per dated report one
  /// numeric result (all in this one unit, [testKeyOf]), oldest first.
  /// Undated and non-numeric results are never in it.
  List<TestResultEntry> get comparable {
    final seen = <int>{};
    final out = <TestResultEntry>[];
    for (final r in results.reversed) {
      if (r.number == null || r.date == null || !seen.add(r.document.id)) continue;
      out.add(r);
    }
    out.sort((a, b) {
      final byDate = a.date!.compareTo(b.date!);
      return byDate != 0 ? byDate : a.document.id.compareTo(b.document.id);
    });
    return out;
  }

  /// Chart data: [comparable] as points, when they are on two or more
  /// dates; null otherwise.
  LabTrend? get trend {
    final points = [
      for (final r in comparable)
        TrendPoint(
          date: r.date!,
          value: r.number!,
          valueText: r.result.value!.trim(),
          documentId: r.document.id,
          referenceRange: r.result.referenceRange,
        ),
    ];
    if (points.map((p) => p.date).toSet().length < 2) return null;
    return LabTrend(name: name, unit: unit, points: points);
  }
}

/// One body-area group with its tests, most recently tested first.
class TestGroupSection {
  const TestGroupSection({required this.group, required this.tests});

  final TestGroup group;
  final List<TestSummary> tests;

  bool get hasOutOfRange => tests.any((t) => t.latestOutOfRange != null);
}

/// The overview strip of Health Insights: the person's results in the
/// date filter (the search does not change it).
class TestResultsOverview {
  const TestResultsOverview({this.reports = 0, this.tests = 0, this.latestDate, this.outsideRange = 0});

  /// Source reports with at least one shown result.
  final int reports;

  /// Different tests ([testKeyOf]).
  final int tests;

  /// The newest report date; null when no report has a date.
  final DateTime? latestDate;

  /// Tests whose latest result is High or Low against the range printed
  /// on its own report ([rangePositionOf]); never a universal range.
  final int outsideRange;
}

/// Everything Health -> Health Insights shows for one person.
class TestResultsView {
  const TestResultsView({
    required this.tests,
    required this.undated,
    required this.hasAnyResult,
    this.groups = const [],
    this.outOfRange = const [],
    this.changes = const [],
    this.groupOf = const {},
    this.overview = const TestResultsOverview(),
  });

  /// One entry per test, by name; a test only on undated reports too.
  final List<TestSummary> tests;

  /// Non-empty groups in [TestGroup] order; within a group newest latest
  /// result first, then name A-Z.
  final List<TestGroupSection> groups;

  /// Tests whose LATEST result is High or Low against its printed range,
  /// newest first, then name A-Z. They stay in their groups too.
  final List<TestSummary> outOfRange;

  /// Tests with a chart ([TestSummary.trend]: numeric results in one unit
  /// on two or more dates), newest latest result first, then name A-Z.
  final List<TestSummary> changes;

  /// Counts for the overview strip.
  final TestResultsOverview overview;

  /// Results from reports without a date, newest added report first. Each
  /// is also listed in its test ([TestSummary.results]), never in previous
  /// or a chart, and is latest only when the test has no dated result.
  final List<TestResultEntry> undated;

  /// Whether the documents have any lab result at all, before filtering.
  final bool hasAnyResult;

  /// The group of every test ([testKeyOf]) in the documents, dated or not
  /// (inferred by the app, never stored or printed).
  final Map<String, TestGroup> groupOf;

  /// The same test written in other units ([TestSummary.isOtherUnitOf]),
  /// by name: listed apart, never charted together.
  List<TestSummary> otherUnitsOf(TestSummary test) => [for (final t in tests) if (t.isOtherUnitOf(test)) t];
}

/// The test a lab row belongs to: same normalised name, urine or not, and
/// same unit. Different units are never combined.
String testKeyOf(LabResult r) {
  final specimen = specimenOf(r.testName) == 'urine' ? 'urine' : '';
  final unit = (r.unit ?? '').trim().toLowerCase().replaceAll(RegExp(r'\s+'), '');
  return '${normalizeTestName(r.testName)}|$specimen|$unit';
}

/// Lab results of [documents] (already narrowed to one person) by test.
/// Exact repeats within one report count once. [now] is for the date filter.
/// [groupName] (the group names as shown) lets the search match a group.
/// A test's group is decided from all of [documents], whatever the filter.
TestResultsView buildTestResults(
  List<MedicalDocument> documents, {
  TestResultsFilter filter = const TestResultsFilter(),
  required DateTime now,
  String Function(TestGroup)? groupName,
}) {
  final groups = _groupsByTest(documents);
  final copies = sameReportCopyRows(documents);
  int newestFirst(TestResultEntry a, TestResultEntry b) {
    final byDate = (b.date ?? DateTime(0)).compareTo(a.date ?? DateTime(0));
    if (byDate != 0) return byDate;
    final byDoc = b.document.id.compareTo(a.document.id);
    return byDoc != 0 ? byDoc : a.index.compareTo(b.index);
  }

  final byTest = <String, List<TestResultEntry>>{};
  final undated = <TestResultEntry>[];
  var any = false;
  // Overview: everything in the date filter, whatever the search.
  final reports = <int>{};
  final latestInDates = <String, TestResultEntry>{};
  DateTime? latestDate;
  for (final doc in documents) {
    if (doc.labResults.isEmpty) continue;
    final date = relevantDateOfDocument(doc).date;
    final repeats = repeatedRowIndexes(doc.labResults);
    final copied = copies[doc.id] ?? const <int>{};
    for (final (i, r) in doc.labResults.indexed) {
      if (repeats[i] != null || copied.contains(i) || r.testName.trim().isEmpty) continue;
      any = true;
      if (!filter.includesDate(date, now)) continue;
      final entry = TestResultEntry(key: testKeyOf(r), document: doc, result: r, index: i, date: date);
      reports.add(doc.id);
      if (date != null && (latestDate == null || date.isAfter(latestDate))) latestDate = date;
      final shown = latestInDates[entry.key];
      if (shown == null || newestFirst(entry, shown) < 0) latestInDates[entry.key] = entry;
      if (!filter.matches(r.testName, groups[entry.key]!, groupName)) continue;
      if (date == null) undated.add(entry);
      byTest.putIfAbsent(entry.key, () => []).add(entry);
    }
  }

  final tests = <TestSummary>[];
  for (final MapEntry(:key, value: entries) in byTest.entries) {
    entries.sort(newestFirst);
    final latest = entries.first.result;
    final unit = latest.unit?.trim();
    tests.add(TestSummary(
      key: key,
      name: displayTestName(latest.testName),
      unit: unit == null || unit.isEmpty ? null : unit,
      specimen: key.split('|')[1].isEmpty ? null : 'urine',
      group: groups[key]!,
      results: entries,
    ));
  }
  tests.sort((a, b) {
    final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
    return byName != 0 ? byName : a.key.compareTo(b.key);
  });
  undated.sort(newestFirst);

  int recentFirst(TestSummary a, TestSummary b) {
    final da = a.latest.date, db = b.latest.date;
    if (da != db) {
      if (da == null) return 1;
      if (db == null) return -1;
      return db.compareTo(da);
    }
    final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
    return byName != 0 ? byName : a.key.compareTo(b.key);
  }

  final sections = [
    for (final g in TestGroup.values)
      if (tests.where((t) => t.group == g).toList()..sort(recentFirst) case final inGroup when inGroup.isNotEmpty)
        TestGroupSection(group: g, tests: inGroup),
  ];
  final outOfRange = tests.where((t) => t.latestOutOfRange != null).toList()..sort(recentFirst);
  final changes = tests.where((t) => t.trend != null).toList()..sort(recentFirst);
  bool outside(TestResultEntry e) => e.position == RangePosition.high || e.position == RangePosition.low;
  return TestResultsView(
    tests: tests,
    undated: undated,
    hasAnyResult: any,
    groups: sections,
    outOfRange: outOfRange,
    changes: changes,
    groupOf: groups,
    overview: TestResultsOverview(
      reports: reports.length,
      tests: latestInDates.length,
      latestDate: latestDate,
      outsideRange: latestInDates.values.where(outside).length,
    ),
  );
}

/// Rows that are another saved copy of a measurement, by document id: the
/// row's index in that document's lab rows. Counted once (in the copy saved
/// first, the lowest id); no document or row is ever deleted.
///
/// Two documents are the same report when they have the same relevant
/// date ([relevantDateOfDocument], or both none) and either the same
/// [MedicalDocument.contentHash] (the same file saved twice), or, both
/// dated, the same two or more results ([isSameLabResult], one-to-one;
/// records saved without a hash). In a copy only the rows that repeat a
/// row of the first copy are left out: a value edited in one copy stays.
/// Never matched by a test name or value alone: the same results on
/// another date, or a report sharing only some of them, are separate.
Map<int, Set<int>> sameReportCopyRows(List<MedicalDocument> documents) {
  // Shown rows of each document with lab rows, by date; oldest id first.
  final byDate = <DateTime?, List<(MedicalDocument, List<int>)>>{};
  final seen = <int>{};
  for (final doc in [...documents]..sort((a, b) => a.id.compareTo(b.id))) {
    if (doc.labResults.isEmpty || !seen.add(doc.id)) continue;
    final repeats = repeatedRowIndexes(doc.labResults);
    final shown = [
      for (final (i, r) in doc.labResults.indexed)
        if (repeats[i] == null && r.testName.trim().isNotEmpty) i,
    ];
    byDate.putIfAbsent(relevantDateOfDocument(doc).date, () => []).add((doc, shown));
  }

  /// Index in [b] of each row of [aRows] repeated there, one-to-one.
  Map<int, int> matches(MedicalDocument a, List<int> aRows, MedicalDocument b, List<int> bRows) {
    final used = <int>{};
    final out = <int, int>{};
    for (final i in aRows) {
      for (final j in bRows) {
        if (!used.contains(j) && isSameLabResult(b.labResults[j], a.labResults[i])) {
          used.add(j);
          out[i] = j;
          break;
        }
      }
    }
    return out;
  }

  final out = <int, Set<int>>{};
  for (final MapEntry(key: date, value: docs) in byDate.entries) {
    for (final (n, (copy, copyRows)) in docs.indexed) {
      for (final (first, firstRows) in docs.take(n)) {
        final sameFile = copy.contentHash != null && copy.contentHash == first.contentHash;
        if (!sameFile && (date == null || copyRows.length < 2 || copyRows.length != firstRows.length)) continue;
        final m = matches(copy, copyRows, first, firstRows);
        if (!sameFile && m.length != copyRows.length) continue;
        if (m.isNotEmpty) out[copy.id] = m.keys.toSet();
        break;
      }
    }
  }
  return out;
}

/// [person]'s documents for Health -> Health Insights. Summaries leave out the
/// extracted text, but a report with a test shared by several panels
/// ([TestGroup.bloodChemistry]) needs its printed panel heading
/// ([reportPanelOf]): only those reports are loaded in full, for [person].
Stream<List<MedicalDocument>> watchTestDocuments(DocumentRepository documents, PersonFilter person) =>
    documents.watchSummaries(person: person).asyncMap((docs) async => [
          for (final d in docs)
            if (d.extractedText == null && d.labResults.any((r) => testGroupOf(r.testName) == TestGroup.bloodChemistry))
              await documents.findOwned(d.id, person) ?? d
            else
              d,
        ]);

/// The group of every test ([testKeyOf]) in [documents]: the name on its
/// latest report (dated newest first, then newest added; undated last) and
/// the panels ([reportPanelOf]) of all its reports ([testGroupInReports]),
/// as shown in Health ([shownTestGroup]).
Map<String, TestGroup> _groupsByTest(List<MedicalDocument> documents) {
  final latest = <String, (DateTime?, int, String)>{};
  final panels = <String, List<ReportPanel?>>{};
  for (final doc in documents) {
    if (doc.labResults.isEmpty) continue;
    final date = relevantDateOfDocument(doc).date;
    final panel = reportPanelOf(doc);
    for (final r in doc.labResults) {
      final key = testKeyOf(r);
      panels.putIfAbsent(key, () => []).add(panel);
      final seen = latest[key];
      final newer = seen == null ||
          (date != null &&
              (seen.$1 == null || date.isAfter(seen.$1!) || (date == seen.$1 && doc.id > seen.$2)));
      if (newer) latest[key] = (date, doc.id, r.testName);
    }
  }
  return {
    for (final MapEntry(:key, value: l) in latest.entries) key: shownTestGroup(testGroupInReports(l.$3, panels[key]!)),
  };
}

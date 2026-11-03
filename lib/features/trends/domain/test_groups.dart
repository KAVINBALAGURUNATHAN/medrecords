// Body-area groups for Health -> Health Insights. The mapping is a fixed
// table of test names (normalised with [normalizeTestName]); a name that is
// not in the table goes to [TestGroup.other]. Nothing is guessed from
// partial words.
//
// Tests printed on reports of more than one organ (total protein, albumin,
// globulin, A/G ratio) are [TestGroup.bloodChemistry], unless the report
// itself names its panel ([reportPanelOf]); see [testGroupInReports].

import '../../documents/domain/medical_document.dart';
import 'lab_values.dart';

/// Body-area groups, in the order they are shown ([TestGroup.other] last).
/// [TestGroup.bloodChemistry]: known tests shared by several panels;
/// [TestGroup.other]: tests not in the table.
///
/// Health -> Health Insights shows only Kidney function, Liver function, Blood
/// count, Electrolytes, Thyroid, Lipid profile, Blood sugar and Other tests
/// ([shownTestGroup]): urine, vitamin and mineral tests and shared tests
/// with no printed panel are under Other tests. The table still knows them
/// (the readers use [testGroupOf] to tell a known test).
enum TestGroup {
  kidney,
  liver,
  bloodCount,
  electrolytes,
  thyroid,
  cholesterol,
  sugar,
  urine,
  vitaminsMinerals,
  bloodChemistry,
  other,
}

/// The group a test is shown under in Health: one of the eight groups
/// listed there. A group with no section of its own is [TestGroup.other].
TestGroup shownTestGroup(TestGroup g) => switch (g) {
      TestGroup.urine || TestGroup.vitaminsMinerals || TestGroup.bloodChemistry => TestGroup.other,
      _ => g,
    };

const _table = <TestGroup, List<String>>{
  TestGroup.bloodCount: [
    'haemoglobin', 'hemoglobin', 'hb', 'hgb', 'hbg',
    'wbc', 'wbccount', 'totalwbccount', 'whitebloodcells', 'whitebloodcell', 'whitebloodcellcount',
    'tlc', 'totalleucocytecount', 'totalleukocytecount', 'totalcount', 'leucocytes', 'leukocytes',
    'platelet', 'platelets', 'plateletcount', 'plt',
    'rbc', 'rbccount', 'totalrbccount', 'redbloodcells', 'redbloodcell', 'redbloodcellcount',
    'pcv', 'packedcellvolume', 'haematocrit', 'hematocrit', 'hct',
    'mcv', 'mch', 'mchc', 'rdw', 'rdwcv', 'rdwsd', 'mpv',
    'esr', 'erythrocytesedimentationrate',
    'neutrophils', 'lymphocytes', 'monocytes', 'eosinophils', 'basophils',
    'absoluteneutrophilcount', 'absolutelymphocytecount', 'absoluteeosinophilcount', 'aec', 'anc',
  ],
  TestGroup.sugar: [
    'glucose', 'bloodglucose', 'bloodsugar',
    'fbs', 'fastingbloodsugar', 'fastingglucose', 'fastingbloodglucose', 'fastingplasmaglucose', 'fpg',
    'glucosefasting', 'bloodsugarfasting', 'bloodglucosefasting', 'plasmaglucosefasting',
    'ppbs', 'ppbg', 'postprandialbloodsugar', 'postprandialglucose', 'postprandialbloodglucose',
    'postprandialplasmaglucose', 'glucosepostprandial', 'bloodsugarpostprandial',
    'rbs', 'randombloodsugar', 'randomglucose', 'randombloodglucose', 'glucoserandom', 'bloodsugarrandom',
    'hba1c', 'a1c', 'glycatedhaemoglobin', 'glycatedhemoglobin', 'glycosylatedhaemoglobin',
    'glycosylatedhemoglobin', 'eag', 'estimatedaverageglucose',
  ],
  TestGroup.kidney: [
    'urea', 'bloodurea', 'serumurea', 'bun', 'bloodureanitrogen', 'ureanitrogen',
    'creatinine', 'egfr', 'gfr', 'estimatedglomerularfiltrationrate',
    'buncreatinineratio', 'ureacreatinineratio',
    'uricacid',
  ],
  TestGroup.electrolytes: [
    'sodium', 'na', 'potassium', 'k', 'chloride', 'cl', 'electrolytes',
  ],
  TestGroup.liver: [
    'bilirubin', 'totalbilirubin', 'bilirubintotal', 'directbilirubin', 'bilirubindirect',
    'indirectbilirubin', 'bilirubinindirect', 'conjugatedbilirubin', 'unconjugatedbilirubin',
    'sgot', 'ast', 'sgotast', 'astsgot', 'aspartateaminotransferase',
    'sgpt', 'alt', 'sgptalt', 'altsgpt', 'alanineaminotransferase',
    'alp', 'alkalinephosphatase',
    'ggt', 'ggtp', 'gammagt', 'gammaglutamyltransferase', 'gammaglutamyltranspeptidase',
  ],
  TestGroup.thyroid: [
    'tsh', 'thyroidstimulatinghormone', 'ultrasensitivetsh', 'ustsh',
    't3', 't4', 'totalt3', 'totalt4', 'freet3', 'freet4', 'ft3', 'ft4',
    'triiodothyronine', 'thyroxine', 'freetriiodothyronine', 'freethyroxine',
  ],
  TestGroup.cholesterol: [
    'cholesterol', 'totalcholesterol', 'cholesteroltotal',
    'hdl', 'hdlc', 'hdlcholesterol', 'cholesterolhdl',
    'ldl', 'ldlc', 'ldlcholesterol', 'cholesterolldl', 'directldl',
    'vldl', 'vldlcholesterol', 'cholesterolvldl',
    'triglycerides', 'triglyceride', 'tg',
    'nonhdlcholesterol', 'nonhdl', 'totalcholesterolhdlratio', 'cholesterolhdlratio', 'tchdlratio', 'ldlhdlratio',
  ],
  TestGroup.vitaminsMinerals: [
    'vitamind', 'vitamind3', 'vitamindtotal', 'totalvitamind', 'vitd', '25hydroxyvitamind', '25ohvitamind',
    'vitaminb12', 'b12', 'vitb12', 'cyanocobalamin', 'cobalamin',
    'iron', 'ferritin', 'tibc', 'totalironbindingcapacity', 'transferrinsaturation',
    'calcium', 'totalcalcium', 'folate', 'folicacid', 'magnesium', 'phosphorus', 'zinc',
  ],
  // Printed on kidney and liver reports alike: never one organ by name.
  TestGroup.bloodChemistry: [
    'albumin', 'totalprotein', 'totalproteins', 'proteintotal', 'globulin', 'agratio',
    'albuminglobulinratio',
  ],
};

final Map<String, TestGroup> _byName = {
  for (final MapEntry(key: group, value: names) in _table.entries)
    for (final n in names) n: group,
};

final _parenthetical = RegExp(r'\(([^)]*)\)');
final _leadingSerum = RegExp(r'^\s*(serum|plasma|s\.)\s*', caseSensitive: false);

/// The body-area group of a test name as printed. A urine test (written
/// with "urine", see [specimenOf]) is always [TestGroup.urine]. Otherwise
/// the name, the name without a bracketed part, the bracketed part and the
/// short name before a dash ([displayTestName]) are looked up in the
/// table; no match is [TestGroup.other].
TestGroup testGroupOf(String testName) {
  if (specimenOf(testName) == 'urine') return TestGroup.urine;
  final candidates = <String>[
    testName,
    testName.replaceAll(_parenthetical, ' '),
    for (final m in _parenthetical.allMatches(testName)) m[1]!,
    displayTestName(testName),
  ];
  for (final c in candidates) {
    for (final name in [c, c.replaceFirst(_leadingSerum, '')]) {
      if (name.trim().isEmpty) continue;
      final hit = _byName[normalizeTestName(name)];
      if (hit != null) return hit;
    }
  }
  return TestGroup.other;
}

/// The panel a report names itself as (its title or a printed heading).
enum ReportPanel {
  kidney(TestGroup.kidney),
  liver(TestGroup.liver),
  lipid(TestGroup.cholesterol),
  thyroid(TestGroup.thyroid),
  diabetes(TestGroup.sugar),
  bloodCount(TestGroup.bloodCount);

  const ReportPanel(this.group);

  /// The group its shared tests are shown under.
  final TestGroup group;
}

/// Exact phrases (words as in [_words]) naming each panel.
const _panelPhrases = <ReportPanel, List<String>>{
  ReportPanel.kidney: [
    'kidney function', 'kidney profile', 'renal function', 'renal profile', 'renal panel', 'kft', 'rft',
  ],
  ReportPanel.liver: ['liver function', 'liver profile', 'hepatic function', 'hepatic panel', 'lft'],
  ReportPanel.lipid: ['lipid profile', 'lipid panel'],
  ReportPanel.thyroid: ['thyroid function', 'thyroid profile', 'thyroid panel', 'tft'],
  ReportPanel.diabetes: [
    'glucose', 'blood glucose', 'blood sugar', 'hba1c', 'glycated haemoglobin', 'glycated hemoglobin',
    'diabetes', 'diabetic',
  ],
  ReportPanel.bloodCount: [
    'complete blood count', 'haemogram', 'hemogram', 'complete haemogram', 'complete hemogram', 'cbc',
  ],
};

/// Words a panel heading may have besides the panel's name
/// ("KIDNEY FUNCTION TEST", "Lipid Profile - Serum").
const _headingWords = {
  'test', 'tests', 'screen', 'screening', 'profile', 'panel', 'report', 'function', 'functions', 'serum', 'plasma',
};

/// Diabetes names are also test names ("Glucose"): only a heading with one
/// of these words names the panel ("GLUCOSE TEST", "HbA1c Report").
const _panelWords = {'test', 'tests', 'screen', 'screening', 'profile', 'panel', 'report'};

List<String> _words(String line) =>
    line.toLowerCase().split(RegExp('[^a-z0-9]+')).where((w) => w.isNotEmpty).toList();

/// The panel a whole line names, or null: the line is only the panel's
/// name(s) and heading words, with no number besides "HbA1c".
ReportPanel? _panelOfLine(String line) {
  final text = line.trim();
  if (text.isEmpty || text.length > 60) return null;
  final words = _words(text);
  if (words.isEmpty || words.length > 8 || words.any((w) => w != 'hba1c' && RegExp('[0-9]').hasMatch(w))) return null;
  ReportPanel? found;
  for (final MapEntry(key: panel, value: phrases) in _panelPhrases.entries) {
    final rest = [...words];
    var named = false;
    for (final phrase in [...phrases]..sort((a, b) => b.length.compareTo(a.length))) {
      final p = phrase.split(' ');
      for (var i = 0; i + p.length <= rest.length;) {
        if (List.generate(p.length, (j) => rest[i + j]).join(' ') == phrase) {
          rest.removeRange(i, i + p.length);
          named = true;
        } else {
          i++;
        }
      }
    }
    if (!named || !rest.every(_headingWords.contains)) continue;
    if (panel == ReportPanel.diabetes && !rest.any(_panelWords.contains)) continue;
    if (found != null) return null;
    found = panel;
  }
  return found;
}

/// The panel [document] names itself as: from its title, or a line of its
/// extracted text that is only a panel heading ("KIDNEY FUNCTION SCREEN",
/// "Liver Function Test (LFT)", "Renal Profile"). Never from the tests on
/// it. Null when nothing names a panel, or when two different panels are
/// named (a combined report).
ReportPanel? reportPanelOf(MedicalDocument document) {
  final found = <ReportPanel>{
    ?_panelOfLine(document.title),
    for (final line in (document.extractedText ?? '').split('\n')) ?_panelOfLine(line),
  };
  return found.length == 1 ? found.single : null;
}

/// The group of one test (one card) whose latest name is [testName], given
/// the panels ([reportPanelOf]) of all reports it is on. Only a test of
/// [TestGroup.bloodChemistry] uses them: when every report that names a
/// panel names the same one, the test is in that panel's group (so the
/// latest such report decides); reports that name no panel do not count.
/// Different panels, or none: [TestGroup.bloodChemistry].
TestGroup testGroupInReports(String testName, Iterable<ReportPanel?> panels) {
  final group = testGroupOf(testName);
  if (group != TestGroup.bloodChemistry) return group;
  final named = panels.whereType<ReportPanel>().toSet();
  return named.length == 1 ? named.single.group : TestGroup.bloodChemistry;
}

/// Why a test is shown in its group. Groups are the app's own inference:
/// never stored and never printed on a report as such.
enum GroupBasis {
  /// From the test name ([testGroupOf]).
  testName,

  /// A shared test placed by its report's printed panel heading
  /// ([reportPanelOf]).
  reportPanel,

  /// A test shared by several panels, with no single panel printed for it.
  sharedTest,
}

/// Why [testName] is in [group] (as decided by [testGroupInReports]); null
/// for [TestGroup.other] (not in the table: no group is claimed).
GroupBasis? groupBasisOf(String testName, TestGroup group) {
  if (group == TestGroup.other) return null;
  if (group == TestGroup.bloodChemistry) return GroupBasis.sharedTest;
  return testGroupOf(testName) == TestGroup.bloodChemistry ? GroupBasis.reportPanel : GroupBasis.testName;
}

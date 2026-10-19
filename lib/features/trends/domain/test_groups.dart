// Body-area groups for Health -> Test results. The mapping is a fixed
// table of test names (normalised with [normalizeTestName]); a name that is
// not in the table goes to [TestGroup.other]. Nothing is guessed from
// partial words.

import 'lab_values.dart';

/// Body-area groups, in the order they are shown ([TestGroup.other] last).
enum TestGroup { bloodCount, sugar, kidney, liver, thyroid, cholesterol, urine, vitaminsMinerals, other }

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
    'sodium', 'na', 'potassium', 'k', 'chloride', 'cl', 'electrolytes',
  ],
  TestGroup.liver: [
    'bilirubin', 'totalbilirubin', 'bilirubintotal', 'directbilirubin', 'bilirubindirect',
    'indirectbilirubin', 'bilirubinindirect', 'conjugatedbilirubin', 'unconjugatedbilirubin',
    'sgot', 'ast', 'sgotast', 'astsgot', 'aspartateaminotransferase',
    'sgpt', 'alt', 'sgptalt', 'altsgpt', 'alanineaminotransferase',
    'alp', 'alkalinephosphatase',
    'ggt', 'ggtp', 'gammagt', 'gammaglutamyltransferase', 'gammaglutamyltranspeptidase',
    'albumin', 'totalprotein', 'totalproteins', 'proteintotal', 'globulin', 'agratio', 'albuminglobulinratio',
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

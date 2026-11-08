import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/processing/domain/debug/field_provenance.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';
import 'package:medrecords/features/processing/domain/verification/independent_pages.dart';
import 'package:medrecords/features/processing/domain/verification/independent_reading.dart';
import 'package:medrecords/features/processing/domain/verification/independent_reconciliation.dart';
import 'package:medrecords/features/processing/domain/verification/rule_first.dart';

/// Independent reading. Synthetic data only.
const _text = '''
EXAMPLE HOSPITAL
DEPARTMENT OF NEUROLOGY
DISCHARGE SUMMARY
NAME: MRS. SYNTHIA AGE/SEX:60Y/F
WARD: WARD 3 CONSULTANT:DR. EXAMPLE
DOA:03.02.2021 DOD:05.02.2021
Review Notes xyz 88 units
Blood Group: B+
DIAGNOSIS: 1. Grade ll Reflux
BRIEF HISTORY: Known case of asthma for 5 years.
''';

late ExtractedRecord _phoneRecord;

ExtractedRecord _phone() => _phoneRecord;

TextExtractionResult _extraction() => TextExtractionResult(text: _text, method: ExtractionMethod.ocr, pageCount: 1);

Map<String, Object?> f(String v, {String? evidence, String status = 'FOUND'}) =>
    {'status': status, 'value': v, 'evidence': evidence ?? v};

Map<String, Object?> _reply({List<Map<String, Object?>> discovered = const [], Map<String, Object?> extra = const {}}) => {
      'document_type': {'status': 'FOUND', 'value': 'discharge_summary'},
      'patient': f('MRS. SYNTHIA'),
      'hospital': f('EXAMPLE HOSPITAL'),
      'discovered_fields': discovered,
      ...extra,
    };

Map<String, Object?> _discovered(String? label, String value,
        {String category = 'labelled', String? section, String? date, int? page, String? evidence, String status = 'FOUND'}) =>
    {
      'label': label,
      'value': value,
      'section': section,
      'category': category,
      'date': date,
      'page': page,
      'evidence': evidence ?? value,
      'status': status,
    };

IndependentOutcome _run(Map<String, Object?> reply) =>
    IndependentReconciler(_phone(), _extraction(), IndependentReplyCleaner.clean(reply)).reconcile();

ReconciledField _field(IndependentOutcome o, String label) => o.fields.firstWhere((x) => x.label == label);

void main() {
  setUpAll(() async {
    _phoneRecord = (await const RuleBasedMedicalExtractor().extract(_text)).record;
  });

  group('comparison', () {
    test('look-alikes and numbers are never folded', () {
      expect(ValueComparison.compare('Grade ll MR', 'Grade II MR'), ValueDifference.different);
      expect(ValueComparison.compare('1.5', '15'), ValueDifference.different);
      expect(ValueComparison.compare('1 5', '15'), ValueDifference.different);
      expect(ValueComparison.compare('0/E: x', 'O/E: x'), ValueDifference.different);
    });

    test('only formatting differs', () {
      expect(ValueComparison.compare('BP - 130/90 mmHg,', 'BP - 130/90 mmHg'), ValueDifference.formatOnly);
      expect(ValueComparison.compare('LAD& RCA', 'LAD & RCA'), ValueDifference.formatOnly);
      expect(ValueComparison.compare('1. Asthma\nCOPD', 'Asthma COPD'), ValueDifference.same);
    });

    test('a lab result is strict', () {
      expect(ValueComparison.compare('1,5', '15', strict: true), ValueDifference.different);
    });
  });

  group('reconciliation outcomes', () {
    test('same value is agreement; the phone value stays', () {
      final o = _run(_reply());
      final name = o.fields.firstWhere((x) => x.key == 'doc.patientName');
      expect(name.agreement, FieldAgreement.agreement);
      expect(o.reconciled.patientName.value, o.phone.patientName.value);
    });

    test('value only on the phone stays and is phone-only', () {
      final o = _run(_reply());
      final ward = o.fields.firstWhere((x) => x.key == 'discharge.ward');
      expect(ward.agreement, FieldAgreement.phoneOnly);
      expect(o.reconciled.discharge.ward.value, 'WARD 3');
    });

    test('different values are a conflict: never overwritten, the other reading kept beside it', () {
      final o = _run(_reply(extra: {'patient': f('MRS. OTHER')}));
      final name = o.fields.firstWhere((x) => x.key == 'doc.patientName');
      expect(name.agreement, FieldAgreement.conflict);
      expect(name.action, ReconcileAction.needsUser);
      expect(o.reconciled.patientName.value, 'MRS. SYNTHIA');
      expect(o.reconciled.patientName.alternative, 'MRS. OTHER');
      expect(o.reconciled.patientName.isUncertain, isTrue);
    });

    test('no value the phone read is ever replaced or emptied, whatever cloud AI says', () {
      final o = _run(_reply(extra: {
        'patient': f('X'),
        'hospital': f('Y'),
        'discharge': {
          'ward': f('Z'),
          'brief_history': f('Different text'),
          'items': [
            {'kind': 'diagnosis', 'text': 'Other', 'evidence': 'Other', 'status': 'FOUND'},
          ],
        },
      }));
      final before = flattenRecord(o.phone), after = flattenRecord(o.reconciled);
      for (final e in before.entries) {
        if (e.value.present) expect(after[e.key]?.value, e.value.value, reason: e.key);
      }
    });

    test('neither reader: not extracted', () {
      final o = _run(_reply());
      expect(o.fields.firstWhere((x) => x.key == 'discharge.hospitalCourse').agreement, FieldAgreement.notExtracted);
    });
  });

  group('discoveries', () {
    test('a label the app has never heard of is added with its label and section, without a manual step', () {
      final o = _run(_reply(discovered: [
        _discovered('Review Notes', 'xyz 88 units', section: 'Dates', page: 1, evidence: 'Review Notes xyz 88 units'),
      ]));
      final row = o.reconciled.otherDetails.firstWhere((x) => x.value.label == 'Review Notes');
      expect((row.value.value, row.value.section, row.value.page), ('xyz 88 units', 'Dates', 1));
      expect(row.suggested, isFalse);
      expect(row.isUncertain, isFalse);
      expect(_field(o, 'Review Notes').agreement, FieldAgreement.geminiOnly);
      expect(_field(o, 'Review Notes').action, ReconcileAction.autoAdded);
      expect(_field(o, 'Review Notes').evidence, 'Review Notes xyz 88 units');
    });

    test('not in the phone text, unclear, or no quote: waits for the user', () {
      for (final d in [
        _discovered('Allergy', 'Penicillin'),
        _discovered('Review Notes', 'xyz 88 units', status: 'UNCERTAIN'),
        _discovered('Review Notes', 'xyz 88 units', evidence: ''),
      ]) {
        final o = _run(_reply(discovered: [d]));
        final row = o.reconciled.otherDetails.firstWhere((x) => x.value.label == d['label']);
        expect(row.suggested, isTrue, reason: '$d');
        expect(row.isUncertain, isTrue, reason: '$d');
        expect(_field(o, '${d['label']}').action, ReconcileAction.needsUser);
      }
    });

    test('a number the phone text does not hold is never added without asking', () {
      final o = _run(_reply(discovered: [_discovered('Blood Group', 'B+'), _discovered('Weight', '72 kg')]));
      expect(o.reconciled.otherDetails.firstWhere((x) => x.value.label == 'Weight').suggested, isTrue);
    });

    test('an unlabelled note and a heading are kept, labelled by the app', () {
      final o = _run(_reply(discovered: [
        _discovered(null, 'Known case of asthma', category: 'unlabelled', section: 'Remarks'),
        _discovered(null, 'DEPARTMENT OF NEUROLOGY', category: 'heading'),
      ]));
      final labels = [for (final x in o.reconciled.otherDetails) x.value.label];
      expect(labels, contains('Remarks'));
      expect(labels, contains('Page heading'));
    });

    test('identifiers and contact details never become details; the raw reply still holds them', () {
      final reply = _reply(discovered: [
        _discovered('UHID', 'SYN123'),
        _discovered('Phone', '9876543210'),
        _discovered('Email', 'a@example.com'),
      ]);
      final o = _run(reply);
      expect(o.reconciled.otherDetails.map((x) => x.value.label), isNot(contains('UHID')));
      expect(o.reconciled.otherDetails.map((x) => x.value.label), isNot(contains('Phone')));
      expect(o.reading.excluded.length, 3);
      expect((o.reading.raw['discovered_fields']! as List).length, 3);
    });

    test('duplicate: shown once with every page; repeated: every printing stays', () {
      final cleaned = IndependentReplyCleaner.clean(_reply(discovered: [
        _discovered('Blood Group', 'B+', page: 1),
        _discovered('Blood Group', 'B+', page: 3),
        _discovered('Hb', '10', date: '2021-02-03'),
        _discovered('Hb', '10', date: '2021-02-05'),
        _discovered('Hb', '12', date: '2021-02-05'),
      ]));
      final group = cleaned.discoveries.where((d) => d.label == 'Blood Group').toList();
      expect(group.single.occurrence, DiscoveryOccurrence.duplicate);
      expect(group.single.pages, [1, 3]);
      final hb = cleaned.discoveries.where((d) => d.label == 'Hb').toList();
      expect(hb.length, 3);
      expect(hb.every((d) => d.occurrence == DiscoveryOccurrence.repeated), isTrue);
    });

    test('a phone label read differently is a conflict, not a second row', () {
      final o = _run(_reply(discovered: [_discovered('Blood Group', 'O+')]));
      final rows = o.reconciled.otherDetails.where((x) => x.value.label == 'Blood Group').toList();
      expect(rows.single.value.value, 'B+');
      expect(rows.single.alternatives['value'], 'O+');
      expect(_field(o, 'Blood Group').agreement, FieldAgreement.conflict);
    });
  });

  group('cleaning', () {
    test('raw stays; cleaned keeps the original beside it; every change is logged', () {
      final reply = _reply(extra: {
        'discharge': {
          'examination': f('ON EXAMINATION:\nO/E: Afebrile ,  alert', evidence: 'ON EXAMINATION:'),
          'items': [
            {
              'kind': 'procedure',
              'text': 'Scope was done on 03.02.2021 which revealed Mild gastritis',
              'detail': null,
              'date': '2021-02-03',
              'evidence': 'x',
              'status': 'FOUND',
            },
          ],
        },
      });
      final c = IndependentReplyCleaner.clean(reply);
      final d = c.cleaned['discharge']! as Map;
      expect((d['examination'] as Map)['value'], 'O/E: Afebrile, alert');
      expect((d['examination'] as Map)['original_value'], 'ON EXAMINATION:\nO/E: Afebrile ,  alert');
      final proc = (d['items'] as List).single as Map;
      expect((proc['text'], proc['detail']), ('Scope', 'Mild gastritis'));
      expect(((c.raw['discharge']! as Map)['examination'] as Map)['value'], startsWith('ON EXAMINATION'));
      expect(c.log.map((e) => e.step), containsAll(['formatting', 'section_heading', 'procedure_sentence']));
    });

    test('a letter is never corrected', () {
      final c = IndependentReplyCleaner.clean(_reply(extra: {
        'discharge': {'examination': f('0/E: Grade ll')},
      }));
      expect(((c.cleaned['discharge']! as Map)['examination'] as Map)['value'], '0/E: Grade ll');
    });

    Map<String, Object?> lab(String name, String v, {String? date}) => {
          'test_name': name,
          'value': v,
          'unit': 'mg/dL',
          'reference_range': '0.5-1',
          'method': 'Jaffe',
          'result_date': date,
          'evidence': name,
          'status': 'FOUND',
        };

    test('the same result printed again goes; the same value on another date stays; raw keeps all', () {
      final c = IndependentReplyCleaner.clean(_reply(extra: {
        'lab_results': [
          lab('CREATININE', '0.66'),
          lab('CREATININE', '0.66'),
          lab('UREA', '18', date: '2021-02-03'),
          lab('UREA', '18', date: '2021-02-05'),
          lab('SODIUM', '140'),
          lab('SODIUM', '135'),
        ],
      }));
      final rows = c.cleaned['lab_results']! as List;
      expect(rows.length, 5);
      expect((c.raw['lab_results']! as List).length, 6);
      expect(c.removedRows.length, 1);
    });

    test('an investigation on another date stays; an exact repeat goes', () {
      Map<String, Object?> echo(String date) =>
          {'kind': 'echo', 'text': 'ECHO', 'detail': 'Normal', 'date': date, 'evidence': 'ECHO', 'status': 'FOUND'};
      final c = IndependentReplyCleaner.clean(_reply(extra: {
        'discharge': {
          'items': [echo('2021-02-03'), echo('2021-02-05'), echo('2021-02-05')],
        },
      }));
      expect(((c.cleaned['discharge']! as Map)['items'] as List).length, 2);
    });
  });

  group('batches', () {
    test('pages go six at a time', () {
      expect(inBatches(List.generate(13, (i) => i)).map((b) => b.length), [6, 6, 1]);
    });

    test('merging keeps every row, the first printed field, and whole-document page numbers', () {
      final merged = IndependentReplyMerger.merge([
        {
          'patient': f('A'),
          'lab_results': [{'test_name': 'X'}],
          'discovered_fields': [_discovered('L', 'v', page: 2)],
        },
        {
          'patient': f('B'),
          'lab_results': [{'test_name': 'Y'}],
          'discovered_fields': [_discovered('L', 'v', page: 1)],
        },
      ], [1, 7]);
      expect((merged['patient']! as Map)['value'], 'A');
      expect((merged['lab_results']! as List).length, 2);
      expect([for (final d in merged['discovered_fields']! as List) (d as Map)['page']], [2, 7]);
    });
  });

  group('completeness audit', () {
    test('lists printed lines no field holds', () {
      final a = CompletenessAudit.audit({
        'pages': [
          {'page': 1, 'lines': ['NAME: MRS. SYNTHIA', 'Something nobody read here', '']},
        ],
      }, ['NAME', 'MRS. SYNTHIA']);
      expect(a['lines_total'], 2);
      expect(a['lines_captured'], 1);
      expect((a['lines_not_captured']! as List).single, {'page': 1, 'line': 'Something nobody read here'});
    });
  });

  group('page redaction', () {
    const value = OcrWord('SYN123', left: 40, top: 0, right: 60, bottom: 10);
    OcrLine line(String text, {List<OcrWord> words = const []}) =>
        OcrLine(text, left: 0, top: 0, right: 100, bottom: 10, words: words);

    test('only the identifier word is covered when words are known, so the other column stays', () {
      final boxes = identifierMaskBoxes([
        LayoutRow('x', lines: [
          line('UHID: SYN123 DEPT: NEUROLOGY', words: const [
            OcrWord('UHID:', left: 0, top: 0, right: 30, bottom: 10),
            value,
            OcrWord('DEPT:', left: 65, top: 0, right: 80, bottom: 10),
            OcrWord('NEUROLOGY', left: 82, top: 0, right: 100, bottom: 10),
          ]),
        ]),
      ]);
      expect(boxes, [
        [40.0, 0.0, 60.0, 10.0],
      ]);
    });

    test('a date is never blacked out, in any format, with or without word boxes', () {
      for (final d in ['DOA: 20-06-2024', 'CAG: 20.06.2024', 'DOD: 20/06/2024', 'Date 20 06 2024', 'Date 20-06-2024 10:30', '2024-06-20', '27/Nov/2025 06:45AM', 'Collected : 27-11-2025 06:45']) {
        expect(identifierMaskBoxes([LayoutRow('x', lines: [line(d)])]), isEmpty, reason: d);
      }
    });

    test('a date beside an identifier on one line stays uncovered without word boxes', () {
      final boxes = identifierMaskBoxes([
        LayoutRow('x', lines: [line('DOD: 20.06.2024 UHID: SYN123')]),
      ]);
      expect(boxes.length, 1);
      expect(boxes.single[0], greaterThan(50), reason: 'the date is in the left half of this line');
    });

    test('a discovered date in any format is kept as a discovery', () {
      for (final d in ['20-06-2024', '20.06.2024', '20 06 2024']) {
        final c = IndependentReplyCleaner.clean(_reply(discovered: [_discovered('Echo Date', d)]));
        expect(c.discoveries.map((x) => x.value), [d]);
        expect(c.excluded, isEmpty, reason: d);
      }
    });

    test('without words the identifier goes; a lone label takes the next line; phones are covered', () {
      final boxes = identifierMaskBoxes([
        LayoutRow('x', lines: [
          line('UHID: SYN123'),
          line('MR No'),
          line('SYN456'),
          line('Phone 98765 43210'),
          line('Haemoglobin 13.2 g/dL'),
        ]),
      ]);
      expect(boxes.length, 4);
    });
  });

  test('accepting everything takes conflicts and discoveries; pending suggestions are not values', () {
    final o = _run(_reply(extra: {'patient': f('MRS. OTHER')}, discovered: [_discovered('Allergy', 'Penicillin')]));
    final shown = withoutPendingSuggestions(o.reconciled);
    expect(shown.otherDetails.map((x) => x.value.label), isNot(contains('Allergy')));
    final all = withoutPendingSuggestions(acceptAllSuggestions(o.reconciled));
    expect(all.otherDetails.map((x) => x.value.label), contains('Allergy'));
    expect(all.patientName.value, 'MRS. OTHER');
  });

  test('a section is stored on the detail', () {
    expect(const OtherDetail(label: 'a', value: 'b', section: 'c').section, 'c');
  });
}

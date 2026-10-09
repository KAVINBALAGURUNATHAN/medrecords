import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/processing/application/cloud_consent_preference.dart';
import 'package:medrecords/features/processing/domain/evidence_box.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/medicine_cross_check.dart';

import '../../helpers/memory_secret_store.dart';

void main() {
  group('EvidenceBox.tryParse', () {
    test('accepts a sane box on a page that was sent', () {
      final b = EvidenceBox.tryParse({'page': 2, 'box': [100, 200, 400, 260]}, pageCount: 2)!;
      expect(b.page, 2);
      expect((b.x0, b.y0, b.x1, b.y1), (100, 200, 400, 260));
      final f = b.fractions(pad: 0);
      expect((f.left, f.top, f.right, f.bottom), (0.1, 0.2, 0.4, 0.26));
    });

    test('rejects boxes outside the page, inverted, tiny, huge or malformed', () {
      for (final raw in <Object?>[
        null,
        'top left',
        {'page': 3, 'box': [100, 200, 400, 260]},
        {'page': 0, 'box': [100, 200, 400, 260]},
        {'page': '1', 'box': [100, 200, 400, 260]},
        {'page': 1, 'box': [100, 200, 400]},
        {'page': 1, 'box': [400, 200, 100, 260]},
        {'page': 1, 'box': [100, 260, 400, 200]},
        {'page': 1, 'box': [-1, 200, 400, 260]},
        {'page': 1, 'box': [100, 200, 1001, 260]},
        {'page': 1, 'box': [100, 200, 102, 260]},
        {'page': 1, 'box': [0, 0, 1000, 1000]},
        {'page': 1, 'box': ['1', 200, 400, 260]},
      ]) {
        expect(EvidenceBox.tryParse(raw, pageCount: 2), isNull, reason: '$raw');
      }
      expect(EvidenceBox.tryParse({'page': 1, 'box': [100, 200, 400, 260]}, pageCount: 0), isNull);
    });

    test('EvidenceIndex keeps only valid boxes, by field and by medicine name', () {
      final index = EvidenceIndex.fromReply({
        'doctor': {'status': 'UNCERTAIN', 'value': 'Dr X', 'evidence_box': {'page': 1, 'box': [10, 10, 300, 60]}},
        'hospital': {'status': 'UNCERTAIN', 'value': 'Y', 'evidence_box': {'page': 1, 'box': [0, 0, 1000, 1000]}},
        'patient': {'status': 'UNCERTAIN', 'value': 'Z'},
        'medicines': [
          {'name': 'Tab. Dolo 650', 'evidence_box': {'page': 1, 'box': [50, 400, 600, 440]}},
          {'name': 'Pan 40', 'evidence_box': {'page': 4, 'box': [50, 400, 600, 440]}},
        ],
      }, pageCount: 1);
      expect(index.fields.keys, ['doctor']);
      expect(index.medicine('tab dolo 650')?.page, 1);
      expect(index.medicine('Pan 40'), isNull, reason: 'page 4 was not sent');
      expect(EvidenceIndex.fromReply({'doctor': {'evidence_box': {'page': 1, 'box': [1, 1, 300, 60]}}}, pageCount: 0).isEmpty, isTrue);
    });
  });

  group('MedicineCrossCheck', () {
    const unsure = 'Read from the photo by cloud AI. Check it against the original.';
    ExtractedItem<Medicine> med(String name, int? page, {String? freq, String? reason = unsure, String? duration}) =>
        ExtractedItem(Medicine(name: name, frequency: freq, duration: duration, page: page), uncertainReason: reason);

    test('same medicine, same dose on two pages: one row, "Also written on page N", still uncertain', () {
      final out = MedicineCrossCheck.apply([
        med('Mucolite SR', 1, freq: '1-0-1'),
        med('Pan 40', 1, freq: 'OD'),
        med('Mucolile SR', 2, freq: '1 - 0 - 1', duration: 'x 5d'),
      ]);
      expect(out, hasLength(2));
      expect(out[0].value.name, 'Mucolite SR');
      expect(out[0].value.duration, 'x 5d', reason: 'a gap is filled from the other place');
      expect(out[0].isUncertain, isTrue, reason: 'still needs confirmation');
      expect(out[0].uncertainReason, contains('Also written on page 2.'));
      expect(out[0].uncertainReason, startsWith(unsure));
      expect(out[1].uncertainReason, unsure);
    });

    test('different dose: both rows kept and both flagged', () {
      final out = MedicineCrossCheck.apply([med('Dolo 650', 1, freq: '1-0-1'), med('Dolo 650', 2, freq: '1-1-1')]);
      expect(out, hasLength(2));
      expect(out[0].uncertainReason, contains('Also written on page 2 with a different dose'));
      expect(out[1].uncertainReason, contains('Also written on page 1 with a different dose'));
    });

    test('same page, unknown page, different strength or different medicine: unchanged', () {
      final items = [
        med('Dolo 650', 1, freq: '1-0-1'),
        med('Dolo 650', 1, freq: '1-0-1'),
        med('Dolo 650', null, freq: '1-0-1'),
        med('Dolo 500', 2, freq: '1-0-1'),
        med('Telma 40', 2),
      ];
      final out = MedicineCrossCheck.apply(items);
      expect(out, hasLength(items.length));
      for (final o in out) {
        expect(o.uncertainReason, unsure);
      }
    });

    test('a FOUND row is not made uncertain by a consistent repeat', () {
      final out = MedicineCrossCheck.apply([med('Telma 40', 1, freq: 'OD', reason: null), med('Telma 40', 2, freq: 'od', reason: null)]);
      expect(out, hasLength(1));
      expect(out.single.isUncertain, isFalse);
    });
  });

  group('CloudConsentPreference', () {
    test('defaults to always ask; "don\'t ask again" is remembered on this phone', () async {
      final store = MemorySecretStore();
      final p = CloudConsentPreference(store);
      expect(await p.load(), isTrue);
      await p.setAskEveryTime(false);
      final again = CloudConsentPreference(store);
      expect(await again.load(), isFalse);
      await again.setAskEveryTime(true);
      expect(await CloudConsentPreference(store).load(), isTrue);
      expect(await CloudConsentPreference.memory().load(), isTrue);
    });
  });
}

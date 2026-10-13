import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/translate/application/document_translation.dart';
import 'package:medrecords/features/translate/domain/translation_guard.dart';

import '../../helpers/fake_translator.dart';

List<String> _tokens(String text, {List<String> names = const []}) =>
    protectText(text, extraNames: names).tokens;

void main() {
  group('protectText', () {
    test('numbers, units, dose patterns, durations, dates and times', () {
      expect(_tokens('Tab 500 mg 1-0-1 for 5 days'), ['500 mg', '1-0-1', '5 days']);
      expect(_tokens('½-0-½ after food x 5d'), ['½-0-½', 'x 5d']);
      expect(_tokens('Hb 13.1 g/dL, BP 130/80 mmHg'), ['13.1 g/dL', '130/80 mmHg']);
      expect(_tokens('Review on 12/03/2026 or 5th March 2026 at 9:30 AM'), ['12/03/2026', '5th March 2026', '9:30 AM']);
      expect(_tokens('Insulin 10 IU at night, 2 weeks'), ['10 IU', '2 weeks']);
      expect(_tokens('Apply 5% cream twice'), ['5%']);
      expect(_tokens('dose in mg not ml'), ['mg', 'ml']);
    });

    test('names kept as written, whole words, any case', () {
      final p = protectText(
        'Continue DOLO 650 and atorvastatin. Seen by Dr. R. Kumar at City Hospital.',
        extraNames: ['Dolo 650', 'Atorvastatin', 'Dr. R. Kumar', 'City Hospital'],
      );
      expect(p.tokens, ['DOLO 650', 'atorvastatin', 'Dr. R. Kumar', 'City Hospital']);
      expect(p.masked, 'Continue [1] and [2]. Seen by [3] at [4].');
    });

    test('round trip: protect, translate, restore', () {
      final p = protectText('Tab Pan 40 mg 1-0-0 before food x 10 days', extraNames: ['Pan']);
      final translated = p.masked.replaceAll(RegExp('[A-Za-z]+'), 'தமிழ்');
      final restored = restoreText(translated, p)!;
      for (final t in ['Pan', '40 mg', '1-0-0', 'x 10 days']) {
        expect(restored, contains(t));
      }
      expect(restored, isNot(contains('[')));
    });
  });

  group('restoreText rejects', () {
    final p = protectText('Tab Metformin 500 mg 1-0-1 for 30 days', extraNames: ['Metformin']);
    final good = p.masked.replaceAll(RegExp('[A-Za-z]+'), 'த');

    test('a missing placeholder', () => expect(restoreText(good.replaceFirst('[2]', ''), p), isNull));
    test('a repeated placeholder', () => expect(restoreText('$good [3]', p), isNull));
    test('an unknown placeholder', () => expect(restoreText('$good [9]', p), isNull));
    test('a number added or altered', () {
      expect(restoreText('$good 2', p), isNull);
      expect(restoreText(good.replaceFirst('[2]', '600 mg'), p), isNull);
      expect(restoreText('$good ௫', p), isNull, reason: 'Tamil digit');
    });
    test('an altered dose pattern', () => expect(restoreText(good.replaceFirst('[3]', '1-1-1'), p), isNull));
    test('a translated medicine name', () => expect(restoreText(good.replaceFirst('[1]', 'மெட்ஃபார்மின்'), p), isNull));
    test('accepts the faithful one', () => expect(restoreText(good, p), isNotNull));
  });

  group('DocumentTranslation', () {
    final doc = MedicalDocument(
      id: 1,
      type: DocumentType.prescription,
      title: 'Prescription',
      doctor: 'Dr. Synthetic Test',
      hospital: 'Sample Clinic',
      medicines: const [Medicine(name: 'Zyxomab 20 mg tablet')],
      labResults: const [LabResult(testName: 'Haemoglobin')],
      fileRef: 'x',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 10, 1),
    );

    test('keeps medicine, doctor and hospital names; never downloads by itself', () async {
      final fake = FakeTextTranslator(downloaded: true);
      final t = DocumentTranslation(translator: fake, medicineNames: const ['Dolo 650']);
      final r = await t.translate('Zyxomab and Dolo 650 after food. Ask Dr. Synthetic Test at Sample Clinic.', document: doc);
      expect(r, isA<Translated>());
      final text = (r as Translated).text;
      for (final kept in ['Zyxomab', 'Dolo 650', 'Dr. Synthetic Test', 'Sample Clinic']) {
        expect(text, contains(kept));
      }
      expect(fake.requests.single, isNot(contains('Zyxomab')));
      expect(fake.downloads, 0);
    });

    test('a tampered translation is reported unsafe', () async {
      final fake = FakeTextTranslator(downloaded: true, tamper: (s) => s.replaceFirst('[1]', '[1] 2'));
      final t = DocumentTranslation(translator: fake);
      expect(await t.translate('Take 1 tablet'), isA<TranslationUnsafe>());
    });

    test('model missing: fails, nothing downloaded', () async {
      final fake = FakeTextTranslator();
      final t = DocumentTranslation(translator: fake);
      expect(await t.translate('fever'), isA<TranslationFailed>());
      expect(fake.downloads, 0);
      expect(t.modelState, TamilModelState.notDownloaded);
    });

    test('cached in memory; delete clears the cache', () async {
      final fake = FakeTextTranslator(downloaded: true);
      final t = DocumentTranslation(translator: fake);
      await t.translate('Mild fever');
      await t.translate('Mild fever');
      expect(fake.requests, hasLength(1));
      expect(await t.deleteModel(), isTrue);
      expect(fake.deletes, 1);
      expect(t.modelState, TamilModelState.notDownloaded);
      fake.downloaded = true;
      await t.translate('Mild fever');
      expect(fake.requests, hasLength(2));
    });

    test('translates line by line', () async {
      final fake = FakeTextTranslator(downloaded: true);
      final t = DocumentTranslation(translator: fake);
      final r = await t.translate('Line one\n\nLine two') as Translated;
      expect(fake.requests, ['Line one', 'Line two']);
      expect(r.text, 'தமிழ் தமிழ்\n\nதமிழ் தமிழ்');
    });
  });
}

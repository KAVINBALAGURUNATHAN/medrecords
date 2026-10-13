import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/translate/domain/medical_glossary.dart';

void main() {
  final glossary = MedicalGlossary.fromJson(File(MedicalGlossary.assetPath).readAsStringSync());

  group('bundled glossary', () {
    test('has 300-500 entries, each with a Tamil name and a meaning', () {
      expect(glossary.entries.length, inInclusiveRange(300, 500));
      for (final e in glossary.entries) {
        expect(e.tamil.trim(), isNotEmpty, reason: e.key);
        expect(e.meaning.trim(), isNotEmpty, reason: e.key);
        expect(RegExp('[஀-௿]').hasMatch(e.tamil), isTrue, reason: '${e.key}: Tamil script');
      }
    });

    test('no name matches two entries', () {
      expect(glossary.ambiguousKeys, isEmpty);
    });

    test('meanings give no advice or interpretation', () {
      // Words for "should take", "dangerous", "normal is", "consult".
      const banned = ['வேண்டும் என்று டாக்டர்', 'ஆபத்து', 'சாப்பிடுங்கள்', 'நிறுத்துங்கள்'];
      for (final e in glossary.entries) {
        for (final b in banned) {
          expect(e.meaning.contains(b), isFalse, reason: '${e.key}: $b');
        }
      }
    });
  });

  group('lookup', () {
    test('aliases, case and punctuation', () {
      for (final name in ['HB', 'Hb%', 'Haemoglobin', 'Hemoglobin', 'HAEMOGLOBIN, SERUM', 'hemoglobin.', ' Hb ']) {
        expect(glossary.lookup(name)?.key, 'Haemoglobin', reason: name);
      }
      expect(glossary.lookup('S.G.P.T')?.key, 'SGPT');
      expect(glossary.lookup('sgpt (alt)')?.key, 'SGPT');
      expect(glossary.lookup('Haemoglobin (Hb)')?.tamil, 'ஹீமோகுளோபின்');
    });

    test('specimen suffixes and printed long names', () {
      expect(glossary.lookup('CREATININE, SERUM')?.key, 'Creatinine');
      expect(glossary.lookup('Creatinine - Serum')?.key, 'Creatinine');
      expect(glossary.lookup('UREA. , SERUM')?.key, 'Urea');
      expect(glossary.lookup('.eGFR - ESTIMATED GLOMERULAR FILTRATION RATE')?.key, 'eGFR');
      expect(glossary.lookup('Glucose (Plasma)')?.key, 'Glucose');
    });

    test('a urine test is looked up as a urine test', () {
      expect(glossary.lookup('Glucose, Urine')?.key, 'Urine Sugar');
      expect(glossary.lookup('Urine Glucose')?.key, 'Urine Sugar');
      expect(glossary.lookup('Protein, Urine')?.key, 'Urine Protein');
      expect(glossary.lookup('Creatinine, Urine')?.key, 'Urine Creatinine');
    });

    test('unknown names give null', () {
      expect(glossary.lookup('Zzyzx factor'), isNull);
      expect(glossary.lookup(''), isNull);
      expect(glossary.lookup('...'), isNull);
    });

    test('a name shared by two entries is dropped, not guessed', () {
      final g = MedicalGlossary(const [
        GlossaryEntry(key: 'Total Count', aliases: ['TC'], tamil: 'அ', meaning: 'x', kind: GlossaryKind.test),
        GlossaryEntry(key: 'Total Cholesterol', aliases: ['TC'], tamil: 'ஆ', meaning: 'y', kind: GlossaryKind.test),
      ]);
      expect(g.lookup('TC'), isNull);
      expect(g.lookup('Total Count')?.tamil, 'அ');
      expect(g.ambiguousKeys, {'tc'});
    });
  });

  group('findTerms', () {
    test('finds clinical words in free text, longest phrase first, once each', () {
      final hits = glossary.findTerms('Fever with cough. Known diabetes, HTN. Tab after food; fever settled.');
      expect([for (final h in hits) h.entry.key], ['Fever', 'Cough', 'Diabetes', 'Hypertension', 'Tablet', 'After Food']);
      expect(hits.first.text, 'Fever');
    });

    test('test names and ambiguous short abbreviations are not picked from free text', () {
      final keys = [for (final h in glossary.findTerms('Hb low. Eye drops OD. Nil. Iron.')) h.entry.key];
      expect(keys, ['Drops']);
    });
  });
}

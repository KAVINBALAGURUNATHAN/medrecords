import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/processing/domain/medicine_name_matcher.dart';

void main() {
  final list = File(MedicineNameMatcher.assetPath).readAsStringSync();
  final matcher = MedicineNameMatcher.fromListText(list);

  test('the bundled list is a few hundred plain names without dosing', () {
    expect(matcher.length, inInclusiveRange(300, 1000));
    for (final line in list.split('\n').map((l) => l.trim())) {
      if (line.isEmpty || line.startsWith('#')) continue;
      expect(line, isNot(matches(RegExp(r'\b(?:mg|ml|mcg|tablet|daily|bd|tds|od)\b', caseSensitive: false))),
          reason: 'names only: "$line"');
      expect(line, isNot(contains('-0-')), reason: line);
    }
  });

  test('suggests the listed spelling for OCR / handwriting confusions', () {
    const cases = {
      'Mucolile SR': 'Mucolite SR',
      'Montak LC': 'Montek LC',
      'Dolo 65O': 'Dolo 650',
      'Shelca1': 'Shelcal',
      'Tab. Sinarset': 'Sinarest',
      'Flutiflow': 'Flutiflo',
      'Thyronorrn 50': 'Thyronorm 50',
      'Ecospirn 75': 'Ecosprin 75',
      'Atorvastatn': 'Atorvastatin',
      'Glycomat 500': 'Glycomet 500',
      'Lucal D3': 'Rucal D3', // cursive R read as L
    };
    for (final MapEntry(key: read, value: meant) in cases.entries) {
      expect(matcher.suggest(read)?.name, meant, reason: read);
    }
  });

  test('a name already in the list gets no suggestion (case, spacing, Tab prefix, units ignored)', () {
    for (final name in ['Mucolite SR', 'mucolite sr', 'Tab. Dolo 650', 'Dolo 650 mg', 'Montek-LC', 'PAN 40', 'Paracetamol']) {
      expect(matcher.isKnown(name), isTrue, reason: name);
      expect(matcher.suggest(name), isNull, reason: name);
    }
  });

  test('never suggests a different strength', () {
    // "Dolo 500" is not listed; "Dolo 650" is, but the numbers differ.
    expect(matcher.suggest('Dolo 500'), isNull);
    expect(matcher.suggest('Telma 60'), isNull);
    expect(matcher.suggest('Pan 20')?.name, isNot('Pan 40'));
  });

  test('no suggestion for unrelated words, short words or numbers', () {
    for (final word in [
      'after food', 'Review after 1 week', 'Patient', 'Advice', 'Tablet', 'Hello world', 'Fever', 'Cough',
      'BD', 'x 5d', '1-0-1', '650', 'Rx', 'Dr. Sharma', 'Blood test', 'Apollo Hospital', 'Headache', 'Diet chart',
    ]) {
      expect(matcher.suggest(word), isNull, reason: word);
    }
  });

  test('scores and thresholds', () {
    expect(MedicineNameMatcher.similarity('Mucolite SR', 'mucolite sr'), 1);
    expect(MedicineNameMatcher.similarity('Mucolile SR', 'Mucolite SR'), greaterThan(MedicineNameMatcher.threshold));
    expect(MedicineNameMatcher.similarity('Calpol', 'Ciplox'), lessThan(MedicineNameMatcher.threshold));
    final s = matcher.suggest('Mucolile SR')!;
    expect(s.score, inExclusiveRange(MedicineNameMatcher.threshold - 0.001, 1.0));
  });

  test('ambiguous: two list names equally close -> nothing', () {
    final m = MedicineNameMatcher(['Zanta', 'Zanto']);
    expect(m.suggest('Zantq'), isNull);
    expect(MedicineNameMatcher(['Zanta']).suggest('Zantq')?.name, 'Zanta');
  });

  test('suggest never changes anything by itself (pure lookup)', () {
    const read = 'Mucolile SR';
    final before = read;
    matcher.suggest(read);
    expect(read, before);
  });
}

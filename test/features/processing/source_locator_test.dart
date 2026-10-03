import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/processing/domain/source_locator.dart';

// Synthetic data only.
const _text = 'Testville Clinic\nRef Doctor : Dr.TEST\nTab Metformin 500mg 1-0-1\nHaemoglobin 13.1 g/dL 12.0 - 15.0\n'
    'Review after 1 week';

void main() {
  final locator = SourceLocator(_text);

  test('finds the line and the exact span', () {
    final m = locator.find('Haemoglobin').single;
    expect(m.lineNumber, 4);
    expect(m.line.substring(m.start, m.end), 'Haemoglobin');
  });

  test('tolerates case, spacing and punctuation only', () {
    expect(locator.find('metformin 500 mg').single.lineNumber, 3);
    expect(locator.find('Dr. TEST').single.lineNumber, 2);
    expect(locator.find('testville clinic').single.lineNumber, 1);
  });

  test('numbers match whole: 50 is not found inside 500', () {
    expect(locator.find('Metformin 50'), isEmpty);
    expect(locator.find('13.1').single.lineNumber, 4);
    expect(locator.find('3.1'), isEmpty);
  });

  test('a value not in the text gives no match', () {
    expect(locator.find('Apollo Hospital'), isEmpty);
    expect(locator.find(''), isEmpty);
  });
}

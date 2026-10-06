import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/follow_up.dart';
import 'package:medrecords/features/processing/domain/llm_medical_extractor.dart';
import 'package:medrecords/features/processing/domain/structured_llm_medical_extractor.dart';

// The optional follow_up_kind: its evidence is used as the written
// follow-up only when it is in the document. Synthetic data only.
const _text = 'Sampletown Clinic\nDr. Test Kumar\nDate: 15/09/2026\nRx\nTab Testamol 500 mg BD x 3 days\n'
    'No follow-up required';

Map<String, Object?> _f(String? v, [String? ev]) =>
    v == null ? {'status': 'MISSING', 'value': null, 'evidence': null} : {'status': 'FOUND', 'value': v, 'evidence': ev ?? v};

Map<String, Object?> _reply({Map<String, Object?>? kind, Map<String, Object?>? interval}) => {
      'document_type': {'status': 'FOUND', 'value': 'prescription'},
      'document_date': _f('2026-09-15', 'Date: 15/09/2026'),
      'follow_up_date': _f(null),
      'follow_up_interval': interval ?? _f(null),
      'follow_up_kind': ?kind,
      'medicines': <Object>[],
      'lab_results': <Object>[],
      'imaging': null,
    };

String? _followUp(Map<String, Object?> reply) => LlmMedicalExtractor.ground(
      StructuredLlmMedicalExtractor.toGroundingShape(reply),
      _text,
    ).record.followUpInstructions.value;

void main() {
  test('prompt and schema ask for the optional follow_up_kind', () {
    expect(StructuredLlmMedicalExtractor.systemPrompt, contains('follow_up_kind'));
    expect(StructuredLlmMedicalExtractor.schemaDescription, contains('"follow_up_kind": F'));
  });

  test('grounded kind evidence becomes the written follow-up', () {
    final text = _followUp(_reply(kind: _f('none', 'No follow-up required')));
    expect(text, 'No follow-up required');
    expect(classifyFollowUp(instructions: text).kind, FollowUpKind.none);
  });

  test('kind evidence not written in the document is rejected', () {
    expect(_followUp(_reply(kind: _f('conditional', 'Return if symptoms worsen'))), isNull);
  });

  test('replies without follow_up_kind still work (schema_version 1)', () {
    expect(_followUp(_reply()), isNull);
  });

  test('the interval text wins over the kind; it is never turned into a date', () {
    const text = '$_text\nReview after 4 weeks';
    final r = LlmMedicalExtractor.ground(
      StructuredLlmMedicalExtractor.toGroundingShape(
        _reply(interval: _f('Review after 4 weeks'), kind: _f('interval', 'Review after 4 weeks')),
      ),
      text,
    ).record;
    expect(r.followUpInstructions.value, 'Review after 4 weeks');
    expect(r.followUpDate.isMissing, isTrue);
  });
}

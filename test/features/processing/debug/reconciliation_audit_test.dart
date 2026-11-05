import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/processing/domain/debug/field_provenance.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';

/// The reconciliation audit (developer debugger): every decision is
/// classified, and lost or overwritten values are reported. Synthetic.
void main() {
  const auditor = ReconciliationAuditor();
  const type = ExtractedField<DocumentType>.found(DocumentType.labReport);

  FieldProvenance of(List<FieldProvenance> l, String key) => l.firstWhere((p) => p.fieldKey == key);

  test('a rules value kept as it was is preserved, source rules', () {
    const rules = ExtractedRecord(type: type, hospital: ExtractedField.found('Synthetic Lab'));
    final p = of(auditor.audit(rules: rules, gemini: const ExtractedRecord(type: type), finalRecord: rules), 'doc.hospital');
    expect((p.change, p.selectedSource), (ProvenanceChange.preserved, ProvenanceSource.rules));
    expect(p.issues, isEmpty);
  });

  test('null overwriting a valid value is reported', () {
    const rules = ExtractedRecord(type: type, title: ExtractedField.found('LIPID PROFILE'));
    const fin = ExtractedRecord(type: type);
    final p = of(auditor.audit(rules: rules, gemini: const ExtractedRecord(type: type), finalRecord: fin), 'doc.title');
    expect(p.change, ProvenanceChange.removed);
    expect(p.issues, containsAll([AuditIssue.nullOverwrite, AuditIssue.unnecessaryRejection]));
  });

  test('an empty string overwriting a valid value is reported', () {
    const rules = ExtractedRecord(type: type, department: ExtractedField.found('BIOCHEMISTRY'));
    const fin = ExtractedRecord(type: type, department: ExtractedField.found('  '));
    final p = of(auditor.audit(rules: rules, finalRecord: fin), 'doc.department');
    expect(p.issues, contains(AuditIssue.emptyOverwrite));
  });

  test('Gemini replacing a rules value without keeping it is reported as a conflict and a removal', () {
    const rules = ExtractedRecord(type: type, department: ExtractedField.found('BIOCHEMISTRY'));
    const gemini = ExtractedRecord(type: type, department: ExtractedField.found('DEPARTMENT OF BIOCHEMISTRY'));
    const fin = ExtractedRecord(
      type: type,
      department: ExtractedField.uncertain('DEPARTMENT OF BIOCHEMISTRY', reason: 'differs'),
    );
    final p = of(auditor.audit(rules: rules, gemini: gemini, finalRecord: fin), 'doc.department');
    expect(p.change, ProvenanceChange.modified);
    expect(p.selectedSource, ProvenanceSource.gemini);
    expect(p.issues, containsAll([AuditIssue.conflict, AuditIssue.geminiRemovedRule]));
  });

  test('a conflict with both readings kept is a conflict, not a removal', () {
    const rules = ExtractedRecord(type: type, doctor: ExtractedField.found('Dr. A. Rao'));
    const gemini = ExtractedRecord(type: type, doctor: ExtractedField.found('Dr. B. Rao'));
    const fin = ExtractedRecord(
      type: type,
      doctor: ExtractedField.uncertain('Dr. A. Rao', reason: 'two readings', alternative: 'Dr. B. Rao'),
    );
    final p = of(auditor.audit(rules: rules, gemini: gemini, finalRecord: fin), 'doc.doctor');
    expect(p.issues, contains(AuditIssue.conflict));
    expect(p.issues, isNot(contains(AuditIssue.geminiRemovedRule)));
    expect(p.finalValue!.alternative, 'Dr. B. Rao');
  });

  test('a required field nobody read is missing', () {
    final l = auditor.audit(rules: const ExtractedRecord(type: type), finalRecord: const ExtractedRecord(type: type));
    expect(of(l, 'doc.date').issues, [AuditIssue.missingField]);
    expect(of(l, 'doc.date').change, ProvenanceChange.missing);
  });

  test('a Gemini value that is the rules value of another field is a wrong mapping', () {
    const rules = ExtractedRecord(type: type, department: ExtractedField.found('CARDIOLOGY'));
    const gemini = ExtractedRecord(type: type, diagnosis: ExtractedField.found('CARDIOLOGY'));
    final l = auditor.audit(rules: rules, gemini: gemini, finalRecord: rules);
    expect(of(l, 'doc.diagnosis').issues, contains(AuditIssue.wrongMapping));
  });

  test('both readers agree but the value is still uncertain: unnecessary rejection (confidence threshold)', () {
    const rules = ExtractedRecord(type: type, hospital: ExtractedField.found('Synthetic Lab'));
    const fin = ExtractedRecord(type: type, hospital: ExtractedField.uncertain('Synthetic Lab', reason: 'unverified'));
    final p = of(auditor.audit(rules: rules, gemini: rules, finalRecord: fin), 'doc.hospital');
    expect(p.issues, [AuditIssue.unnecessaryRejection]);
  });

  test('a final value that is neither reading is an unsupported normalisation', () {
    const rules = ExtractedRecord(type: type, patientAge: ExtractedField.found('70Y'));
    const fin = ExtractedRecord(type: type, patientAge: ExtractedField.found('70 years'));
    final p = of(auditor.audit(rules: rules, finalRecord: fin), 'doc.patientAge');
    expect(p.issues, contains(AuditIssue.unsupportedNormalisation));
    expect(p.selectedSource, ProvenanceSource.other);
  });

  test('the same lab row twice is a duplicate; lab parts are tracked one by one', () {
    const row = ExtractedItem(LabResult(testName: 'Creatinine', value: '1.1', unit: 'mg/dL'));
    const fin = ExtractedRecord(type: type, labResults: [row, row]);
    final l = auditor.audit(rules: const ExtractedRecord(type: type, labResults: [row]), finalRecord: fin);
    expect(of(l, 'lab:creatinine#1.value').issues, contains(AuditIssue.duplicate));
    expect(of(l, 'lab:creatinine#0.unit').change, ProvenanceChange.preserved);
    expect(of(l, 'lab:creatinine#1.value').change, ProvenanceChange.added);
  });

  test('native OCR confidence is carried; Gemini confidence is never invented', () {
    const rules = ExtractedRecord(type: type, hospital: ExtractedField.found('Synthetic Lab', confidence: 0.91));
    const gemini = ExtractedRecord(type: type, hospital: ExtractedField.found('Synthetic Lab'));
    final p = of(auditor.audit(rules: rules, gemini: gemini, finalRecord: rules), 'doc.hospital');
    expect((p.rule!.confidence, p.ruleConfidenceKind, p.gemini!.confidence), (0.91, 'native', null));
  });

  test('provenance JSON round-trips with its history', () {
    const rules = ExtractedRecord(type: type, hospital: ExtractedField.found('Synthetic Lab'));
    final p = of(auditor.audit(rules: rules, finalRecord: const ExtractedRecord(type: type)), 'doc.hospital');
    final back = FieldProvenance.fromJson(p.toJson());
    expect(back.change, p.change);
    expect(back.issues, p.issues);
    expect(back.history, p.history);
    expect(back.history.first, contains('Synthetic Lab'));
  });
}

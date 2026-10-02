import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_query.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';

MedicalDocument doc({
  DocumentType type = DocumentType.labReport,
  String title = 'Blood test',
  required DateTime date,
  String? doctor,
  String? hospital,
}) =>
    MedicalDocument(
      id: 1,
      type: type,
      title: title,
      documentDate: date,
      doctor: doctor,
      hospital: hospital,
      fileRef: 'x.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: date,
    );

void main() {
  final now = DateTime(2026, 10, 1, 15);

  test('text matches title, type, doctor and hospital, case-insensitively', () {
    final d = doc(date: now, doctor: 'Dr. Arun', hospital: 'Apollo Hospital');
    bool m(String t) => DocumentQuery(text: t).matches(d, now: now);

    expect(m('blood'), isTrue);
    expect(m('LAB report'), isTrue);
    expect(m('arun'), isTrue);
    expect(m('apollo blood'), isTrue, reason: 'every word may hit a different field');
    expect(m('apollo xray'), isFalse, reason: 'all words must match');
    expect(m('   '), isTrue);
  });

  test('missing doctor and hospital never match', () {
    final d = doc(date: now);
    expect(const DocumentQuery(text: 'null').matches(d, now: now), isFalse);
  });

  test('type filter', () {
    final d = doc(date: now, type: DocumentType.prescription);
    expect(const DocumentQuery(type: DocumentType.prescription).matches(d, now: now), isTrue);
    expect(const DocumentQuery(type: DocumentType.labReport).matches(d, now: now), isFalse);
  });

  test('date presets', () {
    bool m(DateFilter f, DateTime date) =>
        DocumentQuery(dateFilter: f).matches(doc(date: date), now: now);

    expect(m(DateFilter.thisMonth, DateTime(2026, 10, 1)), isTrue);
    expect(m(DateFilter.thisMonth, DateTime(2026, 9, 30)), isFalse);
    expect(m(DateFilter.last3Months, DateTime(2026, 7, 1)), isTrue);
    expect(m(DateFilter.last3Months, DateTime(2026, 6, 30)), isFalse);
    expect(m(DateFilter.thisYear, DateTime(2026, 1, 1)), isTrue);
    expect(m(DateFilter.thisYear, DateTime(2025, 12, 31)), isFalse);
    expect(m(DateFilter.all, DateTime(1990)), isTrue);
  });

  test('custom range includes both end dates', () {
    final q = DocumentQuery(
      dateFilter: DateFilter.custom,
      customStart: DateTime(2026, 9, 1),
      customEnd: DateTime(2026, 9, 30),
    );
    expect(q.matches(doc(date: DateTime(2026, 9, 1)), now: now), isTrue);
    expect(q.matches(doc(date: DateTime(2026, 9, 30)), now: now), isTrue);
    expect(q.matches(doc(date: DateTime(2026, 10, 1)), now: now), isFalse);
    expect(q.matches(doc(date: DateTime(2026, 8, 31)), now: now), isFalse);
  });
}

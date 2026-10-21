import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_query.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/people/domain/person.dart';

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

  MedicalDocument rec({
    DocumentType type = DocumentType.labReport,
    DateTime? date,
    DateTime? report,
    DateTime? followUp,
    int? personId,
    int? hospitalId,
  }) =>
      MedicalDocument(
        id: 1,
        type: type,
        title: 'Synthetic',
        documentDate: date,
        reportDate: report,
        followUpDate: followUp,
        personId: personId,
        hospitalId: hospitalId,
        fileRef: 'x.pdf',
        fileKind: DocumentFileKind.pdf,
        createdAt: now,
      );

  test('person filter', () {
    final mine = rec(personId: 1), theirs = rec(personId: 2), nobody = rec();
    const q = DocumentQuery(person: PersonFilter.person(1));
    expect([mine, theirs, nobody].map((d) => q.matches(d, now: now)), [true, false, false]);
    const u = DocumentQuery(person: PersonFilter.unassigned);
    expect([mine, theirs, nobody].map((d) => u.matches(d, now: now)), [false, false, true]);
    expect([mine, theirs, nobody].every((d) => const DocumentQuery().matches(d, now: now)), isTrue);
    expect(q.hasFilters, isFalse, reason: 'whose records is not a filter chip');
  });

  test('Date not known matches only records without an event date', () {
    const q = DocumentQuery(dateFilter: DateFilter.unknown);
    expect(q.matches(rec(), now: now), isTrue);
    expect(q.matches(rec(date: now), now: now), isFalse);
    // A lab dated only by its report date, a slip only by its appointment day.
    expect(q.matches(rec(report: DateTime(2026, 9, 1)), now: now), isFalse);
    expect(q.matches(rec(type: DocumentType.appointment, followUp: DateTime(2026, 9, 1)), now: now), isFalse);
    // A prescription is never dated by its report or follow-up date.
    expect(
      q.matches(rec(type: DocumentType.prescription, report: DateTime(2026, 9, 1), followUp: DateTime(2026, 9, 2)),
          now: now),
      isTrue,
    );
    expect(q.hasFilters, isTrue);
    expect(q.withoutDate().dateFilter, DateFilter.all);
  });

  test('date ranges use the event date', () {
    final q = DocumentQuery(
        dateFilter: DateFilter.custom, customStart: DateTime(2026, 9, 1), customEnd: DateTime(2026, 9, 30));
    expect(q.matches(rec(report: DateTime(2026, 9, 10)), now: now), isTrue, reason: 'lab: report date');
    expect(
        q.matches(rec(type: DocumentType.appointment, date: DateTime(2026, 8, 1), followUp: DateTime(2026, 9, 5)),
            now: now),
        isTrue,
        reason: 'slip: the appointment day wins');
    expect(q.matches(rec(type: DocumentType.prescription, report: DateTime(2026, 9, 10)), now: now), isFalse);
  });

  test('unknown hospital', () {
    const q = DocumentQuery(unknownHospital: true);
    expect(q.matches(rec(), now: now), isTrue);
    expect(q.matches(rec(hospitalId: 3), now: now), isFalse);
    expect(q.hasFilters, isTrue);
    expect(q.withoutHospital().unknownHospital, isFalse);
    expect(const DocumentQuery(hospitalId: 3).matches(rec(hospitalId: 3), now: now), isTrue);
    expect(q.copyWith(person: const PersonFilter.person(2)).unknownHospital, isTrue);
  });
}

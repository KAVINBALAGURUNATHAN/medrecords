import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/widgets/icon_well.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/records/domain/record_category.dart';
import 'package:medrecords/features/records/presentation/records_browse_screens.dart';
import 'package:medrecords/l10n/l10n.dart';

import 'records_browse_test.dart' show pumpRecords, recordsDay, recordsWorld, settleRecords;

/// The eight data-driven categories on Records "By category", Unassigned
/// with per-record Assign, and switching family members. Synthetic data.
MedicalDocument _doc(int id, String title, DocumentType type, {int? personId, DateTime? date, int? hospitalId}) =>
    MedicalDocument(
      id: id,
      type: type,
      title: title,
      fileRef: '$id.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 10, 2),
      documentDate: date,
      hospital: hospitalId == null ? null : 'City Lab',
      hospitalId: hospitalId,
      personId: personId,
      extractionSource: ExtractionSource.pdfText,
      extractionEngine: ExtractionEngine.rules,
    );

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await settleRecords(tester);
}

String _count(WidgetTester tester, RecordCategory c) => tester
    .widget<Text>(find.descendant(
      of: find.byKey(ValueKey('categoryTile-${c.name}')),
      matching: find.byKey(const ValueKey('recordCount')),
    ))
    .data!;

void main() {
  setUpAll(initAppDateFormatting);

  testWidgets('all eight categories, counts from the data; empty ones say "No records" and step back', (tester) async {
    final env = recordsWorld(extra: [
      _doc(20, 'Synthetic chest X-ray', DocumentType.scan, personId: 1, date: recordsDay, hospitalId: 2),
      _doc(21, 'Synthetic OPD notes', DocumentType.doctorVisit, personId: 1, date: recordsDay, hospitalId: 2),
      _doc(22, 'Synthetic discharge', DocumentType.dischargeSummary, personId: 1, date: recordsDay, hospitalId: 2),
      _doc(23, 'Synthetic vaccine card', DocumentType.vaccination, personId: 1, date: recordsDay, hospitalId: 2),
      _doc(24, 'Synthetic referral', DocumentType.referral, personId: 1, date: recordsDay, hospitalId: 2),
    ]);
    await pumpRecords(tester, const RecordsTab(), env: env, person: const PersonFilter.person(1));
    for (final title in [
      'Lab reports',
      'Imaging & scans',
      'Prescriptions',
      'Consultation notes',
      'Discharge summaries',
      'Vaccination records',
      'Bills & receipts',
      'Other documents',
    ]) {
      expect(find.text(title), findsOneWidget, reason: title);
    }
    final expected = {
      for (final c in RecordCategory.values)
        c: (await env.world.browser.categoryCounts(const PersonFilter.person(1)))[c]!,
    };
    expect(expected[RecordCategory.labReports], 3);
    expect(expected[RecordCategory.imaging], 1);
    expect(expected[RecordCategory.prescriptions], 0);
    for (final c in RecordCategory.values) {
      final n = expected[c]!;
      expect(_count(tester, c), n == 0 ? 'No records' : (n == 1 ? '1 record' : '$n records'), reason: c.name);
    }
    final empty = tester.widget<IconWell>(find.descendant(
      of: find.byKey(const ValueKey('categoryTile-prescriptions')),
      matching: find.byType(IconWell),
    ));
    final full = tester.widget<IconWell>(find.descendant(
      of: find.byKey(const ValueKey('categoryTile-imaging')),
      matching: find.byType(IconWell),
    ));
    expect(empty.color, isNot(full.color), reason: 'an empty category is de-emphasised');

    // Opening a categorized record: one hospital, one date, one record.
    await _tap(tester, find.byKey(const ValueKey('categoryTile-imaging')));
    expect(find.text('Kanimozhi · Imaging & scans'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('hospitalTile-2')));
    expect(find.byType(DocumentDetailsScreen), findsOneWidget);
  });

  testWidgets('switching family member refreshes the counts', (tester) async {
    final env = await pumpRecords(tester, const RecordsTab(), person: const PersonFilter.person(1));
    expect(_count(tester, RecordCategory.labReports), '3 records');
    expect(_count(tester, RecordCategory.billsReceipts), '1 record');
    await env.active.select(const PersonFilter.person(2));
    await settleRecords(tester);
    expect(find.text('Viewing: Test Ravi'), findsOneWidget);
    expect(_count(tester, RecordCategory.labReports), '1 record');
    expect(_count(tester, RecordCategory.billsReceipts), 'No records');
    await env.active.select(PersonFilter.unassigned);
    await settleRecords(tester);
    expect(_count(tester, RecordCategory.prescriptions), '1 record');
    expect(_count(tester, RecordCategory.labReports), 'No records');
  });

  testWidgets('Unassigned: the header says what it is; each record offers Assign (person picker, then saved)',
      (tester) async {
    final env = recordsWorld(extra: [
      _doc(30, 'Synthetic unassigned scan', DocumentType.scan, date: recordsDay, hospitalId: 2),
      _doc(31, 'Synthetic unassigned note', DocumentType.other, date: recordsDay, hospitalId: 2),
    ]);
    await pumpRecords(tester, const RecordsTab(), env: env, person: PersonFilter.unassigned);
    expect(find.text('Viewing: Unassigned'), findsOneWidget);
    expect(find.text('Viewing: Unassigned — records not yet assigned to a family member'), findsOneWidget);
    // No person is not the same as no category: categories still apply.
    expect(_count(tester, RecordCategory.imaging), '1 record');
    expect(_count(tester, RecordCategory.otherDocuments), '1 record');

    await _tap(tester, find.byKey(const ValueKey('allByHospitalTile')));
    await _tap(tester, find.byKey(const ValueKey('hospitalTile-2')));
    // City Lab has two dates here (the Rx on 1 Sep): open 20 Oct.
    await _tap(tester, find.byKey(ValueKey('dateGroup-${recordsDay.toIso8601String()}')));
    final assign = find.byKey(const ValueKey('assignRecord-30'));
    expect(assign, findsOneWidget);
    expect(find.byKey(const ValueKey('assignRecord-31')), findsOneWidget);
    // Cards name the type when the title does not.
    expect(find.text('Scan / Imaging'), findsOneWidget);

    await _tap(tester, assign);
    await _tap(tester, find.text('Kanimozhi (Mother)'));
    expect(env.docs.docs.singleWhere((d) => d.id == 30).personId, 1);
    expect(find.textContaining('Kanimozhi'), findsWidgets);
  });

  testWidgets('assigned records have no Assign button', (tester) async {
    await pumpRecords(tester, const RecordsTab(), person: const PersonFilter.person(1));
    await _tap(tester, find.byKey(const ValueKey('categoryTile-labReports')));
    await _tap(tester, find.byKey(const ValueKey('hospitalTile-1')));
    expect(find.textContaining('Blood count K'), findsOneWidget);
    expect(find.byKey(const ValueKey('assignRecord-1')), findsNothing);
  });

  testWidgets('Unassigned with no records: the header and the empty state', (tester) async {
    final env = recordsWorld();
    env.docs.docs.removeWhere((d) => d.personId == null);
    env.world.docs.removeWhere((d) => d.personId == null);
    await pumpRecords(tester, const RecordsTab(), env: env, person: PersonFilter.unassigned);
    expect(find.byKey(const ValueKey('unassignedViewingNote')), findsOneWidget);
    expect(find.text('No records yet'), findsOneWidget);
  });

  for (final tamil in [false, true]) {
    testWidgets('${tamil ? 'ta' : 'en'} 360dp 1.6x: eight tiles and the Unassigned header fit', (tester) async {
      await pumpRecords(tester, const RecordsTab(),
          person: PersonFilter.unassigned, tamil: tamil, textScale: 1.6, size: const Size(360, 4000));
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('unassignedViewingNote')), findsOneWidget);
      for (final c in RecordCategory.values) {
        final tile = find.byKey(ValueKey('categoryTile-${c.name}'));
        expect(tile, findsOneWidget, reason: c.name);
        expect(tester.getRect(tile).right, lessThanOrEqualTo(360));
      }
    });
  }
}

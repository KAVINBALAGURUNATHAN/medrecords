import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/records/domain/record_browse.dart';
import 'package:medrecords/l10n/l10n.dart';
import 'package:medrecords/features/documents/domain/document_date_kind.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/records/domain/record_category.dart';
import 'package:medrecords/features/records/presentation/browse_widgets.dart';
import 'package:medrecords/features/records/presentation/records_browse_screens.dart';

import 'records_browse_test.dart' show pumpRecords, recordsWorld, settleRecords;

/// Records browse labels each date by the kind printed next to it
/// (Consultation / Collection / Prescription / Study / Discharge date).
/// Synthetic names and data only.
MedicalDocument _kindDoc(int id, String title, DocumentType type, DateTime date, DocumentDateKind kind,
        {List<Medicine> medicines = const []}) =>
    MedicalDocument(
      id: id,
      type: type,
      title: title,
      fileRef: '$id.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 10, 2),
      documentDate: date,
      documentDateKind: kind,
      hospital: 'City Lab',
      hospitalId: 2,
      personId: 1,
      medicines: medicines,
      extractionSource: ExtractionSource.pdfText,
      extractionEngine: ExtractionEngine.rules,
    );

const _rx = [Medicine(name: 'Synthetol 500')];

final _extra = [
  _kindDoc(101, 'Synthetic CBC', DocumentType.labReport, DateTime(2026, 6, 3), DocumentDateKind.collection),
  _kindDoc(102, 'Synthetic chest X-ray', DocumentType.scan, DateTime(2026, 6, 10), DocumentDateKind.study),
  _kindDoc(103, 'Synthetic OPD Rx', DocumentType.prescription, DateTime(2026, 5, 4), DocumentDateKind.consultation,
      medicines: _rx),
  _kindDoc(104, 'Synthetic refill Rx', DocumentType.prescription, DateTime(2026, 5, 20), DocumentDateKind.prescription,
      medicines: _rx),
  _kindDoc(105, 'Synthetic discharge', DocumentType.dischargeSummary, DateTime(2026, 4, 2), DocumentDateKind.discharge),
  _kindDoc(106, 'Synthetic referral', DocumentType.referral, DateTime(2026, 4, 9), DocumentDateKind.issue),
];

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await settleRecords(tester);
}

Future<void> _openCityLab(WidgetTester tester, String category) async {
  await pumpRecords(tester, const RecordsTab(), env: recordsWorld(extra: _extra), person: const PersonFilter.person(1));
  await _tap(tester, find.byKey(ValueKey('categoryTile-$category')));
  await _tap(tester, find.byKey(const ValueKey('hospitalTile-2')));
  expect(find.byType(HospitalDatesScreen), findsOneWidget);
}

void main() {
  setUpAll(initAppDateFormatting);

  testWidgets('lab tests: Collection date and Study date on the date list', (tester) async {
    await _openCityLab(tester, 'labTests');
    expect(find.text('Collection date'), findsOneWidget);
    expect(find.text('Study date'), findsOneWidget);
  });

  testWidgets('prescriptions: Consultation date and Prescription date on the date list', (tester) async {
    await _openCityLab(tester, 'prescriptionsMedicines');
    expect(find.text('Consultation date'), findsOneWidget);
    expect(find.text('Prescription date'), findsOneWidget);
  });

  testWidgets('other records: Discharge date and Date on document on the date list', (tester) async {
    await _openCityLab(tester, 'otherRecords');
    expect(find.text('Discharge date'), findsOneWidget);
    expect(find.text('Date on document'), findsOneWidget);
  });

  testWidgets('record cards outside a date show "<date> · <kind>"', (tester) async {
    final env = recordsWorld(extra: _extra);
    final entries = [
      for (final c in RecordCategory.values) ...await env.world.browser.entries(const PersonFilter.person(1), category: c),
    ];
    RecordEntry entry(String title) => entries.singleWhere((e) => e.title == title);
    await pumpRecords(
      tester,
      Scaffold(
        body: ListView(
          children: [
            for (final t in ['Synthetic CBC', 'Synthetic chest X-ray', 'Synthetic OPD Rx', 'Synthetic refill Rx', 'Synthetic discharge'])
              RecordEntryCard(entry: entry(t)),
          ],
        ),
      ),
      env: env,
    );
    expect(find.text('3 June 2026 · Collection date'), findsOneWidget);
    expect(find.text('10 June 2026 · Study date'), findsOneWidget);
    expect(find.text('4 May 2026 · Consultation date'), findsOneWidget);
    expect(find.text('20 May 2026 · Prescription date'), findsOneWidget);
    expect(find.text('2 April 2026 · Discharge date'), findsOneWidget);
  });

  testWidgets('Tamil: the new kinds are translated', (tester) async {
    await pumpRecords(tester, const RecordsTab(),
        env: recordsWorld(extra: _extra), person: const PersonFilter.person(1), tamil: true);
    await _tap(tester, find.byKey(const ValueKey('categoryTile-labTests')));
    await _tap(tester, find.byKey(const ValueKey('hospitalTile-2')));
    expect(find.text('ஸ்கேன் எடுத்த தேதி'), findsOneWidget);
    expect(find.text('Study date'), findsNothing);
  });
}

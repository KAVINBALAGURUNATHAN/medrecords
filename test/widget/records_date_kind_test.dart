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

/// City Lab in "All records by hospital": each category alone has one
/// record there (which opens straight away), so the dates list is checked
/// across every category.
Future<void> _openCityLab(WidgetTester tester, {bool tamil = false}) async {
  await pumpRecords(tester, const RecordsTab(),
      env: recordsWorld(extra: _extra), person: const PersonFilter.person(1), tamil: tamil);
  await _tap(tester, find.byKey(const ValueKey('allByHospitalTile')));
  await _tap(tester, find.byKey(const ValueKey('hospitalTile-2')));
  expect(find.byType(HospitalDatesScreen), findsOneWidget);
}

void main() {
  setUpAll(initAppDateFormatting);

  testWidgets('the date list names each kind of date', (tester) async {
    await _openCityLab(tester);
    for (final kind in [
      'Collection date',
      'Study date',
      'Consultation date',
      'Prescription date',
      'Discharge date',
      'Date on document',
    ]) {
      expect(find.text(kind, skipOffstage: false), findsWidgets, reason: kind);
    }
  });

  testWidgets('each category holds its own City Lab record', (tester) async {
    final env = recordsWorld(extra: _extra);
    Future<List<String>> titles(RecordCategory c) async => [
          for (final e in await env.world.browser.entries(const PersonFilter.person(1), category: c))
            if (e.hospitalId == 2) e.title,
        ];
    expect(await titles(RecordCategory.labReports), contains('Synthetic CBC'));
    expect(await titles(RecordCategory.imaging), ['Synthetic chest X-ray']);
    expect(await titles(RecordCategory.prescriptions), containsAll(['Synthetic OPD Rx', 'Synthetic refill Rx']));
    expect(await titles(RecordCategory.dischargeSummaries), ['Synthetic discharge']);
    expect(await titles(RecordCategory.otherDocuments), contains('Synthetic referral'));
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
    await _openCityLab(tester, tamil: true);
    expect(find.text('ஸ்கேன் எடுத்த தேதி', skipOffstage: false), findsOneWidget);
    expect(find.text('Study date', skipOffstage: false), findsNothing);
  });
}

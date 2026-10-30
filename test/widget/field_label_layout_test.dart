import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/core/utils/date_format.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/review_document_screen.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/fake_appointments.dart';
import '../helpers/fake_medicines.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository;

// Synthetic test data only. Never put real patient information in tests.

const _procedure = 'Coronary angiography via synthetic right radial approach';
const _findings = 'Minimal coronary artery disease, synthetic 30% lesion in proximal LAD, '
    'slow flow in LAD and RCA, normal left main, no significant stenosis in LCx, '
    'TIMI III flow in all vessels, advised medical management and review in clinic';

MedicalDocument _discharge() => MedicalDocument(
      id: 9,
      type: DocumentType.dischargeSummary,
      title: 'Synthetic discharge summary',
      documentDate: DateTime(2026, 6, 24),
      fileRef: '9.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 6, 25),
      // Text to look values up in: the "show where" button appears.
      extractedText: 'PROCEDURE: $_procedure\nFINDINGS: $_findings',
      discharge: DischargeSummaryDetails(
        dischargeDate: DateTime(2026, 6, 24),
        items: [
          DischargeItem(kind: DischargeItemKind.procedure, text: _procedure, detail: _findings, date: DateTime(2026, 6, 21)),
        ],
      ),
    );

Future<void> _loadFonts() async {
  final jakarta = FontLoader('PlusJakartaSans');
  for (final f in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    jakarta.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$f.ttf'));
  }
  final tamil = FontLoader('NotoSansTamil')
    ..addFont(rootBundle.load('assets/fonts/NotoSansTamil-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/NotoSansTamil-Bold.ttf'));
  await Future.wait([jakarta.load(), tamil.load()]);
}

Future<void> _pump(WidgetTester tester, {required bool tamil, required double scale}) async {
  setCurrentLocale(tamil ? AppLanguages.tamil : AppLanguages.english);
  addTearDown(() => setCurrentLocale(AppLanguages.english));
  tester.view.physicalSize = const Size(360, 8000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = FakeRepository([]);
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository([Person(id: 1, name: 'Amma', relation: 'Mother', createdAt: DateTime(2026, 1, 1))]),
    medicines: FakeMedicinesRepository(),
    appointments: FakeAppointmentRepository(),
    doseLog: FakeDoseLogRepository(),
    reminderScheduler: FakeReminderScheduler(),
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: tamil ? AppLanguages.tamil : AppLanguages.english,
      supportedLocales: AppLanguages.supported,
      localizationsDelegates: appLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: ReviewDocumentScreen.edit(existing: _discharge()),
    ),
  ));
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Finder _editable(String value) =>
    find.byWidgetPredicate((w) => w is EditableText && w.controller.text == value, description: 'field "$value"');

/// One labelled field: its decorator (border box), floating label and
/// content (editable text or the date text).
class _Field {
  _Field(this.name, this.box, this.label, this.content);
  final String name;
  final Rect box;
  final Rect label;
  final Rect content;

  /// Everything the field paints: the label floats over the top border.
  Rect get painted => box.expandToInclude(label);
}

_Field _measure(WidgetTester tester, String name, Finder content, String label) {
  final decorator = find.ancestor(of: content, matching: find.byType(InputDecorator)).first;
  final labelFinder = find.descendant(of: decorator, matching: find.text(label));
  expect(labelFinder, findsOneWidget, reason: '$name label');
  return _Field(name, tester.getRect(decorator), tester.getRect(labelFinder), tester.getRect(content));
}

void main() {
  setUpAll(() async {
    await initAppDateFormatting();
    await _loadFonts();
  });

  for (final tamil in [false, true]) {
    for (final scale in [1.0, 1.6]) {
      testWidgets('procedure card, ${tamil ? 'Tamil' : 'English'} 360dp ${scale}x: labels sit in the border, nothing overlaps',
          (tester) async {
        await _pump(tester, tamil: tamil, scale: scale);
        expect(tester.takeException(), isNull);
        final l = lookupAppLocalizations(tamil ? AppLanguages.tamil : AppLanguages.english);

        final asWritten = _measure(tester, 'As written', _editable(_procedure), l.dsAsWritten);
        final findings = _measure(tester, 'Findings', _editable(_findings), l.dsFindings);
        final dateText = find.text(formatLongDate(DateTime(2026, 6, 21)));
        final date = _measure(tester, 'Date', dateText, l.dsItemDate);
        final fields = [asWritten, findings, date];

        for (final f in fields) {
          // The floating label is centred on the top border line: it lies in
          // the band around the border's top edge, not in the content.
          final band = f.label.height / 2 + 1;
          expect(f.label.center.dy, closeTo(f.box.top, 2), reason: '${f.name}: label on the top border');
          expect(f.label.top, greaterThanOrEqualTo(f.box.top - band), reason: f.name);
          expect(f.label.bottom, lessThanOrEqualTo(f.box.top + band), reason: f.name);
          expect(f.label.left, greaterThanOrEqualTo(f.box.left), reason: f.name);
          expect(f.label.right, lessThanOrEqualTo(f.box.right), reason: f.name);
          // The value starts below the label.
          expect(f.content.top, greaterThanOrEqualTo(f.label.bottom - 0.5), reason: '${f.name}: text below the label');
          expect(f.content.overlaps(f.label), isFalse, reason: '${f.name}: label clear of the text');
          expect(f.content.bottom, lessThanOrEqualTo(f.box.bottom), reason: '${f.name}: text inside the border');
        }

        // Fields (with their floating labels) never overlap one another.
        for (var i = 0; i < fields.length; i++) {
          for (var j = i + 1; j < fields.length; j++) {
            expect(fields[i].painted.overlaps(fields[j].painted), isFalse,
                reason: '${fields[i].name} / ${fields[j].name} overlap');
          }
        }
        // Each label clears the field above it.
        expect(findings.label.top, greaterThanOrEqualTo(asWritten.box.bottom + 8), reason: 'Findings label: 8dp clear of As written');
        expect(date.label.top, greaterThanOrEqualTo(findings.box.bottom + 8), reason: 'Date label: 8dp clear of Findings');

        // The whole of Findings is laid out: the editable is as tall as its text.
        final editable = tester.renderObject<RenderEditable>(
            find.descendant(of: _editable(_findings), matching: find.byWidgetPredicate((w) => w.runtimeType.toString() == '_Editable')));
        final textHeight = editable.getMaxIntrinsicHeight(editable.size.width);
        expect(editable.size.height, greaterThanOrEqualTo(textHeight - 0.5), reason: 'Findings not clipped');
        expect(findings.content.height, greaterThan(findings.label.height * 2), reason: 'Findings wraps to several lines');

        // Side buttons (show where / delete) never touch a label.
        final labels = fields.map((f) => f.label);
        final buttons = find.byType(IconButton);
        for (var i = 0; i < buttons.evaluate().length; i++) {
          final r = tester.getRect(buttons.at(i));
          for (final label in labels) {
            expect(r.overlaps(label), isFalse, reason: 'icon button at $r vs label at $label');
          }
        }
        // The show-where button sits on the first line of As written.
        final where = find.byTooltip(l.rvShowWhere(l.dsAsWritten));
        expect(where, findsOneWidget);
        final whereRect = tester.getRect(where);
        expect(whereRect.top, greaterThanOrEqualTo(asWritten.box.top - 0.5), reason: 'button not above the border');
        expect(whereRect.top, lessThan(asWritten.content.top), reason: 'button level with the first line');

        // Date and As written: labels at the same offset from their borders,
        // and both values start the same distance below the label.
        expect(date.label.top - date.box.top, closeTo(asWritten.label.top - asWritten.box.top, 0.5));
        expect(date.content.top - date.box.top, closeTo(asWritten.content.top - asWritten.box.top, 1.5));
      });
    }
  }
}

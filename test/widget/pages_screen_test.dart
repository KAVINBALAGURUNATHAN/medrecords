import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/document_picker.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/pages_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

class _Picker extends DocumentPicker {
  final discarded = <String>[];

  @override
  bool get canScan => true;

  @override
  Future<void> discard(PickedDocument? document) async => discarded.add(document!.path);
}

void main() {
  // Synthetic paths only; no image is decoded (the tile shows its fallback).
  final pages = [for (final n in [1, 2, 3]) PickedDocument.ownedCopy('/synthetic/p$n.jpg', DocumentFileKind.image)];

  final results = <List<PickedDocument>?>[];

  Future<void> open(WidgetTester tester, _Picker picker, {bool tamil = false}) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      locale: tamil ? AppLanguages.tamil : AppLanguages.english,
      supportedLocales: AppLanguages.supported,
      localizationsDelegates: appLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.6)),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => results.add(await Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => PagesScreen(initial: pages, picker: picker)))),
            child: const Text('open'), // l10n-ignore
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open')); // l10n-ignore
    await tester.pumpAndSettle();
  }

  testWidgets('reorder and remove pages, then combine into one document', (tester) async {
    final picker = _Picker();
    await open(tester, picker);
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.byTooltip('Move page 3 up'), 200, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Move page 3 up'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byTooltip('Remove page 1'), -200, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove page 1'));
    await tester.pumpAndSettle();
    expect(picker.discarded, ['/synthetic/p1.jpg'], reason: 'a removed camera photo is deleted');
    await tester.scrollUntilVisible(find.text('Add another page'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text('Add another page'), findsOneWidget);
    await tester.tap(find.text('Combine into one document'));
    await tester.pumpAndSettle();
    expect(find.byType(PagesScreen), findsNothing);
    expect(results.last!.map((p) => p.path), ['/synthetic/p3.jpg', '/synthetic/p2.jpg']);
    expect(picker.discarded, ['/synthetic/p1.jpg'], reason: 'kept pages are not deleted');
  });

  testWidgets('Tamil at 360dp and 1.6x text: no overflow', (tester) async {
    await open(tester, _Picker(), tamil: true);
    expect(tester.takeException(), isNull);
    expect(find.text('ஒரே ஆவணமாகச் சேர்'), findsOneWidget);
  });
}

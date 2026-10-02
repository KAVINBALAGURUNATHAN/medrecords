import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/document_viewer_screen.dart';

/// 1x1 transparent PNG. Synthetic data only.
final _png = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0B, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x60, 0x00, 0x02, 0x00,
  0x00, 0x05, 0x00, 0x01, 0x7A, 0x5E, 0xAB, 0x3F, 0x00, 0x00, 0x00, 0x00,
  0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

/// Only [readOriginal] is used by the viewer; everything else is unused.
class _ImageRepository extends Fake implements DocumentRepository {
  @override
  Future<Uint8List> readOriginal(MedicalDocument document) async => _png;
}

final _imageDoc = MedicalDocument(
  id: 7,
  type: DocumentType.labReport,
  title: 'Scanned Lab Report',
  fileRef: '7.png',
  fileKind: DocumentFileKind.image,
  createdAt: DateTime(2026, 10, 1),
);

Future<void> _pumpViewer(WidgetTester tester) async {
  final repo = _ImageRepository();
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    child: MaterialApp(
      theme: AppTheme.light(),
      home: DocumentViewerScreen(document: _imageDoc),
    ),
  ));
  await tester.pump();
}

double _scale(WidgetTester tester) => tester
    .widget<InteractiveViewer>(find.byType(InteractiveViewer))
    .transformationController!
    .value
    .getMaxScaleOnAxis();

void main() {
  testWidgets('image zoom controls change scale and fit resets it', (tester) async {
    await _pumpViewer(tester);

    expect(find.byTooltip('Zoom out'), findsOneWidget);
    expect(find.byTooltip('Zoom in'), findsOneWidget);
    expect(find.byTooltip('Fit to screen'), findsOneWidget);
    expect(_scale(tester), closeTo(1, 1e-9));

    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pump();
    expect(_scale(tester), closeTo(1.5, 1e-9));

    await tester.tap(find.byTooltip('Fit to screen'));
    await tester.pump();
    expect(_scale(tester), closeTo(1, 1e-9));

    // Zoom out is allowed below fit, but clamps at the minimum.
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byTooltip('Zoom out'));
      await tester.pump();
    }
    expect(_scale(tester), closeTo(imageMinScale, 1e-9));

    // Zoom in clamps at the maximum.
    for (var i = 0; i < 12; i++) {
      await tester.tap(find.byTooltip('Zoom in'));
      await tester.pump();
    }
    expect(_scale(tester), closeTo(imageMaxScale, 1e-9));
  });

  testWidgets('zoom buttons have 48x48 touch targets', (tester) async {
    await _pumpViewer(tester);
    for (final label in ['Zoom out', 'Zoom in', 'Fit to screen']) {
      final size = tester.getSize(find.ancestor(
        of: find.byTooltip(label),
        matching: find.byType(IconButton),
      ));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
  });
}

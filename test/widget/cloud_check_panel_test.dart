import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/domain/cloud_check_records.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/field_review.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/domain/verification_status.dart';
import 'package:medrecords/features/documents/presentation/cloud_check_panel.dart';
import 'package:medrecords/l10n/l10n.dart';

class _Records implements CloudCheckRecords {
  final used = <String>[];
  final kept = <String>[];
  @override
  Future<void> useCloudReading(int documentId, FieldReview review) async => used.add(review.fieldKey);
  @override
  Future<void> keepSavedValue(int documentId, FieldReview review) async => kept.add(review.fieldKey);
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

MedicalDocument _doc(DocumentVerificationStatus s, [List<FieldReview> reviews = const []]) => MedicalDocument(
      id: 1,
      type: DocumentType.labReport,
      title: 'Synthetic',
      fileRef: 'f',
      fileKind: DocumentFileKind.image,
      createdAt: DateTime(2026, 11, 1),
      verificationStatus: s,
      fieldReviews: reviews,
    );

void main() {
  Future<void> pump(WidgetTester t, MedicalDocument d, CloudCheckRecords r) => t.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLanguages.supported,
        home: Scaffold(body: SingleChildScrollView(child: CloudCheckPanel(doc: d, records: r, onChanged: () {}))),
      ));

  testWidgets('honest status words; never "verified"', (t) async {
    for (final (s, text) in [
      (DocumentVerificationStatus.cloudChecked, 'Checked by cloud AI'),
      (DocumentVerificationStatus.pending, 'Cloud check pending'),
      (DocumentVerificationStatus.unavailable, 'Cloud check unavailable. Values checked on this phone.'),
      (DocumentVerificationStatus.failed, 'Cloud check didn’t finish. Values checked on this phone.'),
    ]) {
      await pump(t, _doc(s), _Records());
      expect(find.text(text), findsOneWidget);
      expect(find.textContaining('erified'), findsNothing);
    }
    await pump(t, _doc(DocumentVerificationStatus.notChecked), _Records());
    expect(find.byKey(const ValueKey('cloudCheckPanel')), findsNothing);
  });

  testWidgets('a late cloud reading is a value to check: use it or keep the saved value', (t) async {
    const r = FieldReview(
      fieldKey: 'lab:hb#0.value',
      status: FieldReviewStatus.needsReview,
      originalValue: '131',
      suggestedValue: '13.1',
      suggestionSource: SuggestionSource.cloud,
      method: 'cloud_check',
    );
    final records = _Records();
    await pump(t, _doc(DocumentVerificationStatus.cloudChecked, [r]), records);
    expect(find.text('1 value to check'), findsOneWidget);
    expect(find.textContaining('Saved: 131'), findsOneWidget);
    expect(find.textContaining('Cloud AI: 13.1'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('useCloud:lab:hb#0.value')));
    await t.pump();
    expect(records.used, ['lab:hb#0.value']);
    await t.tap(find.byKey(const ValueKey('keepSaved:lab:hb#0.value')));
    await t.pump();
    expect(records.kept, ['lab:hb#0.value']);
  });
}

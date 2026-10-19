import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/core/utils/date_format.dart';
import 'package:medrecords/core/widgets/metadata_row.dart';
import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/appointments/presentation/appointment_details_screen.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';

import '../../helpers/fake_appointments.dart';
import '../../widget/medicines_screen_test.dart' show pumpScreen;
import '../../widget/ui_flow_test.dart' show FakeRepository;

/// WCAG 2.x relative luminance of an opaque colour.
double _luminance(Color c) {
  double channel(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

/// WCAG contrast ratio between two opaque colours (1 to 21).
double contrastRatio(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  group('type scale for older readers', () {
    // As screens see it: Theme.of() merges in the platform's type geometry.
    final text = ThemeData.localize(AppTheme.light(), Typography.englishLike2021).textTheme;

    test('body text is at least 16sp with a comfortable line height', () {
      for (final (name, style) in [('bodyLarge', text.bodyLarge), ('bodyMedium', text.bodyMedium)]) {
        expect(style!.fontSize, greaterThanOrEqualTo(16), reason: name);
        expect(style.height, greaterThanOrEqualTo(1.35), reason: name);
      }
    });

    test('secondary text is at least 14sp and nothing is below 12sp', () {
      expect(text.bodySmall!.fontSize, greaterThanOrEqualTo(14));
      expect(text.labelMedium!.fontSize, greaterThanOrEqualTo(14));
      for (final style in [
        text.displayLarge, text.displayMedium, text.displaySmall, //
        text.headlineLarge, text.headlineMedium, text.headlineSmall,
        text.titleLarge, text.titleMedium, text.titleSmall,
        text.bodyLarge, text.bodyMedium, text.bodySmall,
        text.labelLarge, text.labelMedium, text.labelSmall,
      ]) {
        expect(style!.fontSize, greaterThanOrEqualTo(12));
      }
    });

    test('titles are clearly bigger than body text', () {
      expect(text.titleMedium!.fontSize, greaterThan(text.bodyMedium!.fontSize!));
      expect(text.titleLarge!.fontSize, greaterThan(text.titleMedium!.fontSize!));
      expect(text.headlineSmall!.fontSize, greaterThan(text.titleLarge!.fontSize!));
    });

    test('no stretched letter spacing on body, title and label text', () {
      for (final (name, style) in [
        ('titleLarge', text.titleLarge), ('titleMedium', text.titleMedium), ('titleSmall', text.titleSmall), //
        ('bodyLarge', text.bodyLarge), ('bodyMedium', text.bodyMedium), ('bodySmall', text.bodySmall),
        ('labelLarge', text.labelLarge), ('labelMedium', text.labelMedium), ('labelSmall', text.labelSmall),
      ]) {
        expect(style!.letterSpacing, 0, reason: name);
      }
      final theme = AppTheme.light();
      expect(theme.appBarTheme.titleTextStyle!.letterSpacing, 0);
      expect(theme.listTileTheme.titleTextStyle!.letterSpacing, 0);
      expect(theme.filledButtonTheme.style!.textStyle!.resolve({})!.letterSpacing, 0);
    });

    test('line heights: about 1.4 for body text, 1.2-1.3 for titles', () {
      for (final s in [text.bodyLarge, text.bodyMedium, text.bodySmall]) {
        expect(s!.height, inInclusiveRange(1.35, 1.45));
      }
      for (final s in [text.titleLarge, text.titleMedium, text.titleSmall, text.headlineSmall]) {
        expect(s!.height, inInclusiveRange(1.2, 1.3));
      }
    });

    test('a field value clearly dominates its label', () {
      const label = AppTheme.fieldLabel;
      const value = AppTheme.fieldValue;
      expect(value.fontSize, 18);
      expect(label.fontSize, 14);
      expect(value.fontWeight!.value, greaterThan(label.fontWeight!.value));
      expect(contrastRatio(value.color!, AppColors.card), greaterThan(contrastRatio(label.color!, AppColors.card)));
      expect(label.fontStyle, isNot(FontStyle.italic));
      expect(value.fontStyle, isNot(FontStyle.italic));
      // Section headings stand apart from both.
      expect(AppTheme.sectionTitle.fontSize, 20);
      expect(AppTheme.sectionTitle.fontWeight, FontWeight.w700);
    });

    test('Plus Jakarta Sans with Noto Sans Tamil fallback; tabular digits', () {
      final theme = AppTheme.light();
      expect(theme.textTheme.bodyMedium!.fontFamily, 'PlusJakartaSans');
      expect(theme.textTheme.bodyMedium!.fontFamilyFallback, contains('NotoSansTamil'));
      for (final s in [text.bodyLarge, text.bodyMedium, text.titleLarge, text.labelLarge]) {
        expect(s!.fontFeatures, contains(const FontFeature.tabularFigures()));
      }
      // Only large headlines are tightened, and only slightly.
      expect(text.headlineSmall!.letterSpacing, inInclusiveRange(-0.3, 0));
    });

    test('cards: no grey outline, soft navy shadow, 20dp corners; pill buttons', () {
      final theme = AppTheme.light();
      final shape = theme.cardTheme.shape! as SoftShadowBorder;
      expect(shape.side, BorderSide.none);
      expect(shape.borderRadius, BorderRadius.circular(20));
      expect(shape.shadows, isNotEmpty);
      for (final s in shape.shadows) {
        expect(s.color.a, lessThanOrEqualTo(0.08), reason: 'very diffused');
      }
      expect(theme.filledButtonTheme.style!.shape!.resolve({}), isA<StadiumBorder>());
      expect(theme.outlinedButtonTheme.style!.side!.resolve({}), BorderSide.none, reason: 'tonal, no outline');
    });

    test('buttons are at least 48dp tall; main buttons 56dp', () {
      final theme = AppTheme.light();
      Size? min(ButtonStyle? s) => s?.minimumSize?.resolve({});
      expect(min(theme.filledButtonTheme.style)!.height, greaterThanOrEqualTo(56));
      expect(min(theme.outlinedButtonTheme.style)!.height, greaterThanOrEqualTo(56));
      expect(min(theme.textButtonTheme.style)!.height, greaterThanOrEqualTo(48));
    });
  });

  group('contrast (WCAG AA, 4.5:1 for text)', () {
    const surfaces = {
      'card': AppColors.card,
      'background': AppColors.background,
      'lightBlue': AppColors.lightBlue,
    };
    const texts = {
      'text': AppColors.text,
      'textSecondary': AppColors.textSecondary,
      'navy': AppColors.navy,
      'primary': AppColors.primary,
      'errorStrong': AppColors.errorStrong,
    };

    for (final MapEntry(key: textName, value: fg) in texts.entries) {
      for (final MapEntry(key: surfaceName, value: bg) in surfaces.entries) {
        test('$textName on $surfaceName', () {
          expect(contrastRatio(fg, bg), greaterThanOrEqualTo(4.5));
        });
      }
    }

    test('status colours on their own soft tints and on cards', () {
      for (final (name, fg, soft) in [
        ('success', AppColors.success, AppColors.successSoft),
        ('coral', AppColors.coral, AppColors.coralSoft),
        ('amber', AppColors.amber, AppColors.amberSoft),
      ]) {
        expect(contrastRatio(fg, soft), greaterThanOrEqualTo(4.5), reason: '$name on its tint');
        expect(contrastRatio(fg, AppColors.card), greaterThanOrEqualTo(4.5), reason: '$name on card');
        expect(contrastRatio(fg, AppColors.background), greaterThanOrEqualTo(4.5), reason: '$name on background');
      }
      expect(contrastRatio(AppColors.navy, AppColors.successSoft), greaterThanOrEqualTo(4.5));
      expect(contrastRatio(Colors.white, AppColors.success), greaterThanOrEqualTo(4.5));
    });

    test('white on filled buttons', () {
      expect(contrastRatio(Colors.white, AppColors.primary), greaterThanOrEqualTo(4.5));
      expect(contrastRatio(Colors.white, AppColors.errorStrong), greaterThanOrEqualTo(4.5));
    });

    test('the ratio helper matches known values', () {
      expect(contrastRatio(Colors.black, Colors.white), closeTo(21, 0.01));
      expect(contrastRatio(Colors.white, Colors.white), closeTo(1, 0.01));
    });
  });

  group('relative dates', () {
    final now = DateTime(2026, 10, 6, 15, 30);

    test('within a week', () {
      expect(relativeDay(DateTime(2026, 10, 6, 8), now: now), 'Today');
      expect(relativeDay(DateTime(2026, 10, 5, 23), now: now), 'Yesterday');
      expect(relativeDay(DateTime(2026, 10, 3), now: now), '3 days ago');
      expect(relativeDay(DateTime(2026, 9, 30), now: now), '6 days ago');
      expect(relativeDay(DateTime(2026, 10, 7), now: now), 'Tomorrow');
      expect(relativeDay(DateTime(2026, 10, 9), now: now), 'In 3 days');
    });

    test('further away there is no relative label', () {
      expect(relativeDay(DateTime(2026, 9, 29), now: now), isNull);
      expect(relativeDay(DateTime(2026, 10, 13), now: now), isNull);
      expect(relativeDay(DateTime(2025, 10, 6), now: now), isNull);
      // Documents: past only. Appointments: coming days only.
      expect(relativePastDay(DateTime(2026, 10, 6, 8), now: now), 'Today');
      expect(relativePastDay(DateTime(2026, 10, 5), now: now), 'Yesterday');
      expect(relativePastDay(DateTime(2026, 10, 3), now: now), '3 days ago');
      expect(relativePastDay(DateTime(2026, 10, 7), now: now), isNull);
      expect(relativeFutureDay(DateTime(2026, 10, 6, 23), now: now), 'Today');
      expect(relativeFutureDay(DateTime(2026, 10, 7), now: now), 'Tomorrow');
      expect(relativeFutureDay(DateTime(2026, 10, 9), now: now), 'In 3 days');
      expect(relativeFutureDay(DateTime(2026, 10, 5), now: now), isNull);
      expect(relativeFutureDay(DateTime(2026, 10, 13), now: now), isNull);
    });
  });

  group('detail screens', () {
    /// Every text span on screen, with its effective style.
    List<(String, TextStyle)> spans(WidgetTester tester) {
      final out = <(String, TextStyle)>[];
      for (final p in tester.widgetList<RichText>(find.byType(RichText))) {
        void visit(InlineSpan span, TextStyle inherited) {
          final style = inherited.merge(span.style);
          if (span is TextSpan) {
            if (span.text != null && span.text!.trim().isNotEmpty) out.add((span.text!, style));
            for (final c in span.children ?? const <InlineSpan>[]) {
              visit(c, style);
            }
          }
        }

        visit(p.text, const TextStyle());
      }
      return out;
    }

    final lab = MedicalDocument(
      id: 1,
      type: DocumentType.labReport,
      title: 'Synthetic panel',
      fileRef: '1.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 10, 1),
      documentDate: DateTime(2026, 9, 30),
      hospital: 'Test Lab',
      labResults: const [
        LabResult(testName: 'Test marker', value: '9.5', unit: 'g/dL', referenceRange: '12 - 16', method: 'Synthetic'),
      ],
    );

    testWidgets('a missing value is plain muted text, never italic', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(body: MetadataRow(label: 'Date', value: null)),
      ));
      final value = tester.widget<Text>(find.text(MetadataRow.notSpecified));
      final label = tester.widget<Text>(find.text('Date'));
      expect(value.style!.fontStyle, isNot(FontStyle.italic));
      expect(value.style!.color, AppColors.textSecondary);
      expect(value.style!.fontSize, greaterThan(label.style!.fontSize!));
    });

    testWidgets('record details: no italic text, values bigger than labels', (tester) async {
      tester.view.physicalSize = const Size(1080, 6000);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await pumpScreen(tester, docs: [lab], home: DocumentDetailsScreen(document: lab));
      await tester.tap(find.text('More details'));
      await tester.pumpAndSettle();
      for (final (t, style) in spans(tester)) {
        expect(style.fontStyle, isNot(FontStyle.italic), reason: t);
      }
      for (final row in tester.widgetList<MetadataRow>(find.byType(MetadataRow))) {
        final l = tester.widget<Text>(find.descendant(of: find.byWidget(row), matching: find.text(row.label)).first);
        final v = tester.widget<Text>(find.descendant(of: find.byWidget(row), matching: find.byType(Text)).last);
        expect(v.style!.fontSize, greaterThan(l.style!.fontSize!), reason: row.label);
      }
    });

    testWidgets('record details and appointment details at 1.6x text on a small phone: no overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpScreen(tester, docs: [lab], home: DocumentDetailsScreen(document: lab), textScale: 1.6);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.text('More details'), 200);
      await tester.tap(find.text('More details'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('appointment details: missing time is plain text, empty fields are left out', (tester) async {
      final repo = FakeRepository([lab]);
      await tester.pumpWidget(AppScope(
        documents: repo,
        search: LocalDocumentSearch(repo),
        appointments: FakeAppointmentRepository([
          Appointment(
            id: 1,
            date: DateTime(2030, 3, 12),
            doctor: 'Dr. Synthetic',
            createdAt: DateTime(2026, 10, 1),
            updatedAt: DateTime(2026, 10, 1),
          ),
        ]),
        child: MaterialApp(theme: AppTheme.light(), home: const AppointmentDetailsScreen(appointmentId: 1)),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Time not set'), findsOneWidget);
      expect(find.text('Dr. Synthetic'), findsOneWidget);
      expect(find.text('Not specified'), findsNothing);
      expect(find.text('Hospital / clinic'), findsNothing);
      for (final (t, style) in spans(tester)) {
        expect(style.fontStyle, isNot(FontStyle.italic), reason: t);
      }
      // One main action (Set reminder); Edit once; Delete only in the menu.
      expect(find.byType(FilledButton), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Delete scheduled visit'), findsNothing);
    });
  });
}

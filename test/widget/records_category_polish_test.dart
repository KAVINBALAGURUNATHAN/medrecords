import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/core/widgets/icon_well.dart';
import 'package:medrecords/core/widgets/motion.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/people/presentation/active_person_widgets.dart';
import 'package:medrecords/features/records/application/records_view_mode.dart';
import 'package:medrecords/features/records/presentation/records_browse_screens.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../core/theme/readability_test.dart' show contrastRatio;
import 'records_browse_test.dart' show RecordsEnv, pumpRecords, recordsWorld, settleRecords;

/// Records "By category" polish: populated vs empty tiles, contrast, FAB
/// clearance, spacing under the view switch and the Viewing pill's place.
/// Synthetic names only.
const _phone = Size(360, 720);

Finder _inTile(String key, Finder matching) =>
    find.descendant(of: find.byKey(ValueKey(key)), matching: matching);

Text _countText(WidgetTester tester, String tileKey) =>
    tester.widget<Text>(_inTile(tileKey, find.byKey(const ValueKey('recordCount'))));

void main() {
  setUpAll(initAppDateFormatting);

  group('populated vs empty categories', () {
    testWidgets('a category with records: navy semibold count after a dot; empty: muted, greyed well', (tester) async {
      // Test Ravi has one lab test and nothing else.
      await pumpRecords(tester, const RecordsTab(), person: const PersonFilter.person(2));

      final full = _countText(tester, 'categoryTile-labReports');
      expect(full.data, '1 record');
      expect(full.style!.color, AppColors.navy);
      expect(full.style!.fontWeight, FontWeight.w600);
      expect(_inTile('categoryTile-labReports', find.byKey(const ValueKey('recordCountDot'))), findsOneWidget);
      final fullWell = tester.widget<IconWell>(_inTile('categoryTile-labReports', find.byType(IconWell)));
      expect(fullWell.color, AppColors.primary);
      expect(fullWell.background, AppColors.lightBlue);

      final empty = _countText(tester, 'categoryTile-otherDocuments');
      expect(empty.data, 'No records');
      expect(empty.style!.color, AppColors.textSecondary);
      expect(empty.style!.fontWeight, isNot(FontWeight.w600));
      expect(_inTile('categoryTile-otherDocuments', find.byKey(const ValueKey('recordCountDot'))), findsNothing);
      final emptyWell = tester.widget<IconWell>(_inTile('categoryTile-otherDocuments', find.byType(IconWell)));
      expect(emptyWell.color, AppColors.textSecondary);
      expect(emptyWell.background, AppColors.hairline);

      // The title keeps full contrast on an empty tile.
      final title = tester.widget<Text>(_inTile('categoryTile-otherDocuments', find.text('Other documents')));
      expect(contrastRatio(title.style!.color!, AppColors.card), greaterThanOrEqualTo(4.5));

      // The dot is decorative: the words carry the meaning for screen readers.
      final semantics = tester.ensureSemantics();
      expect(find.bySemanticsLabel(RegExp('1 record')), findsWidgets);
      semantics.dispose();

      // "All records by hospital" counts every record and is populated too.
      expect(_countText(tester, 'allByHospitalTile').style!.fontWeight, FontWeight.w600);
    });

    testWidgets('an empty category still opens its empty state', (tester) async {
      await pumpRecords(tester, const RecordsTab(), person: const PersonFilter.person(2));
      final tile = find.byKey(const ValueKey('categoryTile-otherDocuments'));
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await settleRecords(tester);
      expect(find.text('Nothing in this category yet'), findsOneWidget);
    });
  });

  group('contrast on the card surface (WCAG AA)', () {
    // The app has one (light) theme; there is no dark theme to check.
    test('count, description and title colours are at least 4.5:1 on card and background', () {
      for (final (name, fg) in [
        ('textSecondary (description, "No records")', AppColors.textSecondary),
        ('navy (count with records, title)', AppColors.navy),
      ]) {
        for (final bg in [AppColors.card, AppColors.background]) {
          expect(contrastRatio(fg, bg), greaterThanOrEqualTo(4.5), reason: '$name on $bg');
        }
      }
      expect(AppTheme.light().brightness, Brightness.light);
    });
  });

  group('layout at 360dp', () {
    for (final tamil in [false, true]) {
      final lang = tamil ? 'Tamil' : 'English';

      testWidgets('$lang 1.6x: the last tile scrolls fully above the Add record button', (tester) async {
        tester.view.padding = const FakeViewPadding(bottom: 34);
        await pumpRecords(
          tester,
          const RecordsTab(),
          person: const PersonFilter.person(1),
          tamil: tamil,
          textScale: 1.6,
          size: _phone,
        );
        await tester.drag(find.byType(ListView).last, const Offset(0, -5000));
        await settleRecords(tester);
        final last = tester.getRect(find.byKey(const ValueKey('allByHospitalTile')));
        final fab = tester.getRect(find.byType(FloatingActionButton));
        expect(last.bottom, lessThanOrEqualTo(fab.top));
        expect(tester.takeException(), isNull);
      });

      testWidgets('$lang 1.6x: Timeline\'s last entry scrolls fully above the Add record button', (tester) async {
        tester.view.padding = const FakeViewPadding(bottom: 34);
        final env = recordsWorld();
        final mode = RecordsViewMode.inMemory();
        await mode.select(RecordsView.timeline);
        await pumpRecords(
          tester,
          const RecordsTab(),
          env: RecordsEnv(env.world, env.docs, env.active, mode),
          person: const PersonFilter.person(1),
          tamil: tamil,
          textScale: 1.6,
          size: _phone,
        );
        final list = find.byType(ListView).last;
        final position = tester.state<ScrollableState>(find.descendant(of: list, matching: find.byType(Scrollable))).position;
        // Jump until the lazily measured end stops moving.
        for (var i = 0; i < 5; i++) {
          position.jumpTo(position.maxScrollExtent);
          await settleRecords(tester);
        }
        final last = tester.getRect(find.descendant(of: list, matching: find.byType(StaggerItem)).last);
        final fab = tester.getRect(find.byType(FloatingActionButton));
        expect(last.bottom, lessThanOrEqualTo(fab.top));
        expect(tester.takeException(), isNull);
      });

      testWidgets('$lang 1.6x: more space between the view switch and the first card', (tester) async {
        await pumpRecords(
          tester,
          const RecordsTab(),
          person: const PersonFilter.person(1),
          tamil: tamil,
          textScale: 1.6,
          size: const Size(360, 2400),
        );
        final segment = tester.getRect(find.byKey(const ValueKey('recordsView-byCategory')));
        final first = tester.getRect(find.byKey(const ValueKey('categoryTile-labReports')));
        // Switch frame (4 + 1) + its bottom margin (12) + list top padding (8).
        expect(first.top - segment.bottom, greaterThanOrEqualTo(AppSpacing.xl));
      });

      testWidgets('$lang 1.6x: the Viewing pill sits at the end (right) of the header row', (tester) async {
        await pumpRecords(
          tester,
          const RecordsTab(),
          person: const PersonFilter.person(1),
          tamil: tamil,
          textScale: 1.6,
          size: _phone,
        );
        final pill = tester.getRect(find.byKey(const ValueKey('activePersonPill')));
        expect(pill.right, moreOrLessEquals(_phone.width - AppSpacing.screen, epsilon: 0.5));
        expect(pill.height, greaterThanOrEqualTo(48));
        final appBar = tester.getRect(find.byType(AppBar));
        final switchTop = tester.getRect(find.byType(RecordsModeSwitch)).top;
        expect(pill.top, greaterThanOrEqualTo(appBar.bottom));
        expect(pill.bottom, lessThanOrEqualTo(switchTop));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Viewing pill', () {
    final long = Person(
      id: 9,
      name: 'Kanimozhi Ramasubramanian Venkataraghavan Chandrasekaran',
      createdAt: DateTime(2026, 1, 1),
    );

    // Test glyphs are square (1em wide): a short name leaves room beside the pill.
    final short = Person(id: 3, name: 'R', createdAt: DateTime(2026, 1, 1));

    Future<void> pumpBar(
      WidgetTester tester, {
      required bool tamil,
      Person? person,
      Widget? trailing,
      double textScale = 1.6,
    }) async {
      final shown = person ?? long;
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final locale = tamil ? AppLanguages.tamil : AppLanguages.english;
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        supportedLocales: AppLanguages.supported,
        localizationsDelegates: appLocalizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: Column(children: [
            ActivePersonBar(
              people: [shown],
              selected: PersonFilter.person(shown.id),
              onSelected: (_) {},
              trailing: trailing,
            ),
          ]),
        ),
      ));
      await tester.pump();
    }

    for (final tamil in [false, true]) {
      final lang = tamil ? 'Tamil' : 'English';

      testWidgets('$lang 1.6x: a long name is cut with an ellipsis; full name in tooltip and semantics', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpBar(tester, tamil: tamil);
        expect(tester.takeException(), isNull);
        final l = lookupAppLocalizations(tamil ? AppLanguages.tamil : AppLanguages.english);
        final label = tester.widget<Text>(find.text(l.peopleViewing(long.name)));
        expect(label.maxLines, 1);
        expect(label.overflow, TextOverflow.ellipsis);
        final pill = tester.getRect(find.byKey(const ValueKey('activePersonPill')));
        expect(pill.right, moreOrLessEquals(_phone.width - AppSpacing.screen, epsilon: 0.5));
        expect(pill.left, greaterThanOrEqualTo(AppSpacing.screen - 0.5));
        expect(pill.height, greaterThanOrEqualTo(48));
        expect(tester.widget<Tooltip>(find.byType(Tooltip)).message, l.peopleViewing(long.name));
        expect(find.bySemanticsLabel(l.peopleViewingSemantics(long.name)), findsOneWidget);
        semantics.dispose();
      });
    }

    testWidgets('a trailing action goes before the pill, which stays at the end', (tester) async {
      await pumpBar(
        tester,
        tamil: false,
        person: short,
        textScale: 1,
        trailing: const SizedBox(key: ValueKey('trailing'), width: 40, height: 48),
      );
      final pill = tester.getRect(find.byKey(const ValueKey('activePersonPill')));
      final trailing = tester.getRect(find.byKey(const ValueKey('trailing')));
      expect(pill.right, moreOrLessEquals(_phone.width - AppSpacing.screen, epsilon: 0.5));
      expect(trailing.right, lessThanOrEqualTo(pill.left + 0.5));
      expect(trailing.center.dy, moreOrLessEquals(pill.center.dy, epsilon: 0.5));
      expect(tester.takeException(), isNull);
    });
  });
}

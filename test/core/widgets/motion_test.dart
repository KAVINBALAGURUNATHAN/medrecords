import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/core/widgets/motion.dart';

Widget _app(Widget child, {bool reduceMotion = false}) => MaterialApp(
      theme: AppTheme.light(),
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: c!,
      ),
      home: Scaffold(body: Center(child: child)),
    );

double _scaleOf(WidgetTester tester) {
  final scale = find.descendant(of: find.byType(PressScale), matching: find.byType(AnimatedScale));
  if (scale.evaluate().isEmpty) return 1;
  final transform = tester.widget<ScaleTransition>(
    find.descendant(of: scale, matching: find.byType(ScaleTransition)),
  );
  return transform.scale.value;
}

/// Opacity and vertical offset of the [i]th item of a stagger list.
(double, double) _itemState(WidgetTester tester, String text) {
  final item = find.ancestor(of: find.text(text), matching: find.byType(StaggerItem));
  final fades = find.descendant(of: item, matching: find.byType(FadeTransition));
  final opacity = fades.evaluate().isEmpty ? 1.0 : tester.widget<FadeTransition>(fades.first).opacity.value;
  final moves = find.descendant(of: item, matching: find.byType(Transform));
  final dy = moves.evaluate().isEmpty ? 0.0 : tester.widget<Transform>(moves.first).transform.getTranslation().y;
  return (opacity, dy);
}

class _List extends StatelessWidget {
  const _List({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => StaggerScope(
        child: ListView(
          children: [
            for (var i = 0; i < count; i++) StaggerItem(index: i, child: SizedBox(height: 40, child: Text('Item $i'))),
          ],
        ),
      );
}

void main() {
  group('motion tokens', () {
    test('UI motion stays at or under 300ms; presses are quick', () {
      for (final d in [AppMotion.press, AppMotion.small, AppMotion.page, AppMotion.pageIn, AppMotion.pageOut]) {
        expect(d.inMilliseconds, lessThanOrEqualTo(300));
      }
      expect(AppMotion.press.inMilliseconds, 120);
      expect(AppMotion.tab.inMilliseconds, lessThanOrEqualTo(150));
      // Ease-out for entering: the curve is already most of the way there early.
      expect(AppMotion.enter.transform(0.25), greaterThan(0.6));
      expect(AppMotion.pressScale, 0.97);
    });
  });

  group('PressScale', () {
    testWidgets('scales to 0.97 while pressed and back on release', (tester) async {
      await tester.pumpWidget(_app(PressScale(child: FilledButton(onPressed: () {}, child: const Text('Save')))));
      expect(_scaleOf(tester), 1);
      final gesture = await tester.startGesture(tester.getCenter(find.text('Save')));
      await tester.pumpAndSettle();
      expect(_scaleOf(tester), closeTo(0.97, 0.001));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_scaleOf(tester), 1);
    });

    testWidgets('a scroll that starts on the card releases the press', (tester) async {
      await tester.pumpWidget(_app(PressScale(child: FilledButton(onPressed: () {}, child: const Text('Save')))));
      final gesture = await tester.startGesture(tester.getCenter(find.text('Save')));
      await tester.pump(const Duration(milliseconds: 200));
      await gesture.moveBy(const Offset(0, 40));
      await tester.pumpAndSettle();
      expect(_scaleOf(tester), 1);
      await gesture.up();
    });

    testWidgets('no scaling with reduced motion or when disabled', (tester) async {
      await tester.pumpWidget(_app(
        PressScale(child: FilledButton(onPressed: () {}, child: const Text('Save'))),
        reduceMotion: true,
      ));
      expect(find.byType(AnimatedScale), findsNothing);
      await tester.pumpWidget(_app(const PressScale(enabled: false, child: Text('Off'))));
      expect(find.byType(AnimatedScale), findsNothing);
    });
  });

  group('StaggerItem', () {
    testWidgets('fades up once, 40ms apart, at most 8 items', (tester) async {
      await tester.pumpWidget(_app(const SizedBox(height: 600, child: _List(count: 12))));
      final (o0, dy0) = _itemState(tester, 'Item 0');
      expect(o0, lessThan(1));
      expect(dy0, greaterThan(0));
      // Later items start later.
      await tester.pump(const Duration(milliseconds: 100));
      expect(_itemState(tester, 'Item 0').$1, greaterThan(_itemState(tester, 'Item 5').$1));
      // Beyond the first 8: no animation at all.
      expect(_itemState(tester, 'Item 9'), (1.0, 0.0));
      await tester.pumpAndSettle();
      expect(_itemState(tester, 'Item 5'), (1.0, 0.0));

      // A rebuild (new data, same list) never replays the entrance.
      await tester.pumpWidget(_app(const SizedBox(height: 600, child: _List(count: 13))));
      expect(_itemState(tester, 'Item 0'), (1.0, 0.0));
      expect(_itemState(tester, 'Item 12'), (1.0, 0.0));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('items stay tappable while they fade in', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_app(StaggerScope(
        child: StaggerItem(index: 3, child: TextButton(onPressed: () => taps++, child: const Text('Tap'))),
      )));
      await tester.tap(find.text('Tap'));
      expect(taps, 1);
    });

    testWidgets('reduced motion: a fade only, no movement', (tester) async {
      await tester.pumpWidget(_app(const SizedBox(height: 600, child: _List(count: 3)), reduceMotion: true));
      final (_, dy) = _itemState(tester, 'Item 1');
      expect(dy, 0);
      await tester.pumpAndSettle();
      expect(_itemState(tester, 'Item 1').$1, 1);
    });
  });

  group('page transition', () {
    Future<void> openPage(WidgetTester tester, {required bool reduceMotion}) async {
      await tester.pumpWidget(_app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('Next page'))),
            ),
            child: const Text('Open'),
          ),
        ),
        reduceMotion: reduceMotion,
      ));
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
    }

    double rise(WidgetTester tester) {
      final t = find.ancestor(of: find.text('Next page'), matching: find.byType(Transform));
      if (t.evaluate().isEmpty) return 0;
      return tester.widgetList<Transform>(t).map((w) => w.transform.getTranslation().y).reduce((a, b) => a + b);
    }

    testWidgets('fades in while rising a few pixels, done within 220ms', (tester) async {
      await openPage(tester, reduceMotion: false);
      expect(rise(tester), inExclusiveRange(0, AppMotion.rise + 0.01));
      await tester.pump(const Duration(milliseconds: 170));
      await tester.pump();
      expect(rise(tester), closeTo(0, 0.01));
    });

    testWidgets('reduced motion: fade only', (tester) async {
      await openPage(tester, reduceMotion: true);
      expect(rise(tester), 0);
      await tester.pumpAndSettle();
      expect(find.text('Next page'), findsOneWidget);
    });
  });

  group('dialogs', () {
    testWidgets('scale up from 0.96 while fading in; reduced motion fades only', (tester) async {
      for (final reduce in [false, true]) {
        await tester.pumpWidget(_app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showAppDialog<void>(
                context: context,
                builder: (_) => const AlertDialog(content: Text('Hello')),
              ),
              child: const Text('Open'),
            ),
          ),
          reduceMotion: reduce,
        ));
        await tester.tap(find.text('Open'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));
        final scales = find.ancestor(of: find.text('Hello'), matching: find.byType(ScaleTransition));
        if (reduce) {
          expect(scales, findsNothing);
        } else {
          final s = tester.widget<ScaleTransition>(scales.first).scale.value;
          expect(s, inInclusiveRange(0.96, 1.0));
        }
        await tester.pumpAndSettle();
        expect(find.text('Hello'), findsOneWidget);
        Navigator.of(tester.element(find.text('Hello'))).pop();
        await tester.pumpAndSettle();
      }
    });
  });
}

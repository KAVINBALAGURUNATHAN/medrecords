import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The "Viewing: …" pill at the top of a tab.
final activePersonPill = find.byKey(const ValueKey('activePersonPill'));

/// The Family card on Today (its chips choose the person).
final todayFamilyCard = find.byKey(const ValueKey('todayFamily'));

/// Opens the person switcher and picks [label] ("Everyone", a person's
/// name, "Unassigned"; or the Tamil labels). On Today, taps the Family
/// card's chip with that name instead.
Future<void> switchPerson(WidgetTester tester, String label) async {
  // Today's list is lazy: scroll back to the top to bring the card back.
  final vertical = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down);
  for (var i = 0; i < 20 && activePersonPill.evaluate().isEmpty && todayFamilyCard.evaluate().isEmpty; i++) {
    if (vertical.evaluate().isEmpty) break;
    await tester.drag(vertical.first, const Offset(0, 600));
    await tester.pumpAndSettle();
  }
  if (activePersonPill.evaluate().isEmpty && todayFamilyCard.evaluate().isNotEmpty) {
    final chip = find.descendant(of: todayFamilyCard, matching: find.text(label)).first;
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
    return;
  }
  final pill = activePersonPill.first;
  await tester.ensureVisible(pill);
  await tester.pumpAndSettle();
  await tester.tap(pill);
  await tester.pumpAndSettle();
  final option = find.descendant(of: find.byType(BottomSheet), matching: find.text(label)).first;
  await tester.ensureVisible(option);
  await tester.pumpAndSettle();
  await tester.tap(option);
  await tester.pumpAndSettle();
}

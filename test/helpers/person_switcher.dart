import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The "Viewing: …" pill at the top of a tab.
final activePersonPill = find.byKey(const ValueKey('activePersonPill'));

/// Opens the person switcher and picks [label] ("Everyone", a person's
/// name, "Unassigned"; or the Tamil labels). Replaces tapping a person chip.
Future<void> switchPerson(WidgetTester tester, String label) async {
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

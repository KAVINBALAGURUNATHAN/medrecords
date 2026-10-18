import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Drives the open Material time picker (12-hour clock): switches to text
/// input, types [hour] (0-23) and [minute], sets AM/PM and confirms.
Future<void> pickTimeInPicker(WidgetTester tester, int hour, int minute) async {
  final dialog = find.byType(Dialog);
  expect(dialog, findsOneWidget, reason: 'no time picker is open');
  final ml = MaterialLocalizations.of(tester.element(dialog));
  final keyboard = find.descendant(of: dialog, matching: find.byIcon(Icons.keyboard_outlined));
  if (keyboard.evaluate().isNotEmpty) {
    await tester.tap(keyboard);
    await tester.pumpAndSettle();
  }
  final fields = find.descendant(of: dialog, matching: find.byType(TextField));
  final h12 = hour % 12 == 0 ? 12 : hour % 12;
  await tester.enterText(fields.at(0), '$h12');
  await tester.enterText(fields.at(1), minute.toString().padLeft(2, '0'));
  final period = hour < 12 ? ml.anteMeridiemAbbreviation : ml.postMeridiemAbbreviation;
  await tester.tap(find.descendant(of: dialog, matching: find.text(period)));
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: dialog, matching: find.text(ml.okButtonLabel)));
  await tester.pumpAndSettle();
}

/// Confirms the open time picker without changing its time.
Future<void> acceptTimePicker(WidgetTester tester) async {
  final dialog = find.byType(Dialog);
  final ml = MaterialLocalizations.of(tester.element(dialog));
  await tester.tap(find.descendant(of: dialog, matching: find.text(ml.okButtonLabel)));
  await tester.pumpAndSettle();
}

/// Closes the open time picker with Cancel.
Future<void> cancelTimePicker(WidgetTester tester) async {
  final dialog = find.byType(Dialog);
  final ml = MaterialLocalizations.of(tester.element(dialog));
  await tester.tap(find.descendant(of: dialog, matching: find.text(ml.cancelButtonLabel)));
  await tester.pumpAndSettle();
}

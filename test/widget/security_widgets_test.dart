import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/backup/application/backup_actions.dart';
import 'package:medrecords/features/backup/data/backup_container.dart';
import 'package:medrecords/features/backup/data/backup_service.dart';
import 'package:medrecords/features/backup/presentation/backup_restore_screen.dart';
import 'package:medrecords/features/security/application/app_lock_controller.dart';
import 'package:medrecords/features/security/data/device_authenticator.dart';
import 'package:medrecords/features/security/presentation/lock_screen.dart';
import 'package:medrecords/features/security/presentation/security_scope.dart';
import 'package:medrecords/features/security/presentation/security_section.dart';

import '../helpers/fake_security.dart';
import '../helpers/memory_secret_store.dart';

class _Preview implements RestorePreview {
  @override
  final counts = const BackupCounts(documents: 12, people: 3, files: 11);
  @override
  final createdAt = DateTime(2026, 9, 30);
}

class _FakeBackupActions implements BackupActions {
  final created = <String>[];
  final prepareErrors = <Object>[];
  final passwordsTried = <String>[];
  bool applied = false;
  bool discarded = false;

  @override
  Future<File> createBackup(String password) async {
    created.add(password);
    return File('MedRecords-backup-2026-10-05.mrbak');
  }

  @override
  Future<void> share(File backup, {Rect? origin}) async {}

  @override
  Future<bool> saveToDevice(File backup) async => true;

  @override
  Future<void> discardBackupFile(File backup) async {}

  @override
  Future<File?> pickBackupFile() async => File('picked.mrbak');

  @override
  Future<RestorePreview> prepareRestore(File backup, String password) async {
    passwordsTried.add(password);
    if (prepareErrors.isNotEmpty) throw prepareErrors.removeAt(0);
    return _Preview();
  }

  @override
  Future<BackupCounts> applyRestore(RestorePreview restore) async {
    applied = true;
    return restore.counts;
  }

  @override
  Future<void> discardRestore(RestorePreview restore) async => discarded = true;
}

void main() {
  late FakeAuthenticator auth;
  late AppLockController lock;

  setUp(() async {
    auth = FakeAuthenticator();
    lock = AppLockController(
      settingsStore: MemorySecretStore(),
      authenticator: auth,
      secureWindow: FakeSecureWindow(),
      coverWhenInactive: false,
    );
    await lock.load();
  });

  testWidgets('lock screen covers every route, including one pushed later (e.g. a share)', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    // Simulate a cold start with the lock on.
    final locked = AppLockController(
      settingsStore: MemorySecretStore()..values['app_lock.enabled'] = 'true',
      authenticator: auth,
      secureWindow: FakeSecureWindow(),
      coverWhenInactive: false,
    );
    await locked.load();
    expect(locked.locked, isTrue);

    var tapped = false;
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigatorKey,
      theme: AppTheme.light(),
      builder: (context, child) => AppLockGate(controller: locked, child: child!),
      home: const Scaffold(body: Text('Timeline')),
    ));
    navigatorKey.currentState!.push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(body: TextButton(onPressed: () => tapped = true, child: const Text('Shared document'))),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Medical Records is locked'), findsOneWidget);
    await tester.tap(find.text('Shared document'), warnIfMissed: false);
    expect(tapped, isFalse, reason: 'content under the lock cannot be used');

    auth.next = DeviceAuthResult.failed;
    await tester.tap(find.text('Unlock'));
    await tester.pump();
    expect(find.text('Medical Records is locked'), findsOneWidget);

    auth.next = DeviceAuthResult.success;
    await tester.tap(find.text('Unlock'));
    await tester.pump();
    expect(find.text('Medical Records is locked'), findsNothing);
    await tester.tap(find.text('Shared document'));
    expect(tapped, isTrue);
  });

  Future<void> pumpSection(WidgetTester tester, {BackupActions? backup}) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: SecurityScope(
        lock: lock,
        backup: backup,
        child: const Scaffold(body: SingleChildScrollView(child: SecuritySection())),
      ),
    ));
  }

  testWidgets('app lock toggle: no device lock explains and stays off', (tester) async {
    auth.available = false;
    await pumpSection(tester);
    expect(find.text('App lock'), findsOneWidget);
    await tester.tap(find.byType(Switch).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Set up a screen lock first'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(lock.enabled, isFalse);
    expect(find.text('After 1 minute'), findsNothing);
  });

  testWidgets('app lock toggle on shows delay choices and hide-in-recents', (tester) async {
    await pumpSection(tester);
    await tester.tap(find.byType(Switch).first);
    await tester.pump();
    expect(lock.enabled, isTrue);
    expect(find.text('Immediately'), findsOneWidget);
    expect(find.text('After 1 minute'), findsOneWidget);
    expect(find.text('After 5 minutes'), findsOneWidget);
    expect(find.text('Hide in recent apps'), findsOneWidget);
    await tester.tap(find.text('After 5 minutes'));
    await tester.pump();
    expect(lock.delay, LockDelay.fiveMinutes);
  });

  testWidgets('backup: password must be 8+ characters and entered twice', (tester) async {
    final actions = _FakeBackupActions();
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: BackupRestoreScreen(actions: actions)));
    await tester.tap(find.text('Create backup'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('cannot be recovered'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('backup_password')), 'short');
    await tester.enterText(find.byKey(const Key('backup_password_repeat')), 'short');
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, 'Create backup')));
    await tester.pump();
    expect(find.text('Use at least 8 characters'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('backup_password')), 'long enough 1');
    await tester.enterText(find.byKey(const Key('backup_password_repeat')), 'long enough 2');
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, 'Create backup')));
    await tester.pump();
    expect(find.text('The passwords do not match'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('backup_password_repeat')), 'long enough 1');
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, 'Create backup')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(actions.created, ['long enough 1']);
    expect(find.textContaining('Backup ready: MedRecords-backup-2026-10-05.mrbak'), findsOneWidget);
    expect(find.text('Share…'), findsOneWidget);
    expect(find.text('Save to device…'), findsOneWidget);
  });

  testWidgets('restore: wrong password message, then counts and replace confirmation', (tester) async {
    final actions = _FakeBackupActions()..prepareErrors.add(const WrongBackupPasswordException());
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: BackupRestoreScreen(actions: actions)));
    await tester.tap(find.text('Restore from backup…'));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.enterText(find.byKey(const Key('restore_password')), 'not it');
    await tester.tap(find.text('Open backup'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Wrong password'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.enterText(find.byKey(const Key('restore_password')), 'the right one');
    await tester.tap(find.text('Open backup'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(actions.passwordsTried, ['not it', 'the right one']);
    expect(find.text('Replace all records?'), findsOneWidget);
    expect(find.text('• 12 records'), findsOneWidget);
    expect(find.text('• 3 family members'), findsOneWidget);
    expect(find.text('• 11 document files'), findsOneWidget);
    expect(find.textContaining('This replaces all records on this phone'), findsOneWidget);

    await tester.tap(find.text('Replace'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(actions.applied, isTrue);
    expect(find.textContaining('Restore complete'), findsOneWidget);
  });

  testWidgets('restore: cancelling the confirmation discards the staged backup', (tester) async {
    final actions = _FakeBackupActions();
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: BackupRestoreScreen(actions: actions)));
    await tester.tap(find.text('Restore from backup…'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byKey(const Key('restore_password')), 'whatever1');
    await tester.tap(find.text('Open backup'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Cancel'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(actions.applied, isFalse);
    expect(actions.discarded, isTrue);
  });

  testWidgets('restore errors are explained', (tester) async {
    expect(restoreErrorMessage(const DamagedBackupException()), contains('damaged'));
    expect(restoreErrorMessage(const NewerBackupException()), contains('newer version'));
    expect(restoreErrorMessage(const InvalidBackupFileException('x')), contains('not a Medical Records backup'));
  });
}

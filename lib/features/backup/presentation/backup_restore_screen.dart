import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/section_header.dart';
import '../application/backup_actions.dart';
import '../data/backup_container.dart';
import '../data/backup_service.dart';

/// Settings → Backup & restore.
class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key, required this.actions});

  final BackupActions actions;

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  bool _working = false;
  String? _workingLabel;
  File? _backup;
  String? _backupMessage;
  String? _restoreMessage;
  bool _restoreSucceeded = false;

  BackupActions get _actions => widget.actions;

  @override
  void dispose() {
    final file = _backup;
    if (file != null) _actions.discardBackupFile(file);
    super.dispose();
  }

  Future<T?> _run<T>(String label, Future<T> Function() task) async {
    setState(() {
      _working = true;
      _workingLabel = label;
    });
    try {
      return await task();
    } finally {
      if (mounted) {
        setState(() {
          _working = false;
          _workingLabel = null;
        });
      }
    }
  }

  // ---- Backup -------------------------------------------------------------

  Future<void> _createBackup() async {
    final password = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const BackupPasswordDialog(),
    );
    if (password == null || !mounted) return;
    setState(() => _backupMessage = null);
    try {
      final file = await _run('Encrypting backup…', () => _actions.createBackup(password));
      if (!mounted) return;
      setState(() => _backup = file);
    } catch (e) {
      AppLogger.error('backup_ui', e);
      if (mounted) setState(() => _backupMessage = 'The backup could not be created. Please try again.');
    }
  }

  Future<void> _share(BuildContext buttonContext) async {
    final file = _backup;
    if (file == null) return;
    final box = buttonContext.findRenderObject() as RenderBox?;
    final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    try {
      await _actions.share(file, origin: origin);
    } catch (e) {
      AppLogger.error('backup_share', e);
      if (mounted) setState(() => _backupMessage = 'Sharing failed. Try “Save to device” instead.');
    }
  }

  Future<void> _save() async {
    final file = _backup;
    if (file == null) return;
    try {
      final saved = await _actions.saveToDevice(file);
      if (mounted && saved) setState(() => _backupMessage = 'Backup saved.');
    } catch (e) {
      AppLogger.error('backup_save', e);
      if (mounted) setState(() => _backupMessage = 'Saving failed. Try “Share” instead.');
    }
  }

  Future<void> _doneWithBackup() async {
    final file = _backup;
    setState(() {
      _backup = null;
      _backupMessage = null;
    });
    if (file != null) await _actions.discardBackupFile(file);
  }

  // ---- Restore ------------------------------------------------------------

  Future<void> _restore() async {
    setState(() {
      _restoreMessage = null;
      _restoreSucceeded = false;
    });
    final File? file;
    try {
      file = await _actions.pickBackupFile();
    } catch (e) {
      AppLogger.error('backup_pick', e);
      setState(() => _restoreMessage = 'The file could not be opened.');
      return;
    }
    if (file == null || !mounted) return;

    RestorePreview? preview;
    while (preview == null) {
      if (!mounted) return;
      final password = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const RestorePasswordDialog(),
      );
      if (password == null || !mounted) return;
      try {
        preview = await _run('Checking backup…', () => _actions.prepareRestore(file!, password));
      } on WrongBackupPasswordException {
        if (!mounted) return;
        await _showMessage('Wrong password', 'That password does not open this backup. Check it and try again.');
      } catch (e) {
        if (mounted) setState(() => _restoreMessage = restoreErrorMessage(e));
        return;
      }
    }
    if (!mounted) {
      await _actions.discardRestore(preview);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _ConfirmRestoreDialog(preview: preview!),
    );
    if (confirmed != true || !mounted) {
      await _actions.discardRestore(preview);
      return;
    }
    try {
      final counts = await _run('Restoring…', () => _actions.applyRestore(preview!));
      if (!mounted || counts == null) return;
      setState(() {
        _restoreSucceeded = true;
        _restoreMessage = 'Restore complete: ${_countsText(counts)}.';
      });
    } catch (e) {
      AppLogger.error('backup_restore_ui', e);
      await _actions.discardRestore(preview);
      if (mounted) setState(() => _restoreMessage = 'Restore failed. Your current records were not changed.');
    }
  }

  Future<void> _showMessage(String title, String text) => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(text),
          actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK'))],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    return PopScope(
      canPop: !_working,
      child: Scaffold(
        appBar: AppBar(title: const Text('Backup & restore')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            const SectionHeader('Backup'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Saves all records, family members and document files into one file, '
                      'encrypted with a password you choose. Keep it somewhere safe, for example '
                      'on a computer or a USB drive. The app does not upload it anywhere.',
                      style: muted,
                    ),
                    const SizedBox(height: 16),
                    if (_backup == null)
                      PrimaryButton(
                        label: 'Create backup',
                        icon: Icons.backup_outlined,
                        loading: _working && _workingLabel == 'Encrypting backup…',
                        loadingLabel: 'Encrypting backup…',
                        onPressed: _working ? null : _createBackup,
                      )
                    else ...[
                      Row(
                        children: [
                          const Icon(Icons.check_circle_outline, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Backup ready: ${_backup!.uri.pathSegments.last}',
                              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Builder(
                        builder: (buttonContext) => PrimaryButton(
                          label: 'Share…',
                          icon: Icons.ios_share,
                          onPressed: () => _share(buttonContext),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SecondaryButton(label: 'Save to device…', icon: Icons.save_alt, onPressed: _save),
                      const SizedBox(height: 8),
                      TextButton(onPressed: _doneWithBackup, child: const Text('Done')),
                    ],
                    if (_backupMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(_backupMessage!, style: theme.textTheme.bodyMedium),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            const SectionHeader('Restore'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Opens a .mrbak backup file. You will see what it contains before anything '
                      'is changed. Restoring replaces all records on this phone.',
                      style: muted,
                    ),
                    const SizedBox(height: 16),
                    SecondaryButton(
                      label: 'Restore from backup…',
                      icon: Icons.restore,
                      onPressed: _working ? null : _restore,
                    ),
                    if (_working && _workingLabel != 'Encrypting backup…') ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                          const SizedBox(width: 12),
                          Text(_workingLabel ?? ''),
                        ],
                      ),
                    ],
                    if (_restoreMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _restoreMessage!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: _restoreSucceeded ? AppColors.primary : AppColors.errorStrong,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _countsText(BackupCounts c) =>
    '${c.documents} ${c.documents == 1 ? 'record' : 'records'}, '
    '${c.people} ${c.people == 1 ? 'family member' : 'family members'}, '
    '${c.files} ${c.files == 1 ? 'document file' : 'document files'}';

/// User-facing text for a failed restore preparation.
String restoreErrorMessage(Object e) => switch (e) {
      WrongBackupPasswordException() => 'Wrong password. Check it and try again.',
      DamagedBackupException() => 'This backup file is damaged or was changed, so it cannot be restored. '
          'Your current records were not changed.',
      NewerBackupException() => 'This backup was made by a newer version of Medical Records. '
          'Update the app, then restore it.',
      InvalidBackupFileException() => 'This is not a Medical Records backup file.',
      _ => 'The backup could not be read. Your current records were not changed.',
    };

class _ConfirmRestoreDialog extends StatelessWidget {
  const _ConfirmRestoreDialog({required this.preview});

  final RestorePreview preview;

  @override
  Widget build(BuildContext context) {
    final c = preview.counts;
    return AlertDialog(
      title: const Text('Replace all records?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Backup from ${formatLongDate(preview.createdAt.toLocal())} contains:'),
          const SizedBox(height: 8),
          Text('• ${c.documents} ${c.documents == 1 ? 'record' : 'records'}'),
          Text('• ${c.people} ${c.people == 1 ? 'family member' : 'family members'}'),
          Text('• ${c.files} ${c.files == 1 ? 'document file' : 'document files'}'),
          const SizedBox(height: 12),
          const Text(
            'This replaces all records on this phone. Records added since the backup will be removed.',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.errorStrong, foregroundColor: Colors.white),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Replace'),
        ),
      ],
    );
  }
}

/// Asks for a new backup password twice, with the "cannot be recovered"
/// warning. Pops the password, or null when cancelled.
class BackupPasswordDialog extends StatefulWidget {
  const BackupPasswordDialog({super.key});

  @override
  State<BackupPasswordDialog> createState() => _BackupPasswordDialogState();
}

class _BackupPasswordDialogState extends State<BackupPasswordDialog> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _repeat = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) Navigator.of(context).pop(_password.text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Choose a backup password'),
      content: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.lightBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'This password cannot be recovered. Without it the backup cannot be opened, '
                  'by you or by anyone else. Anyone who knows it can open the backup.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.navy),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('backup_password'),
                controller: _password,
                obscureText: _obscure,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: 'Password (at least 8 characters)',
                  suffixIcon: IconButton(
                    tooltip: _obscure ? 'Show password' : 'Hide password',
                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (v) => (v ?? '').length < BackupFormat.minPasswordLength
                    ? 'Use at least ${BackupFormat.minPasswordLength} characters'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('backup_password_repeat'),
                controller: _repeat,
                obscureText: _obscure,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(labelText: 'Enter the password again'),
                validator: (v) => v != _password.text ? 'The passwords do not match' : null,
                onFieldSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(onPressed: _submit, child: const Text('Create backup')),
      ],
    );
  }
}

class RestorePasswordDialog extends StatefulWidget {
  const RestorePasswordDialog({super.key});

  @override
  State<RestorePasswordDialog> createState() => _RestorePasswordDialogState();
}

class _RestorePasswordDialogState extends State<RestorePasswordDialog> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (_password.text.isNotEmpty) Navigator.of(context).pop(_password.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Backup password'),
      content: TextField(
        key: const Key('restore_password'),
        controller: _password,
        obscureText: true,
        autocorrect: false,
        enableSuggestions: false,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Password used for this backup'),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(onPressed: _submit, child: const Text('Open backup')),
      ],
    );
  }
}

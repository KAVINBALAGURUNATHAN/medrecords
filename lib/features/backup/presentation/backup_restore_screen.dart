import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/label_above.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/section_header.dart';
import '../application/backup_actions.dart';
import '../data/backup_container.dart';
import '../data/backup_service.dart';
import '../../../l10n/l10n.dart';
import '../../../core/widgets/motion.dart';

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
    final password = await showAppDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const BackupPasswordDialog(),
    );
    if (password == null || !mounted) return;
    setState(() => _backupMessage = null);
    try {
      final file = await _run(context.l10n.bkEncrypting, () => _actions.createBackup(password));
      if (!mounted) return;
      setState(() => _backup = file);
    } catch (e) {
      AppLogger.error('backup_ui', e);
      if (mounted) setState(() => _backupMessage = context.l10n.bkCreateFailed);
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
      if (mounted) setState(() => _backupMessage = context.l10n.bkShareFailed);
    }
  }

  Future<void> _save() async {
    final file = _backup;
    if (file == null) return;
    try {
      final saved = await _actions.saveToDevice(file);
      if (mounted && saved) setState(() => _backupMessage = context.l10n.bkSaved);
    } catch (e) {
      AppLogger.error('backup_save', e);
      if (mounted) setState(() => _backupMessage = context.l10n.bkSaveFailed);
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
      setState(() => _restoreMessage = context.l10n.bkFileOpenFailed);
      return;
    }
    if (file == null || !mounted) return;

    RestorePreview? preview;
    while (preview == null) {
      if (!mounted) return;
      final password = await showAppDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const RestorePasswordDialog(),
      );
      if (password == null || !mounted) return;
      try {
        preview = await _run(context.l10n.bkChecking, () => _actions.prepareRestore(file!, password));
      } on WrongBackupPasswordException {
        if (!mounted) return;
        await _showMessage(context.l10n.bkWrongPasswordTitle, context.l10n.bkWrongPasswordBody);
      } catch (e) {
        if (mounted) setState(() => _restoreMessage = restoreErrorMessage(e, l10n: context.l10n));
        return;
      }
    }
    if (!mounted) {
      await _actions.discardRestore(preview);
      return;
    }

    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (_) => _ConfirmRestoreDialog(preview: preview!),
    );
    if (confirmed != true || !mounted) {
      await _actions.discardRestore(preview);
      return;
    }
    try {
      final counts = await _run(context.l10n.bkRestoring, () => _actions.applyRestore(preview!));
      if (!mounted || counts == null) return;
      setState(() {
        _restoreSucceeded = true;
        _restoreMessage = context.l10n.bkRestoreComplete(_countsText(context.l10n, counts));
      });
    } catch (e) {
      AppLogger.error('backup_restore_ui', e);
      await _actions.discardRestore(preview);
      if (mounted) setState(() => _restoreMessage = context.l10n.bkRestoreFailed);
    }
  }

  Future<void> _showMessage(String title, String text) => showAppDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(text),
          actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(context.l10n.ok))],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    return PopScope(
      canPop: !_working,
      child: Scaffold(
        appBar: AppBar(title: Text(context.l10n.bkTitle)),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            SectionHeader(context.l10n.bkBackupHeader),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      context.l10n.bkBackupIntro,
                      style: muted,
                    ),
                    const SizedBox(height: 16),
                    if (_backup == null)
                      PrimaryButton(
                        label: context.l10n.bkCreate,
                        icon: AppIcons.backup,
                        loading: _working && _workingLabel == context.l10n.bkEncrypting,
                        loadingLabel: context.l10n.bkEncrypting,
                        onPressed: _working ? null : _createBackup,
                      )
                    else ...[
                      Row(
                        children: [
                          const Icon(AppIcons.checkCircle, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              context.l10n.bkReady(_backup!.uri.pathSegments.last),
                              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Builder(
                        builder: (buttonContext) => PrimaryButton(
                          label: context.l10n.bkShare,
                          icon: AppIcons.share,
                          onPressed: () => _share(buttonContext),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SecondaryButton(label: context.l10n.bkSaveToDevice, icon: AppIcons.download, onPressed: _save),
                      const SizedBox(height: 8),
                      TextButton(onPressed: _doneWithBackup, child: Text(context.l10n.done)),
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
            SectionHeader(context.l10n.bkRestoreHeader),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      context.l10n.bkRestoreIntro,
                      style: muted,
                    ),
                    const SizedBox(height: 16),
                    SecondaryButton(
                      label: context.l10n.bkRestoreButton,
                      icon: AppIcons.restore,
                      onPressed: _working ? null : _restore,
                    ),
                    if (_working && _workingLabel != context.l10n.bkEncrypting) ...[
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

String _countsText(AppLocalizations l, BackupCounts c) =>
    [l.sumCountRecords(c.documents), l.bkCountPeople(c.people), l.bkCountFiles(c.files)].join(', ');

/// User-facing text for a failed restore preparation.
String restoreErrorMessage(Object e, {AppLocalizations? l10n}) {
  final l = l10n ?? currentL10n;
  return switch (e) {
    WrongBackupPasswordException() => l.bkErrWrongPassword,
    DamagedBackupException() => l.bkErrDamaged,
    NewerBackupException() => l.bkErrNewer,
    InvalidBackupFileException() => l.bkErrInvalid,
    _ => l.bkErrUnreadable,
  };
}

class _ConfirmRestoreDialog extends StatelessWidget {
  const _ConfirmRestoreDialog({required this.preview});

  final RestorePreview preview;

  @override
  Widget build(BuildContext context) {
    final c = preview.counts;
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.bkReplaceTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.bkContains(formatLongDate(preview.createdAt.toLocal()))),
          const SizedBox(height: 8),
          Text('• ${l.sumCountRecords(c.documents)}'),
          Text('• ${l.bkCountPeople(c.people)}'),
          Text('• ${l.bkCountFiles(c.files)}'),
          const SizedBox(height: 12),
          Text(
            l.bkReplaceWarning,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l.cancel)),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.errorStrong, foregroundColor: Colors.white),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l.bkReplace),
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
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.bkChoosePassword),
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
                  l.bkPasswordWarning,
                  style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.navy),
                ),
              ),
              const SizedBox(height: 16),
              LabelAbove(
                top: 0,
                label: l.bkPasswordLabel,
                child: TextFormField(
                  key: const Key('backup_password'),
                  controller: _password,
                  obscureText: _obscure,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    suffixIcon: IconButton(
                      tooltip: _obscure ? l.bkShowPassword : l.bkHidePassword,
                      icon: Icon(_obscure ? AppIcons.visibility : AppIcons.visibilityOff),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  validator: (v) => (v ?? '').length < BackupFormat.minPasswordLength
                      ? l.bkPasswordTooShort(BackupFormat.minPasswordLength)
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              LabelAbove(
                top: 0,
                label: l.bkPasswordRepeat,
                child: TextFormField(
                  key: const Key('backup_password_repeat'),
                  controller: _repeat,
                  obscureText: _obscure,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: const InputDecoration(),
                  validator: (v) => v != _password.text ? l.bkPasswordMismatch : null,
                  onFieldSubmitted: (_) => _submit(),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.cancel)),
        FilledButton(onPressed: _submit, child: Text(l.bkCreate)),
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
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.bkPasswordTitle),
      content: LabelAbove(
        top: 0,
        label: l.bkPasswordUsed,
        child: TextField(
          key: const Key('restore_password'),
          controller: _password,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          autofocus: true,
          decoration: const InputDecoration(),
          onSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.cancel)),
        FilledButton(onPressed: _submit, child: Text(l.bkOpen)),
      ],
    );
  }
}

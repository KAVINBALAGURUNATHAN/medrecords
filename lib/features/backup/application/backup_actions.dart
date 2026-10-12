import 'dart:io';
import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/backup_service.dart';
import '../../../l10n/l10n.dart';

/// Everything the Backup & restore screen does, behind one interface so
/// the screen can be tested without plugins or real encryption.
abstract interface class BackupActions {
  Future<File> createBackup(String password);

  /// Opens the OS share sheet with the (encrypted) backup file.
  Future<void> share(File backup, {Rect? origin});

  /// Opens the OS "save as" dialog. False when the user cancelled.
  Future<bool> saveToDevice(File backup);

  /// Deletes the app's own copy once it was shared or saved.
  Future<void> discardBackupFile(File backup);

  /// Null when the user cancelled the picker.
  Future<File?> pickBackupFile();

  Future<RestorePreview> prepareRestore(File backup, String password);
  Future<BackupCounts> applyRestore(RestorePreview restore);
  Future<void> discardRestore(RestorePreview restore);
}

class DeviceBackupActions implements BackupActions {
  DeviceBackupActions(this._service);

  final BackupService _service;

  static const _outgoingFolder = 'backup_out';

  @override
  Future<File> createBackup(String password) async {
    final temp = await getTemporaryDirectory();
    return _service.createBackup(
      password,
      outputDir: Directory('${temp.path}${Platform.pathSeparator}$_outgoingFolder'),
    );
  }

  @override
  Future<void> share(File backup, {Rect? origin}) async {
    await SharePlus.instance.share(ShareParams(
      files: [XFile(backup.path, mimeType: 'application/octet-stream')],
      title: currentL10n.bkShareTitle,
      sharePositionOrigin: origin,
    ));
  }

  @override
  Future<bool> saveToDevice(File backup) async {
    final uri = await FilePicker.saveFile(
      fileName: backup.uri.pathSegments.last,
      bytes: await backup.readAsBytes(),
      dialogTitle: currentL10n.bkSaveDialogTitle,
    );
    return uri != null;
  }

  @override
  Future<void> discardBackupFile(File backup) async {
    try {
      if (await backup.exists()) await backup.delete();
    } catch (_) {
      // Still being read by the share target; cleared on the next backup.
    }
  }

  @override
  Future<File?> pickBackupFile() async {
    // Any type: Android has no MIME type for .mrbak; the file header is
    // checked when it is opened.
    final picked = await FilePicker.pickFile(type: FileType.any);
    final path = picked?.path;
    return path == null ? null : File(path);
  }

  @override
  Future<RestorePreview> prepareRestore(File backup, String password) async {
    try {
      return await _service.prepareRestore(backup, password);
    } finally {
      await _clearPickerCopy();
    }
  }

  @override
  Future<BackupCounts> applyRestore(RestorePreview restore) => _service.applyRestore(restore as PreparedRestore);

  @override
  Future<void> discardRestore(RestorePreview restore) => _service.discardRestore(restore as PreparedRestore);

  static Future<void> _clearPickerCopy() async {
    try {
      await FilePicker.clearTemporaryFiles();
    } catch (_) {}
  }
}

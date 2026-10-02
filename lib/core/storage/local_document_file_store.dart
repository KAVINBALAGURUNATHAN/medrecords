import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'document_file_store.dart';

/// Plain (unencrypted) file store inside an app-private directory.
///
/// Stored files get random names so the filesystem never carries patient
/// names or other details from the original file name.
class LocalDocumentFileStore implements DocumentFileStore {
  LocalDocumentFileStore(this._root);

  /// Must be app-private, e.g. getApplicationSupportDirectory()/documents.
  final Directory _root;

  static final _random = Random.secure();
  static final _validRef = RegExp(r'^[0-9a-f]{32}\.[a-z0-9]{1,5}$');

  @override
  Future<String> importCopy(String sourcePath,
      {required String extension}) async {
    await _root.create(recursive: true);
    final ref = '${_randomHex(16)}.${extension.toLowerCase()}';
    final target = File(_pathFor(ref));
    await File(sourcePath).copy(target.path);
    return ref;
  }

  @override
  Future<Uint8List> read(String ref) => File(_pathFor(ref)).readAsBytes();

  @override
  Future<void> delete(String ref) async {
    final file = File(_pathFor(ref));
    if (await file.exists()) await file.delete();
  }

  /// Rejects anything that is not a ref we generated, so a corrupted or
  /// malicious DB value can never point outside the store (path traversal).
  String _pathFor(String ref) {
    if (!_validRef.hasMatch(ref)) {
      throw ArgumentError.value(ref, 'ref', 'Invalid document reference');
    }
    return '${_root.path}${Platform.pathSeparator}$ref';
  }

  static String _randomHex(int bytes) => List.generate(
        bytes,
        (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
}

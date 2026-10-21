import 'dart:io';
import 'dart:typed_data';

import '../utils/app_clock.dart';
import 'document_file_store.dart';

/// Plain (unencrypted) file store inside an app-private directory.
///
/// Stored files get random names so the filesystem never carries patient
/// names or other details from the original file name.
class LocalDocumentFileStore implements DocumentFileStore {
  LocalDocumentFileStore(this._root);

  /// Must be app-private, e.g. getApplicationSupportDirectory()/documents.
  final Directory _root;

  @override
  Future<String> importCopy(String sourcePath,
      {required String extension, DateTime? at}) async {
    final ref = DocumentRefs.create(at ?? appNow(), extension);
    final target = File(_pathFor(ref));
    await target.parent.create(recursive: true);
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
    if (!DocumentRefs.isValid(ref)) {
      throw ArgumentError.value(ref, 'ref', 'Invalid document reference');
    }
    return [_root.path, ...ref.split('/')].join(Platform.pathSeparator);
  }
}

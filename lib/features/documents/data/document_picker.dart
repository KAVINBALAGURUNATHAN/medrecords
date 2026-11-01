import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/painting.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/security/app_logger.dart';
import '../domain/document_repository.dart';
import '../domain/medical_document.dart';

enum DocumentSource { camera, pdf, image }

/// A file the user selected but has not saved yet. [path] points at a
/// temporary copy owned by the picker; pass it to
/// DocumentRepository.importDocument, then call [DocumentPicker.discard].
class PickedDocument {
  const PickedDocument._(this.path, this.kind, this._ownedCopy);

  /// A temporary copy the app made itself (e.g. of a file shared from
  /// another app). [DocumentPicker.discard] deletes it, like a camera photo.
  factory PickedDocument.ownedCopy(String path, DocumentFileKind kind) =>
      PickedDocument._(path, kind, true);

  final String path;
  final DocumentFileKind kind;

  /// True for camera photos and [PickedDocument.ownedCopy]: the file at
  /// [path] belongs to the app and is deleted on discard.
  final bool _ownedCopy;
}

/// Wraps the system file picker and camera so screens never handle
/// dart:io or plugin details directly.
class DocumentPicker {
  const DocumentPicker();

  static const _imageExtensions = ['jpg', 'jpeg', 'png', 'webp'];

  /// The camera is only offered where image_picker supports it.
  bool get canScan => Platform.isAndroid || Platform.isIOS;

  /// Returns null if the user cancelled.
  /// Throws [UnsupportedDocumentFormatException] for other file types.
  Future<PickedDocument?> pick(DocumentSource source) async {
    if (source == DocumentSource.camera) {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
      );
      if (photo == null) return null;
      return _toPicked(photo.path, fromCamera: true);
    }

    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions:
          source == DocumentSource.pdf ? const ['pdf'] : _imageExtensions,
    );
    final path = files.firstOrNull?.path;
    if (path == null) return null;
    return _toPicked(path, fromCamera: false);
  }

  /// Several photos from the gallery, in the order picked (empty if the
  /// user cancelled). Throws [UnsupportedDocumentFormatException] when
  /// none of them is a supported image; unsupported ones are left out.
  Future<List<PickedDocument>> pickImages() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: _imageExtensions,
    );
    // The system picker lets the user select one or several files.
    final paths = [for (final f in files) ?f.path];
    final picked = <PickedDocument>[];
    UnsupportedDocumentFormatException? unsupported;
    for (final path in paths) {
      try {
        picked.add(_toPicked(path, fromCamera: false));
      } on UnsupportedDocumentFormatException catch (e) {
        unsupported = e;
      }
    }
    if (picked.isEmpty && unsupported != null) throw unsupported;
    return picked;
  }

  PickedDocument _toPicked(String path, {required bool fromCamera}) {
    final name = path.split(RegExp(r'[/\\]')).last;
    final dot = name.lastIndexOf('.');
    final extension = dot <= 0 ? '' : name.substring(dot + 1).toLowerCase();
    final kind = DocumentFileKind.fromExtension(extension);
    if (kind == null) {
      final picked = PickedDocument._(path, DocumentFileKind.image, fromCamera);
      discard(picked);
      throw UnsupportedDocumentFormatException(extension);
    }
    return PickedDocument._(path, kind, fromCamera);
  }

  /// Preview of a picked image, downscaled to keep memory use low.
  ImageProvider imagePreview(PickedDocument document) =>
      ResizeImage(FileImage(File(document.path)), width: 1200, allowUpscaling: false);

  /// Deletes [document] only if the app made the copy itself (a camera
  /// photo); a gallery pick stays, as other picks may share its cache.
  Future<void> discardIfOwned(PickedDocument document) async {
    if (document._ownedCopy) await discard(document);
  }

  /// Removes the temporary copy (camera photo, shared-file copy or picker
  /// cache), whether the document was saved or not. Never touches the user's own
  /// files: on desktop the picker returns the original path, and only the
  /// picker cache is cleared.
  Future<void> discard(PickedDocument? document) async {
    try {
      if (document != null && document._ownedCopy) {
        final file = File(document.path);
        if (await file.exists()) await file.delete();
      } else if (Platform.isAndroid || Platform.isIOS) {
        await FilePicker.clearTemporaryFiles();
      }
    } catch (e) {
      AppLogger.error('picker_cache_clear', e);
    }
  }
}

import 'dart:async';
import 'dart:io';

import '../../../core/security/app_logger.dart';
import '../../documents/data/document_picker.dart';
import '../../documents/domain/medical_document.dart';
import '../data/share_source.dart';

/// The result of one share from another app: the files that can be
/// reviewed, plus how many were skipped.
class IncomingShare {
  const IncomingShare({required this.documents, this.unsupported = 0, this.failed = 0});

  /// Temporary copies ready for ReviewDocumentScreen. Each one must be
  /// reviewed or passed to DocumentPicker.discard, which deletes it.
  final List<PickedDocument> documents;

  /// Files that are not a PDF or a JPG/PNG/WebP photo.
  final int unsupported;

  /// Supported files that could not be read or copied.
  final int failed;

  bool get isEmpty => documents.isEmpty && unsupported == 0 && failed == 0;
}

/// Receives files shared into the app (WhatsApp, email, Files...) and turns
/// them into [PickedDocument]s, the same way the picker does.
///
/// Each file is copied into a private temporary import folder under a
/// neutral name (never the original file name, which may contain a
/// person's name), and the plugin's own cache copy is deleted. Nothing
/// leaves the device; only event names and error types are logged.
class IncomingShareService {
  IncomingShareService({
    required this._source,
    required this._temporaryDirectory,
  });

  static const importFolderName = 'shared_imports';

  final ShareSource _source;
  final Future<Directory> Function() _temporaryDirectory;
  final _shares = StreamController<IncomingShare>.broadcast();
  StreamSubscription<List<SharedFile>>? _updates;
  bool _started = false;
  int _counter = 0;

  /// Shares to import, cold start first, then any that arrive later.
  /// Listen before calling [start].
  Stream<IncomingShare> get shares => _shares.stream;

  /// Removes copies left over from a previous run (e.g. the app was closed
  /// during a review), then delivers the share that launched the app, if
  /// any, and starts listening for new ones. Safe to call more than once.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    await _clearLeftovers();
    _updates = _source.fileUpdates().listen(
      _deliver,
      onError: (Object e) => AppLogger.error('share_receive', e),
    );
    try {
      final initial = await _source.initialFiles();
      if (initial.isNotEmpty) {
        await _deliver(initial);
        await _source.reset();
      }
    } catch (e) {
      AppLogger.error('share_initial', e);
    }
  }

  Future<void> _deliver(List<SharedFile> files) async {
    if (files.isEmpty) return;
    final share = await importFiles(files);
    AppLogger.event('share_received');
    if (!share.isEmpty && !_shares.isClosed) _shares.add(share);
  }

  /// Copies each supported file into the import folder.
  Future<IncomingShare> importFiles(List<SharedFile> files) async {
    final documents = <PickedDocument>[];
    var unsupported = 0;
    var failed = 0;
    final temp = await _temporaryDirectory();
    for (final file in files) {
      // A name from the sending app could try to escape the cache folder.
      if (_hasParentSegment(file.path)) {
        failed++;
        continue;
      }
      final kind = kindOf(file);
      if (kind == null) {
        unsupported++;
        await _deletePluginCopy(file, temp);
        continue;
      }
      try {
        final folder = await Directory(_join(temp.path, importFolderName)).create(recursive: true);
        final name = 'shared_${DateTime.now().microsecondsSinceEpoch}_${_counter++}.${_extensionFor(file, kind)}';
        final copy = await File(file.path).copy(_join(folder.path, name));
        documents.add(PickedDocument.ownedCopy(copy.path, kind));
      } catch (e) {
        failed++;
        AppLogger.error('share_copy', e);
      }
      await _deletePluginCopy(file, temp);
    }
    return IncomingShare(documents: documents, unsupported: unsupported, failed: failed);
  }

  /// PDF or photo (JPG, PNG, WebP), from the MIME type when the sending app
  /// gives a specific one, otherwise from the file extension. Null means
  /// unsupported.
  static DocumentFileKind? kindOf(SharedFile file) {
    if (file.path.isEmpty) return null;
    final mime = _normalisedMime(file.mimeType);
    if (mime != null) {
      final byMime = _mimeKinds[mime];
      if (byMime != null) return byMime;
      if (!_genericMimes.contains(mime)) return null;
    }
    return DocumentFileKind.fromExtension(_extensionOf(file.path));
  }

  void dispose() {
    _updates?.cancel();
    _shares.close();
  }

  // ------------------------------------------------------------- helpers

  static const _mimeKinds = {
    'application/pdf': DocumentFileKind.pdf,
    'image/jpeg': DocumentFileKind.image,
    'image/jpg': DocumentFileKind.image,
    'image/pjpeg': DocumentFileKind.image,
    'image/png': DocumentFileKind.image,
    'image/webp': DocumentFileKind.image,
  };

  static const _mimeExtensions = {
    'application/pdf': 'pdf',
    'image/jpeg': 'jpg',
    'image/jpg': 'jpg',
    'image/pjpeg': 'jpg',
    'image/png': 'png',
    'image/webp': 'webp',
  };

  /// Types that say nothing specific; the extension decides.
  static const _genericMimes = {'application/octet-stream', 'image/*', '*/*', 'application/*'};

  static String? _normalisedMime(String? mime) {
    final m = mime?.split(';').first.trim().toLowerCase();
    return (m == null || m.isEmpty) ? null : m;
  }

  static String _extensionFor(SharedFile file, DocumentFileKind kind) {
    if (kind == DocumentFileKind.pdf) return 'pdf';
    final byMime = _mimeExtensions[_normalisedMime(file.mimeType)];
    if (byMime != null) return byMime;
    final ext = _extensionOf(file.path);
    return ext == 'jpeg' ? 'jpg' : ext;
  }

  static String _extensionOf(String path) {
    final name = path.split(RegExp(r'[/\\]')).last;
    final dot = name.lastIndexOf('.');
    return dot <= 0 ? '' : name.substring(dot + 1).toLowerCase();
  }

  static String _join(String dir, String name) => '$dir${Platform.pathSeparator}$name';

  static bool _hasParentSegment(String path) => path.split(RegExp(r'[/\\]')).contains('..');

  static String _normalised(String path) => path.replaceAll('\\', '/').replaceAll(RegExp(r'/+$'), '');

  /// The plugin copies shared content into the app cache (the temporary
  /// directory). Delete that copy; never touch files outside the cache,
  /// which may be the user's own originals.
  Future<void> _deletePluginCopy(SharedFile file, Directory temp) async {
    if (file.path.isEmpty || _hasParentSegment(file.path)) return;
    final path = _normalised(file.path);
    final root = '${_normalised(temp.path)}/';
    if (!path.startsWith(root)) return;
    try {
      final f = File(file.path);
      if (await f.exists()) await f.delete();
    } catch (e) {
      AppLogger.error('share_cache_clear', e);
    }
  }

  Future<void> _clearLeftovers() async {
    try {
      final folder = Directory(_join((await _temporaryDirectory()).path, importFolderName));
      if (await folder.exists()) await folder.delete(recursive: true);
    } catch (e) {
      AppLogger.error('share_leftovers_clear', e);
    }
  }
}

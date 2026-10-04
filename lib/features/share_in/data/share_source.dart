import 'package:receive_sharing_intent/receive_sharing_intent.dart';

/// A file another app shared with this one ("Share → Medical Records").
/// [path] is a copy the share plugin made in the app's cache, or (rarely)
/// a path to the original file.
class SharedFile {
  const SharedFile({required this.path, this.mimeType});

  final String path;
  final String? mimeType;
}

/// Seam over the share plugin so the import logic can be tested without
/// platform channels.
abstract interface class ShareSource {
  /// Files that launched the app (cold start). Empty if none.
  Future<List<SharedFile>> initialFiles();

  /// Files shared while the app is already running (warm start).
  Stream<List<SharedFile>> fileUpdates();

  /// Marks the initial share as handled so it is not delivered again.
  Future<void> reset();
}

/// [ShareSource] backed by the receive_sharing_intent plugin.
class PluginShareSource implements ShareSource {
  const PluginShareSource();

  static ReceiveSharingIntent get _plugin => ReceiveSharingIntent.instance;

  @override
  Future<List<SharedFile>> initialFiles() async => _convert(await _plugin.getInitialMedia());

  @override
  Stream<List<SharedFile>> fileUpdates() => _plugin.getMediaStream().map(_convert);

  @override
  Future<void> reset() async => _plugin.reset();

  static List<SharedFile> _convert(List<SharedMediaFile> files) => [
        for (final f in files)
          // Shared text or links are not files; report them as unsupported.
          if (f.type == SharedMediaType.text || f.type == SharedMediaType.url)
            const SharedFile(path: '', mimeType: 'text/plain')
          else
            SharedFile(path: f.path, mimeType: f.mimeType),
      ];
}

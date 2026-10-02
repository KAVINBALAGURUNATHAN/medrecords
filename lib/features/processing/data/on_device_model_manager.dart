import 'dart:async';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_gemma/core/registry/engine_registry.dart';
import 'package:flutter_gemma/flutter_gemma.dart';

import '../../../core/security/app_logger.dart';

/// Description of the on-device model file the app can download.
///
/// Everything here is static, public information about the model; nothing
/// about the user or their records.
@immutable
class OnDeviceModelSpec {
  const OnDeviceModelSpec({
    required this.displayName,
    required this.url,
    required this.sizeBytes,
    required this.modelType,
    required this.fileType,
    required this.contextTokens,
    required this.license,
    required this.supportedAbis,
  });

  /// Shown to the user, e.g. "Qwen 2.5 1.5B Instruct".
  final String displayName;

  /// Direct download URL (Hugging Face `resolve/main` link).
  final String url;

  /// Exact size of the file at [url], in bytes. Used for the confirmation
  /// dialog and to detect a truncated file on disk.
  final int sizeBytes;

  final ModelType modelType;
  final ModelFileType fileType;

  /// KV-cache size the file was exported with (its context window).
  final int contextTokens;

  final String license;

  /// CPU/OS combinations the engine for [fileType] ships native code for.
  final Set<Abi> supportedAbis;

  /// flutter_gemma's identity for the installed file: the URL's last path
  /// segment (see InferenceModelFile.fromSource).
  String get fileName => Uri.parse(url).pathSegments.last;

  /// The flutter_gemma spec for this file (used for engine lookup).
  InferenceModelSpec toInferenceSpec() => InferenceModelSpec(
        name: fileName,
        modelSource: ModelSource.network(url),
        modelType: modelType,
        fileType: fileType,
      );
}

/// Models the app knows how to download.
abstract final class OnDeviceModels {
  /// Default. Qwen 2.5 1.5B Instruct, 8-bit, 4096-token context, LiteRT-LM
  /// format. Apache-2.0, public repo (no Hugging Face token needed).
  /// Requires the `flutter_gemma_litertlm` engine package, which ships
  /// native code for arm64 Android/iOS/macOS and x64 Windows/Linux.
  static const qwen25_1_5b = OnDeviceModelSpec(
    displayName: 'Qwen 2.5 1.5B Instruct',
    url: 'https://huggingface.co/litert-community/Qwen2.5-1.5B-Instruct/'
        'resolve/main/'
        'Qwen2.5-1.5B-Instruct_multi-prefill-seq_q8_ekv4096.litertlm',
    sizeBytes: 1597931520,
    modelType: ModelType.qwen,
    fileType: ModelFileType.litertlm,
    contextTokens: 4096,
    license: 'Apache-2.0',
    supportedAbis: {
      Abi.androidArm64,
      Abi.iosArm64,
      Abi.macosArm64,
      Abi.windowsX64,
      Abi.linuxX64,
      Abi.linuxArm64,
    },
  );

  /// Same weights in MediaPipe `.task` format. Use this instead of
  /// [qwen25_1_5b] only if the app ships `flutter_gemma_mediapipe`: it runs
  /// on Android arm64 AND x86_64 (emulator) and on iOS, but not on desktop,
  /// and MediaPipe ignores the per-call output-token cap.
  static const qwen25_1_5bTask = OnDeviceModelSpec(
    displayName: 'Qwen 2.5 1.5B Instruct',
    url: 'https://huggingface.co/litert-community/Qwen2.5-1.5B-Instruct/'
        'resolve/main/'
        'Qwen2.5-1.5B-Instruct_multi-prefill-seq_q8_ekv4096.task',
    sizeBytes: 1598556720,
    modelType: ModelType.qwen,
    fileType: ModelFileType.task,
    contextTokens: 4096,
    license: 'Apache-2.0',
    supportedAbis: {
      Abi.androidArm64,
      Abi.androidX64,
      Abi.androidArm,
      Abi.iosArm64,
    },
  );
}

/// Where the on-device model is in its lifecycle.
sealed class ModelStatus {
  const ModelStatus();
}

final class ModelNotInstalled extends ModelStatus {
  const ModelNotInstalled();
}

final class ModelDownloading extends ModelStatus {
  const ModelDownloading(this.progress);

  /// 0.0 – 1.0.
  final double progress;
}

final class ModelInstalled extends ModelStatus {
  const ModelInstalled(this.sizeBytes);
  final int sizeBytes;
}

/// This device/build cannot run the model (wrong CPU architecture, web, or
/// no inference engine registered with flutter_gemma).
final class ModelUnsupportedPlatform extends ModelStatus {
  const ModelUnsupportedPlatform();
}

enum ModelDownloadFailure {
  noNetwork,
  insufficientStorage,
  cancelled,
  accessDenied,
  notFound,
  serverUnavailable,
  unsupported,
  unknown,
}

/// Failure of a download/delete, carrying a message safe to show users.
/// Never wraps raw exception text.
class OnDeviceModelException implements Exception {
  const OnDeviceModelException(this.failure);

  final ModelDownloadFailure failure;

  String get userMessage => switch (failure) {
        ModelDownloadFailure.noNetwork =>
          'The download stopped because the internet connection was lost. '
              'Check your connection and try again.',
        ModelDownloadFailure.insufficientStorage =>
          'There is not enough free space on this phone. Free up some space '
              'and try again.',
        ModelDownloadFailure.cancelled => 'The download was cancelled.',
        ModelDownloadFailure.accessDenied =>
          'The model server refused the download. Please try again later.',
        ModelDownloadFailure.notFound =>
          'The model could not be found on the server. Please update the '
              'app and try again.',
        ModelDownloadFailure.serverUnavailable =>
          'The model server is busy or unavailable. Please try again later.',
        ModelDownloadFailure.unsupported =>
          'On-device AI is not supported on this device.',
        ModelDownloadFailure.unknown =>
          'Something went wrong. Please try again.',
      };

  @override
  String toString() => 'OnDeviceModelException(${failure.name})';
}

/// Thin seam over flutter_gemma's static API so the manager's logic can be
/// unit-tested without native code.
abstract interface class OnDeviceModelBackend {
  /// Whether an inference engine able to run [spec] is registered (via
  /// `FlutterGemma.initialize(inferenceEngines: ...)` in main).
  bool hasEngineFor(OnDeviceModelSpec spec);

  /// Whether flutter_gemma has metadata recording [spec] as installed.
  Future<bool> isRegistered(OnDeviceModelSpec spec);

  /// Size of the model file on disk, or null when it does not exist.
  Future<int?> fileSizeOnDisk(OnDeviceModelSpec spec);

  /// Downloads (or re-activates, when already installed) the model.
  /// [onProgress] receives 0–100.
  Future<void> install(
    OnDeviceModelSpec spec, {
    required void Function(int percent) onProgress,
    required CancelToken cancelToken,
    String? huggingFaceToken,
  });

  /// Deletes the model file + metadata (no-op when not registered) and any
  /// partially downloaded leftovers.
  Future<void> uninstall(OnDeviceModelSpec spec);
}

/// Production backend: flutter_gemma 1.11.x `FlutterGemma` static API.
class FlutterGemmaModelBackend implements OnDeviceModelBackend {
  const FlutterGemmaModelBackend();

  @override
  bool hasEngineFor(OnDeviceModelSpec spec) =>
      EngineRegistry.instance.findFor(spec.toInferenceSpec()) != null;

  @override
  Future<bool> isRegistered(OnDeviceModelSpec spec) =>
      FlutterGemma.isModelInstalled(spec.fileName);

  @override
  Future<int?> fileSizeOnDisk(OnDeviceModelSpec spec) async {
    final file = File(await FlutterGemma.getModelPath(spec.fileName));
    return await file.exists() ? await file.length() : null;
  }

  @override
  Future<void> install(
    OnDeviceModelSpec spec, {
    required void Function(int percent) onProgress,
    required CancelToken cancelToken,
    String? huggingFaceToken,
  }) async {
    await FlutterGemma.installModel(
      modelType: spec.modelType,
      fileType: spec.fileType,
    )
        // foreground: false — no notification service; avoids the extra
        // Android 14 FOREGROUND_SERVICE_DATA_SYNC manifest entries.
        .fromNetwork(spec.url, token: huggingFaceToken, foreground: false)
        .withProgress(onProgress)
        .withCancelToken(cancelToken)
        .install();
  }

  @override
  Future<void> uninstall(OnDeviceModelSpec spec) async {
    if (await FlutterGemma.isModelInstalled(spec.fileName)) {
      await FlutterGemma.uninstallModel(spec.fileName);
    }
    if (FlutterGemma.activeModelSpec?.name == spec.fileName) {
      await FlutterGemma.clearActiveInferenceIdentity();
    }
    // Partial files from interrupted/cancelled downloads.
    try {
      await FlutterGemma.cleanupStorage();
    } catch (e) {
      AppLogger.error('on_device_model.cleanup', e);
    }
  }
}

/// Downloads, tracks and deletes the on-device model.
///
/// Downloads start ONLY from [download] (i.e. when the user taps Download).
/// Files go to flutter_gemma's app-private storage (Android/iOS app
/// Documents, Windows %LOCALAPPDATA%), never external storage. Only the
/// model file is fetched; no user data is sent.
class OnDeviceModelManager {
  OnDeviceModelManager({
    this.spec = OnDeviceModels.qwen25_1_5b,
    this._backend = const FlutterGemmaModelBackend(),
    this.huggingFaceToken,
    @visibleForTesting bool Function()? isPlatformSupported,
  }) : _isPlatformSupportedOverride = isPlatformSupported;

  final OnDeviceModelSpec spec;

  /// Only needed for gated models; the default model is public.
  final String? huggingFaceToken;

  final OnDeviceModelBackend _backend;
  final bool Function()? _isPlatformSupportedOverride;

  final _changes = StreamController<ModelStatus>.broadcast();
  StreamController<double>? _progress;
  CancelToken? _cancelToken;
  double? _downloadProgress;
  final _beforeDelete = <Future<void> Function()>[];

  /// Emits whenever the status changes (download progress, finished,
  /// failed, deleted). Call [status] for the current value.
  Stream<ModelStatus> get changes => _changes.stream;

  bool get isDownloading => _downloadProgress != null;

  /// Registers a callback run before the model file is deleted, e.g. the
  /// LLM client releasing the loaded model so the file is not in use.
  void addBeforeDeleteHook(Future<void> Function() hook) =>
      _beforeDelete.add(hook);

  bool get _platformSupported {
    final override = _isPlatformSupportedOverride;
    if (override != null) return override();
    if (kIsWeb) return false;
    return spec.supportedAbis.contains(Abi.current());
  }

  /// Never throws.
  Future<ModelStatus> status() async {
    try {
      if (!_platformSupported || !_backend.hasEngineFor(spec)) {
        return const ModelUnsupportedPlatform();
      }
      final progress = _downloadProgress;
      if (progress != null) return ModelDownloading(progress);
      return await _installedStatus();
    } catch (e) {
      AppLogger.error('on_device_model.status', e);
      return const ModelNotInstalled();
    }
  }

  Future<ModelStatus> _installedStatus() async {
    if (!await _backend.isRegistered(spec)) return const ModelNotInstalled();
    final size = await _backend.fileSizeOnDisk(spec);
    if (!isCompleteFile(size, spec.sizeBytes)) return const ModelNotInstalled();
    return ModelInstalled(size!);
  }

  /// True when an on-disk file of [actualBytes] looks like a complete copy
  /// of a file expected to be [expectedBytes] long. A small tolerance keeps
  /// a re-uploaded file of nearly the same size usable.
  @visibleForTesting
  static bool isCompleteFile(int? actualBytes, int expectedBytes) =>
      actualBytes != null && actualBytes >= expectedBytes * 0.98;

  /// Starts downloading the model. Progress is emitted as 0.0–1.0; the
  /// stream closes when the model is installed, or errors with an
  /// [OnDeviceModelException]. Calling this while a download is running
  /// returns the running download's stream.
  Stream<double> download() {
    final running = _progress;
    if (running != null) return running.stream;

    final controller = StreamController<double>.broadcast();
    _progress = controller;
    unawaited(_runDownload(controller));
    return controller.stream;
  }

  Future<void> _runDownload(StreamController<double> controller) async {
    final token = CancelToken();
    _cancelToken = token;
    _setProgress(0);
    AppLogger.event('on_device_model.download_started');
    try {
      if (!_platformSupported || !_backend.hasEngineFor(spec)) {
        throw const OnDeviceModelException(ModelDownloadFailure.unsupported);
      }
      // Metadata says installed but the file is missing/truncated: clear
      // it, or flutter_gemma would skip the download.
      if (await _backend.isRegistered(spec) &&
          !isCompleteFile(
              await _backend.fileSizeOnDisk(spec), spec.sizeBytes)) {
        await _backend.uninstall(spec);
      }
      await _backend.install(
        spec,
        cancelToken: token,
        huggingFaceToken: huggingFaceToken,
        onProgress: (percent) {
          final p = (percent.clamp(0, 100)) / 100.0;
          _setProgress(p);
          if (!controller.isClosed) controller.add(p);
        },
      );
      final size = await _backend.fileSizeOnDisk(spec);
      if (!isCompleteFile(size, spec.sizeBytes)) {
        throw const OnDeviceModelException(ModelDownloadFailure.unknown);
      }
      AppLogger.event('on_device_model.download_finished');
      _downloadProgress = null;
      _emit(ModelInstalled(size!));
    } catch (e) {
      final failure = token.isCancelled
          ? ModelDownloadFailure.cancelled
          : mapDownloadError(e);
      AppLogger.error('on_device_model.download(${failure.name})', e);
      _downloadProgress = null;
      // Leave no partial file or stale metadata behind.
      try {
        await _backend.uninstall(spec);
      } catch (cleanupError) {
        AppLogger.error('on_device_model.download_cleanup', cleanupError);
      }
      _emit(const ModelNotInstalled());
      if (!controller.isClosed) {
        controller.addError(OnDeviceModelException(failure));
      }
    } finally {
      _downloadProgress = null;
      _cancelToken = null;
      _progress = null;
      await controller.close();
    }
  }

  void _emit(ModelStatus status) {
    if (!_changes.isClosed) _changes.add(status);
  }

  void _setProgress(double p) {
    _downloadProgress = p;
    _emit(ModelDownloading(p));
  }

  /// Cancels a running download (no-op otherwise). The download stream then
  /// errors with [ModelDownloadFailure.cancelled].
  Future<void> cancel() async {
    final token = _cancelToken;
    if (token == null || token.isCancelled) return;
    AppLogger.event('on_device_model.download_cancelled');
    token.cancel('User cancelled');
  }

  /// Deletes the downloaded model. Throws [OnDeviceModelException].
  Future<void> delete() async {
    await cancel();
    try {
      for (final hook in _beforeDelete) {
        await hook();
      }
      await _backend.uninstall(spec);
      AppLogger.event('on_device_model.deleted');
      _emit(const ModelNotInstalled());
    } catch (e) {
      AppLogger.error('on_device_model.delete', e);
      throw const OnDeviceModelException(ModelDownloadFailure.unknown);
    }
  }

  /// Maps any download error to a user-safe category. Never inspects or
  /// returns message text beyond classifying it.
  @visibleForTesting
  static ModelDownloadFailure mapDownloadError(Object error) {
    if (error is OnDeviceModelException) return error.failure;
    if (error is DownloadCancelledException || CancelToken.isCancel(error)) {
      return ModelDownloadFailure.cancelled;
    }
    if (error is DownloadException) {
      return switch (error.error) {
        UnauthorizedError() || ForbiddenError() =>
          ModelDownloadFailure.accessDenied,
        NotFoundError() => ModelDownloadFailure.notFound,
        RateLimitedError() || ServerError() =>
          ModelDownloadFailure.serverUnavailable,
        NetworkError() => ModelDownloadFailure.noNetwork,
        CanceledError() => ModelDownloadFailure.cancelled,
        UnknownError(:final message) => _classifyText(message),
      };
    }
    if (error is FileSystemException) {
      final code = error.osError?.errorCode;
      // ENOSPC (Linux/Android/iOS/macOS) = 28; Windows ERROR_DISK_FULL =
      // 112, ERROR_HANDLE_DISK_FULL = 39.
      if (code == 28 || code == 112 || code == 39) {
        return ModelDownloadFailure.insufficientStorage;
      }
      return _classifyText(error.osError?.message ?? error.message);
    }
    if (error is SocketException ||
        error is HttpException ||
        error is TimeoutException) {
      return ModelDownloadFailure.noNetwork;
    }
    return _classifyText(error.toString());
  }

  /// Classifies free-form error text from the downloader. The text itself
  /// is never shown or logged.
  static ModelDownloadFailure _classifyText(String text) {
    final t = text.toLowerCase();
    if (t.contains('no space') ||
        t.contains('enospc') ||
        t.contains('disk full') ||
        t.contains('insufficient storage') ||
        t.contains('not enough space')) {
      return ModelDownloadFailure.insufficientStorage;
    }
    if (t.contains('socket') ||
        t.contains('network') ||
        t.contains('connection') ||
        t.contains('host lookup') ||
        t.contains('timed out') ||
        t.contains('timeout') ||
        t.contains('unreachable')) {
      return ModelDownloadFailure.noNetwork;
    }
    if (t.contains('cancel')) return ModelDownloadFailure.cancelled;
    return ModelDownloadFailure.unknown;
  }

  Future<void> dispose() async {
    await cancel();
    await _changes.close();
  }
}

/// "1.6 GB", "540 MB" — decimal units, as shown by phone storage settings.
String formatModelSize(int bytes) {
  if (bytes >= 1000000000) {
    return '${(bytes / 1000000000).toStringAsFixed(1)} GB';
  }
  return '${(bytes / 1000000).round()} MB';
}

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_gemma/flutter_gemma.dart';

import '../../../core/security/app_logger.dart';
import '../domain/llm_client.dart';
import 'on_device_model_manager.dart';

/// Runs one prompt against the installed on-device model. Seam over
/// flutter_gemma so the client's logic is testable without native code.
abstract interface class OnDeviceInference {
  /// Generates a full (non-streamed) reply. [maxOutputTokens] is already
  /// clamped to fit the context window.
  Future<String> generate({
    required OnDeviceModelSpec spec,
    required String system,
    required String prompt,
    required int maxOutputTokens,
  });

  /// Asks a running generation to stop (best effort).
  Future<void> stop();

  /// Frees the loaded model (weights + KV cache).
  Future<void> release();
}

/// Production inference via flutter_gemma 1.11.x:
/// install() (idempotent; re-activates the already-downloaded file with no
/// network access) → getActiveModel() → createSession() → addQueryChunk() →
/// getResponse() → session.close(). The loaded model is kept for
/// [idleRelease] after the last call (documents are often processed in a
/// batch) and then closed, so ~2 GB is not held while the app is idle.
class FlutterGemmaInference implements OnDeviceInference {
  FlutterGemmaInference({this.idleRelease = const Duration(seconds: 45)});

  final Duration idleRelease;

  InferenceModel? _model;
  InferenceModelSession? _session;
  String? _modelFile;
  Timer? _idleTimer;

  @override
  Future<String> generate({
    required OnDeviceModelSpec spec,
    required String system,
    required String prompt,
    required int maxOutputTokens,
  }) async {
    _idleTimer?.cancel();
    final model = await _load(spec);
    final session = await model.createSession(
      // Greedy decoding: extraction wants the most likely, repeatable
      // answer, not creative variation.
      temperature: 0.1,
      topK: 1,
      randomSeed: 1,
      systemInstruction: system,
      maxOutputTokens: maxOutputTokens,
    );
    _session = session;
    try {
      await session.addQueryChunk(Message.text(text: prompt, isUser: true));
      return await session.getResponse();
    } finally {
      _session = null;
      await session.close();
      _idleTimer = Timer(idleRelease, () => unawaited(release()));
    }
  }

  Future<InferenceModel> _load(OnDeviceModelSpec spec) async {
    final loaded = _model;
    if (loaded != null && _modelFile == spec.fileName) return loaded;
    await release();
    // Make sure THIS file is flutter_gemma's active model. Already
    // installed → no download, just sets the active identity.
    await FlutterGemma.installModel(
      modelType: spec.modelType,
      fileType: spec.fileType,
    ).fromNetwork(spec.url).install();
    final model = await FlutterGemma.getActiveModel(
      maxTokens: spec.contextTokens,
      // CPU: works on every supported phone and on the desktop; GPU support
      // varies by driver and can fall back or misbehave on some devices.
      preferredBackend: PreferredBackend.cpu,
      maxConcurrentSessions: 1,
    );
    _model = model;
    _modelFile = spec.fileName;
    return model;
  }

  @override
  Future<void> stop() async {
    try {
      await _session?.stopGeneration();
    } catch (e) {
      AppLogger.error('on_device_llm.stop', e);
    }
  }

  @override
  Future<void> release() async {
    _idleTimer?.cancel();
    _idleTimer = null;
    final model = _model;
    _model = null;
    _modelFile = null;
    if (model != null) {
      try {
        await model.close();
      } catch (e) {
        AppLogger.error('on_device_llm.release', e);
      }
    }
  }
}

/// [LlmClient] backed by a model running entirely on this device.
/// Nothing is sent off the device. Prompts and replies are never logged.
class OnDeviceLlmClient implements LlmClient {
  OnDeviceLlmClient({
    required this._manager,
    OnDeviceInference? inference,
    this.timeout = const Duration(minutes: 5),
  }) : _inference = inference ?? FlutterGemmaInference() {
    _manager.addBeforeDeleteHook(dispose);
  }

  final OnDeviceModelManager _manager;
  final OnDeviceInference _inference;

  /// Upper bound for one generation; slow phones on CPU need a while.
  final Duration timeout;

  /// Most tokens one reply may use. Leaves the rest of the context window
  /// for the system prompt and the document.
  static const maxReplyTokens = 1536;

  /// Conservative chars-per-token for medical text (numbers, units and
  /// abbreviations tokenize worse than prose).
  static const _charsPerToken = 3;

  /// Chat-template tokens added around system + user turns.
  static const _templateTokens = 64;

  /// Smallest reply budget worth running for.
  static const _minReplyTokens = 256;

  /// Serializes calls: one generation at a time on the device.
  Future<void> _queue = Future.value();

  @override
  String get displayName => 'On-device AI (${_manager.spec.displayName})';

  @override
  bool get isCloud => false;

  /// 4096-token context − 1536 reply − ~800 system prompt − template,
  /// ≈ 1700 tokens × 3 chars ≈ 5000 characters of document text.
  @override
  int get maxInputChars => 5000;

  @override
  Future<bool> isAvailable() async {
    try {
      return await _manager.status() is ModelInstalled;
    } catch (e) {
      AppLogger.error('on_device_llm.is_available', e);
      return false;
    }
  }

  /// Reply-token budget that fits the context window, or null when the
  /// input alone leaves too little room.
  @visibleForTesting
  static int? replyBudget({
    required int contextTokens,
    required int inputChars,
    required int requestedOutputTokens,
  }) {
    final inputTokens =
        (inputChars / _charsPerToken).ceil() + _templateTokens;
    final room = contextTokens - inputTokens;
    final budget = [requestedOutputTokens, maxReplyTokens, room]
        .reduce((a, b) => a < b ? a : b);
    return budget < _minReplyTokens ? null : budget;
  }

  @override
  Future<String> complete({
    required String system,
    required String prompt,
    int maxOutputTokens = 2048,
  }) {
    final result = _queue.then(
      (_) => _complete(system, prompt, maxOutputTokens),
    );
    _queue = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  Future<String> _complete(
    String system,
    String prompt,
    int maxOutputTokens,
  ) async {
    final status = await _manager.status();
    switch (status) {
      case ModelUnsupportedPlatform():
        throw const LlmUnavailableException(
            'On-device AI is not supported on this device.');
      case ModelDownloading():
        throw const LlmUnavailableException(
            'The on-device AI model is still downloading.');
      case ModelNotInstalled():
        throw const LlmUnavailableException(
            'The on-device AI model is not downloaded.');
      case ModelInstalled():
        break;
    }

    final budget = replyBudget(
      contextTokens: _manager.spec.contextTokens,
      inputChars: system.length + prompt.length,
      requestedOutputTokens: maxOutputTokens,
    );
    if (budget == null) {
      throw const LlmException(
          'The document is too long for the on-device model.');
    }

    AppLogger.event('on_device_llm.generate_started');
    final watch = Stopwatch()..start();
    try {
      final reply = await _inference
          .generate(
            spec: _manager.spec,
            system: system,
            prompt: prompt,
            maxOutputTokens: budget,
          )
          .timeout(timeout);
      AppLogger.event(
          'on_device_llm.generate_finished ms=${watch.elapsedMilliseconds}');
      return reply;
    } on TimeoutException catch (e) {
      AppLogger.error('on_device_llm.generate', e);
      // Stop native decoding; the session is closed when it returns.
      await _inference.stop();
      throw const LlmException('The on-device model took too long.');
    } catch (e) {
      AppLogger.error('on_device_llm.generate', e);
      throw mapInferenceError(e);
    }
  }

  /// Maps an inference failure to a safe [LlmException]; never forwards the
  /// original message (it could echo prompt text).
  @visibleForTesting
  static LlmException mapInferenceError(Object error) {
    if (error is LlmException) return error;
    final text = error.toString().toLowerCase();
    // flutter_gemma throws StateError when no engine is registered for the
    // model's file type, or no model is active.
    if (error is StateError &&
        (text.contains('engine') ||
            text.contains('no active') ||
            text.contains('not initialized'))) {
      return const LlmUnavailableException(
          'On-device AI is not available in this build.');
    }
    if (error is UnsupportedError) {
      return const LlmUnavailableException(
          'On-device AI is not supported on this device.');
    }
    if (text.contains('out of memory') ||
        text.contains('oom') ||
        text.contains('bad_alloc') ||
        text.contains('failed to allocate')) {
      return const LlmException(
          'Not enough memory to run the on-device model.');
    }
    return const LlmException('The on-device model failed to respond.');
  }

  /// Unloads the model. Safe to call any time; the next [complete] reloads.
  Future<void> dispose() => _inference.release();
}

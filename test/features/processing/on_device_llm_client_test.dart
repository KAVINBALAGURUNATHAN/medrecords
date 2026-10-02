import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_gemma/flutter_gemma.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/processing/data/on_device_llm_client.dart';
import 'package:medrecords/features/processing/data/on_device_model_manager.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/processing/domain/llm_client.dart';
import 'package:medrecords/features/settings/presentation/on_device_ai_section.dart';

const _spec = OnDeviceModels.qwen25_1_5b;

class _FakeBackend implements OnDeviceModelBackend {
  bool engine = true;
  bool registered = false;
  int? sizeOnDisk;
  Object? installError;
  List<int> progressSteps = const [0, 50, 100];
  int uninstallCalls = 0;
  Completer<void>? installGate;

  @override
  bool hasEngineFor(OnDeviceModelSpec spec) => engine;

  @override
  Future<bool> isRegistered(OnDeviceModelSpec spec) async => registered;

  @override
  Future<int?> fileSizeOnDisk(OnDeviceModelSpec spec) async => sizeOnDisk;

  @override
  Future<void> install(
    OnDeviceModelSpec spec, {
    required void Function(int percent) onProgress,
    required CancelToken cancelToken,
    String? huggingFaceToken,
  }) async {
    for (final p in progressSteps) {
      onProgress(p);
    }
    if (installGate != null) await installGate!.future;
    cancelToken.throwIfCancelled();
    if (installError != null) throw installError!;
    registered = true;
    sizeOnDisk = spec.sizeBytes;
  }

  @override
  Future<void> uninstall(OnDeviceModelSpec spec) async {
    uninstallCalls++;
    registered = false;
    sizeOnDisk = null;
  }
}

class _FakeInference implements OnDeviceInference {
  int? lastMaxOutputTokens;
  int releases = 0;
  Object? error;

  @override
  Future<String> generate({
    required OnDeviceModelSpec spec,
    required String system,
    required String prompt,
    required int maxOutputTokens,
  }) async {
    lastMaxOutputTokens = maxOutputTokens;
    if (error != null) throw error!;
    return '{"ok": true}';
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> release() async => releases++;
}

OnDeviceModelManager _manager(_FakeBackend backend, {bool supported = true}) =>
    OnDeviceModelManager(backend: backend, isPlatformSupported: () => supported);

void main() {
  group('OnDeviceModelManager.status', () {
    test('unsupported platform', () async {
      final m = _manager(_FakeBackend(), supported: false);
      expect(await m.status(), isA<ModelUnsupportedPlatform>());
    });

    test('no engine registered counts as unsupported', () async {
      final m = _manager(_FakeBackend()..engine = false);
      expect(await m.status(), isA<ModelUnsupportedPlatform>());
    });

    test('not installed', () async {
      expect(await _manager(_FakeBackend()).status(), isA<ModelNotInstalled>());
    });

    test('installed with complete file reports size', () async {
      final b = _FakeBackend()
        ..registered = true
        ..sizeOnDisk = _spec.sizeBytes;
      final s = await _manager(b).status();
      expect(s, isA<ModelInstalled>());
      expect((s as ModelInstalled).sizeBytes, _spec.sizeBytes);
    });

    test('registered but truncated file is not installed', () async {
      final b = _FakeBackend()
        ..registered = true
        ..sizeOnDisk = _spec.sizeBytes ~/ 2;
      expect(await _manager(b).status(), isA<ModelNotInstalled>());
    });
  });

  group('OnDeviceModelManager.download', () {
    test('emits fractions and ends installed', () async {
      final b = _FakeBackend();
      final m = _manager(b);
      final values = await m.download().toList();
      expect(values, [0.0, 0.5, 1.0]);
      expect(await m.status(), isA<ModelInstalled>());
    });

    test('reports downloading progress while running', () async {
      final b = _FakeBackend()..installGate = Completer<void>();
      final m = _manager(b);
      final done = m.download().toList();
      await pumpEventQueue();
      final s = await m.status();
      expect(s, isA<ModelDownloading>());
      expect((s as ModelDownloading).progress, 1.0);
      b.installGate!.complete();
      await done;
    });

    test('network failure maps to friendly error and cleans up', () async {
      final b = _FakeBackend()
        ..installError = const DownloadException(NetworkError('x'));
      final m = _manager(b);
      await expectLater(
        m.download(),
        emitsThrough(emitsError(isA<OnDeviceModelException>().having(
            (e) => e.failure, 'failure', ModelDownloadFailure.noNetwork))),
      );
      expect(b.uninstallCalls, greaterThan(0));
      expect(await m.status(), isA<ModelNotInstalled>());
    });

    test('cancel yields cancelled failure', () async {
      final b = _FakeBackend()..installGate = Completer<void>();
      final m = _manager(b);
      final result = expectLater(
        m.download(),
        emitsThrough(emitsError(isA<OnDeviceModelException>().having(
            (e) => e.failure, 'failure', ModelDownloadFailure.cancelled))),
      );
      await pumpEventQueue();
      await m.cancel();
      b.installGate!.complete();
      await result;
    });

    test('stale metadata with missing file is cleared before download',
        () async {
      final b = _FakeBackend()..registered = true;
      final m = _manager(b);
      await m.download().drain<void>();
      expect(b.uninstallCalls, 1);
      expect(await m.status(), isA<ModelInstalled>());
    });
  });

  group('mapDownloadError', () {
    ModelDownloadFailure map(Object e) =>
        OnDeviceModelManager.mapDownloadError(e);

    test('typed download errors', () {
      expect(map(const DownloadException(UnauthorizedError())),
          ModelDownloadFailure.accessDenied);
      expect(map(const DownloadException(ForbiddenError())),
          ModelDownloadFailure.accessDenied);
      expect(map(const DownloadException(NotFoundError())),
          ModelDownloadFailure.notFound);
      expect(map(const DownloadException(ServerError(503))),
          ModelDownloadFailure.serverUnavailable);
      expect(map(const DownloadException(RateLimitedError())),
          ModelDownloadFailure.serverUnavailable);
      expect(map(const DownloadException(CanceledError())),
          ModelDownloadFailure.cancelled);
      expect(map(const DownloadException(UnknownError('No space left'))),
          ModelDownloadFailure.insufficientStorage);
    });

    test('io errors', () {
      expect(
          map(const FileSystemException(
              'write failed', '/x', OSError('No space left on device', 28))),
          ModelDownloadFailure.insufficientStorage);
      expect(map(const SocketException('Failed host lookup')),
          ModelDownloadFailure.noNetwork);
      expect(map(Exception('weird')), ModelDownloadFailure.unknown);
    });

    test('user messages never include raw error text', () {
      for (final f in ModelDownloadFailure.values) {
        final msg = OnDeviceModelException(f).userMessage;
        expect(msg, isNotEmpty);
        expect(msg.toLowerCase(), isNot(contains('exception')));
      }
    });
  });

  group('OnDeviceLlmClient', () {
    test('is local and conservative about input size', () {
      final c = OnDeviceLlmClient(manager: _manager(_FakeBackend()));
      expect(c.isCloud, isFalse);
      expect(c.maxInputChars, lessThanOrEqualTo(6000));
      expect(c.displayName, contains('On-device'));
    });

    test('isAvailable only when installed', () async {
      final b = _FakeBackend();
      final c = OnDeviceLlmClient(
          manager: _manager(b), inference: _FakeInference());
      expect(await c.isAvailable(), isFalse);
      b
        ..registered = true
        ..sizeOnDisk = _spec.sizeBytes;
      expect(await c.isAvailable(), isTrue);
    });

    test('isAvailable false on unsupported platform', () async {
      final b = _FakeBackend()
        ..registered = true
        ..sizeOnDisk = _spec.sizeBytes;
      final c = OnDeviceLlmClient(
          manager: _manager(b, supported: false), inference: _FakeInference());
      expect(await c.isAvailable(), isFalse);
    });

    test('complete throws LlmUnavailableException when not installed',
        () async {
      final c = OnDeviceLlmClient(
          manager: _manager(_FakeBackend()), inference: _FakeInference());
      await expectLater(c.complete(system: 's', prompt: 'p'),
          throwsA(isA<LlmUnavailableException>()));
    });

    test('complete returns reply and clamps output tokens', () async {
      final b = _FakeBackend()
        ..registered = true
        ..sizeOnDisk = _spec.sizeBytes;
      final inf = _FakeInference();
      final c = OnDeviceLlmClient(manager: _manager(b), inference: inf);
      final reply = await c.complete(
          system: 'Return JSON.', prompt: 'Synthetic test text.');
      expect(reply, '{"ok": true}');
      expect(inf.lastMaxOutputTokens, OnDeviceLlmClient.maxReplyTokens);
    });

    test('too-long input is rejected before inference', () async {
      final b = _FakeBackend()
        ..registered = true
        ..sizeOnDisk = _spec.sizeBytes;
      final inf = _FakeInference();
      final c = OnDeviceLlmClient(manager: _manager(b), inference: inf);
      await expectLater(
          c.complete(system: 's', prompt: 'x' * 20000),
          throwsA(isA<LlmException>()
              .having((e) => e, 'type', isNot(isA<LlmUnavailableException>()))));
      expect(inf.lastMaxOutputTokens, isNull);
    });

    test('inference errors are mapped without leaking text', () async {
      final b = _FakeBackend()
        ..registered = true
        ..sizeOnDisk = _spec.sizeBytes;
      final inf = _FakeInference()..error = Exception('SECRET patient text');
      final c = OnDeviceLlmClient(manager: _manager(b), inference: inf);
      await expectLater(
        c.complete(system: 's', prompt: 'p'),
        throwsA(isA<LlmException>().having(
            (e) => e.message, 'message', isNot(contains('SECRET')))),
      );
    });

    test('deleting the model releases the loaded model', () async {
      final b = _FakeBackend()
        ..registered = true
        ..sizeOnDisk = _spec.sizeBytes;
      final m = _manager(b);
      final inf = _FakeInference();
      OnDeviceLlmClient(manager: m, inference: inf);
      await m.delete();
      expect(inf.releases, 1);
      expect(await m.status(), isA<ModelNotInstalled>());
    });
  });

  group('replyBudget / error mapping', () {
    test('budget shrinks with input and bottoms out', () {
      expect(
          OnDeviceLlmClient.replyBudget(
              contextTokens: 4096, inputChars: 300, requestedOutputTokens: 2048),
          OnDeviceLlmClient.maxReplyTokens);
      expect(
          OnDeviceLlmClient.replyBudget(
              contextTokens: 4096, inputChars: 300, requestedOutputTokens: 500),
          500);
      final mid = OnDeviceLlmClient.replyBudget(
          contextTokens: 4096, inputChars: 9000, requestedOutputTokens: 2048)!;
      expect(mid, lessThan(OnDeviceLlmClient.maxReplyTokens));
      expect(
          OnDeviceLlmClient.replyBudget(
              contextTokens: 4096,
              inputChars: 12000,
              requestedOutputTokens: 2048),
          isNull);
    });

    test('maxInputChars plus a typical system prompt fits the window', () {
      final c = OnDeviceLlmClient(manager: _manager(_FakeBackend()));
      expect(
          OnDeviceLlmClient.replyBudget(
              contextTokens: _spec.contextTokens,
              inputChars: c.maxInputChars + 2400,
              requestedOutputTokens: 2048),
          OnDeviceLlmClient.maxReplyTokens);
    });

    test('missing engine maps to unavailable', () {
      expect(
          OnDeviceLlmClient.mapInferenceError(StateError(
              'No inference engine registered for this model')),
          isA<LlmUnavailableException>());
      expect(OnDeviceLlmClient.mapInferenceError(Exception('failed to allocate')),
          isA<LlmException>().having((e) => e.message, 'message',
              contains('memory')));
    });
  });

  test('formatModelSize', () {
    expect(formatModelSize(1597931520), '1.6 GB');
    expect(formatModelSize(546660344), '547 MB');
  });

  group('OnDeviceAiSection', () {
    Future<void> pump(WidgetTester tester, OnDeviceModelManager m) async {
      tester.view.physicalSize = const Size(360 * 3, 800 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [OnDeviceAiSection(manager: m)],
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('not installed shows Download with size, at 2x text',
        (tester) async {
      await pump(tester, _manager(_FakeBackend()));
      expect(find.text('On-device AI extraction'), findsOneWidget);
      expect(find.text('Download (1.6 GB)'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Download (1.6 GB)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Download (1.6 GB)'));
      await tester.pumpAndSettle();
      expect(find.textContaining('None of your records are sent'),
          findsOneWidget);
    });

    testWidgets('installed shows Delete model', (tester) async {
      final b = _FakeBackend()
        ..registered = true
        ..sizeOnDisk = _spec.sizeBytes;
      await pump(tester, _manager(b));
      expect(find.text('Delete model'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('unsupported shows no actions', (tester) async {
      await pump(tester, _manager(_FakeBackend(), supported: false));
      expect(find.text('Not available on this device.'), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
    });
  });
}

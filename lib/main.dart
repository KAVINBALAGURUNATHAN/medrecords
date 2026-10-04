import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gemma/flutter_gemma.dart';
import 'package:flutter_gemma_litertlm/flutter_gemma_litertlm.dart';
import 'package:flutter_gemma_mediapipe/flutter_gemma_mediapipe.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'app_scope.dart';
import 'core/config/app_features.dart';
import 'core/database/app_database.dart';
import 'core/security/app_logger.dart';
import 'core/storage/local_document_file_store.dart';
import 'dev/database_viewer/database_inspector.dart';
import 'dev/database_viewer/database_viewer_scope.dart';
import 'features/documents/data/drift_document_repository.dart';
import 'features/documents/data/local_document_search.dart';
import 'features/people/data/drift_person_repository.dart';
import 'features/processing/application/document_processing_service.dart';
import 'features/processing/data/cloud_document_reader.dart';
import 'features/processing/data/file_fingerprint.dart';
import 'features/processing/data/local_document_text_extractor.dart';
import 'features/processing/data/mlkit_ocr_engine.dart';
import 'features/processing/data/on_device_llm_client.dart';
import 'features/processing/data/on_device_model_manager.dart';
import 'features/share_in/application/incoming_share_service.dart';
import 'features/share_in/data/share_source.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // App-private storage (Android: /data/data/<app>/files,
  // iOS: Library/Application Support). Not visible to other apps.
  final supportDir = await getApplicationSupportDirectory();
  final fileStore = LocalDocumentFileStore(Directory('${supportDir.path}${Platform.pathSeparator}documents'));

  // On-device AI (hybrid extraction) unless the build disables it
  // (AppFeatures). Without it: no model runtime, rules only.
  OnDeviceModelManager? onDeviceModels;
  if (AppFeatures.onDeviceAi) {
    // LiteRT-LM runs the model on ARM phones; MediaPipe runs the same model
    // on x86 (emulators). A failure here only disables on-device AI.
    try {
      await FlutterGemma.initialize(
        inferenceEngines: const [LiteRtLmEngine(), MediaPipeEngine()],
        maxDownloadRetries: 3,
      );
    } catch (e) {
      AppLogger.error('on_device_ai_init', e);
    }
    onDeviceModels = OnDeviceModelManager(
      spec: Abi.current() == Abi.androidX64 || Abi.current() == Abi.androidIA32
          ? OnDeviceModels.qwen25_1_5bTask
          : OnDeviceModels.qwen25_1_5b,
    );
  }

  final database = AppDatabase.open();
  final repository = DriftDocumentRepository(database, fileStore);

  Widget app = AppScope(
    documents: repository,
    search: LocalDocumentSearch(repository),
    people: DriftPersonRepository(database),
    // On-device only: PDF text via pdfrx, OCR via bundled ML Kit model.
    processing: DocumentProcessingService(
      textExtractor: LocalDocumentTextExtractor(MlKitOcrEngine(), getTemporaryDirectory),
      documents: repository,
      fingerprinter: sha256OfFile,
      // Used automatically once the user downloads the model in Settings.
      onDeviceLlm: onDeviceModels == null ? null : OnDeviceLlmClient(manager: onDeviceModels),
      // Optional (build flag + service URL); only used per document after
      // explicit user consent. The service picks the AI provider and model;
      // no provider API key is ever stored on the phone.
      cloudReader: AppFeatures.cloudReadingAvailable
          ? BackendCloudDocumentReader(baseUrl: AppFeatures.cloudBackendUrl, appToken: AppFeatures.cloudAppToken)
          : null,
    ),
    onDeviceModels: onDeviceModels,
    // "Share → Medical Records" from WhatsApp, email, Files. Android only
    // for now (iOS needs a Share Extension). Copies stay in the app cache.
    shares: Platform.isAndroid
        ? IncomingShareService(source: const PluginShareSource(), temporaryDirectory: getTemporaryDirectory)
        : null,
    child: const MedRecordsApp(),
  );

  // DEVELOPMENT-ONLY: the Database Viewer gets the same AppDatabase instance.
  // kDebugMode is a compile-time constant, so release builds drop this code.
  if (kDebugMode) {
    app = DatabaseViewerScope(inspector: DatabaseInspector(database, repository), child: app);
  }

  runApp(app);
}

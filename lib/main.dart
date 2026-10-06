import 'dart:async';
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
import 'core/perf/frame_stats.dart';
import 'core/security/app_logger.dart';
import 'core/security/secret_store.dart';
import 'core/security/secure_startup.dart';
import 'dev/database_viewer/database_inspector.dart';
import 'dev/database_viewer/database_viewer_scope.dart';
import 'features/backup/application/backup_actions.dart';
import 'features/backup/data/backup_service.dart';
import 'features/documents/data/drift_document_repository.dart';
import 'features/documents/data/local_document_search.dart';
import 'features/emergency/data/drift_emergency_repository.dart';
import 'features/medicines/application/reminder_scheduler.dart';
import 'features/medicines/application/reminder_settings.dart';
import 'features/medicines/application/reminder_sync.dart';
import 'features/medicines/data/drift_medicines_repository.dart';
import 'features/medicines/data/local_notifications_gateway.dart';
import 'features/people/data/drift_person_repository.dart';
import 'features/onboarding/application/onboarding_settings.dart';
import 'features/processing/application/document_processing_service.dart';
import 'features/processing/data/cloud_document_reader.dart';
import 'features/processing/data/file_fingerprint.dart';
import 'features/processing/data/local_document_text_extractor.dart';
import 'features/processing/data/mlkit_ocr_engine.dart';
import 'features/processing/data/on_device_llm_client.dart';
import 'features/processing/data/on_device_model_manager.dart';
import 'features/share_in/application/incoming_share_service.dart';
import 'features/summary/data/doctor_summary_pdf_fonts.dart';
import 'features/security/application/app_lock_controller.dart';
import 'features/security/data/device_authenticator.dart';
import 'features/security/presentation/security_scope.dart';
import 'features/security/presentation/startup_error_app.dart';
import 'features/share_in/data/share_source.dart';

Future<void> main() async {
  FrameStats.markMainStart();
  WidgetsFlutterBinding.ensureInitialized();
  // OFL licences of the fonts bundled for the doctor-summary PDF.
  registerSummaryPdfFontLicences();

  // App-private storage (Android: /data/data/<app>/files,
  // iOS: Library/Application Support). Not visible to other apps.
  final supportDir = await getApplicationSupportDirectory();
  FrameStats.mark('support_dir');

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
    FrameStats.mark('gemma_init');
    onDeviceModels = OnDeviceModelManager(
      spec: Abi.current() == Abi.androidX64 || Abi.current() == Abi.androidIA32
          ? OnDeviceModels.qwen25_1_5bTask
          : OnDeviceModels.qwen25_1_5b,
    );
  }

  // Small settings reads run while the storage opens (they only touch the
  // OS secure store), instead of one after another before the first frame.
  final lock = AppLockController(settingsStore: OsSecretStore(), authenticator: LocalAuthAuthenticator());
  // First-launch introduction; skipped automatically when records exist.
  final onboarding = OnboardingSettings(OsSecretStore());
  final reminderSettings = ReminderSettings(OsSecretStore());
  final settingsLoaded = Future.wait([lock.load(), onboarding.load(), reminderSettings.load()]);

  // Encrypted storage: SQLCipher database + AES-256-GCM document files,
  // keys in Android Keystore / iOS Keychain. Data from older versions is
  // encrypted first; on failure nothing is deleted and an error is shown.
  final startup = await openSecureStorage(supportDir: supportDir, secrets: OsSecretStore());
  if (startup case StartupFailure(:final kind)) {
    settingsLoaded.ignore();
    runApp(StartupErrorApp(kind: kind, onRetry: main));
    return;
  }
  final ready = startup as SecureStorageReady;
  FrameStats.mark('secure_storage');
  final database = ready.database;
  final repository = DriftDocumentRepository(database, ready.files);

  // Optional app lock (off by default); locked on a cold start when on.
  await settingsLoaded;
  FrameStats.mark('settings_loaded');
  final backup = BackupService(
    database: database,
    fileStore: ready.files,
    workDir: Directory('${supportDir.path}${Platform.pathSeparator}backup_work'),
  );
  unawaited(backup.cleanUpLeftovers());

  // Medicine and follow-up reminders. Notifications are rescheduled now
  // and after every change (including a restore); Android reschedules
  // them itself after a reboot (boot receiver in AndroidManifest.xml).
  final medicines = DriftMedicinesRepository(database);
  final ReminderScheduler? reminderScheduler =
      Platform.isAndroid || Platform.isIOS ? NotificationReminderScheduler(LocalNotificationsGateway()) : null;
  if (reminderScheduler != null) {
    // Started once the first frame is on screen: rescheduling reads the
    // database and talks to the notification plugin, which the first
    // frame does not need.
    final sync = ReminderSync(
      medicines: medicines,
      documents: repository,
      scheduler: reminderScheduler,
      settings: reminderSettings,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => sync.start());
  }

  Widget app = AppScope(
    documents: repository,
    search: LocalDocumentSearch(repository),
    people: DriftPersonRepository(database),
    emergency: DriftEmergencyRepository(database),
    medicines: medicines,
    reminderScheduler: reminderScheduler,
    reminderSettings: reminderSettings,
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
    child: SecurityScope(
      lock: lock,
      backup: DeviceBackupActions(backup),
      child: MedRecordsApp(lock: lock, onboarding: onboarding),
    ),
  );

  // DEVELOPMENT-ONLY: the Database Viewer gets the same AppDatabase instance.
  // kDebugMode is a compile-time constant, so release builds drop this code.
  if (kDebugMode) {
    app = DatabaseViewerScope(inspector: DatabaseInspector(database, repository), child: app);
  }

  FrameStats.mark('run_app');
  runApp(app);
  FrameStats.start();
}

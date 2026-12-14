import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'app_scope.dart';
import 'core/config/app_features.dart';
import 'core/perf/frame_stats.dart';
import 'core/security/app_logger.dart';
import 'core/security/secret_store.dart';
import 'core/security/secure_startup.dart';
import 'core/utils/device_boot_clock.dart';
import 'dev/database_viewer/database_inspector.dart';
import 'dev/database_viewer/database_viewer_scope.dart';
import 'features/appointments/data/drift_appointment_repository.dart';
import 'features/backup/application/backup_actions.dart';
import 'features/backup/data/backup_service.dart';
import 'features/documents/data/drift_document_repository.dart';
import 'features/documents/data/local_document_search.dart';
import 'features/emergency/data/drift_emergency_repository.dart';
import 'features/medicines/application/caught_up_alert_store.dart';
import 'features/medicines/application/dose_actions.dart';
import 'features/medicines/application/medicine_name_checks.dart';
import 'features/medicines/application/reminder_scheduler.dart';
import 'features/medicines/application/reminder_settings.dart';
import 'features/medicines/application/reminder_sync.dart';
import 'features/medicines/data/drift_dose_log_repository.dart';
import 'features/medicines/data/drift_medicines_repository.dart';
import 'features/medicines/data/local_notifications_gateway.dart';
import 'features/people/application/active_person.dart';
import 'features/people/application/owner_backfill.dart';
import 'features/people/data/drift_person_repository.dart';
import 'features/records/application/records_filter.dart';
import 'features/records/application/records_view_mode.dart';
import 'features/records/data/drift_hospital_repository.dart';
import 'features/records/data/drift_hospital_visit_repository.dart';
import 'features/records/data/drift_records_browser.dart';
import 'features/onboarding/application/onboarding_settings.dart';
import 'features/settings/application/developer_settings.dart';
import 'core/database/app_database.dart' show debugRunRetention;
import 'features/processing/data/drift_debug_run_store.dart';
import 'features/processing/domain/debug/hybrid_debug.dart';
import 'features/processing/domain/verification/gemini_full_reading.dart';
import 'features/settings/application/language_settings.dart';
import 'features/translate/application/document_translation.dart';
import 'features/translate/data/mlkit_text_translator.dart';
import 'features/translate/data/translation_assets.dart';
import 'l10n/l10n.dart';
import 'features/processing/application/cloud_check_job.dart';
import 'features/processing/application/cloud_check_settings.dart';
import 'features/processing/application/page_verification_service.dart';
import 'features/processing/data/backend_page_verifier.dart';
import 'features/processing/data/drift_page_verification_store.dart';
import 'features/processing/application/cloud_consent_preference.dart';
import 'features/processing/application/document_processing_service.dart';
import 'features/processing/application/examination_repair_job.dart';
import 'features/documents/data/identifier_redaction_job.dart';
import 'features/processing/application/document_reading_consent.dart';
import 'features/processing/application/document_reading_job.dart';
import 'features/processing/data/ocr_redacted_page_source.dart';
import 'features/processing/data/plain_page_source.dart';
import 'features/processing/data/cloud_document_reader.dart';
import 'features/processing/data/file_fingerprint.dart';
import 'features/processing/data/local_document_text_extractor.dart';
import 'features/processing/data/mlkit_ocr_engine.dart';
import 'features/processing/data/pdf_page_image_renderer.dart';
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

  // Small settings reads run while the storage opens (they only touch the
  // OS secure store), instead of one after another before the first frame.
  final lock = AppLockController(settingsStore: OsSecretStore(), authenticator: LocalAuthAuthenticator());
  // First-launch introduction; skipped automatically when records exist.
  final onboarding = OnboardingSettings(OsSecretStore());
  final reminderSettings = ReminderSettings(OsSecretStore());
  // "Read handwriting with cloud AI": always ask (default) or not.
  final cloudConsent = CloudConsentPreference(OsSecretStore());
  // English (default) or Tamil; Tamil month names for dates.
  final language = LanguageSettings(OsSecretStore());
  // Whose records the app shows (one value for every tab); restored here.
  final activePerson = ActivePerson(OsSecretStore());
  // Records tab: "By category" (default) or "Timeline"; restored here.
  final recordsView = RecordsViewMode(OsSecretStore());
  // Hidden developer options (off; 7 taps on the version row).
  final developer = DeveloperSettings(OsSecretStore());
  // Cloud check: the agreement asked once at setup, and the mode (a
  // developer option; Balanced by default). No off switch.
  final cloudCheck = CloudCheckSettings(OsSecretStore());
  // File-only records: "Read type and date with AI?", asked once.
  final readingConsent = DocumentReadingConsent(OsSecretStore());
  final settingsLoaded = Future.wait([
    initAppDateFormatting().then((_) => language.load()),
    lock.load(),
    onboarding.load(),
    reminderSettings.load(),
    cloudConsent.load().then((_) {}),
    activePerson.load(),
    recordsView.load(),
    developer.load(),
    cloudCheck.load(),
    readingConsent.load(),
  ]);
  // Tamil names of medical words + names kept as written in translations
  // (bundled, offline). Read while the storage opens.
  final translationAssets = loadTranslationAssets(rootBundle);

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
  // Discharge summaries saved while vital signs were still moved out of
  // the examination get it back as printed (only records the old rule
  // made, unchanged since; see ExaminationRepair). Repeats nothing.
  unawaited(repairDischargeExaminations(database).catchError((Object e) {
    AppLogger.error('examination_repair', e);
    return 0;
  }));
  // Text saved while identifier removal stopped at a dot inside the value
  // ("[removed].0029016051") is redacted again. Repeats nothing.
  unawaited(redactStoredHospitalIdentifiers(database).catchError((Object e) {
    AppLogger.error('identifier_redaction', e);
    return 0;
  }));

  // Optional app lock (off by default); locked on a cold start when on.
  await settingsLoaded;
  FrameStats.mark('settings_loaded');
  final assets = await translationAssets;
  // "Show in Tamil": on-device ML Kit translation (Android / iOS). The
  // model is downloaded only after the user agrees.
  final translation = Platform.isAndroid || Platform.isIOS
      ? DocumentTranslation(
          translator: MlKitTextTranslator(),
          glossary: assets.glossary,
          medicineNames: assets.medicineNames,
        )
      : null;
  final backup = BackupService(
    database: database,
    fileStore: ready.files,
    workDir: Directory('${supportDir.path}${Platform.pathSeparator}backup_work'),
  );
  unawaited(backup.cleanUpLeftovers());

  // Medicine, repeat-test and appointment reminders. Notifications are rescheduled now
  // and after every change (including a restore); Android reschedules
  // them itself after a reboot (boot receiver in AndroidManifest.xml).
  final medicines = DriftMedicinesRepository(database);
  final appointments = DriftAppointmentRepository(database);
  // Taken doses (Today screen, notification button). Taps on
  // Taken taps made while the app was closed are kept in the OS secure
  // store and applied when the app opens (see PendingDoseActionStore).
  final doseLog = DriftDoseLogRepository(database);
  final doseActions = DoseActionHandler(
    log: doseLog,
    pending: PendingDoseActionStore(OsSecretStore()),
    // "Snooze 1 hour" on reminder notifications.
    reminders: medicines,
  );
  // Taken tapped in the notification shade while the app is running
  // is applied straight away (the tap is handled in another isolate).
  if (Platform.isAndroid || Platform.isIOS) doseActions.listenForBackgroundTaps();
  final notificationsAvailable = Platform.isAndroid || Platform.isIOS;
  final gateway = notificationsAvailable
      ? LocalNotificationsGateway(
          onResponse: (actionId, payload) => doseActions.handle(actionId: actionId, payload: payload),
        )
      : null;
  final ReminderScheduler? reminderScheduler = gateway == null
      ? null
      : NotificationReminderScheduler(
          gateway,
          // Appointment alerts missed while the phone was off are shown
          // late, once (see missedAppointmentAlerts).
          caughtUp: CaughtUpAlertStore(OsSecretStore()),
          bootedAt: DeviceBootClock.lastBoot,
        );
  if (reminderScheduler != null) {
    // Started once the first frame is on screen: rescheduling reads the
    // database and talks to the notification plugin, which the first
    // frame does not need.
    final sync = ReminderSync(
      medicines: medicines,
      documents: repository,
      scheduler: reminderScheduler,
      settings: reminderSettings,
      appointments: appointments,
      doseLog: doseLog,
      language: language,
    );
    // Kept for the app's lifetime: back in the foreground, missed alerts
    // are checked again.
    AppLifecycleListener(onResume: sync.resumed);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      sync.start();
      // Started by tapping a notification: Today is already the first tab;
      // a Taken tap that opened the app is recorded.
      unawaited(
        gateway!.launchResponse().then((r) {
          if (r != null && r.actionId != null) return doseActions.handle(actionId: r.actionId, payload: r.payload);
        }),
      );
    });
  }

  // Cloud check of pages (only in builds with the cloud service; records
  // say "cloud check unavailable" otherwise). Pages not finished while
  // importing are finished in the background: at start and when the app
  // comes back, once the person has agreed.
  final pageChecks = DriftPageVerificationStore(database);
  final verification = PageVerificationService(
    verifier: AppFeatures.cloudReadingAvailable
        ? BackendPageVerifier(baseUrl: AppFeatures.cloudBackendUrl, appToken: AppFeatures.cloudAppToken)
        : null,
    store: pageChecks,
    mode: () => cloudCheck.mode,
  );
  final cloudCheckJob = CloudCheckJob(
    service: verification,
    store: pageChecks,
    records: repository,
    textExtractor: LocalDocumentTextExtractor(MlKitOcrEngine(), getTemporaryDirectory),
    tempDir: getTemporaryDirectory,
  );
  void runCloudChecks() {
    if (AppFeatures.fileOnlyRecords || !cloudCheck.agreed) return;
    unawaited(cloudCheckJob.run().catchError((Object e) {
      AppLogger.error('cloud_check_job', e);
      return 0;
    }));
  }

  WidgetsBinding.instance.addPostFrameCallback((_) => runCloudChecks());
  AppLifecycleListener(onResume: runCloudChecks);

  // File-only records: type, date and printed patient name read in the
  // background (the first pages sent as they are, nothing blacked out; only
  // those three are kept, and the name never assigns a record). At
  // start, when the app comes back, after each upload and on agreeing.
  final backgroundReader = AppFeatures.cloudReadingAvailable
      ? BackendCloudDocumentReader(baseUrl: AppFeatures.cloudBackendUrl, appToken: AppFeatures.cloudAppToken)
      : null;
  final documentReading = DocumentReadingJob(
    records: repository,
    reader: backgroundReader,
    redactedPages: AppFeatures.cloudReadingAvailable ? const PlainPageSource(maxPages: DocumentReadingJob.maxPages) : null,
    consent: readingConsent,
    tempDir: getTemporaryDirectory,
    // Then the full reading: every page (up to 20, six per request) for
    // medicines, follow-up, instructions and precautions, stored internally
    // only (unverified; never reminders or appointments).
    fullRecords: repository,
    dateSuggestions: repository,
    instructionReader: backgroundReader,
    fullPages: AppFeatures.cloudReadingAvailable ? const PlainPageSource(maxPages: DocumentReadingJob.maxFullPages) : null,
  );
  // Medicine names read by AI looked up online (only the names are sent),
  // as hints on the review screens; same build flag and agreement as the
  // reading above. Kept in memory only.
  final nameChecks = backgroundReader == null
      ? null
      : MedicineNameChecks(verifier: backgroundReader, isEnabled: () => readingConsent.agreed);
  void runDocumentReading() {
    if (!AppFeatures.fileOnlyRecords) return;
    unawaited(documentReading.run().catchError((Object e) {
      AppLogger.error('document_reading_job', e);
      return 0;
    }));
  }

  WidgetsBinding.instance.addPostFrameCallback((_) => runDocumentReading());
  AppLifecycleListener(onResume: runDocumentReading);
  readingConsent.addListener(runDocumentReading);

  // DEVELOPER ONLY: extraction runs recorded with developer options on;
  // runs older than 30 days are deleted at start.
  final debugRuns = DriftDebugRunStore(database);
  unawaited(debugRuns.prune(debugRunRetention).catchError((Object e) {
    AppLogger.error('debug_runs_prune', e);
    return 0;
  }));

  final people = DriftPersonRepository(database);
  // A removed family member stops being the active person.
  people.watchAll().listen(activePerson.reconcile, onError: (Object e) => AppLogger.error('active_person_watch', e));
  // Records saved Unassigned (e.g. before the person was added) whose printed
  // name matches one member are suggested on Records (never linked until the
  // user confirms each): at start and whenever a member is added or renamed.
  final ownerBackfill = OwnerBackfill(matcher: repository, people: people, store: OsSecretStore());
  if (!AppFeatures.fileOnlyRecords) ownerBackfill.start();

  Widget app = AppScope(
    documents: repository,
    search: LocalDocumentSearch(repository),
    people: people,
    activePerson: activePerson,
    recordsView: recordsView,
    recordsFilter: RecordsFilter(),
    emergency: DriftEmergencyRepository(database),
    medicines: medicines,
    appointments: appointments,
    hospitals: DriftHospitalRepository(database),
    hospitalVisits: DriftHospitalVisitRepository(database, repository, appointments),
    recordsBrowser: DriftRecordsBrowser(database),
    onboarding: onboarding,
    developer: developer,
    ownerBackfill: ownerBackfill,
    cloudCheck: cloudCheck,
    verification: verification,
    cloudCheckJob: cloudCheckJob,
    documentReading: documentReading,
    debugRuns: debugRuns,
    nameChecks: nameChecks,
    doseLog: doseLog,
    doseActions: doseActions,
    language: language,
    glossary: assets.glossary,
    translation: translation,
    reminderScheduler: reminderScheduler,
    reminderSettings: reminderSettings,
    // On-device only: PDF text via pdfrx, OCR via bundled ML Kit model.
    processing: DocumentProcessingService(
      textExtractor: LocalDocumentTextExtractor(MlKitOcrEngine(), getTemporaryDirectory),
      documents: repository,
      fingerprinter: sha256OfFile,
      // Optional (build flag + service URL); only used per document after
      // explicit user consent. The service picks the AI provider and model;
      // no provider API key is ever stored on the phone.
      cloudReader: AppFeatures.cloudReadingAvailable
          ? BackendCloudDocumentReader(baseUrl: AppFeatures.cloudBackendUrl, appToken: AppFeatures.cloudAppToken)
          : null,
      // Whole pages of scanned PDFs for "Read handwriting with cloud AI"
      // (only rendered after consent for that document).
      pageRenderer: AppFeatures.cloudReadingAvailable ? const PdfPageImageRenderer() : null,
      cloudConsent: cloudConsent,
      // Records extraction runs only while developer options are on.
      debugLogger: HybridDebugLogger(enabled: () => developer.enabled),
      // Read with cloud AI: targeted verification; developer mode also asks
      // for cloud AI's full reading (suggestions only, for analysis).
      verificationMode: () => developer.enabled ? CloudVerificationMode.full : CloudVerificationMode.targeted,
      // Independent reading: every original page, identifiers blacked out.
      redactedPages:
          AppFeatures.cloudReadingAvailable ? OcrRedactedPageSource(MlKitOcrEngine(), getTemporaryDirectory) : null,
    ),
    // "Share → Medical Records" from WhatsApp, email, Files. Android only
    // for now (iOS needs a Share Extension). Copies stay in the app cache.
    shares: Platform.isAndroid
        ? IncomingShareService(source: const PluginShareSource(), temporaryDirectory: getTemporaryDirectory)
        : null,
    child: SecurityScope(
      lock: lock,
      backup: DeviceBackupActions(backup),
      child: MedRecordsApp(
        lock: lock,
        onboarding: onboarding,
        cloudCheck: cloudCheck,
        readingConsent: readingConsent,
        // Set up before this version: the agreement is asked as "New: ...".
        cloudCheckIsUpdate: onboarding.done,
      ),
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

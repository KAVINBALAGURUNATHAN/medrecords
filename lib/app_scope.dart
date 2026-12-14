import 'package:flutter/widgets.dart';

import 'features/appointments/domain/appointment_repository.dart';
import 'features/documents/data/document_picker.dart';
import 'features/documents/domain/document_repository.dart';
import 'features/documents/domain/document_search.dart';
import 'features/emergency/domain/emergency_repository.dart';
import 'features/medicines/application/dose_actions.dart';
import 'features/medicines/application/medicine_name_checks.dart';
import 'features/medicines/application/reminder_scheduler.dart';
import 'features/medicines/application/reminder_settings.dart';
import 'features/medicines/domain/dose_log_repository.dart';
import 'features/medicines/domain/medicines_repository.dart';
import 'features/onboarding/application/onboarding_settings.dart';
import 'features/people/application/active_person.dart';
import 'features/people/application/owner_backfill.dart';
import 'features/people/domain/person_repository.dart';
import 'features/records/application/records_filter.dart';
import 'features/records/application/records_view_mode.dart';
import 'features/records/domain/hospital.dart';
import 'features/records/domain/record_browse.dart';
import 'features/settings/application/developer_settings.dart';
import 'features/processing/domain/debug/debug_run_store.dart';
import 'features/settings/application/language_settings.dart';
import 'features/processing/application/cloud_check_job.dart';
import 'features/processing/application/document_reading_job.dart';
import 'features/processing/application/cloud_check_settings.dart';
import 'features/processing/application/document_processing_service.dart';
import 'features/processing/application/page_verification_service.dart';
import 'features/share_in/application/incoming_share_service.dart';
import 'features/translate/application/document_translation.dart';
import 'features/translate/domain/medical_glossary.dart';

/// Hands app-wide dependencies to widgets. Screens only see the
/// repository interface, never Drift or the file system.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.documents,
    required this.search,
    this.people,
    this.processing,
    this.shares,
    this.medicines,
    this.reminderScheduler,
    this.reminderSettings,
    this.emergency,
    this.appointments,
    this.doseLog,
    this.doseActions,
    this.language,
    this.glossary,
    this.translation,
    this.hospitals,
    this.hospitalVisits,
    this.recordsBrowser,
    this.onboarding,
    this.developer,
    this.ownerBackfill,
    this.cloudCheck,
    this.verification,
    this.cloudCheckJob,
    this.documentReading,
    this.debugRuns,
    this.nameChecks,
    this.picker = const DocumentPicker(),
    this._activePerson,
    this._recordsView,
    this._recordsFilter,
    required super.child,
  });

  final DocumentRepository documents;
  final DocumentSearch search;
  final DocumentPicker picker;

  /// Family members. Null hides the family-member switcher and picker.
  final PersonRepository? people;

  /// Text extraction + analysis for new imports. Null disables automatic
  /// extraction (the review screen then works as manual entry).
  final DocumentProcessingService? processing;

  /// Files shared from other apps ("Share → Medical Records"). Null where
  /// receiving shares is not set up (iOS, desktop, tests).
  final IncomingShareService? shares;

  /// Medicine plans and reminders. Null hides the Medicines screen and the
  /// "Set up reminders" / "Remind me" buttons.
  final MedicinesRepository? medicines;

  /// Phone notifications for plans and reminders. Null where notifications
  /// are not available (tests, desktop); reminders are then only listed.
  final ReminderScheduler? reminderScheduler;

  /// "Show medicine names in notifications" (off by default).
  final ReminderSettings? reminderSettings;

  /// Emergency cards. Shown only together with [people]; null hides them.
  final EmergencyRepository? emergency;

  /// Doctor appointments. Null hides the Appointments section and the
  /// "Schedule appointment" buttons.
  final AppointmentRepository? appointments;

  /// Taken doses (missed ones are worked out). Together with [medicines] it shows the Today
  /// screen (first tab) and dose history; null hides them.
  final DoseLogRepository? doseLog;

  /// Notification taps (Taken, open Today). Null in tests/desktop.
  final DoseActionHandler? doseActions;

  /// English / Tamil. Null (tests) keeps English and hides the language rows.
  final LanguageSettings? language;

  /// Tamil names and meanings of medical words (shown in Tamil only).
  /// Null hides them.
  final MedicalGlossary? glossary;

  /// "Show in Tamil" for document text (on-device). Null hides it.
  final DocumentTranslation? translation;

  /// Hospitals shared by the family (v15). Null in tests that don't need it.
  final HospitalRepository? hospitals;

  /// Per-person hospital visits (v15).
  final HospitalVisitRepository? hospitalVisits;

  /// Patient -> Category -> Hospital -> Date browsing (v15).
  final RecordsBrowser? recordsBrowser;

  /// First-run hints (Today's "Getting started" card). Null: the card can
  /// only be closed for the current screen.
  final OnboardingSettings? onboarding;

  /// Hidden developer options ("Show read text"). Null: never shown.
  final DeveloperSettings? developer;

  /// Links Unassigned records to a newly added family member by the
  /// printed patient name; its notice is shown once on the home screen.
  final OwnerBackfill? ownerBackfill;

  /// Cloud check agreement and mode (v22); null in tests.
  final CloudCheckSettings? cloudCheck;

  /// The cloud check of pages (null: not in this build / tests).
  final PageVerificationService? verification;

  /// Finishes cloud checks of saved records in the background.
  final CloudCheckJob? cloudCheckJob;

  /// File-only records: reads type and date in the background (null: not
  /// in this build / tests).
  final DocumentReadingJob? documentReading;

  /// DEVELOPER ONLY: saved extraction runs (v23 debug tables); null in
  /// tests and when there is no database.
  final DebugRunStore? debugRuns;

  /// Online look-up of medicine names read by AI (hints on the review
  /// screens). Null when cloud AI is not in this build (and in tests).
  final MedicineNameChecks? nameChecks;

  final ActivePerson? _activePerson;
  final RecordsViewMode? _recordsView;

  /// The Records tab's "By category | Timeline" choice. Without one given
  /// (tests), one in-memory value per document repository.
  RecordsViewMode get recordsView => _recordsView ?? (_fallbackView[documents] ??= RecordsViewMode.inMemory());

  static final _fallbackView = Expando<RecordsViewMode>('recordsView');

  final RecordsFilter? _recordsFilter;

  /// The Records filters shared by the Timeline and the drill-down
  /// screens (this session only). Without one given (tests), one per
  /// document repository.
  RecordsFilter get recordsFilter => _recordsFilter ?? (_fallbackFilter[documents] ??= RecordsFilter());

  static final _fallbackFilter = Expando<RecordsFilter>('recordsFilter');

  /// Whose records every tab shows, and who new records, medicines and
  /// appointments are for. Without one given (tests), one in-memory value
  /// is shared by everything using the same document repository.
  ActivePerson get activePerson => _activePerson ?? (_fallbackActive[documents] ??= ActivePerson.inMemory());

  static final _fallbackActive = Expando<ActivePerson>('activePerson');

  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      documents != oldWidget.documents ||
      search != oldWidget.search ||
      people != oldWidget.people ||
      hospitals != oldWidget.hospitals ||
      hospitalVisits != oldWidget.hospitalVisits ||
      recordsBrowser != oldWidget.recordsBrowser ||
      onboarding != oldWidget.onboarding ||
      developer != oldWidget.developer ||
      ownerBackfill != oldWidget.ownerBackfill ||
      cloudCheck != oldWidget.cloudCheck ||
      verification != oldWidget.verification ||
      cloudCheckJob != oldWidget.cloudCheckJob ||
      documentReading != oldWidget.documentReading ||
      debugRuns != oldWidget.debugRuns ||
      nameChecks != oldWidget.nameChecks ||
      processing != oldWidget.processing ||
      shares != oldWidget.shares ||
      medicines != oldWidget.medicines ||
      reminderScheduler != oldWidget.reminderScheduler ||
      reminderSettings != oldWidget.reminderSettings ||
      emergency != oldWidget.emergency ||
      appointments != oldWidget.appointments ||
      doseLog != oldWidget.doseLog ||
      doseActions != oldWidget.doseActions ||
      language != oldWidget.language ||
      glossary != oldWidget.glossary ||
      translation != oldWidget.translation ||
      picker != oldWidget.picker ||
      _activePerson != oldWidget._activePerson ||
      _recordsView != oldWidget._recordsView ||
      _recordsFilter != oldWidget._recordsFilter;
}

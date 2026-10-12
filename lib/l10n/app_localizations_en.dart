// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Medical Records';

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get close => 'Close';

  @override
  String get done => 'Done';

  @override
  String get add => 'Add';

  @override
  String get remove => 'Remove';

  @override
  String get change => 'Change';

  @override
  String get back => 'Back';

  @override
  String get next => 'Next';

  @override
  String get skip => 'Skip';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get notNow => 'Not now';

  @override
  String get tryAgain => 'Try Again';

  @override
  String get tryAgainLower => 'Try again';

  @override
  String get relToday => 'Today';

  @override
  String get relYesterday => 'Yesterday';

  @override
  String get relTomorrow => 'Tomorrow';

  @override
  String relDaysAgo(int days) {
    return '$days days ago';
  }

  @override
  String relInDays(int days) {
    return 'In $days days';
  }

  @override
  String clockAm(String time) {
    return '$time AM';
  }

  @override
  String clockPm(String time) {
    return '$time PM';
  }

  @override
  String get searchRecordsHint => 'Search medical records…';

  @override
  String get searchLabel => 'Search';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get medicalDisclaimer =>
      'Not medical advice — check with your doctor.';

  @override
  String get notSpecified => 'Not specified';

  @override
  String removeFilter(String label) {
    return 'Remove filter: $label';
  }

  @override
  String get errorLabel => 'Error';

  @override
  String get loadingRecords => 'Loading your records';

  @override
  String get startupErrorTitle => 'Records could not be opened';

  @override
  String get startupMigrationFailed =>
      'Your records could not be converted to the new encrypted format. They were kept exactly as they were. Make sure the phone has free storage space, then try again.';

  @override
  String get startupKeyStoreUnavailable =>
      'The phone’s secure key storage could not be read. Unlock the phone and try again; restarting the phone can also help.';

  @override
  String get startupKeyMissing =>
      'The key that protects your records is no longer available on this phone, so they cannot be opened. They have not been deleted. If you have a backup, you can restore it after reinstalling the app.';

  @override
  String get startupOpenFailed =>
      'Your records could not be opened. They have not been deleted. Please try again.';

  @override
  String get navToday => 'Today';

  @override
  String get navRecords => 'Records';

  @override
  String get navVisits => 'Visits';

  @override
  String get navVisitsTooltip => 'Appointments';

  @override
  String get navMedicines => 'Medicines';

  @override
  String get navMore => 'More';

  @override
  String get moreTitle => 'More';

  @override
  String get moreTrends => 'Trends';

  @override
  String get moreMedicineHistory => 'Medicine history';

  @override
  String get moreEmergencyCard => 'Emergency card';

  @override
  String get moreShareWithDoctor => 'Share with doctor';

  @override
  String get medDoseStatusTaken => 'Taken';

  @override
  String get medDoseStatusSkipped => 'Skipped';

  @override
  String get medDoseStatusMissed => 'Missed';

  @override
  String get medDayPartMorning => 'Morning';

  @override
  String get medDayPartAfternoon => 'Afternoon';

  @override
  String get medDayPartEvening => 'Evening';

  @override
  String get medDayPartNight => 'Night';

  @override
  String medAdherenceNoneYet(int days) {
    return 'No doses to count in the last $days days yet.';
  }

  @override
  String medAdherenceLine(int taken, int total, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$taken of $total doses taken in the last $days days',
      one: '$taken of $total dose taken in the last $days days',
    );
    return '$_temp0';
  }

  @override
  String medSummaryDoseLine(int taken, int total, int days) {
    return 'Doses taken in the last $days days: $taken of $total';
  }

  @override
  String get medDayStatusAllTaken => 'All taken';

  @override
  String get medDayStatusNoneMissed => 'None missed';

  @override
  String get medDayStatusSomeMissed => 'Some missed';

  @override
  String get medDayStatusAllMissed => 'All missed';

  @override
  String get medDayStatusNothingDue => 'Nothing due';

  @override
  String get medDayStatusInProgress => 'In progress';

  @override
  String medCountTaken(int count) {
    return '$count taken';
  }

  @override
  String medCountSkipped(int count) {
    return '$count skipped';
  }

  @override
  String medCountMissed(int count) {
    return '$count missed';
  }

  @override
  String medCountStillDue(int count) {
    return '$count still due';
  }

  @override
  String medLabelWithDetails(String label, String details) {
    return '$label: $details';
  }

  @override
  String medWithBrackets(String text, String details) {
    return '$text ($details)';
  }

  @override
  String medMissedThisWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count doses missed this week',
      one: '1 dose missed this week',
      zero: 'No doses missed this week',
    );
    return '$_temp0';
  }

  @override
  String medMissedInLastDays(int count, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count missed in the last $days days',
      zero: 'None missed in the last $days days',
    );
    return '$_temp0';
  }

  @override
  String medDoseChartSummary(int days, int taken, int missed, int skipped) {
    return 'Last $days days: $taken taken, $missed missed, $skipped skipped';
  }

  @override
  String medTakenOfTotal(int taken, int total) {
    return '$taken of $total taken';
  }

  @override
  String medWeekCountsLine(String week, int taken, int total) {
    return 'Week of $week: $taken of $total';
  }

  @override
  String medNoMissedInLastDays(int days) {
    return 'No missed doses in the last $days days.';
  }

  @override
  String get medReminderKindFollowUp => 'Follow-up visit';

  @override
  String get medReminderKindRepeatTest => 'Repeat test';

  @override
  String get medReminderKindCustom => 'Reminder';

  @override
  String get medNotifMedicineTitle => 'Medicine reminder';

  @override
  String get medNotifHiddenMedicineBody =>
      'Time for a medicine. Open the app to see which.';

  @override
  String get medNotifReminderTitle => 'Health reminder';

  @override
  String get medNotifHiddenReminderBody =>
      'You have a reminder. Open the app to see it.';

  @override
  String get medNotifAppointmentTitle => 'Appointment reminder';

  @override
  String get medNotifMissedTitle => 'Missed doses today';

  @override
  String medNotifMissedBodyHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count doses today were not marked as taken. Open the app to see which.',
      one: '1 dose today was not marked as taken. Open the app to see which.',
    );
    return '$_temp0';
  }

  @override
  String medNotifMissedBodyNames(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count doses today were not marked as taken: $names.',
      one: '1 dose today was not marked as taken: $names.',
    );
    return '$_temp0';
  }

  @override
  String medNotifPrescribedByOn(String doctor, String date) {
    return 'as prescribed by $doctor on $date';
  }

  @override
  String medNotifPrescribedBy(String doctor) {
    return 'as prescribed by $doctor';
  }

  @override
  String medNotifPrescribedOn(String date) {
    return 'as prescribed on $date';
  }

  @override
  String medNotifMedicineBody(String medicine) {
    return 'Reminder: $medicine';
  }

  @override
  String medNotifMedicineBodyWithOrigin(String medicine, String origin) {
    return 'Reminder: $medicine ($origin)';
  }

  @override
  String medVisitInMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'in $minutes minutes',
      one: 'in 1 minute',
    );
    return '$_temp0';
  }

  @override
  String medVisitInHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'in $hours hours',
      one: 'in 1 hour',
    );
    return '$_temp0';
  }

  @override
  String medVisitTodayAt(String time) {
    return 'today at $time';
  }

  @override
  String get medVisitToday => 'today';

  @override
  String medVisitTomorrowAt(String time) {
    return 'tomorrow at $time';
  }

  @override
  String get medVisitTomorrow => 'tomorrow';

  @override
  String medVisitOnDateAt(String date, String time) {
    return 'on $date at $time';
  }

  @override
  String medVisitOnDate(String date) {
    return 'on $date';
  }

  @override
  String medNotifVisitBody(String when) {
    return 'Doctor visit $when';
  }

  @override
  String get medNotifActionTaken => 'Taken';

  @override
  String get medNotifActionSkip => 'Skip';

  @override
  String get medNotifChannelReminders => 'Reminders';

  @override
  String get medNotifChannelRemindersDescription =>
      'Medicine, follow-up and repeat-test reminders you set up';

  @override
  String get medNotifChannelAlarms => 'Medicine alarms';

  @override
  String get medNotifChannelAlarmsDescription =>
      'Medicine reminders in alarm mode: they ring until you tap Taken or Skip';

  @override
  String onboardingWelcomeTitle(String appName) {
    return 'Welcome to $appName';
  }

  @override
  String get onboardingWelcomeBody =>
      'Keep all your family’s medical records in one place: reports, prescriptions, bills and scans, sorted by person and date.';

  @override
  String get onboardingPrivateTitle => 'Private by design';

  @override
  String get onboardingPrivateBodyCloud =>
      'Your records are stored only on this phone, encrypted. There is no account. Documents are read on the phone. A document is sent away for reading only when you choose “Read with cloud AI” for it.';

  @override
  String get onboardingPrivateBodyLocal =>
      'Your records are stored only on this phone, encrypted. There is no account and nothing is uploaded. Documents are read on the phone.';

  @override
  String get onboardingAdviceTitle => 'Not medical advice';

  @override
  String onboardingAdviceBody(String appName) {
    return '$appName stores and organises what your documents say. It does not diagnose or give medical advice. Always check with your doctor.';
  }

  @override
  String get onboardingSetupTitle => 'Who is this for?';

  @override
  String get onboardingSetupBody =>
      'Add yourself to start. You can add family members later.';

  @override
  String get onboardingSetupDoneBody => 'You can add family members any time.';

  @override
  String get onboardingDefaultMeName => 'Me';

  @override
  String get onboardingAddMeFailed =>
      'Could not add you. You can do this later.';

  @override
  String onboardingPageOf(int page, int count) {
    return 'Page $page of $count';
  }

  @override
  String onboardingStepOf(int step, int count) {
    return 'Step $step of $count';
  }

  @override
  String get onboardingGetStarted => 'Get started';

  @override
  String onboardingAdded(String name) {
    return 'Added $name';
  }

  @override
  String get onboardingNameLabel => 'Your name (optional)';

  @override
  String get onboardingNameHint => 'e.g. Priya';

  @override
  String get onboardingAdding => 'Adding…';

  @override
  String get onboardingAddMe => 'Add me';

  @override
  String get onboardingLockOn => 'App lock is on';

  @override
  String get onboardingLockBody =>
      'Optional: ask for your fingerprint, face or phone PIN each time the app opens.';

  @override
  String get onboardingLockTurnOn => 'Turn on app lock';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguageHeader => 'Language';

  @override
  String get languageRowTitle => 'Language / மொழி';

  @override
  String get settingsPrivacyHeader => 'Privacy';

  @override
  String get settingsRemindersHeader => 'Reminders';

  @override
  String get settingsSecurityHeader => 'Security';

  @override
  String get settingsCloudHeader => 'Reading documents with AI';

  @override
  String get settingsAboutHeader => 'About & privacy';

  @override
  String get privacyCardTitle => 'Your records stay on this phone.';

  @override
  String get privacyPointEncrypted =>
      'Records and document files are kept in this app’s private storage and are encrypted (locked) on this phone. The keys are kept in the phone’s secure key storage.';

  @override
  String get privacyPointNoBackups =>
      'They are not included in phone or cloud backups. There is no account.';

  @override
  String get privacyPointUploadCloud =>
      'Nothing is uploaded unless you tap “Read with cloud AI” for a document and agree. Then only that document’s text (or its photo, if the text cannot be read) is sent to this app’s cloud AI service to be read. The app does not store it.';

  @override
  String get privacyPointUploadNone =>
      'Nothing is uploaded: reading and organising documents happens only on this phone.';

  @override
  String get privacyPointBackupPassword =>
      'Backups you make are locked with your password. Anyone who knows the password can open them.';

  @override
  String get privacyPointRooted =>
      'Encryption cannot protect records on a rooted, jailbroken or otherwise compromised phone.';

  @override
  String get privacyTechnical =>
      'Technical details: database encrypted with SQLCipher, each document file with AES-256; keys protected by Android Keystore / iOS Keychain.';

  @override
  String get cloudAiHeader => 'Cloud AI';

  @override
  String get cloudAiTitle => 'Read with cloud AI (optional)';

  @override
  String get cloudAiWhat =>
      'When the built-in reading misses details or a photo is hard to read, you can ask a cloud AI to read that one document and suggest the details. You still review and confirm everything before it is saved.';

  @override
  String get cloudAiWhen =>
      'It is used only when you tap “Read with cloud AI” (or “Read handwriting with cloud AI”) on a document. Nothing is sent automatically.';

  @override
  String get cloudAiSent =>
      'What is sent: only the text read from the document on this phone, or, when that text is unusable or the document looks handwritten or scanned, the photo or pictures of its pages (up to 6). It goes to this app’s cloud AI service, which passes it to an AI provider chosen by the app owner. The app does not store it.';

  @override
  String get cloudAiAskTitle => 'Ask before sending handwriting';

  @override
  String get cloudAiAskSubtitle =>
      'Show what will be sent and to whom before page pictures leave this phone (recommended).';
}

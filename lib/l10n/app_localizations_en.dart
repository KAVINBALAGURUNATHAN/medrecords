// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get reminderOffsetSameDay => 'Same day';

  @override
  String get reminderOffsetDayBefore => '1 day before';

  @override
  String get reminderOffsetCustom => 'Custom';

  @override
  String get apptReminderOff => 'Reminder off';

  @override
  String apptReminderSummarySameDay(String time) {
    return 'Reminder: same day, $time';
  }

  @override
  String apptReminderSummaryDayBefore(String time) {
    return 'Reminder: 1 day before, $time';
  }

  @override
  String apptReminderSummaryCustom(String date, String time) {
    return 'Reminder: $date, $time';
  }

  @override
  String get apptNotifWhenToday => 'today';

  @override
  String get apptNotifWhenTomorrow => 'tomorrow';

  @override
  String apptNotifWhenOn(String date) {
    return 'on $date';
  }

  @override
  String apptNotifBody(String when, String who) {
    return 'Appointment $when$who.';
  }

  @override
  String apptNotifBodyAt(String when, String time, String who) {
    return 'Appointment $when at $time$who.';
  }

  @override
  String get apptWarnBeforeDocTitle => 'Before the document date';

  @override
  String apptWarnBeforeDoc(String date) {
    return 'This appointment is before the document date ($date). Save anyway?';
  }

  @override
  String get apptSaveAnyway => 'Save anyway';

  @override
  String get apptWarnPastTitle => 'Date has passed';

  @override
  String get apptWarnPast =>
      'This date has passed. Save as a past appointment?';

  @override
  String get apptSaveAsPast => 'Save as past';

  @override
  String get apptReminderPassed =>
      'The reminder time has already passed; no notification will be sent.';

  @override
  String get apptDateNotSpecified => 'date not specified';

  @override
  String apptFollowUpFrom(String source) {
    return 'Follow-up from $source';
  }

  @override
  String apptSuggestionNote(String basis) {
    return 'Suggested date. $basis. Check it with your doctor.';
  }

  @override
  String apptNextVisit(String when) {
    return 'Next visit: $when';
  }

  @override
  String apptSuggestedDate(String date) {
    return 'Suggested: $date';
  }

  @override
  String get apptSuggestionUnavailable =>
      'Suggested date not available — the document date is not known';

  @override
  String get apptFollowUp => 'Follow-up';

  @override
  String apptAsWritten(String text) {
    return 'As written: “$text”';
  }

  @override
  String get apptCheckOriginal => 'Check this against the original document.';

  @override
  String get apptSchedule => 'Schedule appointment';

  @override
  String get apptNoFollowUp => 'No next visit written on this record';

  @override
  String apptScheduled(String when) {
    return 'Appointment scheduled: $when';
  }

  @override
  String get apptViewAppointment => 'View appointment';

  @override
  String get apptTitle => 'Appointments';

  @override
  String get apptNew => 'New appointment';

  @override
  String get apptNewTooltip => 'Add a new appointment';

  @override
  String get apptLoadError => 'Unable to load your appointments.';

  @override
  String get apptEmptyTitle => 'No appointments yet';

  @override
  String apptEmptyFor(String name) {
    return 'No appointments for $name';
  }

  @override
  String get apptEmptyMessage =>
      'Add a doctor appointment, or open a record and tap “Schedule appointment”.';

  @override
  String get apptUpcoming => 'Upcoming';

  @override
  String get apptPast => 'Past';

  @override
  String get apptNoUpcoming => 'No upcoming appointments.';

  @override
  String get apptTimeNotSet => 'Time not set';

  @override
  String apptForPerson(String name) {
    return 'For $name';
  }

  @override
  String get apptNoReminder => 'No reminder';

  @override
  String apptViewOn(String date) {
    return 'View appointment on $date';
  }

  @override
  String get apptView => 'View';

  @override
  String get apptDeleteTitle => 'Delete this appointment?';

  @override
  String get apptDeleteWithReminder =>
      'The appointment and its reminder will be removed. Your records are not changed.';

  @override
  String get apptDeleteMessage =>
      'The appointment will be removed. Your records are not changed.';

  @override
  String get apptDeleted => 'Appointment deleted.';

  @override
  String get apptDeleteFailed => 'Unable to delete. Please try again.';

  @override
  String get apptLoadOneError => 'Unable to load this appointment.';

  @override
  String get apptSingle => 'Appointment';

  @override
  String get apptNotFound => 'Appointment not found';

  @override
  String get apptMaybeDeleted => 'It may have been deleted.';

  @override
  String get apptDoctor => 'Doctor';

  @override
  String get apptHospital => 'Hospital / clinic';

  @override
  String get apptNotes => 'Notes';

  @override
  String get apptEdit => 'Edit appointment';

  @override
  String get apptMoreOptions => 'More options';

  @override
  String get apptDeleteAction => 'Delete appointment';

  @override
  String get apptNoReminderSet => 'No reminder set';

  @override
  String get apptSetReminder => 'Set reminder';

  @override
  String get apptChangeReminder => 'Change reminder';

  @override
  String get apptSourceDeleted => 'Source document deleted';

  @override
  String get apptAddedByYou => 'Added by you (no source document)';

  @override
  String get apptSourceDocument => 'Source document';

  @override
  String get apptOpenRecord => 'Open record';

  @override
  String get apptViewOriginal => 'View original document';

  @override
  String get apptDateHelp => 'Appointment date';

  @override
  String get apptTimeHelp => 'Appointment time';

  @override
  String get apptReminderTimeHelp => 'Reminder time';

  @override
  String get apptReminderDateHelp => 'Reminder date';

  @override
  String get apptSaved => 'Appointment saved.';

  @override
  String get apptChangesSaved => 'Changes saved.';

  @override
  String get apptNotificationsOff =>
      'Notifications are off for this app, so the reminder is only listed here.';

  @override
  String get apptSaveFailed => 'Unable to save. Please try again.';

  @override
  String get apptDate => 'Date';

  @override
  String get apptChooseADate => 'Choose a date';

  @override
  String get apptChooseDate => 'Choose date';

  @override
  String get apptChangeDate => 'Change date';

  @override
  String get apptDateError => 'Choose the appointment date.';

  @override
  String get apptTime => 'Time';

  @override
  String get apptNotSet => 'Not set';

  @override
  String get apptSetTime => 'Set time';

  @override
  String get apptChangeTime => 'Change time';

  @override
  String get apptClear => 'Clear';

  @override
  String get apptChangePerson => 'Change family member';

  @override
  String get apptSave => 'Save appointment';

  @override
  String get apptReminder => 'Reminder';

  @override
  String get apptReminderOnSubtitle => 'A notification before the appointment';

  @override
  String get apptOff => 'Off';

  @override
  String get apptChooseDateTime => 'Choose date and time';

  @override
  String apptReminderTimeIs(String time) {
    return 'Reminder time: $time';
  }

  @override
  String get apptOnTheDay => 'On the day of the appointment';

  @override
  String get apptTheDayBefore => 'The day before';

  @override
  String apptSourceLine(String label) {
    return 'Source: $label';
  }

  @override
  String get peopleAll => 'All';

  @override
  String get peopleUnassigned => 'Unassigned';

  @override
  String get peopleUnknown => 'Unknown';

  @override
  String get peopleFamilyMember => 'Family member';

  @override
  String get peopleAddPerson => 'Add person';

  @override
  String get peopleAddTooltip => 'Add a family member';

  @override
  String get peopleEditPeople => 'Edit people';

  @override
  String get peopleEditTooltip => 'Rename or remove family members';

  @override
  String get peopleAddTitle => 'Add family member';

  @override
  String get peopleEditTitle => 'Edit family member';

  @override
  String get peopleName => 'Name';

  @override
  String get peopleEnterName => 'Enter a name';

  @override
  String get peopleRelationOptional => 'Relation (optional)';

  @override
  String get peopleRelationHint => 'e.g. Me, Mother';

  @override
  String peopleRelationTooltip(String relation) {
    return 'Relation: $relation';
  }

  @override
  String get relationMe => 'Me';

  @override
  String get relationMother => 'Mother';

  @override
  String get relationFather => 'Father';

  @override
  String get relationGrandmother => 'Grandmother';

  @override
  String get relationGrandfather => 'Grandfather';

  @override
  String get relationSpouse => 'Spouse';

  @override
  String get relationSon => 'Son';

  @override
  String get relationDaughter => 'Daughter';

  @override
  String get relationBrother => 'Brother';

  @override
  String get relationSister => 'Sister';

  @override
  String get peopleAddFailed => 'Unable to add this person. Please try again.';

  @override
  String get peopleFamilyMembers => 'Family members';

  @override
  String get peopleRemovingNote =>
      'Removing a person keeps their records; they move to Unassigned.';

  @override
  String peopleRename(String name) {
    return 'Rename $name';
  }

  @override
  String peopleRemove(String name) {
    return 'Remove $name';
  }

  @override
  String peopleRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get peopleRemoveMessage =>
      'Their records stay in the app and move to Unassigned. Their emergency card, if any, is deleted.';

  @override
  String get peopleSelected => 'Selected';

  @override
  String get peopleWhoseRecord => 'Whose record is this?';

  @override
  String get emergCallFailed =>
      'Could not open the phone app. The number is shown on the card.';

  @override
  String get emergShareTitle => 'Share card';

  @override
  String get emergShareIntro =>
      'This is the text that will be shared. You choose the app and the person in the next step. MedRecords uploads nothing.';

  @override
  String get emergShare => 'Share';

  @override
  String get emergShareSubject => 'Emergency information';

  @override
  String get emergCopyTitle => 'Copy to phone\'s emergency info';

  @override
  String get emergCopyIntro =>
      'MedRecords cannot change your phone\'s emergency information. Copy this text and paste it there yourself:';

  @override
  String get emergCopy => 'Copy';

  @override
  String get emergCopied =>
      'Copied. Now paste it into your phone\'s emergency information.';

  @override
  String get emergLoadError => 'Unable to load the emergency card.';

  @override
  String get emergNoPeopleTitle => 'Add a family member first';

  @override
  String get emergNoPeopleMessage =>
      'An emergency card belongs to one person. Add yourself (relation \"Me\") or a family member.';

  @override
  String get emergWhoseCard => 'Whose card';

  @override
  String get emergFillIn => 'Fill in emergency card';

  @override
  String get emergEditCard => 'Edit card';

  @override
  String get emergTitle => 'Emergency card';

  @override
  String get emergEditTooltip => 'Edit emergency card';

  @override
  String get emergHeader => 'Emergency';

  @override
  String get emergAge => 'Age';

  @override
  String get emergSex => 'Sex';

  @override
  String get emergBloodGroup => 'Blood group';

  @override
  String get emergConditions => 'Conditions';

  @override
  String get emergCurrentMedicines => 'Current medicines';

  @override
  String get emergRecentlyPrescribed => 'Recently prescribed';

  @override
  String emergRecentSource(int days) {
    return 'From saved prescriptions (last $days days)';
  }

  @override
  String get emergImplants => 'Implants / devices';

  @override
  String emergContactN(int n) {
    return 'Emergency contact $n';
  }

  @override
  String get emergContact => 'Emergency contact';

  @override
  String get emergDoctor => 'Doctor';

  @override
  String get emergNotes => 'Notes';

  @override
  String get emergEmpty => 'No emergency information entered yet.';

  @override
  String get emergAsWrittenUndated => 'As written on an undated document';

  @override
  String emergAsWrittenOn(String date) {
    return 'As written on $date';
  }

  @override
  String emergAllergy(String text) {
    return 'Allergy: $text';
  }

  @override
  String get emergAllergies => 'Allergies';

  @override
  String emergPhoneOf(String who, String phone) {
    return 'Phone number of $who: $phone';
  }

  @override
  String get emergCall => 'Call';

  @override
  String emergCallWho(String who, String phone) {
    return 'Call $who, $phone';
  }

  @override
  String get emergCurrentSource => 'From medicine plans set up in MedRecords';

  @override
  String emergRecentlyPrescribedSource(int days) {
    return 'Recently prescribed (last $days days), from saved prescriptions';
  }

  @override
  String get emergFooter =>
      'Entered by the user in MedRecords. Not checked by a doctor.';

  @override
  String emergLastUpdated(String date) {
    return 'Last updated $date';
  }

  @override
  String emergAsPrescribedOn(String date) {
    return '(as prescribed on $date)';
  }

  @override
  String get emergTextHeading => 'EMERGENCY INFORMATION';

  @override
  String get emergTextAllergies => 'ALLERGIES';

  @override
  String get emergTextCurrent =>
      'Current medicines (from medicine plans set up in MedRecords):';

  @override
  String get emergTextContacts => 'Emergency contacts:';

  @override
  String get emergOnlyWhenNeeded => 'only when needed';

  @override
  String get emergStep1 => 'Tap Copy below.';

  @override
  String get emergStep2 =>
      'Open the phone\'s Settings → Safety & emergency → Medical information (on some phones: Settings → About phone → Emergency information, or the Health app\'s Medical ID on iPhone).';

  @override
  String get emergStep3 =>
      'Paste into the field you want, for example Medical notes, and save.';

  @override
  String get emergActionFailed => 'That did not work. Please try again.';

  @override
  String get emergSaved => 'Emergency card saved';

  @override
  String get emergClearTitle => 'Clear the emergency card?';

  @override
  String emergClearMessage(String name) {
    return 'Every field you entered for $name is removed. Records and medicines are not changed.';
  }

  @override
  String get emergClear => 'Clear';

  @override
  String emergEditTitle(String name) {
    return 'Emergency card — $name';
  }

  @override
  String get emergClearAll => 'Clear all';

  @override
  String get emergEditIntro =>
      'Only what you type here is shown on the card. Leave a field empty to hide it.';

  @override
  String emergBloodGroupTooltip(String group) {
    return 'Blood group $group';
  }

  @override
  String get emergNotSet => 'Not set';

  @override
  String get emergBloodNotSet => 'Blood group not set';

  @override
  String get emergBloodUnknown => 'Unknown';

  @override
  String get emergHealth => 'Health';

  @override
  String get emergAllergiesHint => 'e.g. Penicillin';

  @override
  String get emergConditionsHint => 'e.g. Type 2 diabetes';

  @override
  String get emergImplantsHint => 'e.g. Pacemaker';

  @override
  String get emergPhone => 'Phone';

  @override
  String get emergRelation => 'Relation';

  @override
  String get emergDoctorName => 'Doctor\'s name';

  @override
  String get emergDoctorPhone => 'Doctor\'s phone';

  @override
  String get emergSaving => 'Saving…';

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

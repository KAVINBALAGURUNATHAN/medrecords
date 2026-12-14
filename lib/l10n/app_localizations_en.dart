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
    return 'This visit is before the document date ($date). Save anyway?';
  }

  @override
  String get apptSaveAnyway => 'Save anyway';

  @override
  String get apptWarnPastTitle => 'Date has passed';

  @override
  String get apptWarnPast => 'This date has passed. Save as a past visit?';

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
  String get apptSchedule => 'Schedule a visit';

  @override
  String get apptNoFollowUp => 'No next visit written on this record';

  @override
  String apptScheduled(String when) {
    return 'Visit scheduled: $when';
  }

  @override
  String get apptViewAppointment => 'View scheduled visit';

  @override
  String get apptTitle => 'Visit Schedule';

  @override
  String get apptNew => 'Schedule a visit';

  @override
  String get apptNewTooltip => 'Schedule a new doctor visit';

  @override
  String get apptLoadError => 'Unable to load your Visit Schedule.';

  @override
  String get apptEmptyTitle => 'No visits scheduled yet';

  @override
  String apptEmptyFor(String name) {
    return 'No visits scheduled for $name';
  }

  @override
  String get apptEmptyMessage =>
      'Schedule a doctor visit here, or open a record and tap “Schedule a visit”.';

  @override
  String get apptUpcoming => 'Upcoming';

  @override
  String get apptPast => 'Past';

  @override
  String get apptNoUpcoming => 'No upcoming visits.';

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
    return 'View visit on $date';
  }

  @override
  String get apptView => 'View';

  @override
  String get apptDeleteTitle => 'Delete this scheduled visit?';

  @override
  String get apptDeleteWithReminder =>
      'The scheduled visit and its reminder will be removed. Your records are not changed.';

  @override
  String get apptDeleteMessage =>
      'The scheduled visit will be removed. Your records are not changed.';

  @override
  String get apptDeleted => 'Scheduled visit deleted.';

  @override
  String get apptDeleteFailed => 'Unable to delete. Please try again.';

  @override
  String get apptLoadOneError => 'Unable to load this scheduled visit.';

  @override
  String get apptSingle => 'Scheduled visit';

  @override
  String get apptNotFound => 'Scheduled visit not found';

  @override
  String get apptMaybeDeleted => 'It may have been deleted.';

  @override
  String get apptDoctor => 'Doctor';

  @override
  String get apptHospital => 'Hospital / clinic';

  @override
  String get apptNotes => 'Notes';

  @override
  String get apptEdit => 'Edit scheduled visit';

  @override
  String get apptMoreOptions => 'More options';

  @override
  String get apptDeleteAction => 'Delete scheduled visit';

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
  String get apptOpenRecord => 'Open record';

  @override
  String get apptViewOriginal => 'View original document';

  @override
  String get apptDateHelp => 'Visit date';

  @override
  String get apptTimeHelp => 'Visit time';

  @override
  String get apptReminderTimeHelp => 'Reminder time';

  @override
  String get apptReminderDateHelp => 'Reminder date';

  @override
  String get apptSaved => 'Visit scheduled.';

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
  String get apptDateError => 'Choose the visit date.';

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
  String get apptSave => 'Save visit';

  @override
  String get apptReminder => 'Reminder';

  @override
  String get apptReminderOnSubtitle => 'A notification before the visit';

  @override
  String get apptOff => 'Off';

  @override
  String get apptChooseDateTime => 'Choose date and time';

  @override
  String apptReminderTimeIs(String time) {
    return 'Reminder time: $time';
  }

  @override
  String get apptOnTheDay => 'On the day of the visit';

  @override
  String get apptTheDayBefore => 'The day before';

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
  String get peopleDuplicateName =>
      'This person already exists. Please select the existing family member instead.';

  @override
  String get peopleDuplicatesTitle => 'Family members with the same name';

  @override
  String peopleDuplicatesGroup(String names) {
    return 'Same name: $names';
  }

  @override
  String get peopleDuplicatesHint =>
      'Rename or remove one of them. Their records are kept.';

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
  String apptLinkedRecord(String label) {
    return 'Linked record: $label';
  }

  @override
  String get apptDateOriginExact => 'Date from the document';

  @override
  String apptDateOriginSuggested(String basis) {
    return 'Suggested from “$basis”';
  }

  @override
  String get apptDateOriginSuggestedGeneral =>
      'Date suggested from the document’s follow-up';

  @override
  String get apptDateOriginUser => 'Date chosen by you';

  @override
  String apptReminderAlsoMorning(String time) {
    return 'also on the day, $time';
  }

  @override
  String apptMorningAlertOption(String time) {
    return 'Also remind me on the day at $time';
  }

  @override
  String get todayAppointmentToday => 'Visit today';

  @override
  String get todayTodayTimeNotSet => 'Today, time not set';

  @override
  String get apptDupTitle => 'This visit may already be scheduled';

  @override
  String get apptDupMessage =>
      'Your Visit Schedule already has a visit for the same person, day and place:';

  @override
  String get apptDupOpenExisting => 'Open existing';

  @override
  String get apptDupScheduleAnyway => 'Schedule anyway';

  @override
  String get apptAlreadyLinkedTitle =>
      'A visit is already scheduled from this record';

  @override
  String get apptAlreadyLinkedMessage =>
      'Open it instead of scheduling another visit?';

  @override
  String apptReminderPassedAt(String date, String time) {
    return 'Reminder time has passed: $date at $time. No notification will be sent for that time.';
  }

  @override
  String apptReminderWillFire(String date, String time) {
    return 'You\'ll be reminded on $date at $time.';
  }

  @override
  String apptReminderDayOfWillFire(String date, String time) {
    return 'You\'ll also be reminded on the day of the visit: $date at $time.';
  }

  @override
  String apptReminderDayOfStillSet(String date, String time) {
    return 'The reminder on the day of the visit is still set: $date at $time.';
  }

  @override
  String apptReminderDayOfPassed(String date, String time) {
    return 'Day-of-visit reminder time has passed: $date at $time. No notification will be sent for that time.';
  }

  @override
  String apptReminderSuggestOnDay(String date, String time) {
    return 'Remind on $date at $time instead';
  }

  @override
  String apptReminderPassedDayOfStill(String date, String time) {
    return 'The first reminder time has passed; you\'ll still be reminded on $date at $time.';
  }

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
  String get hdTitle => 'Hybrid extraction debugger';

  @override
  String get hdRecentRuns => 'Extraction runs';

  @override
  String get hdNoRuns =>
      'No extraction runs yet. With developer options on, runs are kept when a record is saved.';

  @override
  String get hdRun => 'Run';

  @override
  String get hdTabOverview => 'Overview';

  @override
  String get hdTabOcr => 'OCR';

  @override
  String get hdTabRules => 'Rules';

  @override
  String get hdTabVerification => 'Local check';

  @override
  String get hdTabGemini => 'Gemini';

  @override
  String get hdTabReconciliation => 'Reconciliation';

  @override
  String get hdModePhone => 'Phone only';

  @override
  String get hdModeHybrid => 'Rules + cloud AI';

  @override
  String get hdDocument => 'Document';

  @override
  String get hdDocumentType => 'Document type';

  @override
  String get hdInput => 'Input';

  @override
  String get hdStatus => 'Status';

  @override
  String get hdRunId => 'Run id';

  @override
  String get hdModel => 'Model';

  @override
  String get hdTotalTime => 'Total time';

  @override
  String get hdFields => 'Fields';

  @override
  String get hdUncertain => 'Uncertain';

  @override
  String get hdConflicting => 'Conflicting';

  @override
  String get hdPreserved => 'Preserved';

  @override
  String get hdModified => 'Modified';

  @override
  String get hdRemoved => 'Removed';

  @override
  String get hdAdded => 'Added';

  @override
  String get hdMissing => 'Missing';

  @override
  String get hdStages => 'Stages';

  @override
  String hdStageFailed(String error) {
    return 'Failed: $error';
  }

  @override
  String hdMs(int ms) {
    return '$ms ms';
  }

  @override
  String get hdNotRecorded => 'This stage was not recorded for this run.';

  @override
  String get hdRawText => 'Raw text';

  @override
  String get hdLinesAndBoxes => 'Lines and boxes';

  @override
  String get hdConfidenceNative => 'Confidence (reported by the engine)';

  @override
  String get hdConfidenceApp => 'Text quality (calculated by the app)';

  @override
  String get hdNoConfidence => 'No confidence reported';

  @override
  String get hdFindings => 'Findings';

  @override
  String get hdNoFindings => 'The local check reported nothing.';

  @override
  String get hdRequest => 'Request';

  @override
  String get hdRawResponse => 'Raw response (identifiers removed)';

  @override
  String get hdParsed => 'Parsed reading';

  @override
  String get hdTokenUsage =>
      'Token usage and cost are not reported by the service.';

  @override
  String get hdColField => 'Field';

  @override
  String get hdColRule => 'Rules';

  @override
  String get hdColGemini => 'Gemini';

  @override
  String get hdColFinal => 'Final';

  @override
  String get hdColDecision => 'Decision';

  @override
  String get hdIssues => 'Issues';

  @override
  String get hdHistory => 'History';

  @override
  String get hdSummary => 'Summary';

  @override
  String get evTitle => 'Hybrid evaluation';

  @override
  String get evIntro =>
      'Compares the stored phone-only and hybrid runs of a record with a ground-truth file (benchmark annotation JSON). Scoring follows the PC benchmark exactly.';

  @override
  String get evUncertainNote =>
      'Uncertain values are scored by the value shown on the review screen, like any other value, and are also counted separately.';

  @override
  String get evLoadGroundTruth => 'Load ground truth';

  @override
  String get evGroundTruthInvalid => 'This file is not a benchmark annotation.';

  @override
  String get evNoDocuments => 'No records with stored runs.';

  @override
  String get evNeedsBothRuns => 'Needs a phone-only and a hybrid run.';

  @override
  String get evNoGroundTruth => 'No ground truth loaded';

  @override
  String get evFilterAll => 'All';

  @override
  String get evFilterDischarge => 'Discharge';

  @override
  String get evFilterLab => 'Lab';

  @override
  String get evFilterPhoto => 'Photo';

  @override
  String get evFilterPdf => 'Digital PDF';

  @override
  String get evPhoneOnly => 'Phone only';

  @override
  String get evHybrid => 'Hybrid';

  @override
  String get evAccuracy => 'Accuracy';

  @override
  String get evPrecision => 'Precision';

  @override
  String get evRecall => 'Recall';

  @override
  String get evF1 => 'F1';

  @override
  String get evMissingRate => 'Missing';

  @override
  String get evIncorrectRate => 'Incorrect';

  @override
  String get evUncertainRate => 'Uncertain';

  @override
  String get evLost => 'Correct on the phone, lost by hybrid';

  @override
  String get evCorrected => 'Wrong on the phone, corrected by hybrid';

  @override
  String get evProcessingTime => 'Processing time';

  @override
  String get evErrorDistribution => 'Field results';

  @override
  String get evCorrectBoth => 'Correct in both';

  @override
  String get evOnlyPhone => 'Only phone correct';

  @override
  String get evOnlyHybrid => 'Only hybrid correct';

  @override
  String get evWrongBoth => 'Wrong in both';

  @override
  String get evMissingBoth => 'Missing in both';

  @override
  String evDocumentsScored(int n) {
    return '$n documents scored';
  }

  @override
  String evUncertainCounts(int phone, int hybrid) {
    return 'Uncertain: phone $phone, hybrid $hybrid';
  }

  @override
  String get iaPageHeading => 'Page heading';

  @override
  String get iaDocumentNote => 'Note on the document';

  @override
  String get hdTabFields => 'Fields';

  @override
  String get hdSentToGemini => 'What was sent to cloud AI';

  @override
  String get hdPhoneValuesSent => 'Phone\'s values sent';

  @override
  String get hdIndependentReply => 'Cloud AI\'s independent reply';

  @override
  String get hdCleanedReply => 'Cleaned reply';

  @override
  String get hdCleanupLog => 'What the clean-up changed';

  @override
  String get hdCompleteness => 'Completeness audit';

  @override
  String get hdLinesNotCaptured => 'Printed lines no field holds';

  @override
  String get hdFilterAll => 'All';

  @override
  String get hdAgreement => 'Agreement';

  @override
  String get hdPhoneOnly => 'Phone only';

  @override
  String get hdGeminiOnly => 'Cloud AI only';

  @override
  String get hdConflict => 'Conflict';

  @override
  String get hdNotExtracted => 'Not extracted';

  @override
  String get hdPhoneValue => 'Phone reading';

  @override
  String get hdGeminiOriginal => 'Cloud AI, as received';

  @override
  String get hdGeminiCleaned => 'Cloud AI, cleaned';

  @override
  String get hdEvidence => 'Evidence';

  @override
  String get hdAction => 'Decision';

  @override
  String get hdReason => 'Reason';

  @override
  String get hdSectionName => 'Section';

  @override
  String get addRecordImportFailed => 'Unable to import this file.';

  @override
  String get addRecordUnsupportedFormat =>
      'Only PDF files and images (JPG, PNG or WebP) are supported.';

  @override
  String get addRecordCameraFailed => 'Unable to open the camera.';

  @override
  String get addRecordCameraPermission =>
      'Check that camera access is allowed for this app in your device settings.';

  @override
  String get addRecordPreparing => 'Preparing document…';

  @override
  String get addRecordTitle => 'Add Medical Record';

  @override
  String get addRecordWhere => 'Where is the report?';

  @override
  String get addRecordScanCamera => 'Scan with camera';

  @override
  String get addRecordScanCameraHint => 'Take a photo of a paper report.';

  @override
  String get addRecordChoosePdf => 'Choose PDF';

  @override
  String get addRecordChoosePdfHint => 'A report saved as a PDF file.';

  @override
  String get addRecordChoosePhoto => 'Choose photo from gallery';

  @override
  String get addRecordChoosePhotoHint =>
      'A photo already on this phone (JPG, PNG or WebP).';

  @override
  String get addRecordPrivateCopy =>
      'A copy is saved in this app’s private storage on this device.';

  @override
  String get medFormTablet => 'Tablet';

  @override
  String get medFormCapsule => 'Capsule';

  @override
  String get medFormSyrup => 'Syrup';

  @override
  String get medFormSuspension => 'Suspension';

  @override
  String get medFormInjection => 'Injection';

  @override
  String get medFormEyeDrops => 'Eye drops';

  @override
  String get medFormEarDrops => 'Ear drops';

  @override
  String get medFormNasalDrops => 'Nose drops';

  @override
  String get medFormDrops => 'Drops';

  @override
  String get medFormOintment => 'Ointment';

  @override
  String get medFormCream => 'Cream';

  @override
  String get medFormGel => 'Gel';

  @override
  String get medFormLotion => 'Lotion';

  @override
  String get medFormInhaler => 'Inhaler';

  @override
  String get medFormNasalSpray => 'Nasal spray';

  @override
  String get medFormSachet => 'Sachet';

  @override
  String get medFormPowder => 'Powder';

  @override
  String get medSlotMorning => 'Morning';

  @override
  String get medSlotAfternoon => 'Afternoon';

  @override
  String get medSlotEvening => 'Evening';

  @override
  String get medSlotNight => 'Night';

  @override
  String get medSlotMorningPhrase => 'in the morning';

  @override
  String get medSlotAfternoonPhrase => 'in the afternoon';

  @override
  String get medSlotEveningPhrase => 'in the evening';

  @override
  String get medSlotNightPhrase => 'at night';

  @override
  String medUnitTablet(String n) {
    return '$n tablet';
  }

  @override
  String medUnitTablets(String n) {
    return '$n tablets';
  }

  @override
  String medUnitCapsule(String n) {
    return '$n capsule';
  }

  @override
  String medUnitCapsules(String n) {
    return '$n capsules';
  }

  @override
  String medUnitPuff(String n) {
    return '$n puff';
  }

  @override
  String medUnitPuffs(String n) {
    return '$n puffs';
  }

  @override
  String medUnitDrop(String n) {
    return '$n drop';
  }

  @override
  String medUnitDrops(String n) {
    return '$n drops';
  }

  @override
  String medUnitSpray(String n) {
    return '$n spray';
  }

  @override
  String medUnitSprays(String n) {
    return '$n sprays';
  }

  @override
  String medUnitSachet(String n) {
    return '$n sachet';
  }

  @override
  String medUnitSachets(String n) {
    return '$n sachets';
  }

  @override
  String medUnitUnits(String n) {
    return '$n units';
  }

  @override
  String medSlotDose(String amount, String slot) {
    return '$amount $slot';
  }

  @override
  String medListAnd(String first, String last) {
    return '$first and $last';
  }

  @override
  String medWithAmount(String amount, String schedule) {
    return '$amount $schedule';
  }

  @override
  String medOnlyWhenNeeded(String tag) {
    return 'Only when needed$tag';
  }

  @override
  String medStat(String tag) {
    return 'One dose straight away$tag';
  }

  @override
  String medEveryHours(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Every $n hours',
      one: 'Every hour',
    );
    return '$_temp0';
  }

  @override
  String get medOnceAWeek => 'Once a week';

  @override
  String get medEveryOtherDay => 'Every other day';

  @override
  String get medBedtimeOnce => 'Once a day at bedtime';

  @override
  String medBedtimeAmount(String amount) {
    return '$amount at bedtime, once a day';
  }

  @override
  String medTimesADay(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n times a day',
      two: 'Twice a day',
      one: 'Once a day',
    );
    return '$_temp0';
  }

  @override
  String get medBeforeFood => 'Before food';

  @override
  String get medAfterFood => 'After food';

  @override
  String get medWithFood => 'With food';

  @override
  String get medEmptyStomach => 'On an empty stomach';

  @override
  String medFoodBefore(String what) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'breakfast': 'Before breakfast',
      'lunch': 'Before lunch',
      'dinner': 'Before dinner',
      'other': 'Before $what',
    });
    return '$_temp0';
  }

  @override
  String medFoodAfter(String what) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'breakfast': 'After breakfast',
      'lunch': 'After lunch',
      'dinner': 'After dinner',
      'other': 'After $what',
    });
    return '$_temp0';
  }

  @override
  String medFoodWith(String what) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'milk': 'With milk',
      'other': 'With $what',
    });
    return '$_temp0';
  }

  @override
  String medForDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'For $n days',
      one: 'For 1 day',
    );
    return '$_temp0';
  }

  @override
  String medForWeeks(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'For $n weeks',
      one: 'For 1 week',
    );
    return '$_temp0';
  }

  @override
  String medForMonths(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'For $n months',
      one: 'For 1 month',
    );
    return '$_temp0';
  }

  @override
  String get medTillNextVisit => 'Till your next doctor visit';

  @override
  String get medContinueUntilDoctor => 'Continue until your doctor says';

  @override
  String medUntilDate(String duration, String date) {
    return '$duration, until $date';
  }

  @override
  String get medRouteEye => 'Put in the eye';

  @override
  String get medRouteEar => 'Put in the ear';

  @override
  String get medRouteNose => 'Use in the nose';

  @override
  String get medRouteSkin => 'Apply on the skin';

  @override
  String medOnPrescription(String original) {
    return 'On prescription: $original';
  }

  @override
  String medCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n medicines',
      one: '1 medicine',
    );
    return '$_temp0';
  }

  @override
  String docIntervalDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String docIntervalWeeks(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n weeks',
      one: '1 week',
    );
    return '$_temp0';
  }

  @override
  String docIntervalMonths(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n months',
      one: '1 month',
    );
    return '$_temp0';
  }

  @override
  String docReviewAfter(String interval) {
    return 'Review after $interval';
  }

  @override
  String docSuggestionBasis(String interval, String date) {
    return 'Based on $interval after $date';
  }

  @override
  String get docTypePrescription => 'Prescription';

  @override
  String get docTypeLabReport => 'Lab Report';

  @override
  String get docTypeDoctorVisit => 'Doctor Visit';

  @override
  String get docTypeScan => 'Scan / Imaging';

  @override
  String get docTypeDischargeSummary => 'Discharge Summary';

  @override
  String get docTypeAppointment => 'Appointment';

  @override
  String get docTypeInvoice => 'Bill / Invoice';

  @override
  String get docTypeVaccination => 'Vaccination';

  @override
  String get docTypeReferral => 'Referral';

  @override
  String get docTypeOther => 'Other';

  @override
  String get docSuggestionUnavailable =>
      'Suggested date not available — the document date is not known';

  @override
  String docNextVisit(String when) {
    return 'Next visit: $when';
  }

  @override
  String docSuggestedDate(String date) {
    return 'Suggested: $date';
  }

  @override
  String get docFollowUp => 'Follow-up';

  @override
  String docAsWrittenQuoted(String text) {
    return 'As written: “$text”';
  }

  @override
  String get docCheckAgainstOriginal =>
      'Check this against the original document.';

  @override
  String get docScheduleAppointment => 'Schedule a visit';

  @override
  String get docNoFollowUp => 'No next visit written on this record';

  @override
  String docAppointmentScheduled(String when) {
    return 'Visit scheduled: $when';
  }

  @override
  String get docViewAppointment => 'View scheduled visit';

  @override
  String get dateFilterAll => 'All time';

  @override
  String get dateFilterThisMonth => 'This month';

  @override
  String get dateFilterLast3Months => 'Last 3 months';

  @override
  String get dateFilterThisYear => 'This year';

  @override
  String get dateFilterCustom => 'Custom';

  @override
  String get docFileImage => 'Image';

  @override
  String docFollowUpLine(String text) {
    return 'Follow-up: $text';
  }

  @override
  String docTotalLine(String amount) {
    return 'Total: $amount';
  }

  @override
  String get docDateNotSpecified => 'Date not specified';

  @override
  String docCardSemanticsPerson(String label, String name) {
    return '$label, Family member: $name';
  }

  @override
  String get docCardHint => 'Opens record details';

  @override
  String get docHigh => 'High';

  @override
  String get docLow => 'Low';

  @override
  String labSemResult(String value) {
    return 'result $value';
  }

  @override
  String get labSemNoResult => 'no result';

  @override
  String labSemRange(String range) {
    return 'range on report $range';
  }

  @override
  String get labSemHigh => 'High compared with the printed range';

  @override
  String get labSemLow => 'Low compared with the printed range';

  @override
  String get labSemWithin => 'Within the printed range';

  @override
  String labSemFlag(String flag) {
    return 'flag on report $flag';
  }

  @override
  String labSemMethod(String method) {
    return 'method $method';
  }

  @override
  String get labColTest => 'Test';

  @override
  String get labColResult => 'Result';

  @override
  String get labColUnit => 'Unit';

  @override
  String get labColRange => 'Range on report';

  @override
  String get labColMethod => 'Method';

  @override
  String labOnReport(String name) {
    return 'On report: $name';
  }

  @override
  String labFlagOnReport(String flag) {
    return 'Flag on report: $flag';
  }

  @override
  String labMethodLine(String method) {
    return 'Method: $method';
  }

  @override
  String get labWithinRange => 'Within range';

  @override
  String labRangeOnReport(String range) {
    return 'Range on report: $range';
  }

  @override
  String docMedicinesHeader(int count) {
    return 'Medicines ($count)';
  }

  @override
  String docAsWritten(String text) {
    return 'As written: $text';
  }

  @override
  String docDurationAsWritten(String text) {
    return 'Duration as written: $text';
  }

  @override
  String evidenceSemantics(String label, int page) {
    return 'From the document: picture of where $label was read, page $page. Tap to enlarge.';
  }

  @override
  String get evidenceFromDocument => 'From the document:';

  @override
  String evidenceTitle(String label, int page) {
    return '$label: page $page';
  }

  @override
  String get viewerOpenError => 'Unable to open this document.';

  @override
  String get viewerOpening => 'Opening document…';

  @override
  String get viewerImageLabel => 'Original document image';

  @override
  String get viewerZoomOut => 'Zoom out';

  @override
  String get viewerZoomIn => 'Zoom in';

  @override
  String get viewerFit => 'Fit to screen';

  @override
  String get detChangesSaved => 'Changes saved.';

  @override
  String get detPersonChangeFailed =>
      'Unable to change the family member. Please try again.';

  @override
  String get detDeleteTitle => 'Delete this record?';

  @override
  String get detDeleteMessage =>
      'The record and the copy of the document saved in this app will be deleted. This cannot be undone.\n\nThe original file elsewhere on your phone (for example in Downloads or WhatsApp) is not affected.';

  @override
  String get detDeleted => 'Record deleted';

  @override
  String get detDeleteFailed =>
      'Unable to delete this record. Please try again.';

  @override
  String get detEditRecord => 'Edit record';

  @override
  String get detMoreOptions => 'More options';

  @override
  String get detDeleteRecord => 'Delete record';

  @override
  String get detDiagnosis => 'Diagnosis';

  @override
  String get detTestResults => 'Test results';

  @override
  String get detSeeTrends => 'See in Health Insights';

  @override
  String get detTestHistory => 'View history';

  @override
  String detTestHistorySem(String test) {
    return 'View history of $test in Health';
  }

  @override
  String get detImaging => 'Imaging';

  @override
  String get detImpression => 'Impression';

  @override
  String get detFindings => 'Findings';

  @override
  String get detScanType => 'Scan type';

  @override
  String get detBodyPart => 'Body part';

  @override
  String get detBill => 'Bill';

  @override
  String get detTestsOrdered => 'Tests ordered';

  @override
  String get detNotes => 'Notes';

  @override
  String get detViewOriginal => 'View original document';

  @override
  String get detReadPdf => 'read from the text in the PDF';

  @override
  String get detReadOcr => 'read from the picture on this phone (OCR)';

  @override
  String get detEnteredManually => 'Details entered manually.';

  @override
  String get detByOnDeviceAi => ', suggested by on-device AI';

  @override
  String get detByCloudAi => ', suggested by cloud AI';

  @override
  String get detByRules => ', suggested by built-in rules';

  @override
  String get detByHybrid => ', suggested by built-in rules and on-device AI';

  @override
  String detSourceSentence(String read, String by) {
    return 'Details $read$by, and checked by you.';
  }

  @override
  String get detBillNumber => 'Bill number';

  @override
  String get detTotal => 'Total';

  @override
  String get detMoreDetails => 'More details';

  @override
  String get detMoreDetailsHint =>
      'Record details and the text read from the document';

  @override
  String get detType => 'Type';

  @override
  String get detDate => 'Date';

  @override
  String get detReportDate => 'Report date';

  @override
  String get detDoctor => 'Doctor';

  @override
  String detDoctorWithRole(String role) {
    return 'Doctor ($role)';
  }

  @override
  String get detHospital => 'Hospital';

  @override
  String get detLocation => 'Hospital / Lab location';

  @override
  String get detDepartment => 'Department';

  @override
  String get detPatient => 'Patient';

  @override
  String get detAge => 'Age';

  @override
  String get detGender => 'Gender';

  @override
  String get detFileType => 'File type';

  @override
  String get detAddedOn => 'Uploaded on';

  @override
  String get detHowRead => 'How the details were read';

  @override
  String get detExtractedText => 'Text read from the document';

  @override
  String get detWhoFor => 'Who is this for?';

  @override
  String detForName(String name) {
    return 'For: $name';
  }

  @override
  String detPersonSemantics(String name) {
    return 'Family member: $name. Change family member';
  }

  @override
  String get detUnassigned => 'Unassigned';

  @override
  String get tlRecordSaved => 'Record saved';

  @override
  String get tlLoadError => 'Unable to load your records.';

  @override
  String get tlNoUnassigned => 'No unassigned records';

  @override
  String tlNoRecordsFor(String name) {
    return 'No records for $name yet';
  }

  @override
  String get tlAssignHint =>
      'Open a record and choose “Family member” to assign it, or tap Add record.';

  @override
  String get tlNoMatching => 'No matching records';

  @override
  String get tlNoMatchFilters => 'No records match the selected filters.';

  @override
  String get tlClearFilters => 'Clear filters';

  @override
  String get tlFilterOn => 'Filter records (filters on)';

  @override
  String get tlFilterRecords => 'Filter records';

  @override
  String tlFilterViewing(String name) {
    return 'Viewing: $name';
  }

  @override
  String get tlAddRecord => 'Add record';

  @override
  String get tlAddRecordTooltip => 'Add a medical record';

  @override
  String get tlEmptyTitle => 'Your medical history';

  @override
  String get tlEmptyMessage =>
      'Your medical reports will appear here, organized by date';

  @override
  String get tlAddReport => 'Add report';

  @override
  String get tlDocumentType => 'Document type';

  @override
  String get tlAllTypes => 'All types';

  @override
  String tlRecordCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records',
      one: '1 record',
    );
    return '$_temp0';
  }

  @override
  String get tlClearAll => 'Clear all';

  @override
  String get tlEmergency => 'Emergency';

  @override
  String get tlOpenEmergency => 'Open emergency card';

  @override
  String get tlTimeNotSet => 'time not set';

  @override
  String get tlSelectDateRange => 'Select date range';

  @override
  String get tlTypeOfRecord => 'Type of record';

  @override
  String get tlAll => 'All';

  @override
  String get tlCustomEllipsis => 'Custom…';

  @override
  String get tlReset => 'Reset';

  @override
  String get tlShowResults => 'Show results';

  @override
  String get srchEmptyTitle => 'Search your records';

  @override
  String get srchEmptyHint =>
      'Type a doctor, hospital, test or medicine name, or any word from a record.';

  @override
  String get srchError => 'Unable to search right now.';

  @override
  String get srchSearching => 'Searching…';

  @override
  String srchNoMatch(String text) {
    return 'Nothing matches “$text”. Try a different word or check the spelling.';
  }

  @override
  String srchFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records found',
      one: '1 record found',
    );
    return '$_temp0';
  }

  @override
  String get shareUnsupported =>
      'Medical Records can import PDFs and photos (JPG, PNG, WebP).';

  @override
  String get shareFailed =>
      'Unable to open a shared file. Please try sharing it again.';

  @override
  String shareSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records saved',
      one: 'Record saved',
    );
    return '$_temp0';
  }

  @override
  String shareAddDocuments(int count) {
    return 'Add $count documents';
  }

  @override
  String shareNext(int n, int total) {
    return 'Next: document $n of $total.';
  }

  @override
  String get shareCheckEach => 'You will check each one before it is saved.';

  @override
  String sharePdfN(int n) {
    return 'PDF $n';
  }

  @override
  String sharePhotoN(int n) {
    return 'Photo $n';
  }

  @override
  String get shareReviewNext => 'Review next';

  @override
  String get shareReviewOneByOne => 'Review one by one';

  @override
  String get shareStop => 'Stop';

  @override
  String get shareFilesStay => 'Files stay on this device.';

  @override
  String detReferenceInfo(int count) {
    return 'Reference information on this report ($count)';
  }

  @override
  String get detReferenceInfoHint =>
      'Printed by the lab for comparison. These are not your results.';

  @override
  String get detRefColCategory => 'Category';

  @override
  String get detRefColDescription => 'Description';

  @override
  String get detRefColRange => 'Range';

  @override
  String detRefColRangeUnit(String unit) {
    return 'Range ($unit)';
  }

  @override
  String get detPrintedTitle => 'Printed title';

  @override
  String detDateLine(String kind, String date) {
    return '$kind: $date';
  }

  @override
  String get detConfirmPatient => 'Confirm patient';

  @override
  String detPatientMismatch(String docName, String name) {
    return 'The name on this document ($docName) is different from $name\'s profile name.';
  }

  @override
  String get detInvestigations => 'Investigations';

  @override
  String get detShowMore => 'Show more';

  @override
  String get detShowLess => 'Show less';

  @override
  String get detKindEcg => 'ECG';

  @override
  String get detKindEcho => 'ECHO';

  @override
  String get anzAnalyze => 'Analyze';

  @override
  String get anzNotAnalyzed => 'Not analyzed';

  @override
  String get anzProcessing => 'Processing…';

  @override
  String get anzCompleted => 'Analysis completed';

  @override
  String get anzFailed => 'Analysis failed';

  @override
  String get anzFailedBody =>
      'The details could not be read from this document. Your original file is safe.';

  @override
  String get anzFileMissing =>
      'The saved file could not be opened. It may be missing or damaged.';

  @override
  String get anzSavedHint => 'Tap Analyze to read the details.';

  @override
  String get anzSavedForOther =>
      'This exact file is already saved for someone else, or for no one. Add it again?';

  @override
  String get foAiRead => 'AI-read';

  @override
  String get foSearchHint => 'Search by type of record or date.';

  @override
  String get foReading =>
      'Reading type and date… This can take a minute or two.';

  @override
  String get foReadRetry => 'Couldn’t read type and date yet. Will try again.';

  @override
  String get foReadConsentTitle => 'Read type and date with AI?';

  @override
  String foReadConsentIntro(String appName) {
    return '$appName can send each document you add to a cloud AI service (Google Gemini) to find what kind of document it is and its date.';
  }

  @override
  String get foReadConsentWhat =>
      'What is sent: the first pages of each document you add, as they are. Nothing is blacked out: names, hospital numbers and test results on the page are sent.';

  @override
  String get foReadConsentKept =>
      'Only the type, the date and the patient name printed on it are kept, on this phone. The name is used only to ask you whose record it is; nothing is assigned until you confirm. Nothing else the AI reads is saved or shown. Your original file is never changed.';

  @override
  String get foReadConsentLimits =>
      'AI can be wrong. A type or date it reads is marked “AI-read”. When it is not sure, the record stays “Other” or “Date not known”.';

  @override
  String get foReadConsentNotNow => 'Not now';

  @override
  String get foReadSetting => 'Read type and date with AI';

  @override
  String get foReadSettingHint =>
      'Sends the first pages of each document you add to Google Gemini, as they are. Only the type, date and printed patient name are kept.';

  @override
  String get frCheckValue => 'Please check this value.';

  @override
  String get frUnreadable =>
      'We couldn\'t read this. Try a clearer photo, or type the value.';

  @override
  String get frReasonNoRowEvidence =>
      'Please check this value. It is not printed next to its test name.';

  @override
  String get frReasonFarOutsideRange =>
      'Please check this value. It is very far from the printed range.';

  @override
  String get frReasonLowConfidence =>
      'Please check this value. This line was hard to read.';

  @override
  String get frTwoReadings =>
      'Two different readings. Choose one, or type the value.';

  @override
  String get frStatePassed => 'Checked';

  @override
  String get frStateNeedsReview => 'Please check';

  @override
  String get frStateConflicting => 'Two readings';

  @override
  String get frStateUnreadable => 'Couldn\'t read';

  @override
  String get frStateAutoCorrected => 'Corrected automatically';

  @override
  String get frStateUserVerified => 'Confirmed by you';

  @override
  String get frStateUserCorrected => 'Changed by you';

  @override
  String get frStateNotFound => 'Not found';

  @override
  String frAutoCorrectedSwap(String first, String second) {
    return 'The results of $first and $second looked swapped. They now match the ranges printed on the report.';
  }

  @override
  String frAutoCorrectedGlyph(String from, String to) {
    return 'A misread character was fixed: $from is now $to.';
  }

  @override
  String frAutoCorrectedUnit(String from, String to) {
    return 'The unit was tidied: $from is now $to.';
  }

  @override
  String get frUndo => 'Undo';

  @override
  String get frUndoDone => 'Changed back to the value as read.';

  @override
  String get frDetails => 'Technical details';

  @override
  String get frLeaveUnresolved => 'Leave unresolved';

  @override
  String get frLeftUnresolved =>
      'Left unresolved. Not used in Test Results, charts or summaries.';

  @override
  String get frCheckNow => 'Check now';

  @override
  String get frUseThis => 'Use this';

  @override
  String frReadBy(String source, String value) {
    return '$source: $value';
  }

  @override
  String get frSourceRules => 'Read on this phone';

  @override
  String get frSourceCloud => 'Read by cloud AI';

  @override
  String get frDetailOriginal => 'As read';

  @override
  String get frDetailSuggested => 'Suggested';

  @override
  String get frDetailFinal => 'Saved value';

  @override
  String get frDetailEvidence => 'From the document';

  @override
  String frDetailPage(int page) {
    return 'Page $page';
  }

  @override
  String get frDetailMethod => 'How it was read';

  @override
  String get frDetailReason => 'Why it was flagged';

  @override
  String get frDetailAction => 'What you did';

  @override
  String get frDetailWhen => 'When';

  @override
  String get frActionConfirmed => 'Confirmed';

  @override
  String get frActionEdited => 'Edited';

  @override
  String get frActionAccepted => 'Suggestion accepted';

  @override
  String get frActionRejected => 'Suggestion rejected';

  @override
  String get frActionLeft => 'Left unresolved';

  @override
  String frValuesToCheck(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count values to check',
      one: '1 value to check',
    );
    return '$_temp0';
  }

  @override
  String get frReviewHistory => 'Review history';

  @override
  String get frReviewHistoryHint =>
      'Values that were checked or changed, with what was first read.';

  @override
  String get frUnresolvedResults => 'Results to check';

  @override
  String get frUnresolvedResultsHint =>
      'These results were left unresolved. They are not used in Test Results, charts or summaries. Edit the record to check them.';

  @override
  String frFieldLabValue(String test) {
    return '$test: result';
  }

  @override
  String frFieldLabUnit(String test) {
    return '$test: unit';
  }

  @override
  String frFieldLabRow(String test) {
    return '$test';
  }

  @override
  String fndBannerTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items to review',
      one: '1 item to review',
    );
    return '$_temp0';
  }

  @override
  String get fndBannerBody =>
      'Medicines and follow-ups read by AI from your documents.';

  @override
  String get fndSectionToReview => 'Items to review';

  @override
  String get fndScreenTitle => 'To review';

  @override
  String get fndScreenIntro =>
      'Read by AI from the original documents. Check each one against the original before you set anything up. Nothing is created until you confirm.';

  @override
  String get fndEmptyTitle => 'Nothing to review';

  @override
  String get fndEmptyMessage =>
      'Medicines and follow-ups read from new documents appear here for you to check.';

  @override
  String get fndUnassignedGroup => 'Not assigned to a family member';

  @override
  String fndViewSource(int page) {
    return 'View source (page $page)';
  }

  @override
  String get fndViewSourceNoPage => 'View source';

  @override
  String fndFrom(String type, String date) {
    return 'From: $type, $date';
  }

  @override
  String fndFromPage(String type, String date, int page) {
    return 'From: $type, $date, page $page';
  }

  @override
  String get fndDateUnknown => 'date not known';

  @override
  String get fndAiLabel => 'Read by AI — check against the original';

  @override
  String get fndHandwritten => 'Handwritten — not verified';

  @override
  String get fndUnclear => 'Unclear — not verified';

  @override
  String get fndConflict => 'Conflicting instructions in the document';

  @override
  String get fndHistorical => 'Mentioned as a past medicine';

  @override
  String get fndDiscontinued => 'Marked as stopped in the document';

  @override
  String get fndPastNote =>
      'This medicine is mentioned as past or stopped, not as a current prescription, so a reminder can\'t be set up from it. You can dismiss it.';

  @override
  String get fndFieldName => 'Medicine name';

  @override
  String get fndFieldStrength => 'Strength';

  @override
  String get fndFieldDose => 'Dose';

  @override
  String get fndFieldFrequency => 'How often';

  @override
  String get fndFieldDuration => 'Duration (optional)';

  @override
  String get fndDurationOptional => 'Leave blank if not written';

  @override
  String get fndStrengthOptional =>
      'Optional. Leave blank if it isn’t written.';

  @override
  String get fndRequired => 'Required';

  @override
  String get fndStartDate => 'Start date';

  @override
  String get fndChooseStart => 'Choose when to start (required)';

  @override
  String get fndFillRequired =>
      'To set up a reminder, fill in the medicine name and how often, choose a start date, and tick the box above.';

  @override
  String get fndCheckedAll =>
      'I checked all the above details against the original prescription.';

  @override
  String get fndCheckedAllUnverified =>
      'Read from handwriting or unclear text: it stays unverified until you check it in the original and tick this box.';

  @override
  String get fndSectionSource => 'Source document';

  @override
  String get fndSectionRead => 'Read by AI';

  @override
  String get fndSectionReminder => 'Reminder details';

  @override
  String fndSourceTitle(String type, String date) {
    return '$type · $date';
  }

  @override
  String fndOwnerAndPage(String owner, int page) {
    return '$owner · Page $page';
  }

  @override
  String get fndViewOriginal => 'View original';

  @override
  String fndViewOriginalPage(int page) {
    return 'View original (page $page)';
  }

  @override
  String get fndWrittenOnPrescription => 'Written on the prescription';

  @override
  String get fndFieldNameRequired => 'Medicine name (required)';

  @override
  String get fndFieldStrengthOptional => 'Strength (optional)';

  @override
  String get fndFieldDoseRequired => 'Dose (required)';

  @override
  String get fndFieldDoseOptional => 'Dose (optional)';

  @override
  String get fndFieldFrequencyRequired => 'How often (required)';

  @override
  String get fndFieldDurationShort => 'Duration';

  @override
  String get fndStartDateRequired => 'Start date (required)';

  @override
  String get fndChooseDate => 'Choose a date';

  @override
  String get fndCheckedAllHint =>
      'Compare each detail with the original before ticking.';

  @override
  String fndCheckedFields(String fields) {
    return 'Checked: $fields';
  }

  @override
  String get fndNotWritten => 'Not written';

  @override
  String get fndMatchesOriginal => 'I checked this against the original';

  @override
  String get fndCheckAllFirst =>
      'Check every field against the original before setting up a reminder.';

  @override
  String fndOldDocument(String date) {
    return 'This prescription is from $date — is it still current?';
  }

  @override
  String get fndStillCurrent => 'Yes, it is to be taken now';

  @override
  String get fndOwnerFirst => 'Confirm whose record this is first';

  @override
  String get fndSetUpReminder => 'Set up medicine reminder';

  @override
  String get fndDismiss => 'Dismiss';

  @override
  String get fndDismissed => 'Dismissed';

  @override
  String get fndReminderSet => 'Medicine reminder set up';

  @override
  String get fndMedicineTitle => 'Check medicine';

  @override
  String get fndFollowUpTitle => 'Check follow-up';

  @override
  String get fndFollowUpLabel => 'Follow-up';

  @override
  String fndFollowUpExplicit(String date) {
    return 'Date written: $date';
  }

  @override
  String fndFollowUpRelative(String timing) {
    return 'Timing written: $timing';
  }

  @override
  String get fndFollowUpNoDate => 'Follow-up written without a date';

  @override
  String get fndFollowUpUnclear => 'The date or timing can\'t be read clearly';

  @override
  String get fndPickDateNote =>
      'No date is written. You choose the date in the next step.';

  @override
  String get fndFieldDoctor => 'Doctor';

  @override
  String get fndFieldDepartment => 'Department';

  @override
  String get fndFieldHospital => 'Hospital or clinic';

  @override
  String get fndFieldInstructions => 'Instructions';

  @override
  String get fndScheduleVisit => 'Schedule appointment';

  @override
  String get fndScheduled => 'Appointment scheduled';

  @override
  String get fndSaveFailed => 'Couldn\'t save. Please try again.';

  @override
  String get fndAiExtracted => 'AI extracted · Not verified';

  @override
  String get fndNotExtracted => 'Not extracted';

  @override
  String fndNotExtractedFields(String fields) {
    return 'Not extracted: $fields';
  }

  @override
  String get fndNoDetailsExtracted => 'Details not extracted';

  @override
  String get fndStatusVerified => 'Verified';

  @override
  String get fndStatusNeedsReview => 'Needs review';

  @override
  String get fndStatusMismatch => 'Mismatch';

  @override
  String get fndOpensCheck => 'Opens Check medicine';

  @override
  String get fndNameCheck => 'Name check';

  @override
  String get fndNameChecking => 'Checking the name online…';

  @override
  String fndNameFound(String name) {
    return 'Found online: $name';
  }

  @override
  String fndNameFoundGeneric(String name, String generic) {
    return 'Found online: $name ($generic)';
  }

  @override
  String fndNameDidYouMean(String name) {
    return 'Did you mean $name?';
  }

  @override
  String get fndNameUseSuggestion => 'Use this name';

  @override
  String get fndNameNotFound =>
      'Not found online — check the spelling against the original';

  @override
  String get fndNameUnclear => 'Couldn\'t check the name online';

  @override
  String get fndNameHintOnly =>
      'Only a hint. Still check the original and tick the box below.';

  @override
  String fndNameOpenSource(String site) {
    return 'Open $site';
  }

  @override
  String dsPrompt(String date) {
    return 'Date not confirmed — is it $date?';
  }

  @override
  String dsWritten(String text) {
    return 'Written on the document: “$text”';
  }

  @override
  String dsWrittenByHand(String text) {
    return 'Handwritten on the document: “$text”';
  }

  @override
  String get dsYes => 'Yes';

  @override
  String dsYesSemantics(String date) {
    return 'Yes, the date is $date';
  }

  @override
  String get dsChange => 'Change';

  @override
  String get dsNotKnown => 'Not known';

  @override
  String get dsPickTitle => 'Date of this document';

  @override
  String get dsSaved => 'Date saved';

  @override
  String get dsKeptUnknown => 'Kept as “Date not known”';

  @override
  String get dsSaveFailed => 'Couldn\'t save. Please try again.';

  @override
  String get navToday => 'Today';

  @override
  String get navRecords => 'Records';

  @override
  String get navReminders => 'Reminders';

  @override
  String get navMore => 'More';

  @override
  String get moreTitle => 'More';

  @override
  String get moreTrends => 'Health';

  @override
  String get moreAppointments => 'Visit Schedule';

  @override
  String get moreMedicineHistory => 'Medicine history';

  @override
  String get moreEmergencyCard => 'Emergency card';

  @override
  String get moreShareWithDoctor => 'Share with doctor';

  @override
  String get recordsScreenTitle => 'Medical Records';

  @override
  String idNameOnDocument(String name) {
    return 'Name on document: $name';
  }

  @override
  String idSelectedPerson(String name) {
    return 'Selected: $name';
  }

  @override
  String get idMatchesProfile => 'Matches the profile name';

  @override
  String get idMismatchTitle => 'Patient name mismatch';

  @override
  String get idMismatchBody =>
      'This document seems to be for someone else. Choose the right family member before saving.';

  @override
  String get idChooseAnother => 'Assign to another family member';

  @override
  String get idCancelImport => 'Cancel import';

  @override
  String idConfirmDespite(String name) {
    return 'Keep it for $name anyway';
  }

  @override
  String idMoveAnyway(String name) {
    return 'Move to $name anyway';
  }

  @override
  String idConfirmTitle(String name) {
    return 'Save under $name?';
  }

  @override
  String idConfirmBody(String docName, String name) {
    return 'The name on the document ($docName) is different from the name in $name\'s profile. Continue only if you are sure this is $name\'s record, for example when the hospital spelled the name differently.';
  }

  @override
  String idConfirmYes(String name) {
    return 'Yes, it is $name\'s record';
  }

  @override
  String idConfirmedDespite(String name) {
    return 'You confirmed this is $name\'s record.';
  }

  @override
  String get idNotFoundTitle => 'Patient name not found on the document';

  @override
  String get idUnclearTitle => 'Patient name couldn\'t be read clearly';

  @override
  String idReadAs(String name) {
    return 'Read as: $name';
  }

  @override
  String get idCheckPersonHint =>
      'Check that this record is for the right person before saving.';

  @override
  String idThisIsFor(String name) {
    return 'This is for $name';
  }

  @override
  String idConfirmedFor(String name) {
    return 'Confirmed: this record is for $name.';
  }

  @override
  String get idSaveBlocked => 'Check whose record this is before saving.';

  @override
  String get idNameMatches => 'Name matches';

  @override
  String idMoveBody(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'The names on $count of these records are different from $name\'s profile name.',
      one: 'The name on this record is different from $name\'s profile name.',
    );
    return '$_temp0';
  }

  @override
  String idBelongsTo(String docPerson, String person) {
    return 'This document appears to belong to $docPerson, but you are viewing $person.';
  }

  @override
  String idSwitchTo(String name) {
    return 'Switch to $name';
  }

  @override
  String get idSeveralMatch =>
      'The name on this document matches more than one family member. Choose who it is for.';

  @override
  String get dupAlreadySavedTitle => 'Already saved';

  @override
  String dupAlreadySavedFor(String name) {
    return 'This file is already saved for $name.';
  }

  @override
  String get dupOpenExisting => 'Open existing record';

  @override
  String dupSavedForOther(String name) {
    return 'This exact file is already saved for $name. Saving it for someone else could be a mistake, for example a file shared in the wrong chat.';
  }

  @override
  String get dupNearTitle => 'Possible duplicate';

  @override
  String dupNearBody(String date, String title) {
    return 'This looks like a document you already saved on $date ($title).';
  }

  @override
  String get dupSaveAnyway => 'Save anyway';

  @override
  String idAutoAssigned(String name, String docName) {
    return 'Assigned to $name — name on document: $docName';
  }

  @override
  String idAutoUnassigned(String docName) {
    return 'Saved as Unassigned — patient not confirmed (name on document: $docName)';
  }

  @override
  String get idAutoUnassignedNoName =>
      'Saved as Unassigned — patient not confirmed (no name found)';

  @override
  String get idChoosePerson => 'Choose person';

  @override
  String get idPatientNotConfirmed => 'Patient not confirmed';

  @override
  String idOwnerConfirmQuestion(String docName, String member) {
    return 'This report is for $docName. Save it under $member?';
  }

  @override
  String idOwnerConfirmYes(String name) {
    return 'Yes, $name';
  }

  @override
  String get idOwnerChooseAnother => 'Choose another person';

  @override
  String get idOwnerConfirmNeeded => 'Confirm who this record is for';

  @override
  String get idConfirmOwner => 'Confirm whose record this is';

  @override
  String idDocumentSays(String name) {
    return 'The document says: $name';
  }

  @override
  String get idLeaveUnassigned => 'Leave Unassigned';

  @override
  String idOwnerMismatchFlag(String name) {
    return 'Name on document doesn’t match $name — check';
  }

  @override
  String get idOwnerNameFound =>
      'A patient name was found on this document. Nothing is assigned until you confirm.';

  @override
  String get idKeptUnassigned => 'Kept in Unassigned';

  @override
  String get idMovedToUnassigned => 'Moved to Unassigned';

  @override
  String get foSavedUnassigned =>
      'Saved to Unassigned. After it is read, you’ll be asked to confirm whose record it is.';

  @override
  String get medDoseStatusTaken => 'Taken';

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
  String medDoseChartSummary(int days, int taken, int missed) {
    return 'Last $days days: $taken taken, $missed missed';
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
  String get medReminderKindFollowUp => 'Appointment';

  @override
  String get medReminderKindRepeatTest => 'Lab test';

  @override
  String get medReminderKindCustom => 'Other';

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
  String medTakenAt(String time) {
    return 'Taken $time';
  }

  @override
  String medDueAt(String time) {
    return 'Due at $time';
  }

  @override
  String medDueNow(String time) {
    return 'Due now ($time)';
  }

  @override
  String medOverdueSince(String time) {
    return 'Overdue since $time';
  }

  @override
  String get medAlarmDialogTitle => 'Turn on alarm mode?';

  @override
  String get medAlarmDialogBody =>
      'Medicine reminders will ring with the alarm sound and show on the full screen, and keep ringing until you tap Taken or Skip.\n\nThe phone may ask you to allow notifications and full-screen alerts for this app. Reminders can still arrive a few minutes late when the phone is saving battery.';

  @override
  String get medTurnOn => 'Turn on';

  @override
  String get medAlarmNotAllowed =>
      'Alarm mode is on, but the phone has not allowed full-screen alerts or notifications. You can allow them in the phone’s settings for this app.';

  @override
  String get medShowNamesTitle => 'Show medicine names in notifications';

  @override
  String get medShowNamesOn =>
      'Notifications name the medicine or reminder. Anyone who can see your lock screen may read them.';

  @override
  String medShowNamesOff(String text) {
    return 'Off: notifications only say “$text”';
  }

  @override
  String get medAutoRemindersTitle =>
      'Set reminders automatically from new documents';

  @override
  String get medAutoRemindersOn =>
      'On: after you save a record, its medicine times and visit reminders are turned on. You can review or undo them right away. Suggested dates are never set automatically.';

  @override
  String get medAutoRemindersOff =>
      'Off: after you save a record, you are asked which reminders to turn on.';

  @override
  String get medAlarmModeTitle => 'Alarm mode for medicines';

  @override
  String get medAlarmModeOn =>
      'On: medicine reminders ring like an alarm and keep ringing until you tap Taken or Skip.';

  @override
  String get medAlarmModeOff =>
      'Off: medicine reminders are normal notifications.';

  @override
  String get medMissedNudgeTitle => 'Missed doses today, at 9 PM';

  @override
  String get medMissedNudgeOnNames =>
      'On: at 9 PM, if a dose of the day was not marked, a notification says how many. It names the medicines.';

  @override
  String get medMissedNudgeOnHidden =>
      'On: at 9 PM, if a dose of the day was not marked, a notification says how many. It does not name the medicines.';

  @override
  String get medMissedNudgeOff => 'Off: no end-of-day notification.';

  @override
  String get medAllowNotifications => 'Allow notifications';

  @override
  String get medAllowNotificationsSubtitle =>
      'Needed for reminders to appear on this phone.';

  @override
  String get medNotificationsAllowed => 'Notifications are allowed.';

  @override
  String get medNotificationsOff =>
      'Notifications are off. You can allow them in the phone’s settings for this app.';

  @override
  String medDateRowSemantics(String label, String value) {
    return '$label: $value. Change';
  }

  @override
  String get medClear => 'Clear';

  @override
  String get medMedicinesTitle => 'Medicines';

  @override
  String get medRemindersTab => 'Reminders';

  @override
  String get medLoadError => 'Unable to load your medicines.';

  @override
  String medAsPrescribedByOn(String doctor, String date) {
    return 'As prescribed by $doctor on $date';
  }

  @override
  String medAsPrescribedBy(String doctor) {
    return 'As prescribed by $doctor';
  }

  @override
  String medAsPrescribedOn(String date) {
    return 'As prescribed on $date';
  }

  @override
  String get medFromPrescription => 'From a prescription';

  @override
  String get medTabIntro =>
      'Reminders repeat what is written on the prescription and what you confirm. They are not medical advice.';

  @override
  String get medCurrentMedicines => 'Current medicines';

  @override
  String get medMissedDoses => 'Missed doses';

  @override
  String get medNoRemindersYet => 'No medicine reminders yet';

  @override
  String get medNoRemindersAddHint =>
      'Add a medicine to get a reminder when it is time to take it.';

  @override
  String get medNoRemindersSetUpHint =>
      'Tap “Set up reminders” on a recently prescribed medicine below, or add one yourself.';

  @override
  String get medAddMedicine => 'Add a medicine';

  @override
  String get medRecentlyPrescribed => 'Recently prescribed';

  @override
  String get medFinished => 'Finished';

  @override
  String medRemindersPausedFor(String name) {
    return 'Reminders paused for $name.';
  }

  @override
  String medRemindersResumedFor(String name) {
    return 'Reminders resumed for $name.';
  }

  @override
  String get medCourseFinishedQuestion => 'Course finished?';

  @override
  String medCourseFinishedMessage(String name) {
    return 'Reminders for $name stop. It moves to Finished.';
  }

  @override
  String get medCourseFinished => 'Course finished';

  @override
  String medDeletePlanTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get medDeletePlanMessage =>
      'Its reminders are removed. Your records are not changed.';

  @override
  String get medChangeError =>
      'Unable to change this medicine. Please try again.';

  @override
  String get medAsNeededNoReminders => 'As needed — no reminders';

  @override
  String get medNoReminderTimes => 'No reminder times';

  @override
  String medPlanTimesADay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times a day',
      one: 'Once a day',
    );
    return '$_temp0';
  }

  @override
  String medSinceDate(String date) {
    return 'Since $date';
  }

  @override
  String medDateRange(String start, String end) {
    return '$start to $end';
  }

  @override
  String get medPausedNoReminders => 'Paused — no reminders';

  @override
  String medPlanMissedSemantics(String name, String missed) {
    return '$name: $missed. Open missed doses';
  }

  @override
  String medDoseHistoryFor(String name) {
    return 'Dose history for $name, last 30 days';
  }

  @override
  String get medDoseHistory => 'Dose history';

  @override
  String get medDoseAdherence => 'Dose adherence';

  @override
  String medMissedRule(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other:
          'A dose is marked missed if it isn\'t confirmed within $hours hours of its scheduled time.',
      one: 'A dose is marked missed if it isn\'t confirmed within 1 hour of its scheduled time.',
    );
    return '$_temp0';
  }

  @override
  String medDoseCountPill(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count doses',
      one: '1 dose',
    );
    return '$_temp0';
  }

  @override
  String medNoDosesDueLastDays(int days) {
    return 'No doses due in the last $days days';
  }

  @override
  String get medDoseTrackingError => 'Couldn\'t load dose tracking';

  @override
  String get medDoseTrackingLoading => 'Loading…';

  @override
  String get medDoseHistoryHint => 'Taken and skipped doses for each medicine';

  @override
  String medStartedOn(String date) {
    return 'Started $date';
  }

  @override
  String medEndsOn(String date) {
    return 'until $date';
  }

  @override
  String get medStatusActive => 'Active';

  @override
  String get medStatusPaused => 'Paused';

  @override
  String get medViewPdf => 'View original';

  @override
  String medSourcePage(int page) {
    return 'Page $page';
  }

  @override
  String get medDoseTrackingSection => 'Dose tracking';

  @override
  String medOptionsFor(String name) {
    return 'Options for $name';
  }

  @override
  String get medPauseReminders => 'Pause reminders';

  @override
  String get medResumeReminders => 'Resume reminders';

  @override
  String medSetUpRemindersFor(String name) {
    return 'Set up reminders for $name';
  }

  @override
  String get medSetUpReminders => 'Set up reminders';

  @override
  String get medUpcoming => 'Upcoming';

  @override
  String get medNoRemindersTitle => 'No reminders yet';

  @override
  String get medNoRemindersMessage =>
      'Add one here. You can also add one from a record that has a next visit date or test results.';

  @override
  String get medAddReminder => 'Add a reminder';

  @override
  String get medDoneSection => 'Done';

  @override
  String get medReminderChangeError =>
      'Unable to change this reminder. Please try again.';

  @override
  String get medNoNotification => 'no notification';

  @override
  String medMarkNotDone(String title) {
    return 'Mark $title as not done';
  }

  @override
  String medMarkDone(String title) {
    return 'Mark $title as done';
  }

  @override
  String get medDatePassed => 'Date passed';

  @override
  String medDeleteReminderTooltip(String title) {
    return 'Delete reminder $title';
  }

  @override
  String get medDeleteReminderTitle => 'Delete this reminder?';

  @override
  String medSavedNotificationsOff(String message) {
    return '$message Notifications are off for this app, so it is only listed here. You can allow notifications in the phone’s settings.';
  }

  @override
  String get medSaveError => 'Unable to save. Please try again.';

  @override
  String get medRemindersSaved => 'Reminders saved.';

  @override
  String get medMedicineSaved => 'Medicine saved.';

  @override
  String get medChangesSaved => 'Changes saved.';

  @override
  String get medReminderSaved => 'Reminder saved.';

  @override
  String medInMonths(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: 'In $months months',
      one: 'In 1 month',
    );
    return '$_temp0';
  }

  @override
  String get medRepeatTestNote =>
      'Choose when to be reminded. Ask your doctor when this test should be repeated.';

  @override
  String medRepeatTitle(String title) {
    return 'Repeat: $title';
  }

  @override
  String get medReminderDate => 'Reminder date';

  @override
  String get medReminderTime => 'Reminder time';

  @override
  String get medReminderTitleMissing => 'Enter what the reminder is for.';

  @override
  String get medReminderPastError => 'Choose a date and time in the future.';

  @override
  String get medRemindMe => 'Remind me';

  @override
  String get medReminderField => 'Reminder';

  @override
  String get medReminderFieldHelp =>
      'What to remember, for example “Blood test”.';

  @override
  String get medDate => 'Date';

  @override
  String get medTime => 'Time';

  @override
  String get medPhoneNotification => 'Phone notification';

  @override
  String get medPhoneNotificationOn =>
      'On: your phone shows a notification at this time.';

  @override
  String get medPhoneNotificationOff =>
      'Off: the reminder is only listed in the app.';

  @override
  String get medSaveReminder => 'Save reminder';

  @override
  String get medAddReminderTime => 'Add reminder time';

  @override
  String get medChangeReminderTime => 'Change reminder time';

  @override
  String get medStartDate => 'Start date';

  @override
  String get medLastDayOfReminders => 'Last day of reminders';

  @override
  String get medEditReminders => 'Edit reminders';

  @override
  String get medSuggestedFromPrescription =>
      'Suggested from the prescription — check with the prescription/doctor.';

  @override
  String medWrittenOnPrescription(String text) {
    return ' Written: “$text”.';
  }

  @override
  String get medMedicineField => 'Medicine';

  @override
  String get medMedicineNameMissing => 'Enter the medicine name';

  @override
  String get medDoseOptional => 'Dose (optional)';

  @override
  String get medDoseHint => 'e.g. 1 tablet';

  @override
  String get medInstructionsOptional => 'Instructions (optional)';

  @override
  String get medInstructionsHint => 'e.g. after food';

  @override
  String get medPlanOnlyWhenNeeded => 'Only when needed (SOS)';

  @override
  String get medOnlyWhenNeededSubtitle =>
      'No reminders; the medicine is listed as “as needed”.';

  @override
  String get medReminderTimesSuggested => 'Reminder times (suggested)';

  @override
  String get medReminderTimes => 'Reminder times';

  @override
  String get medNoTimesYet =>
      'No times yet. Add the times you take this medicine to get reminders.';

  @override
  String medChangeTimeTooltip(String time) {
    return 'Change $time';
  }

  @override
  String medRemoveTimeTooltip(String time) {
    return 'Remove $time';
  }

  @override
  String get medAddTime => 'Add time';

  @override
  String get medLastDaySuggested => 'Last day (suggested)';

  @override
  String get medLastDay => 'Last day';

  @override
  String get medNoEndDate => 'No end date';

  @override
  String get medRemoveEndDate => 'Remove end date';

  @override
  String get medLastDayPassed =>
      'This last day has passed, so no reminders will be shown.';

  @override
  String get medSetupDisclaimer =>
      'Reminders repeat what you enter here. They are not medical advice; follow your doctor’s instructions.';

  @override
  String medDoseHistoryTitle(String name) {
    return 'Dose history — $name';
  }

  @override
  String get medDoseHistoryLoadError => 'Unable to load the dose history.';

  @override
  String medLastDays(int days) {
    return 'Last $days days';
  }

  @override
  String medMissedExplanation(int hours) {
    return 'Missed means the dose was not marked within $hours hours of its time. Days before reminders were set up or while they were paused are not counted.';
  }

  @override
  String get medNoDosesYet => 'No doses yet';

  @override
  String get medNoDosesYetMessage =>
      'Doses appear here once their time has passed.';

  @override
  String get medRemindersPaused => 'Reminders paused';

  @override
  String get medListedAsNeeded => 'Listed as needed — no reminders';

  @override
  String medRemindersAt(String times) {
    return 'Reminders: $times';
  }

  @override
  String medEditRemindersFor(String name) {
    return 'Edit reminders for $name';
  }

  @override
  String medRepeatTestSetFor(String when) {
    return 'Repeat-test reminder set for $when';
  }

  @override
  String medRepeatTestHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'One reminder to get all $count tests in this report done again, for example in 3 months.',
      one: 'One reminder to get this test done again, for example in 3 months.',
    );
    return '$_temp0';
  }

  @override
  String get medRemindRepeatReport => 'Remind me to repeat this report';

  @override
  String medTodayPrefix(String date) {
    return 'Today, $date';
  }

  @override
  String medWeekTakenSemantics(String line) {
    return '$line taken';
  }

  @override
  String medWeekOf(String week) {
    return 'Week of $week: ';
  }

  @override
  String medCountOfTotal(int count, int total) {
    return '$count of $total';
  }

  @override
  String get medNoDoseHistory => 'No dose history';

  @override
  String get medNoDoseHistoryMessage =>
      'Doses marked in medicine reminders appear here.';

  @override
  String medOnlyPlan(String name) {
    return 'Only $name';
  }

  @override
  String medDaysCount(int days) {
    return '$days days';
  }

  @override
  String medTakenAndMissedLastDays(int days) {
    return 'Taken and missed, last $days days';
  }

  @override
  String get medByMedicine => 'By medicine';

  @override
  String get medMissedListEmpty =>
      'Doses that were missed or skipped will be listed here by day.';

  @override
  String get medSetRemindersError =>
      'Unable to set reminders. Please try again.';

  @override
  String get medNotificationsOffListed =>
      ' Notifications are off for this app, so they are only listed.';

  @override
  String medTurnedOnReminders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Turned on $count reminders.',
      one: 'Turned on 1 reminder.',
    );
    return '$_temp0';
  }

  @override
  String medRemindersSetFromDocument(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reminders set from this document.',
      one: '1 reminder set from this document.',
    );
    return '$_temp0';
  }

  @override
  String get medReview => 'Review';

  @override
  String get medUndo => 'Undo';

  @override
  String medRemindersRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Reminders removed.',
      one: 'Reminder removed.',
    );
    return '$_temp0';
  }

  @override
  String medPlanUntilDate(String date) {
    return 'until $date';
  }

  @override
  String get medTimesNotClear =>
      'Times are not clear from the prescription. Tap “Set times”.';

  @override
  String get medFollowUp => 'Follow-up';

  @override
  String get medSetRemindersTitle => 'Set reminders';

  @override
  String get medFoundInRecordReminders =>
      'Found in this record. Untick anything you do not want; tap an item to change it.';

  @override
  String get medFoundInRecordFollowUp =>
      'Found in this record. You can schedule a visit for it.';

  @override
  String medTurnOnReminders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Turn on $count reminders',
      one: 'Turn on 1 reminder',
    );
    return '$_temp0';
  }

  @override
  String get medScheduleAppointment => 'Schedule a visit';

  @override
  String get medSetTimes => 'Set times';

  @override
  String get medStatTaken => 'Taken';

  @override
  String get medStatMissed => 'Missed';

  @override
  String get medStillDue => 'Still due';

  @override
  String medShowMoreCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count more',
      one: 'Show 1 more',
    );
    return '$_temp0';
  }

  @override
  String get medShowFewer => 'Show fewer';

  @override
  String get medDayDetailsHint => 'Show this day\'s doses';

  @override
  String get medWhenTakeIt => 'When do you take it?';

  @override
  String medSlotTileSemantics(String part, String time) {
    return '$part, $time';
  }

  @override
  String medChangeSlotTime(String part, String time) {
    return 'Change $part time, $time';
  }

  @override
  String medTimesSummary(String times) {
    return 'Reminders at $times';
  }

  @override
  String medTimesSummaryDetails(String times, String details) {
    return 'Reminders at $times ($details)';
  }

  @override
  String get medNoTimesChosenHint =>
      'Choose at least one time, or turn on “Only when needed (SOS)”.';

  @override
  String get medOtherTime => 'Other time…';

  @override
  String get medOtherTimesLabel => 'Other times';

  @override
  String get medAmountEachTime => 'Amount each time (optional)';

  @override
  String get medFoodQuestion => 'Food';

  @override
  String get medFoodNoMatter => 'Doesn’t matter';

  @override
  String get medUsualTimesTitle => 'Usual times';

  @override
  String get medUsualTimesSubtitle =>
      'Used when you set up a new medicine. Medicines already saved keep their times.';

  @override
  String medUsualTimeOutOfRange(String part, String from, String to) {
    return '$part times are between $from and $to.';
  }

  @override
  String medUsualTimeSaved(String part, String time) {
    return '$part: $time. New medicines will use this time.';
  }

  @override
  String medNotifMedicineTitleAt(String time) {
    return 'Medicine reminder · $time';
  }

  @override
  String medChooseTimeFor(String part) {
    return 'Choose the time for $part';
  }

  @override
  String get medTapToChooseTime => 'Tap to choose a time';

  @override
  String get medTimeNeeded => 'Choose a time';

  @override
  String medPendingTimesHint(String parts) {
    return 'The prescription says $parts. Tap each one to choose the exact time.';
  }

  @override
  String get medReminderKindDocument => 'Document';

  @override
  String get medNotifActionSnooze => 'Snooze 1 hour';

  @override
  String get medReminderDateMissing => 'Choose a due date.';

  @override
  String get medReminderPastDateError => 'Choose today or a later date.';

  @override
  String medReminderTooLong(int max) {
    return 'Keep it to $max characters or fewer.';
  }

  @override
  String get medRemindersViewGeneral => 'General';

  @override
  String get medNewReminder => 'New reminder';

  @override
  String get medEditReminder => 'Edit reminder';

  @override
  String get medReminderTitleField => 'Title';

  @override
  String get medReminderDescriptionField => 'Description (optional)';

  @override
  String get medReminderCategory => 'Category';

  @override
  String get medDueDate => 'Due date';

  @override
  String get medChooseADate => 'Choose a date';

  @override
  String get medNoTimeSet => 'No time set';

  @override
  String get medTimeOptional => 'Time (optional)';

  @override
  String get medSetTime => 'Set time';

  @override
  String get medUntimedNoAlertHint =>
      'Without a time there is no notification until you choose an alert time for reminders without a time in Settings.';

  @override
  String medUntimedAlertHint(String time) {
    return 'Without a time the notification comes at $time on the due date.';
  }

  @override
  String get medReminderFor => 'For';

  @override
  String get medReminderHospital => 'Hospital or clinic (optional)';

  @override
  String get medNotChosen => 'Not chosen';

  @override
  String get medReminderCompleted => 'Completed';

  @override
  String get medSnooze => 'Snooze';

  @override
  String get medSnoozeTitle => 'Snooze until';

  @override
  String get medSnoozeOneHour => '1 hour';

  @override
  String get medSnoozeTomorrow => 'Tomorrow';

  @override
  String get medSnoozePick => 'Pick a time';

  @override
  String get medSnoozeNeedsSetting =>
      'Choose an alert time for reminders without a time in Settings first.';

  @override
  String medSnoozedUntil(String when) {
    return 'Snoozed until $when';
  }

  @override
  String get medSnoozePastError => 'Choose a time in the future.';

  @override
  String get medUntimedAlertTitle => 'Alert time for reminders without a time';

  @override
  String get medUntimedAlertNotSet =>
      'Not set: reminders without a time give no notification.';

  @override
  String medUntimedAlertSetTo(String time) {
    return '$time on the due date.';
  }

  @override
  String dhDayCounts(int taken, int missed) {
    return '$taken Taken · $missed Missed';
  }

  @override
  String get sumIntro =>
      'Prepared from records saved in MedRecords. Values are copied from the original reports; check the originals for details.';

  @override
  String get sumDisclaimer =>
      'Not medical advice. Discuss results with your doctor.';

  @override
  String get sumDateNotWritten => 'Date not written';

  @override
  String sumGeneratedOn(String date) {
    return 'Generated on $date';
  }

  @override
  String sumWrittenUndated(String value) {
    return '$value (as written on an undated document)';
  }

  @override
  String sumWrittenOn(String value, String date) {
    return '$value (as written on $date)';
  }

  @override
  String sumPrescribedOn(String date) {
    return 'As prescribed on $date';
  }

  @override
  String sumPrescribedOnBy(String date, String doctor) {
    return 'As prescribed on $date by $doctor';
  }

  @override
  String sumCountTestResults(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n test results',
      one: '1 test result',
    );
    return '$_temp0';
  }

  @override
  String sumCountMedicines(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n medicines',
      one: '1 medicine',
    );
    return '$_temp0';
  }

  @override
  String sumCountDiagnoses(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n diagnoses',
      one: '1 diagnosis',
    );
    return '$_temp0';
  }

  @override
  String sumCountDocuments(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n documents',
      one: '1 document',
    );
    return '$_temp0';
  }

  @override
  String sumCountRecords(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n records',
      one: '1 record',
    );
    return '$_temp0';
  }

  @override
  String sumIncludedNote(
    String tests,
    String medicines,
    int days,
    String diagnoses,
    String documents,
  ) {
    return 'The PDF will include: patient details as written, $tests, $medicines prescribed in the last $days days, $diagnoses written in documents, and a list of $documents. The original files are not attached.';
  }

  @override
  String get sumItemPatient => 'Patient details as written';

  @override
  String sumItemMedicines(String medicines, int days) {
    return '$medicines prescribed in the last $days days';
  }

  @override
  String sumItemRecords(String records) {
    return 'A list of $records';
  }

  @override
  String sumUndatedLab(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n reports have results but no date, so their values are not in this table. See \"Documents included\".',
      one: '1 report has results but no date, so its values are not in this table. See \"Documents included\".',
    );
    return '$_temp0';
  }

  @override
  String sumUndatedRx(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n prescriptions have no date and are not listed here.',
      one: '1 prescription has no date and is not listed here.',
    );
    return '$_temp0';
  }

  @override
  String sumMissedLine(String name, int missed, int total) {
    return '$name: $missed of $total doses missed';
  }

  @override
  String get sumMissedHeading => 'Missed doses by medicine';

  @override
  String get sumDoseSourceNote =>
      'Counted from doses marked in the app\'s medicine reminders. A dose not marked within 2 hours of its time counts as missed.';

  @override
  String get sumFlagHigh => 'High';

  @override
  String get sumFlagLow => 'Low';

  @override
  String get sumUnassignedRecords => 'Unassigned records';

  @override
  String get sumAllRecords => 'All records';

  @override
  String sumTitle(String name) {
    return 'Health summary — $name';
  }

  @override
  String get sumHealthSummary => 'Health summary';

  @override
  String get sumWhoFor => 'Who is this summary for?';

  @override
  String get sumPreviewFirst =>
      'You will see a preview before anything is shared.';

  @override
  String get sumPdfFailed => 'Could not create the PDF. Please try again.';

  @override
  String get sumLoadError => 'Unable to load your records.';

  @override
  String sumNoRecordsFor(String name) {
    return 'No records for $name';
  }

  @override
  String sumNoRecordsMessage(String name) {
    return 'Add a record or assign existing records to $name to make a summary.';
  }

  @override
  String get sumScreenTitle => 'Share with doctor';

  @override
  String get sumSharePdf => 'Share PDF';

  @override
  String get sumPreparingPdf => 'Preparing PDF…';

  @override
  String get sumPdfWillInclude => 'The PDF will include:';

  @override
  String get sumOriginalsNotAttached => 'The original files are not attached.';

  @override
  String get sumNothingUploaded =>
      'Nothing is uploaded. Share PDF opens your phone’s share menu, and you choose who receives it.';

  @override
  String get sumSharingUnavailable =>
      'Sharing is not available on this device. This preview shows what the summary contains.';

  @override
  String get sumPatient => 'Patient';

  @override
  String get sumName => 'Name';

  @override
  String get sumRelation => 'Relation';

  @override
  String get sumAge => 'Age';

  @override
  String get sumGender => 'Gender';

  @override
  String get sumNotWritten => 'Not written in the documents';

  @override
  String get sumRecordsDated => 'Records dated';

  @override
  String get sumNoDated => 'No dated documents';

  @override
  String get sumRecentTests => 'Recent test results';

  @override
  String get sumNoTests => 'No test results in dated reports.';

  @override
  String get sumFlagNote =>
      'Flag: High / Low only where the value and the printed range are plain numbers. Ranges are from the latest report; they can differ between labs.';

  @override
  String get sumMedicinesRecent => 'Medicines prescribed recently';

  @override
  String sumMedicinesNote(int days) {
    return 'From prescriptions dated in the last $days days. This does not show whether they are still being taken.';
  }

  @override
  String sumNoMedicines(int days) {
    return 'No medicines on prescriptions from the last $days days.';
  }

  @override
  String get sumDiagnoses => 'Diagnoses written in documents';

  @override
  String get sumNoDiagnoses =>
      'No diagnosis is written in the saved documents.';

  @override
  String get sumDocumentsIncluded => 'Documents included';

  @override
  String sumRange(String range) {
    return 'Range: $range';
  }

  @override
  String sumPrevious(String values) {
    return 'Previous: $values';
  }

  @override
  String get sumColTest => 'Test';

  @override
  String get sumColLatest => 'Latest value';

  @override
  String get sumColRange => 'Range';

  @override
  String get sumColFlag => 'Flag';

  @override
  String get sumColPrevious => 'Previous values';

  @override
  String get sumColDate => 'Date';

  @override
  String get sumColType => 'Type';

  @override
  String get sumColTitle => 'Title';

  @override
  String get sumColHospital => 'Hospital / lab';

  @override
  String sumFontNote(String placeholder) {
    return 'Some characters (for example emoji or some scripts) cannot be shown in this PDF and appear as \"$placeholder\". See the original documents or the app.';
  }

  @override
  String sumPage(int page, int pages) {
    return 'Page $page/$pages';
  }

  @override
  String get aboutPrivacyPolicy => 'Privacy policy';

  @override
  String get aboutPrivacySubtitle => 'What the app stores, and where';

  @override
  String get aboutLicences => 'Open-source licences';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String ppTitle(String app) {
    return '$app privacy policy';
  }

  @override
  String ppLastUpdated(String date) {
    return 'Last updated $date';
  }

  @override
  String get ppPermissionsHeading => 'Permissions (Android)';

  @override
  String get ppPermissionsIntro =>
      'The app does not ask for camera, storage, location or contacts permissions. Photos and files come from the phone’s own camera and file pickers, which give the app only what you choose.';

  @override
  String get permInternetLabel => 'Internet';

  @override
  String get permInternetReason =>
      'Used only in builds that offer cloud reading, to send one document for cloud reading after you choose it. Your records are never uploaded otherwise.';

  @override
  String get permNetworkLabel => 'View network connections';

  @override
  String get permNetworkReason =>
      'Added by Google’s ML Kit text-recognition library (its data-transport component), which can check whether the phone is online. The app itself does not use it.';

  @override
  String get permBiometricLabel => 'Fingerprint / face unlock';

  @override
  String get permBiometricReason =>
      'For the optional app lock. The phone checks your fingerprint, face, PIN or pattern; the app never sees or stores them.';

  @override
  String get permFingerprintLabel => 'Fingerprint unlock (older Android)';

  @override
  String get permFingerprintReason =>
      'Added by Android’s biometric library: fingerprint unlock for the optional app lock on older Android versions. The phone checks your fingerprint; the app never sees or stores it.';

  @override
  String get permNotificationsLabel => 'Notifications';

  @override
  String get permNotificationsReason =>
      'For medicine and follow-up reminders you set up. You can refuse it; reminders are then only listed in the app.';

  @override
  String get permBootLabel => 'Run at startup';

  @override
  String get permBootReason =>
      'Puts your reminders back after the phone restarts. Nothing else runs at startup.';

  @override
  String get permFullScreenLabel => 'Full-screen alerts';

  @override
  String get permFullScreenReason =>
      'Only for the optional medicine alarm mode (off by default): a medicine reminder shows on the full screen and rings until you tap Taken or Skip. Asked for only when you turn alarm mode on. Nothing from your records is shown before you unlock the phone.';

  @override
  String get permVibrateLabel => 'Vibration';

  @override
  String get permVibrateReason =>
      'Added by the notifications library so a reminder can vibrate.';

  @override
  String get ppShortTitle => 'In short';

  @override
  String ppShort1(String app) {
    return '$app keeps your family’s medical records on this phone. There is no account, no advertising and no analytics. We (the developer) cannot see your records.';
  }

  @override
  String get ppStoredTitle => 'What is stored, and where';

  @override
  String get ppStored1 =>
      'Documents you add (photos, PDFs, files shared from other apps), the details you or the app fill in (dates, doctors, tests, medicines), family members, emergency cards, reminders and the doses you mark as taken or skipped are stored only in this app’s private storage on this phone.';

  @override
  String get ppStored2 =>
      'The database is encrypted with SQLCipher and every document file with AES-256-GCM. The keys are protected by the phone’s secure key storage (Android Keystore, iOS Keychain).';

  @override
  String get ppStored3 =>
      'Records are excluded from the phone’s automatic device and cloud backups. Encryption cannot protect records on a rooted, jailbroken or otherwise compromised phone.';

  @override
  String get ppReadingTitle => 'How documents are read';

  @override
  String get ppReading1 =>
      'Text is read from documents on the phone: PDF text directly, and photos with on-device text recognition. The app then suggests details for you to check.';

  @override
  String get ppReadingCloud =>
      'Cloud check and cloud reading: after you agreed at setup, pages are sent to the developer’s server to be checked by Google Gemini: pages the phone found hard to read, and pages of lab reports, prescriptions and discharge summaries. What is sent: the page photo and the text the phone read from it. Lines with hospital identifiers are blacked out where the phone finds them; other details on the page, such as names, may still be visible. The server currently uses Google’s free Gemini tier: Google may use what is sent to improve its products, and people at Google may review it. You can also tap “Read with cloud AI” for a document to have that document read in the cloud. The server does not store the documents it receives and does not log their content. Cloud AI can make mistakes: for important values its reading is only a suggestion for you to confirm.';

  @override
  String get ppReadingNoCloud =>
      'Cloud reading is not available in this version: no document leaves the phone to be read.';

  @override
  String get ppBackupsTitle => 'Backups';

  @override
  String get ppBackups1 =>
      'Backups are made only when you ask. A backup is a single .mrbak file encrypted with a password you choose (Argon2id and AES-256-GCM). You choose where it goes: saved on the phone or shared to an app or location you pick. Anyone with the file and the password can open it; the developer cannot recover a forgotten password.';

  @override
  String get ppLockTitle => 'App lock';

  @override
  String get ppLock1 =>
      'App lock is optional and off by default. It uses the phone’s own fingerprint, face, PIN or pattern. The app never sees or stores them. It can also hide the app in recent apps and block screenshots on Android.';

  @override
  String get ppNotificationsTitle => 'Notifications';

  @override
  String get ppNotifications1 =>
      'Reminders are shown as phone notifications, which can appear on the lock screen. Medicine names are hidden in notifications by default; you can choose to show them in Settings.';

  @override
  String get ppNotifications2 =>
      'Medicine reminders have Taken and Skip buttons. A tap on them while the app is closed is kept in the phone’s secure storage (only which reminder and when, no names) until the app next opens.';

  @override
  String get ppSharingTitle => 'Sharing';

  @override
  String get ppSharing1 =>
      'The app shares something only when you tap Share: for example a doctor summary PDF, an emergency card or a backup file. You choose who receives it through your phone’s share menu.';

  @override
  String get ppTrackingTitle => 'No tracking';

  @override
  String get ppTracking1 =>
      'The app contains no advertising, analytics or crash-reporting services, and keeps no logs in released versions.';

  @override
  String get ppAdviceTitle => 'Not medical advice';

  @override
  String ppAdvice1(String app) {
    return '$app stores and organises what your documents say. It does not diagnose or give medical advice. Always check with your doctor.';
  }

  @override
  String get ppDeletingTitle => 'Deleting your data';

  @override
  String get ppDeleting1 =>
      'Deleting a record removes it and its file from the phone. Uninstalling the app deletes all records stored in it. Backup files you saved elsewhere stay where you put them.';

  @override
  String get ppChildrenTitle => 'Children';

  @override
  String get ppChildren1 =>
      'Parents and carers can keep records for their children. All of it stays on the phone as described above.';

  @override
  String get ppContactTitle => 'Contact';

  @override
  String ppContact1(String contact) {
    return 'Questions about privacy: $contact. If this policy changes, the new version will be in the app and at the same web address.';
  }

  @override
  String get bkEncrypting => 'Encrypting backup…';

  @override
  String get bkCreateFailed =>
      'The backup could not be created. Please try again.';

  @override
  String get bkShareFailed => 'Sharing failed. Try “Save to device” instead.';

  @override
  String get bkSaved => 'Backup saved.';

  @override
  String get bkSaveFailed => 'Saving failed. Try “Share” instead.';

  @override
  String get bkFileOpenFailed => 'The file could not be opened.';

  @override
  String get bkChecking => 'Checking backup…';

  @override
  String get bkWrongPasswordTitle => 'Wrong password';

  @override
  String get bkWrongPasswordBody =>
      'That password does not open this backup. Check it and try again.';

  @override
  String get bkRestoring => 'Restoring…';

  @override
  String bkRestoreComplete(String counts) {
    return 'Restore complete: $counts.';
  }

  @override
  String get bkRestoreFailed =>
      'Restore failed. Your current records were not changed.';

  @override
  String get bkTitle => 'Backup & restore';

  @override
  String get bkBackupHeader => 'Backup';

  @override
  String get bkBackupIntro =>
      'Saves all records, family members and document files into one file, encrypted with a password you choose. Keep it somewhere safe, for example on a computer or a USB drive. The app does not upload it anywhere.';

  @override
  String get bkCreate => 'Create backup';

  @override
  String bkReady(String file) {
    return 'Backup ready: $file';
  }

  @override
  String get bkShare => 'Share…';

  @override
  String get bkSaveToDevice => 'Save to device…';

  @override
  String get bkRestoreHeader => 'Restore';

  @override
  String get bkRestoreIntro =>
      'Opens a .mrbak backup file. You will see what it contains before anything is changed. Restoring replaces all records on this phone.';

  @override
  String get bkRestoreButton => 'Restore from backup…';

  @override
  String bkCountPeople(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n family members',
      one: '1 family member',
    );
    return '$_temp0';
  }

  @override
  String bkCountFiles(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n document files',
      one: '1 document file',
    );
    return '$_temp0';
  }

  @override
  String get bkErrWrongPassword => 'Wrong password. Check it and try again.';

  @override
  String get bkErrDamaged =>
      'This backup file is damaged or was changed, so it cannot be restored. Your current records were not changed.';

  @override
  String get bkErrNewer =>
      'This backup was made by a newer version of Medical Records. Update the app, then restore it.';

  @override
  String get bkErrInvalid => 'This is not a Medical Records backup file.';

  @override
  String get bkErrUnreadable =>
      'The backup could not be read. Your current records were not changed.';

  @override
  String get bkReplaceTitle => 'Replace all records?';

  @override
  String bkContains(String date) {
    return 'Backup from $date contains:';
  }

  @override
  String get bkReplaceWarning =>
      'This replaces all records on this phone. Records added since the backup will be removed.';

  @override
  String get bkReplace => 'Replace';

  @override
  String get bkChoosePassword => 'Choose a backup password';

  @override
  String get bkPasswordWarning =>
      'This password cannot be recovered. Without it the backup cannot be opened, by you or by anyone else. Anyone who knows it can open the backup.';

  @override
  String get bkPasswordLabel => 'Password (at least 8 characters)';

  @override
  String get bkShowPassword => 'Show password';

  @override
  String get bkHidePassword => 'Hide password';

  @override
  String bkPasswordTooShort(int n) {
    return 'Use at least $n characters';
  }

  @override
  String get bkPasswordRepeat => 'Enter the password again';

  @override
  String get bkPasswordMismatch => 'The passwords do not match';

  @override
  String get bkPasswordTitle => 'Backup password';

  @override
  String get bkPasswordUsed => 'Password used for this backup';

  @override
  String get bkOpen => 'Open backup';

  @override
  String get bkShareTitle => 'MedRecords backup';

  @override
  String get bkSaveDialogTitle => 'Save backup';

  @override
  String get lockDelayImmediately => 'Immediately';

  @override
  String get lockDelayOneMinute => 'After 1 minute';

  @override
  String get lockDelayFiveMinutes => 'After 5 minutes';

  @override
  String get lockReasonEnable => 'Confirm to turn on app lock';

  @override
  String get lockReasonDisable => 'Confirm to turn off app lock';

  @override
  String get lockReasonUnlock => 'Unlock Medical Records';

  @override
  String get secBackupTitle => 'Backup & restore';

  @override
  String get secBackupSubtitle => 'Encrypted with a password you choose';

  @override
  String get secNoScreenLockTitle => 'Set up a screen lock first';

  @override
  String get secNoScreenLockBody =>
      'App lock uses your phone’s own fingerprint, face unlock, PIN, pattern or password. This phone has none set up, so app lock was not turned on.\n\nAdd a screen lock in your phone’s Settings, then try again.';

  @override
  String get secTooManyAttempts => 'Too many attempts. Try again in a moment.';

  @override
  String get secEnableFailed =>
      'App lock could not be turned on. Please try again.';

  @override
  String get secAppLock => 'App lock';

  @override
  String get secAppLockSubtitle =>
      'Unlock with your fingerprint, face, or phone PIN / pattern';

  @override
  String get secLockAgain => 'Lock again after leaving the app';

  @override
  String get secHideRecents => 'Hide in recent apps';

  @override
  String get secHideRecentsIos =>
      'Covers the app in the app switcher. Screenshots are not blocked on iPhone.';

  @override
  String get secHideRecentsAndroid =>
      'Shows a blank preview in recent apps and blocks screenshots.';

  @override
  String get lockTooManyAttempts =>
      'Too many attempts. Wait a moment, or unlock your phone first, then try again.';

  @override
  String get lockNoScreenLock =>
      'This phone no longer has a screen lock. Set a PIN, pattern or password in the phone’s settings to unlock.';

  @override
  String get lockCheckFailed =>
      'Could not check your identity. Please try again.';

  @override
  String get lockTitle => 'Medical Records is locked';

  @override
  String get lockBody =>
      'Use your fingerprint, face, or phone PIN, pattern or password to open your records.';

  @override
  String get lockUnlock => 'Unlock';

  @override
  String get lockUnlocking => 'Unlocking…';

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
      'Your records are stored only on this phone, encrypted. There is no account. Documents are read on the phone, and some pages are also checked by cloud AI (explained in the next step).';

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
  String pagesReadingPage(int page, int total) {
    return 'Reading page $page of $total';
  }

  @override
  String pagesCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String pagesPageN(int n) {
    return 'Page $n';
  }

  @override
  String pagesPageOf(int page, int total) {
    return 'Page $page of $total';
  }

  @override
  String get pagesTitle => 'Pages of this document';

  @override
  String get pagesHint =>
      'Put the pages in order. Remove any photo that is not part of this document.';

  @override
  String get pagesAddCamera => 'Add another page';

  @override
  String get pagesAddGallery => 'Add photos from gallery';

  @override
  String get pagesCombine => 'Combine into one document';

  @override
  String pagesMoveUp(int n) {
    return 'Move page $n up';
  }

  @override
  String pagesMoveDown(int n) {
    return 'Move page $n down';
  }

  @override
  String pagesRemove(int n) {
    return 'Remove page $n';
  }

  @override
  String get pagesGroupTitle => 'Are these pages one document?';

  @override
  String get pagesGroupBody => 'These pages may be from different documents:';

  @override
  String get pagesReasonPatients =>
      'Different patient names on different pages.';

  @override
  String get pagesReasonHospitals => 'Different hospitals or labs.';

  @override
  String get pagesReasonDates => 'Different dates on different pages.';

  @override
  String get pagesReasonTypes =>
      'Different kinds of document (for example a prescription and a lab report).';

  @override
  String get pagesReasonPageNumbers =>
      'The printed page numbers do not follow one another.';

  @override
  String get pagesReasonEachComplete =>
      'Each page looks like a complete document of its own.';

  @override
  String get pagesReasonUnclear =>
      'The app could not tell whether the pages belong together.';

  @override
  String get pagesKeepOne => 'Keep as one document';

  @override
  String get pagesSaveSeparately => 'Save as separate documents';

  @override
  String get pagesDuplicateTitle => 'Same page twice?';

  @override
  String pagesDuplicateBody(int page, int same) {
    return 'Page $page looks the same as page $same.';
  }

  @override
  String get pagesRemoveDuplicate => 'Remove the repeated page';

  @override
  String get pagesKeepBoth => 'Keep both';

  @override
  String pagesSeparateProgress(int n, int total) {
    return 'Document $n of $total';
  }

  @override
  String get pagesRotate => 'Rotate page';

  @override
  String get pagesReorder => 'Change page order';

  @override
  String get pagesReorderDone => 'Done';

  @override
  String get pagesPrevious => 'Previous page';

  @override
  String get pagesNext => 'Next page';

  @override
  String get pagesOpenFailed => 'Unable to open this page.';

  @override
  String get combineAction => 'Combine with another record';

  @override
  String get combinePickTitle => 'Choose the record to add';

  @override
  String get combinePickHint =>
      'Only this person\'s records are shown. Its pages are added after this record\'s pages.';

  @override
  String get combineNone =>
      'There is no other record of this person to combine.';

  @override
  String get combineConfirmTitle => 'Combine these records?';

  @override
  String get combineConfirmKept => 'Kept, with its details';

  @override
  String get combineConfirmAdded => 'Its pages are added';

  @override
  String get combineConfirmBody =>
      'Test results, medicines and listed items of the second record are added (repeats skipped). Its other details (title, date, doctor, hospital, diagnosis, notes) will be removed. This cannot be undone.';

  @override
  String get combineButton => 'Combine';

  @override
  String get combineDone => 'Records combined.';

  @override
  String get combineFailed => 'Unable to combine the records.';

  @override
  String recordsTitleFor(String name) {
    return 'Records — $name';
  }

  @override
  String peopleViewing(String name) {
    return 'Viewing: $name';
  }

  @override
  String peopleViewingSemantics(String name) {
    return 'Viewing: $name. Tap to change';
  }

  @override
  String get peopleUnassignedHint => 'Records not assigned to anyone yet';

  @override
  String get peopleSwitchTitle => 'Whose records to show?';

  @override
  String get peopleSwitchHint => 'Choose whose records to look through.';

  @override
  String peopleForPerson(String name) {
    return 'For: $name';
  }

  @override
  String peopleForSemantics(String name) {
    return 'This record is for $name. Tap to change';
  }

  @override
  String get peopleWhoIsThisFor => 'Who is this for?';

  @override
  String get peopleWhoIsThisForHint =>
      'Choose the family member. The record is saved in their records.';

  @override
  String get peopleDecideLater => 'Not sure — decide later';

  @override
  String peopleSavedTo(String name) {
    return 'Saved to $name\'s records';
  }

  @override
  String get peopleSavedUnassigned => 'Saved · not assigned to anyone yet';

  @override
  String get peopleAssign => 'Assign';

  @override
  String get peopleAssignTitle => 'Assign records';

  @override
  String get peopleAssignHint =>
      'Select records, then choose who they belong to.';

  @override
  String get peopleSelectAll => 'Select all';

  @override
  String peopleAssignCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Assign $count records',
      one: 'Assign 1 record',
    );
    return '$_temp0';
  }

  @override
  String get peopleAssignWho => 'Assign to whom?';

  @override
  String peopleAssigned(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records assigned to $name',
      one: '1 record assigned to $name',
    );
    return '$_temp0';
  }

  @override
  String get peopleAssignFailed =>
      'Unable to assign the records. Please try again.';

  @override
  String get peopleNothingToAssign => 'Every record is assigned to someone.';

  @override
  String peopleSuggestCard(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records may belong to $name',
      one: '1 record may belong to $name',
    );
    return '$_temp0';
  }

  @override
  String get peopleSuggestReview => 'Review';

  @override
  String peopleSuggestTitle(String name) {
    return 'Records for $name?';
  }

  @override
  String peopleSuggestHint(String name) {
    return 'The name on these records matches $name. Nothing is moved until you confirm each one.';
  }

  @override
  String get peopleSuggestKeep => 'Keep unassigned';

  @override
  String get peopleSuggestDone => 'Nothing left to check.';

  @override
  String get peopleSuggestNoDate => 'No date';

  @override
  String get recViewByCategory => 'By category';

  @override
  String get recViewTimeline => 'Timeline';

  @override
  String get recViewSwitchLabel => 'How to show records';

  @override
  String get recCatLabTests => 'Lab reports';

  @override
  String get recCatLabTestsHint => 'Blood, urine and other test results';

  @override
  String get recCatImaging => 'Imaging & scans';

  @override
  String get recCatImagingHint => 'X-ray, ultrasound, CT, MRI';

  @override
  String get recCatBills => 'Bills & receipts';

  @override
  String get recCatBillsHint => 'Hospital bills, pharmacy receipts';

  @override
  String get recCatPrescriptions => 'Prescriptions';

  @override
  String get recCatPrescriptionsHint => 'Medicines written by doctors';

  @override
  String get recCatConsultations => 'Consultation notes';

  @override
  String get recCatConsultationsHint => 'Doctor visit notes without medicines';

  @override
  String get recCatDischarge => 'Discharge summaries';

  @override
  String get recCatDischargeHint => 'Summaries of a hospital stay';

  @override
  String get recCatVaccinations => 'Vaccination records';

  @override
  String get recCatVaccinationsHint => 'Vaccines and vaccination cards';

  @override
  String get recCatOther => 'Other documents';

  @override
  String get recCatOtherHint =>
      'Referrals, appointment slips and documents of an unknown type';

  @override
  String get recUnassignedHeader =>
      'Viewing: Unassigned — records not yet assigned to a family member';

  @override
  String recAssignRecord(String title) {
    return 'Assign $title to a family member';
  }

  @override
  String recCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records',
      one: '1 record',
      zero: 'No records',
    );
    return '$_temp0';
  }

  @override
  String get recHospitalUnknown => 'Hospital not known';

  @override
  String get recHospitalUnknownHint => 'No hospital name on these records';

  @override
  String recLatest(String date) {
    return 'Latest: $date';
  }

  @override
  String get recDateUnknown => 'Date not known';

  @override
  String get recDateUnknownHint => 'No date on these records';

  @override
  String get recKindCollection => 'Collection date';

  @override
  String get recKindReport => 'Report date';

  @override
  String get recKindBill => 'Bill date';

  @override
  String get recKindAppointment => 'Appointment date';

  @override
  String get recKindPrinted => 'Date on document';

  @override
  String recAddedOn(String date) {
    return 'Uploaded on $date';
  }

  @override
  String get recSourcePdf => 'Read from the PDF text';

  @override
  String get recSourceOcr => 'Read by text recognition on this phone';

  @override
  String get recSourceCloud => 'Read by cloud AI';

  @override
  String get recSourceManual => 'Typed by you';

  @override
  String get recCheckedByYou => 'Checked by you';

  @override
  String recPartOfVisit(String name) {
    return 'Part of visit · $name';
  }

  @override
  String get recVisitUnnamed => 'Visit';

  @override
  String get recEmptyTitle => 'No records yet';

  @override
  String get recEmptyHint =>
      'Add a record and it will be sorted here by type, hospital and date.';

  @override
  String get recEmptyCategory => 'Nothing in this category yet';

  @override
  String get recEmptyCategoryHint => 'Records of this type will appear here.';

  @override
  String get recEmptyHere => 'No records here';

  @override
  String get recEmptyHereHint => 'They may have been moved or deleted.';

  @override
  String get recFamilyTitle => 'Family';

  @override
  String recSuggestVisit(int count, String hospital, String date) {
    return '$count records from $hospital on $date look like one visit';
  }

  @override
  String get recLink => 'Link';

  @override
  String get recLinkConfirmTitle => 'Link these records as one visit?';

  @override
  String get recLinkConfirmBody =>
      'You can take records out of the visit later. No record is deleted.';

  @override
  String get recVisitLinked => 'Linked as one visit';

  @override
  String get recCreateVisit => 'Create visit from these records';

  @override
  String get recVisitCreated => 'Visit created';

  @override
  String get recVisitTitle => 'Hospital visit';

  @override
  String get recVisitRecords => 'Records in this visit';

  @override
  String get recVisitScheduled => 'From your Visit Schedule';

  @override
  String get recVisitDelete => 'Delete visit';

  @override
  String get recVisitDeleteTitle => 'Delete this visit?';

  @override
  String get recVisitDeleteBody =>
      'The records stay in your records. They are only taken out of this visit.';

  @override
  String get recVisitDeleted => 'Visit deleted. Records kept.';

  @override
  String get recVisitEmpty => 'No records in this visit';

  @override
  String get recVisitEmptyHint => 'Open a record and tap “Add to a visit…”.';

  @override
  String get recVisitGone => 'This visit is no longer here.';

  @override
  String get recVisitRemove => 'Take out of visit';

  @override
  String get recEditVisit => 'Edit visit';

  @override
  String get recChooseDate => 'Choose date';

  @override
  String recSameVisit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Same visit: $count records',
      one: 'Same visit: 1 record',
    );
    return '$_temp0';
  }

  @override
  String get recAddToVisit => 'Add to a visit…';

  @override
  String get recAddToVisitTitle => 'Add to which visit?';

  @override
  String get recNewVisit => 'New visit';

  @override
  String get recAddedToVisit => 'Added to the visit';

  @override
  String get recNoVisitsYet => 'No visits yet. Start a new one.';

  @override
  String get recCrossPatient =>
      'This record belongs to someone else. It can only be added to their own visits.';

  @override
  String get recNeedsPerson => 'Assign this record to a family member first.';

  @override
  String get recVisitFailed => 'Could not change the visit. Please try again.';

  @override
  String get recPickHospital => 'Choose hospital';

  @override
  String get recSearchHospitals => 'Search hospitals and clinics';

  @override
  String get recAddNewHospital => 'Add new';

  @override
  String get recNewHospitalTitle => 'New hospital or clinic';

  @override
  String get recHospitalName => 'Hospital or clinic name';

  @override
  String get recHospitalLocation => 'Location (optional)';

  @override
  String recLooksLike(String name) {
    return 'This looks like $name — use it?';
  }

  @override
  String get recUseIt => 'Use it';

  @override
  String recPrintedOnDocument(String text) {
    return 'Printed on the document: $text';
  }

  @override
  String recUseNameOnRecord(String name) {
    return 'Also write “$name” as the hospital name on this record';
  }

  @override
  String recFiledUnder(String name) {
    return 'Filed under: $name';
  }

  @override
  String get recNoHospitalsYet => 'No hospitals saved yet.';

  @override
  String get recNoHospitalMatch => 'No saved hospital matches.';

  @override
  String get recHospitalsTitle => 'Hospitals & clinics';

  @override
  String get recByHospitalTitle => 'All records by hospital';

  @override
  String get recByHospitalHint =>
      'Every category, grouped by hospital or clinic';

  @override
  String get recHospitalsSubtitle => 'Edit names, merge duplicates';

  @override
  String get recHospitalsHint =>
      'Records are sorted under these names. The names printed on records never change.';

  @override
  String get recHospitalsEmpty => 'No hospitals yet';

  @override
  String get recHospitalsEmptyHint =>
      'Hospitals are added from your records and Visit Schedule.';

  @override
  String get recEditHospital => 'Edit hospital';

  @override
  String get recMergeDuplicates => 'Merge duplicates';

  @override
  String get recMergeSelectHint =>
      'Select the hospitals that are the same place.';

  @override
  String get recMergeChooseTarget => 'Keep which name?';

  @override
  String get recMergeTargetHint =>
      'The others are merged into it. Their records move with them.';

  @override
  String get recMerge => 'Merge';

  @override
  String get recMerged => 'Hospitals merged';

  @override
  String recNameConflictTitle(String name) {
    return '$name already exists';
  }

  @override
  String get recNameConflictBody =>
      'Merge the two so their records are together?';

  @override
  String recDeleteHospitalTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get recDeleteHospitalBody =>
      'Its records are kept. They will show under “Hospital not known” until you choose another hospital.';

  @override
  String get recHospitalDeleted => 'Hospital deleted. Records kept.';

  @override
  String get recHospitalSaved => 'Hospital saved';

  @override
  String get recHospitalFailed =>
      'Could not change the hospital. Please try again.';

  @override
  String get recNameRequired => 'Write a name';

  @override
  String get recFilterCategory => 'Category';

  @override
  String get recFilterHospital => 'Hospital or clinic';

  @override
  String get recAnyHospital => 'Any hospital';

  @override
  String get recKindConsultation => 'Consultation date';

  @override
  String get recKindPrescription => 'Prescription date';

  @override
  String get recKindStudy => 'Study date';

  @override
  String get recKindDischarge => 'Discharge date';

  @override
  String recNameOnDocument(String name) {
    return 'Name on document: $name';
  }

  @override
  String get rvReasonFutureDate =>
      'This date is after today. Check the document date.';

  @override
  String get rvReasonTwoDigitFutureYear =>
      'The year is written with two digits and reads as a future year. Check the date.';

  @override
  String get rvReasonEarlyDate => 'This date is before 1950. Check the year.';

  @override
  String get rvReasonFollowUpBefore =>
      'The follow-up date is before the document date. Check both dates.';

  @override
  String get rvReasonFollowUpSameDay =>
      'The follow-up date is the same day as the document date. Check both dates.';

  @override
  String get rvReasonFollowUpFar =>
      'The follow-up date is more than 2 years after the document date. Check both dates.';

  @override
  String get rvReasonReportBefore =>
      'The report date is before the document (collection) date. Check both dates.';

  @override
  String get rvReasonReportLate =>
      'The report date is more than 90 days after the document (collection) date. Check both dates.';

  @override
  String get rvReasonNotANumber =>
      'A number was expected for this test. Check the result against the original.';

  @override
  String get rvReasonUnknownUnit =>
      'This unit is not written in the document. Check it against the original.';

  @override
  String get rvReasonOddRange =>
      'The reference range looks unusual. Check it against the original.';

  @override
  String rvReasonSeveralDates(String dates) {
    return 'Several different dates are written in this document ($dates). Check which one is the document date.';
  }

  @override
  String rvAndMore(String shown, int count) {
    return '$shown and $count more';
  }

  @override
  String rvAlsoOnPage(int page) {
    return 'Also written on page $page.';
  }

  @override
  String rvAlsoOnPageDifferentDose(int page) {
    return 'Also written on page $page with a different dose. Check which one is right.';
  }

  @override
  String rvSeveralDocuments(String headings) {
    return 'This file seems to contain more than one document ($headings)';
  }

  @override
  String get rvReasonUnknownType => 'Could not determine the document type';

  @override
  String get rvAiEmpty =>
      'The AI returned nothing usable, so built-in rules were used.';

  @override
  String get rvAiTimeout =>
      'The AI took too long, so built-in rules were used.';

  @override
  String get rvAiSkipped =>
      'You chose not to wait for the AI, so built-in rules were used.';

  @override
  String get rvAiFailed =>
      'The AI could not read this document, so built-in rules were used.';

  @override
  String get rvExtractionFailed =>
      'Automatic extraction failed. Please enter the details.';

  @override
  String get rvReasonConflict =>
      'The built-in rules and the AI read this differently. Check it against the original.';

  @override
  String get rvReasonNotInText =>
      'Not found word for word in the document. Check it against the original.';

  @override
  String get rvReasonMaybeFollowUpDate =>
      'This may be the follow-up date. Check the document date.';

  @override
  String get rvReasonMaybePharmacy =>
      'This may be a pharmacy or lab, not the hospital. Please check.';

  @override
  String rvReasonAiAlternative(String other) {
    return 'The built-in rules and the AI read this differently. The AI read \"$other\". Check it against the original.';
  }

  @override
  String get rvReasonDaySwap =>
      'Day and month could be swapped. Check the date.';

  @override
  String get rvReasonOcrSplitDate => 'OCR split the date; check it';

  @override
  String rvReasonDatesDifferAi(String date) {
    return 'The built-in rules and the AI found different dates. The AI read $date. Check the date.';
  }

  @override
  String get rvReasonDatesDiffer =>
      'The built-in rules and the AI found different dates. Check the date.';

  @override
  String get rvReasonCheckType => 'Please check the document type.';

  @override
  String get rvReasonTypesDiffer =>
      'The built-in rules and the AI suggest different types. Please choose.';

  @override
  String get rvReasonTypeSuggested =>
      'Suggested from the content. Please confirm the type.';

  @override
  String get rvReasonTypeUnclear =>
      'The document type is unclear. Please choose it.';

  @override
  String get rvReasonOcrUnclear =>
      'The scan is unclear here. Check it against the original.';

  @override
  String rvReasonListConflict(String notes) {
    return 'The built-in rules and the AI read this differently ($notes). Check it against the original.';
  }

  @override
  String rvNoteAiRead(String field, String value) {
    return '$field: the AI read \"$value\"';
  }

  @override
  String rvNoteDiffers(String field) {
    return '$field differs';
  }

  @override
  String get rvFieldResult => 'result';

  @override
  String get rvFieldUnit => 'unit';

  @override
  String get rvFieldRange => 'range';

  @override
  String get rvFieldMethod => 'method';

  @override
  String get rvFieldStrength => 'strength';

  @override
  String get rvFieldFrequency => 'frequency';

  @override
  String get rvFieldDuration => 'duration';

  @override
  String get rvFieldInstructions => 'instructions';

  @override
  String get rvReasonUnverified =>
      'Read from the photo by cloud AI. Check it against the original.';

  @override
  String get rvReasonAiUnsure =>
      'The AI was not sure how to read this. Check it against the original.';

  @override
  String get rvReasonGarbled =>
      'Some characters were unclear. Check this against the original.';

  @override
  String get rvReasonLowConfidence =>
      'The text recognition was not confident here.';

  @override
  String get rvReasonPoorScan =>
      'The scan is hard to read. Check this against the original.';

  @override
  String get rvReasonOcrDigits =>
      'The scan is unclear here (letters and digits look alike). Check it against the original.';

  @override
  String rvReasonOcrSuggested(String suggested) {
    return 'The scan is unclear here (the AI read it as \"$suggested\"). Check it against the original.';
  }

  @override
  String get rvReasonCheckDate => 'Check this date against the original.';

  @override
  String get rvReasonCheckTime => 'Check this time against the original.';

  @override
  String get rvReasonNoMeridiemCheckTime =>
      'AM or PM is not written. Check this time against the original.';

  @override
  String get rvReasonNoMeridiem => 'AM or PM is not written. Check the time.';

  @override
  String get rvReasonUnlabelledDate =>
      'This date is not labelled. Check it is the document date.';

  @override
  String get rvReasonSeveralDoctors =>
      'Several doctors are named in this document. Check which one this is.';

  @override
  String get rvReasonImpression =>
      'Taken from the impression, not a labelled diagnosis. Check it.';

  @override
  String get rvReasonSeveralHospitals =>
      'Several hospitals are named in this document. Check which one this is.';

  @override
  String get rvReasonGapInNumber =>
      'The number has a gap in it. Check the value against the original.';

  @override
  String get rvReasonColumns =>
      'Rebuilt from separate columns of names and values. Check each value belongs to its test.';

  @override
  String get rvReasonMisreadInstruction =>
      'The instruction looks misread in the scan. Check it against the original.';

  @override
  String get rvReasonLookalike =>
      'Letters and digits look mixed up (e.g. O for 0, l for 1). Check this against the original.';

  @override
  String get rvStageImporting => 'Importing…';

  @override
  String get rvStageExtractingText => 'Extracting text…';

  @override
  String get rvStageAnalyzing => 'Analyzing document…';

  @override
  String get rvStagePreparing => 'Preparing record…';

  @override
  String get rvStageReady => 'Ready for review';

  @override
  String get rvReadingImageText => 'Reading text from image…';

  @override
  String get rvCloudNoContent =>
      'This document has no text or photo that can be sent';

  @override
  String get rvCloudPhotoNotOpened => 'The photo could not be opened';

  @override
  String get rvCloudPdfNotPrepared =>
      'The pages of this PDF could not be prepared';

  @override
  String get rvCloudNoText => 'There is no text to send';

  @override
  String get rvCloudImageKind =>
      'This kind of image cannot be sent to cloud AI';

  @override
  String get rvCloudPhotoEmpty => 'The photo is empty';

  @override
  String get rvCloudPhotoTooLarge =>
      'This photo is too large to send (over 8 MB). Try a smaller photo';

  @override
  String get rvCloudNoPages => 'There are no pages to send';

  @override
  String get rvCloudTooManyPages => 'Too many pages to send at once';

  @override
  String get rvCloudPagesTooLarge =>
      'These pages are too large to send (over 8 MB together)';

  @override
  String get rvCloudUnreachable =>
      'Could not reach the cloud AI service. Check your internet connection';

  @override
  String get rvCloudUnexpectedReply =>
      'The cloud AI service sent an unexpected reply';

  @override
  String get rvCloudNotAccepted =>
      'The cloud AI service did not accept this app';

  @override
  String get rvCloudCannotUse =>
      'The cloud AI service could not use this document';

  @override
  String get rvCloudDocTooLarge => 'This document is too large for cloud AI';

  @override
  String get rvCloudBusy =>
      'Cloud AI is busy. Please try again in a few minutes';

  @override
  String get rvCloudProblem =>
      'The cloud AI service had a problem reading this document';

  @override
  String get cloudConsentTitlePhoto => 'Send this photo to cloud AI?';

  @override
  String get cloudConsentTitleText => 'Send this document\'s text to cloud AI?';

  @override
  String get cloudConsentWhatPhoto =>
      'What is sent: the photo of this document itself, because its text could not be read well on this phone.';

  @override
  String cloudConsentWhatText(String count) {
    return 'What is sent: only the text extracted from this document (about $count characters). The original file is not sent.';
  }

  @override
  String get cloudConsentWho =>
      'Who receives it: this app\'s cloud AI service, which passes it to an AI provider chosen by the app owner to read it. The app does not store it.';

  @override
  String get cloudConsentCheckPhoto =>
      'The AI only suggests details, and each one must be checked against the original. You review and confirm everything before it is saved.';

  @override
  String get cloudConsentCheckText =>
      'The AI only suggests details, and only details written in the text are kept. You review and confirm everything before it is saved.';

  @override
  String get cloudConsentOnlyThis =>
      'This choice applies to this document only. You will be asked again for any other document.';

  @override
  String get cloudConsentCancelHint =>
      'If you don\'t want this document to leave your phone, tap Cancel.';

  @override
  String get cloudConsentSendPhotoTooltip =>
      'Send this document\'s photo to the app\'s cloud AI service';

  @override
  String get cloudConsentSendTextTooltip =>
      'Send this document\'s extracted text to the app\'s cloud AI service';

  @override
  String get cloudConsentSendPhoto => 'Send photo';

  @override
  String get cloudConsentSendText => 'Send text';

  @override
  String get handwritingWhatPhoto =>
      'What is sent: the photo of this document itself, so the handwriting can be read. Nothing else from your records.';

  @override
  String handwritingWhatPages(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'What is sent: pictures of the $n pages of this document, so the handwriting can be read. Nothing else from your records.',
      one: 'What is sent: a picture of the page of this document, so the handwriting can be read. Nothing else from your records.',
    );
    return '$_temp0';
  }

  @override
  String handwritingOnlyFirstPages(int n, int total) {
    return 'Only the first $n of $total pages are sent; check the rest yourself.';
  }

  @override
  String get handwritingWhoUnknown =>
      'Who receives it: your app\'s server, which passes it to an AI provider chosen by the app owner to read it. The server does not store it.';

  @override
  String handwritingWhoProvider(String provider) {
    return 'Who receives it: your app\'s server, which passes it to the AI provider it is set up with ($provider) to read it. The server does not store it.';
  }

  @override
  String handwritingSendPages(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Send $n pages',
      one: 'Send page',
    );
    return '$_temp0';
  }

  @override
  String get handwritingTitlePages => 'Send these pages to cloud AI?';

  @override
  String get handwritingCheckEach =>
      'The AI only suggests what it reads. Each value stays marked \"Check this\" until you compare it with the original and confirm it. Nothing is saved until you do.';

  @override
  String get handwritingAlwaysAsk => 'Always ask';

  @override
  String get handwritingAlwaysAskHint =>
      'Show this before sending each document (recommended)';

  @override
  String get handwritingDontAsk => 'Don\'t ask again on this phone';

  @override
  String handwritingDontAskHint(String button) {
    return 'Send when you tap \"$button\"';
  }

  @override
  String get rvReadHandwriting => 'Read handwriting with cloud AI';

  @override
  String get rvSeveralDocumentsHint =>
      'This PDF may contain several documents. You can save it as one record, or add the pages separately later.';

  @override
  String get rvDuplicateTitle => 'This document may already be saved';

  @override
  String rvDuplicateBody(String title) {
    return 'This file is identical to \"$title\", which is already in your records.';
  }

  @override
  String rvDuplicateBodyDated(String title, String date) {
    return 'This file is identical to \"$title\" ($date), which is already in your records.';
  }

  @override
  String get rvOpenSavedRecord => 'Open saved record';

  @override
  String get rvAddAnyway => 'Add anyway';

  @override
  String get rvRequiredEmpty =>
      'Some required values are empty. Please complete the highlighted fields.';

  @override
  String rvPendingBeforeSave(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Please confirm or correct the $count highlighted items before saving.',
      one: 'Please confirm or correct the highlighted item before saving.',
    );
    return '$_temp0';
  }

  @override
  String get rvNotSavedTryAgain =>
      'The record was not saved. Please try again.';

  @override
  String get rvSaveWithoutDetailsTitle => 'Save without details?';

  @override
  String get rvSaveWithoutDetailsBody =>
      'Only the file, its type, its title and the family member are saved. None of the suggested details are kept. You can add details later with Edit.';

  @override
  String get rvSaveFileOnly => 'Save file only';

  @override
  String get rvFileNotSaved => 'The file could not be saved. Please try again.';

  @override
  String get rvDiscardTitle => 'Discard this record?';

  @override
  String get rvDiscardEditBody => 'Your changes will not be saved.';

  @override
  String get rvDiscardNewBody =>
      'The details read from this document and any changes you made will not be saved.';

  @override
  String get rvKeepEditing => 'Keep editing';

  @override
  String get rvDiscard => 'Discard';

  @override
  String rvCloudUpdatedPartial(int sent, int total) {
    return 'Updated from the first $sent of $total pages. Check the other pages yourself, and verify everything before saving.';
  }

  @override
  String get rvCloudUpdated =>
      'Updated with cloud AI suggestions. Please verify them before saving.';

  @override
  String get rvCloudFailedTitle => 'Cloud AI could not read this document.';

  @override
  String rvCloudFailedReason(String reason) {
    return '$reason. Your current suggestions are unchanged.';
  }

  @override
  String get rvSuggestionsUnchanged =>
      'Your current suggestions are unchanged.';

  @override
  String get rvEditTitle => 'Edit Medical Record';

  @override
  String get rvReviewTitle => 'Review Medical Record';

  @override
  String get rvSaveChanges => 'Save changes';

  @override
  String get rvSaveRecord => 'Save Record';

  @override
  String get rvSaving => 'Saving…';

  @override
  String get rvEditingInfo =>
      'Editing a saved record. Changes are saved only when you tap Save changes.';

  @override
  String get rvSectionDocument => 'Document';

  @override
  String get rvOtherNeedsReview => 'Other / Needs review';

  @override
  String get rvCheckType => 'Check the document type';

  @override
  String rvKeepAs(String type) {
    return 'Keep as $type';
  }

  @override
  String get rvTitleLabel => 'Title';

  @override
  String get rvEnterTitle => 'Enter a title';

  @override
  String get rvDateCollection => 'Date / Collection date';

  @override
  String get rvDocumentDate => 'Document date';

  @override
  String get rvPatientName => 'Patient name';

  @override
  String get rvSectionDoctor => 'Doctor & hospital';

  @override
  String rvDoctorSlashRole(String role) {
    return 'Doctor / $role';
  }

  @override
  String get rvAddDoctor => 'Add doctor';

  @override
  String rvSourceLabel(String label) {
    return 'Source label: $label';
  }

  @override
  String get rvRoleNotSpecified => 'Role not specified in the document';

  @override
  String get rvHospitalClinic => 'Hospital / Clinic';

  @override
  String get rvAddHospital => 'Add hospital';

  @override
  String get rvSectionNotes => 'Notes & next visit';

  @override
  String get rvDiagnosisLabel => 'Diagnosis (only if written in the document)';

  @override
  String get rvNextVisitLabel => 'Next doctor visit (follow-up date)';

  @override
  String get rvNextVisitHelp => 'Next doctor visit';

  @override
  String get rvVisitTime => 'Visit time';

  @override
  String get rvFollowUpInstructions => 'Follow-up instructions';

  @override
  String get rvPdfDocument => 'PDF document';

  @override
  String get rvPhoto => 'Photo';

  @override
  String get rvCompareBelow => 'Compare the details below with the original.';

  @override
  String get rvViewOriginal => 'View original';

  @override
  String get rvSaveFileOnlyLater => 'Save file only, add details later';

  @override
  String rvPersonSemantics(String name) {
    return 'Family member: $name. Change';
  }

  @override
  String get rvFamilyMember => 'Family member';

  @override
  String rvDidYouMean(String name) {
    return 'Did you mean $name?';
  }

  @override
  String rvUseNameTooltip(String name) {
    return 'Use the name \"$name\". You still need to confirm it.';
  }

  @override
  String rvShowWhere(String label) {
    return 'Show where \"$label\" is in the document';
  }

  @override
  String rvClearField(String label) {
    return 'Clear $label';
  }

  @override
  String get rvVisitTimeHelp => 'Time of the doctor visit';

  @override
  String get rvNoTestsFound =>
      'No test results were found. Add them if needed.';

  @override
  String rvTestRepeated(int n, int m) {
    return 'Test $n · repeated (same as Test $m)';
  }

  @override
  String rvTestN(int n) {
    return 'Test $n';
  }

  @override
  String get rvTestName => 'Test name';

  @override
  String get rvAddTestResult => 'Add test result';

  @override
  String get rvMedicines => 'Medicines';

  @override
  String get rvNoMedicinesFound =>
      'No medicines were found. Add them if needed.';

  @override
  String rvMedicineN(int n) {
    return 'Medicine $n';
  }

  @override
  String get rvMedicineName => 'Medicine name';

  @override
  String get rvDosage => 'Dosage';

  @override
  String get rvDuration => 'Duration';

  @override
  String get rvFrequency => 'Frequency';

  @override
  String get rvInstructions => 'Instructions';

  @override
  String get rvAddMedicine => 'Add medicine';

  @override
  String get rvImagingReport => 'Imaging report';

  @override
  String rvItemN(int n) {
    return 'Item $n';
  }

  @override
  String get rvDescription => 'Description';

  @override
  String get rvAmount => 'Amount';

  @override
  String get rvAddItem => 'Add item';

  @override
  String get rvTotalAmount => 'Total amount';

  @override
  String get rvRequired => 'Required';

  @override
  String get rvChipFound => 'Found in document';

  @override
  String get rvChipConfirmed => 'Confirmed by you';

  @override
  String get rvChipMissing => 'Not found in document';

  @override
  String get rvChipCheck => 'Check this';

  @override
  String get rvConfirm => 'Confirm';

  @override
  String get rvThisSection => 'this section';

  @override
  String rvRemoveItem(String title) {
    return 'Remove $title';
  }

  @override
  String rvItemsToCheck(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items to check',
      one: '1 item to check',
    );
    return '$_temp0';
  }

  @override
  String get rvGoToNext => 'Go to the next item to check';

  @override
  String get rvCloudOfferHandwriting =>
      'This looks handwritten or scanned, and this phone cannot read handwriting. Read it with cloud AI?';

  @override
  String get rvCloudOfferMissing =>
      'Some details are missing or unclear. Read with cloud AI?';

  @override
  String get rvCloudAsksFirst =>
      'Nothing is sent unless you agree on the next screen.';

  @override
  String get rvCloudSendsDirectly =>
      'Tapping the button sends the page pictures (you chose not to be asked each time; change this in Settings).';

  @override
  String get rvReadingWithCloud => 'Reading with cloud AI…';

  @override
  String get rvReadWithCloud => 'Read with cloud AI';

  @override
  String rvWhereFrom(String label) {
    return 'Where \"$label\" comes from';
  }

  @override
  String get rvNotInDocumentText =>
      'This exact text is not in the document text. It may have been typed in, read across several lines, or read differently by the scan. Compare it with the original.';

  @override
  String rvLineOfText(int n) {
    return 'Line $n of the document text';
  }

  @override
  String get rvProblemUnreadable =>
      'This file could not be read as a PDF; it may be damaged or password-protected. You can still save it and enter the details yourself.';

  @override
  String get rvProblemEmpty => 'This PDF has no pages.';

  @override
  String get rvProblemNoText =>
      'No readable text was found. Please enter the details manually.';

  @override
  String get rvProblemOcrFailed =>
      'Text recognition failed or is not available on this device. Please enter the details manually.';

  @override
  String get rvEnterManually => 'Please enter the details manually.';

  @override
  String rvSourceCloudPhoto(String model) {
    return 'Details read by cloud AI$model from the photo you chose to send. Each one must be checked against the original.';
  }

  @override
  String get rvSourceOcr => 'Read with on-device text recognition (OCR).';

  @override
  String get rvSourcePdf => 'Read from the PDF text.';

  @override
  String get rvSourceOnDeviceAi =>
      'Details suggested by on-device AI; nothing left this phone.';

  @override
  String rvSourceCloudText(String model) {
    return 'Details read by cloud AI$model from the text you chose to send, and checked against it.';
  }

  @override
  String get rvSourceRules => 'Details suggested by built-in rules.';

  @override
  String get rvSourceHybrid =>
      'Details suggested by built-in rules and on-device AI, checked against the document; nothing left this phone.';

  @override
  String rvRejectedAiValues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count AI suggestions were discarded because they are not written in the document.',
      one: '1 AI suggestion was discarded because it is not written in the document.',
    );
    return '$_temp0';
  }

  @override
  String get rvTruncated =>
      'The document was long, so only its beginning was read by the AI.';

  @override
  String get rvPoorQuality =>
      'The scan is hard to read, so values need careful checking.';

  @override
  String rvPagesRead(int read, int total) {
    return 'Only the first $read of $total pages were read.';
  }

  @override
  String get rvNoDetails =>
      'No details could be recognised; please enter them manually.';

  @override
  String get rvExtractFailedHeadline =>
      'Could not automatically extract information.';

  @override
  String get rvVerifyHeadline =>
      'Please verify the extracted information before saving.';

  @override
  String get rvDetails => 'Details';

  @override
  String get rvHideDetails => 'Hide reading details';

  @override
  String get rvShowDetails => 'Show reading details';

  @override
  String get rvHintImporting => 'Making a private copy on this phone.';

  @override
  String get rvHintExtracting => 'Finding the words on each page.';

  @override
  String get rvHintAnalyzing =>
      'Looking for dates, doctors, results and medicines.';

  @override
  String get rvHintPreparing => 'Filling in the form for you to check.';

  @override
  String get rvHintReady => 'Ready for you to check.';

  @override
  String get rvReadingDocument => 'Reading your document';

  @override
  String get rvNothingSavedUntil =>
      'Nothing is saved until you check the details and tap Save.';

  @override
  String get rvPreviewPdf => 'Preview of the first page of the selected PDF';

  @override
  String get rvPreviewImage => 'Preview of the selected image';

  @override
  String get rvPreviewUnavailable => 'Preview not available';

  @override
  String get rvOriginalDocument => 'Original document';

  @override
  String get rvReferenceInfo => 'Reference information on this report';

  @override
  String get rvReferenceInfoHint =>
      'Printed by the lab for comparison. Not saved as your results.';

  @override
  String get rvKeepAsReference => 'Keep as reference';

  @override
  String get rvTheseAreMyResults => 'These are my results';

  @override
  String get rvMoveToReference => 'Move to reference information';

  @override
  String get rvReasonMaybeReferenceTable =>
      'This may be from a table the lab printed for comparison, not your result. Check it against the original.';

  @override
  String get rvReasonRangeBelowResult =>
      'This range was printed on the line below the result. Check it against the original.';

  @override
  String get rvReasonCheckReferenceInfo =>
      'This looks like information the lab printed for comparison. Check that these are not your results.';

  @override
  String get rvReasonReferenceTableUnclear =>
      'Some lines of this table could not be read clearly. Check it against the original.';

  @override
  String rvDateKindAsPrinted(String kind) {
    return '$kind (as printed)';
  }

  @override
  String get rvDateKindLabel => 'Kind of date';

  @override
  String get rvDateKindHint =>
      'Optional. Choose what this date is, if you know.';

  @override
  String rvReasonConflictingDates(String dates) {
    return 'Different dates are printed for this ($dates). Check which one is right.';
  }

  @override
  String get rvReasonAbbreviationAmbiguous =>
      'This abbreviation can mean different things. Check it against the original.';

  @override
  String get rvReasonAbbreviationUnknown =>
      'Unknown abbreviation, kept as written. Check it against the original.';

  @override
  String get dsClinicalSummary => 'Clinical summary';

  @override
  String get dsAdmissionDate => 'Admission date';

  @override
  String get dsDischargeDate => 'Discharge date';

  @override
  String get dsWard => 'Ward';

  @override
  String get dsBriefHistory => 'Brief history';

  @override
  String get dsPresentingComplaints => 'Presenting complaints';

  @override
  String get dsPastHistory => 'Past medical history';

  @override
  String get dsHospitalCourse => 'Course in hospital';

  @override
  String get dsExamination => 'On examination';

  @override
  String get dsVitals => 'Vital signs';

  @override
  String get dsDischargeCondition => 'Condition at discharge';

  @override
  String get dsDiagnoses => 'Diagnoses';

  @override
  String dsDiagnosisN(int n) {
    return 'Diagnosis $n';
  }

  @override
  String get dsProcedures => 'Procedures';

  @override
  String dsProcedureN(int n) {
    return 'Procedure $n';
  }

  @override
  String get dsEcgEcho => 'ECG and ECHO';

  @override
  String dsEcgN(int n) {
    return 'ECG $n';
  }

  @override
  String dsEchoN(int n) {
    return 'ECHO $n';
  }

  @override
  String get dsInvestigations => 'Other investigations';

  @override
  String dsInvestigationN(int n) {
    return 'Investigation $n';
  }

  @override
  String get dsFollowUpInstructions => 'Follow-up instructions';

  @override
  String dsInstructionN(int n) {
    return 'Instruction $n';
  }

  @override
  String get dsMedicinesAtDischarge => 'Medicines at discharge';

  @override
  String get dsAsWritten => 'As written';

  @override
  String get dsFindings => 'Findings';

  @override
  String get dsItemDate => 'Date';

  @override
  String get dsStageAdmission => 'On admission';

  @override
  String get dsStageProvisional => 'Provisional';

  @override
  String get dsStageFinal => 'Final';

  @override
  String get dsStageLabel => 'Diagnosis kind';

  @override
  String get dsAddDiagnosis => 'Add diagnosis';

  @override
  String get dsAddProcedure => 'Add procedure';

  @override
  String get dsAddEcg => 'Add ECG';

  @override
  String get dsAddEcho => 'Add ECHO';

  @override
  String get dsAddInvestigation => 'Add investigation';

  @override
  String get dsAddInstruction => 'Add instruction';

  @override
  String get dsAddVitals => 'Add vital signs';

  @override
  String get dsNoneFound =>
      'None found in the document. Add one if it is written.';

  @override
  String get dsRoute => 'Route';

  @override
  String get rvReasonOtherDetailUnrecognised =>
      'Read from a label the app does not know. Check it, or remove it.';

  @override
  String get odOtherDetails => 'Other details found';

  @override
  String get odOtherDetailsHelp =>
      'Labelled details from the document that have no field of their own. Edit or remove any you do not want to keep.';

  @override
  String get odLabel => 'Label';

  @override
  String get odValue => 'Value';

  @override
  String get odAdd => 'Add detail';

  @override
  String get odRemove => 'Remove detail';

  @override
  String get rvChooseWhoFor => 'Choose who this record is for to save it.';

  @override
  String get rvShowMe => 'Show me';

  @override
  String get rvSaveStorageFailed =>
      'The file could not be stored on this phone. Check free space and try again.';

  @override
  String get rfCheckReason =>
      'Cloud AI could not confirm this value. Please check it against the original.';

  @override
  String rfSuggestionReason(String value) {
    return 'Cloud AI suggests a different value: $value. The value read on this phone is kept until you choose.';
  }

  @override
  String get rfFoundReason =>
      'Not read on this phone. Cloud AI found this in the document. Keep it only if it matches the original.';

  @override
  String get rfFoundTitle => 'Found by cloud AI';

  @override
  String get rfAccept => 'Accept';

  @override
  String get rfDismiss => 'Dismiss';

  @override
  String get rfNothingToCheck =>
      'Every value was read clearly on this phone. Nothing was sent to cloud AI.';

  @override
  String rfSummary(int sent, int confirmed, int suggested, int found) {
    return 'Cloud AI checked $sent values: $confirmed confirmed, $suggested suggestions to review, $found missing values found.';
  }

  @override
  String get rfAddedReason =>
      'Added by cloud AI from its own reading of the document; not read on this phone. Keep it only if it matches the original.';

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
      'Some pages are sent to this app’s cloud service to be checked by Google Gemini (page photo and the text read from it; identifier lines blacked out where found), as you agreed at setup. You can also tap “Read with cloud AI” for a document. The app’s cloud service does not store them.';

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
      'Reading a whole document this way happens only when you tap “Read with cloud AI” (or “Read handwriting with cloud AI”) on it. Separately, the cloud check you agreed to at setup sends some pages automatically to be checked by Google Gemini.';

  @override
  String get cloudAiSent =>
      'What is sent: only the text read from the document on this phone, or, when that text is unusable or the document looks handwritten or scanned, the photo or pictures of its pages (up to 6). It goes to this app’s cloud AI service, which passes it to an AI provider chosen by the app owner. The app does not store it.';

  @override
  String get cloudAiAskTitle => 'Ask before sending handwriting';

  @override
  String get cloudAiAskSubtitle =>
      'Show what will be sent and to whom before page pictures leave this phone (recommended).';

  @override
  String get devModeOn => 'Developer options on';

  @override
  String get devModeOff => 'Developer options off';

  @override
  String get devShowReadText => 'Show read text';

  @override
  String get devReadTextTitle => 'Read text';

  @override
  String get devReadTextWarning =>
      'Developer view — contains medical text. It stays on this phone; nothing is sent.';

  @override
  String get devReadTextStoredNote =>
      'Text saved with the record (hospital ID numbers removed).';

  @override
  String get devReadTextMethodPdf => 'Method: PDF text';

  @override
  String get devReadTextMethodOcr => 'Method: OCR';

  @override
  String devReadTextQuality(int percent) {
    return 'Text quality: $percent%';
  }

  @override
  String devReadTextPages(int read, int total) {
    return 'Pages: $read of $total';
  }

  @override
  String devReadTextLines(int count) {
    return 'Lines: $count';
  }

  @override
  String devReadTextLowConfidence(int count) {
    return 'Highlighted: OCR was unsure ($count lines)';
  }

  @override
  String devReadTextPage(int page) {
    return 'Page $page';
  }

  @override
  String get devReadTextEmpty => 'No text was read from this document.';

  @override
  String get devCopyAll => 'Copy all';

  @override
  String get devTextCopied => 'Text copied to the clipboard';

  @override
  String get todayTitle => 'Today';

  @override
  String todayTitleFor(String name) {
    return 'Today — $name';
  }

  @override
  String get todayLoadError => 'Unable to load today’s plan.';

  @override
  String get todayMedicinesToday => 'Today’s Medicine Reminders';

  @override
  String get todayNoMedicineReminders =>
      'No medicine reminders scheduled for today.';

  @override
  String get todayManageReminders => 'Manage reminders';

  @override
  String get todaySetMedicineReminders => 'Set medicine reminders';

  @override
  String get todayThisWeek => 'This week';

  @override
  String get todayNextAppointment => 'Next Appointment';

  @override
  String get todayViewAll => 'View all';

  @override
  String get todayViewAllAppointmentsSemantics => 'View the Visit Schedule';

  @override
  String get todayDueSoon => 'Due soon';

  @override
  String todayRepeatTestWasDue(String date) {
    return 'Repeat test · was due on $date';
  }

  @override
  String todayRepeatTestDueOn(String date) {
    return 'Repeat test · due on $date';
  }

  @override
  String todayRepeatTestDueRelative(String when, String date) {
    return 'Repeat test · due $when ($date)';
  }

  @override
  String todayOpenMissedSemantics(String line) {
    return '$line. Open missed doses';
  }

  @override
  String todayOpenMissedSemanticsFor(String name, String line) {
    return '$name: $line. Open missed doses';
  }

  @override
  String get todaySaveError => 'Unable to save. Please try again.';

  @override
  String get todayUndoError => 'Unable to undo. Please try again.';

  @override
  String todayMarkTaken(String name, String time) {
    return 'Mark $name at $time as taken';
  }

  @override
  String todayUndoDose(String name, String time) {
    return 'Undo $name at $time';
  }

  @override
  String get todayUndoButton => 'Undo';

  @override
  String get todayTimeNotSet => 'Time not set';

  @override
  String get todayView => 'View';

  @override
  String get todayNoUpcomingAppointments => 'No upcoming appointments';

  @override
  String get todayAddAppointmentAction => 'Schedule a visit';

  @override
  String get todayAddReport => 'Add a report';

  @override
  String get todayAddReportText =>
      'Take a photo of a prescription or lab report, or pick a PDF.';

  @override
  String get todaySetRemindersText =>
      'Get a reminder at each time, and mark doses taken here.';

  @override
  String get todayAddAppointment => 'Schedule a visit';

  @override
  String get todayAddAppointmentText =>
      'Keep the next doctor visit in one place.';

  @override
  String get todayWelcome => 'Welcome! Let’s get started';

  @override
  String get todayThreeSteps =>
      'Three simple steps. You can do them in any order.';

  @override
  String todayStep(int step, String title) {
    return 'Step $step: $title';
  }

  @override
  String get todayRemindersToday => 'Reminders today';

  @override
  String get todayReminderAnyTime => 'Any time';

  @override
  String get todayReminderOverdue => 'Overdue';

  @override
  String todayReminderOnDay(String date, String time) {
    return '$date · $time';
  }

  @override
  String get todayViewAllRemindersSemantics => 'View all reminders';

  @override
  String get todayFamilyHint => 'Choose whose records to look through.';

  @override
  String get todayAddMember => 'Add member';

  @override
  String get todayDosePending => 'Pending';

  @override
  String get todayViewDetails => 'View Details';

  @override
  String get todayViewAllMedicinesSemantics => 'View all medicine reminders';

  @override
  String get todayMarkTakenButton => 'Mark as taken';

  @override
  String get trShowInTamil => 'Show in Tamil';

  @override
  String get trHideTranslation => 'Hide translation';

  @override
  String get trMachineLabel => 'Machine translation — may be inaccurate';

  @override
  String get trUnsafe => 'This text could not be translated safely';

  @override
  String get trFailed => 'Could not translate. Try again later.';

  @override
  String get trTranslating => 'Translating on this phone…';

  @override
  String get trDownloading => 'Downloading the Tamil model (about 30 MB)…';

  @override
  String get trDownloadFailed =>
      'Could not download the Tamil model. Check the internet connection and try again.';

  @override
  String get trKeptAsWritten =>
      'Medicine names, numbers, doses, dates and test names are kept as written.';

  @override
  String get trConsentTitle => 'Download the Tamil translation model?';

  @override
  String get trConsentSize =>
      'To translate, the phone needs a Tamil language model from Google ML Kit. It is downloaded once (about 30 MB). Wi-Fi is recommended.';

  @override
  String get trConsentOnPhone =>
      'After that, translation happens on this phone. The text of your records is not sent anywhere.';

  @override
  String get trConsentAccuracy =>
      'Machine translation can be wrong. The original text always stays on screen; check with your doctor.';

  @override
  String get trConsentDelete =>
      'You can delete the model in Settings → Language.';

  @override
  String get trConsentDownload => 'Download';

  @override
  String get trConsentNotNow => 'Not now';

  @override
  String get trMedicalWords => 'Medical words';

  @override
  String trNameOnReport(String name) {
    return 'Name on report: $name';
  }

  @override
  String get trMeaningTitle => 'What it means';

  @override
  String get trGlossaryNote =>
      'A general explanation of the word, not of your result. Ask your doctor about your results.';

  @override
  String trGlossarySemantics(String tamil) {
    return 'Tamil name: $tamil. Tap for the meaning.';
  }

  @override
  String get trModelTitle => 'Tamil translation model';

  @override
  String get trModelDownloaded => 'Downloaded, on this phone (about 30 MB).';

  @override
  String get trModelNotDownloaded =>
      'Not downloaded. It is downloaded only when you tap “Show in Tamil” and agree.';

  @override
  String get trModelDelete => 'Delete';

  @override
  String get trModelDeleteTitle => 'Delete the Tamil translation model?';

  @override
  String get trModelDeleteMessage =>
      'About 30 MB is freed. Your records are not changed. It can be downloaded again from “Show in Tamil”.';

  @override
  String get trModelDeleted => 'Tamil translation model deleted';

  @override
  String get trModelDeleteFailed => 'Could not delete the Tamil model';

  @override
  String get ppTranslateTitle => 'Tamil translation';

  @override
  String get ppTranslate1 =>
      'When the app is in Tamil, you can tap “Show in Tamil” under text from a document. The first time, and only after you agree, the phone downloads a Tamil language model from Google ML Kit (about 30 MB). Translation then happens on the phone: the text of your records is not sent anywhere. Medicine and test names, numbers, doses and dates are kept as written, the original text is always shown, and translations are kept only in memory until the app closes. You can delete the model in Settings → Language.';

  @override
  String get permInternetReasonTr =>
      'Used once to download the Tamil translation model, only after you agree, and in builds that offer cloud reading to send one document for cloud reading after you choose it. Your records are never uploaded otherwise.';

  @override
  String get permNetworkReasonTr =>
      'Added by Google’s ML Kit libraries (text recognition and translation), which can check whether the phone is online, for example before downloading the Tamil model. The app itself does not use it.';

  @override
  String get trendsTitle => 'Health';

  @override
  String get trendsTestResultsTab => 'Health Insights';

  @override
  String get trendsMedicinesTakenTab => 'Medicines taken';

  @override
  String get trendsLoadError => 'Unable to load your records.';

  @override
  String get trendsEmptyTitle => 'No test results yet';

  @override
  String get trendsEmptyMessage =>
      'Health Insights appear after a lab report is added in Records and its results are reviewed.';

  @override
  String get trendsAddRecord => 'Add record';

  @override
  String get trendsFootnote =>
      'Charts use only results written as plain numbers, from reports with a date. Reference ranges can differ between labs.';

  @override
  String get trendsOpenReport => 'Open report';

  @override
  String get trendsDateUnknownHint =>
      'No date on these reports, so they are not in any chart.';

  @override
  String get trendsDiscussWithDoctor => 'Discuss results with your doctor.';

  @override
  String trendsResultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      one: '1 result',
    );
    return '$_temp0';
  }

  @override
  String trendsShadedRange(String range) {
    return 'Shaded: reference range on the latest report ($range)';
  }

  @override
  String trendsLatestRange(String range) {
    return 'Latest reference range: $range';
  }

  @override
  String trendsChartSemantics(String name, int count, String from, String to) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Chart of $name: $count results from $from to $to. Values are listed below.',
      one:
          'Chart of $name: 1 result from $from to $to. Values are listed below.',
    );
    return '$_temp0';
  }

  @override
  String get trendsDoseHistoryLoadError => 'Unable to load the dose history.';

  @override
  String get trendsNoDosesTitle => 'No doses to show yet';

  @override
  String get trendsNoDosesMessage =>
      'Each medicine with reminder times shows here, with how many doses were taken each week.';

  @override
  String get trendsNoDosesDueTitle => 'No doses due yet';

  @override
  String get trendsNoDosesDueMessage =>
      'Your medicines appear here after their first dose is due. See your reminders under Reminders.';

  @override
  String get trendsSeeReminders => 'See reminders';

  @override
  String get trendsDosesEachWeek => 'Doses taken each week (Monday to Sunday)';

  @override
  String trendsWeeksFootnote(int hours) {
    return 'Weeks with no doses due are left out. A dose not marked within $hours hours of its time counts as missed.';
  }

  @override
  String trendsPage(int page) {
    return 'Page $page';
  }

  @override
  String trendsSpecimen(String specimen) {
    return 'Specimen: $specimen';
  }

  @override
  String trendsMethod(String method) {
    return 'Method: $method';
  }

  @override
  String get trendsAnotherResult =>
      'Another result for this test is listed too';

  @override
  String trendsAlsoPrintedOn(int count, String pages) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Also printed on pages $pages',
      one: 'Also printed on page $pages',
    );
    return '$_temp0';
  }

  @override
  String trendsPrintedTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Printed $count times in this report',
      two: 'Printed twice in this report',
    );
    return '$_temp0';
  }

  @override
  String get trendsSearchHint => 'Search test or body area';

  @override
  String get trendsLast6Months => 'Last 6 months';

  @override
  String get trendsLast12Months => 'Last 12 months';

  @override
  String get trendsNoMatchTitle => 'No matching test results';

  @override
  String get trendsNoMatchMessage => 'Try another name or date range.';

  @override
  String get trendsClearFilters => 'Clear search and dates';

  @override
  String get trendsAllResultsOfTest => 'All results';

  @override
  String get trendsChartNeedsTwoDates =>
      'A chart needs results written as numbers on 2 or more dates.';

  @override
  String get trendsGroupBloodCount => 'Blood count';

  @override
  String get trendsGroupSugar => 'Blood sugar';

  @override
  String get trendsGroupKidney => 'Kidney function';

  @override
  String get trendsGroupLiver => 'Liver function';

  @override
  String get trendsGroupThyroid => 'Thyroid';

  @override
  String get trendsGroupElectrolytes => 'Electrolytes';

  @override
  String get trendsGroupCholesterol => 'Lipid profile';

  @override
  String get trendsGroupUrine => 'Urine';

  @override
  String get trendsGroupVitaminsMinerals => 'Vitamins & minerals';

  @override
  String get trendsGroupBloodChemistry => 'Blood chemistry';

  @override
  String get trendsGroupOther => 'Other tests';

  @override
  String trendsGroupTestCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tests',
      one: '1 test',
    );
    return '$_temp0';
  }

  @override
  String trendsResultDate(String kind, String date) {
    return '$kind: $date';
  }

  @override
  String trendsResultHospital(String name) {
    return 'Hospital: $name';
  }

  @override
  String trendsResultFromReport(String title) {
    return 'From report: $title';
  }

  @override
  String trendsGroupByTestName(String group) {
    return 'Group: $group (based on the test name)';
  }

  @override
  String trendsGroupByPanel(String group) {
    return 'Group: $group (based on the report\'s panel heading)';
  }

  @override
  String trendsGroupShared(String group) {
    return 'Group: $group (shared test; report panel not printed)';
  }

  @override
  String get trendsGroupInferredNote =>
      'Groups are added by the app. They are not printed on the report.';

  @override
  String get trendsGroupBloodChemistryHint => 'Tests shared by several panels';

  @override
  String get trendsLatestResult => 'Latest result';

  @override
  String get trendsNoRangePrinted =>
      'No reference range printed on this report';

  @override
  String trendsUnit(String unit) {
    return 'Unit: $unit';
  }

  @override
  String get trendsOtherUnitsTitle => 'Also recorded in another unit';

  @override
  String get trendsOtherUnitsHint =>
      'Values in different units are listed separately and never charted together.';

  @override
  String trendsMedicineInstructions(String text) {
    return 'Instructions as saved: $text';
  }

  @override
  String get trendsOvReports => 'Lab reports';

  @override
  String get trendsOvTests => 'Tests';

  @override
  String get trendsOvLatest => 'Latest report';

  @override
  String get trendsOvOutside => 'Outside printed range';

  @override
  String get trendsOverviewSemantics => 'Overview';

  @override
  String trendsOneReportNote(String name) {
    return 'Comparisons over time appear when you add another lab report for $name.';
  }

  @override
  String get trendsOneReportNoteNoName =>
      'Comparisons over time appear when you add another lab report.';

  @override
  String get trendsOutsideTitle => 'Outside the report\'s range';

  @override
  String get trendsOutsideHint =>
      'Each result is compared only with the range printed on its own report.';

  @override
  String get trendsAboveRange => 'Above the report\'s range';

  @override
  String get trendsBelowRange => 'Below the report\'s range';

  @override
  String get trendsChangesTitle => 'Changes over time';

  @override
  String get trendsChangesHint =>
      'Tests with numbers on two or more dated reports, in the same unit.';

  @override
  String trendsLatestLine(String value, String date) {
    return 'Latest: $value · $date';
  }

  @override
  String trendsPreviousLine(String value, String date) {
    return 'Previous: $value · $date';
  }

  @override
  String get trendsLatestResultsTitle => 'Latest results';

  @override
  String get trendsOpenHistory => 'Open history';

  @override
  String get frStateGeminiVerified => 'Checked by cloud AI';

  @override
  String get frStateVerificationFailed => 'Checked on this phone';

  @override
  String get cvConsentTitle => 'Cloud check of your documents';

  @override
  String cvConsentIntro(String appName) {
    return 'To catch reading mistakes, $appName sends some pages to a cloud AI service (Google Gemini) for a second look.';
  }

  @override
  String get cvConsentWhen =>
      'When: pages the phone found hard to read, and pages of lab reports, prescriptions and discharge summaries.';

  @override
  String get cvConsentWhat =>
      'What is sent: the page photo and the text the phone read from it. Lines with hospital identifiers (UHID, MR number and similar) are blacked out where the phone finds them. Other details on the page, such as names, may still be visible.';

  @override
  String get cvConsentFreeTier =>
      'The cloud service currently uses Google’s free Gemini tier. Google may use what is sent to improve its products, and people at Google may review it.';

  @override
  String get cvConsentLimits =>
      'Cloud AI can make mistakes too. For important values its reading is only a suggestion for you to confirm. Nothing is ever marked as certainly correct.';

  @override
  String get cvConsentStored =>
      'Your records stay stored only on this phone. The app’s cloud service does not keep what it receives.';

  @override
  String get cvConsentAgree => 'Agree and continue';

  @override
  String get cvConsentUpdateTitle => 'New: cloud check of your documents';

  @override
  String get cvChecking => 'Checking with cloud AI…';

  @override
  String cvCheckingPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Checking $count pages with cloud AI…',
      one: 'Checking 1 page with cloud AI…',
    );
    return '$_temp0';
  }

  @override
  String get cvSkip => 'Skip';

  @override
  String get cvSkipHint =>
      'Skipping is fine: the check finishes later, and nothing you save changes without you.';

  @override
  String get cvReviewChecked =>
      'Checked by cloud AI. It can still make mistakes, so please look over the values.';

  @override
  String get cvReviewPending =>
      'Cloud check not finished. It will run later; anything it finds will be shown on the record for you to check.';

  @override
  String get cvReviewUnavailable =>
      'Cloud check is not available right now. Values were checked on this phone only.';

  @override
  String cvReviewFindings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cloud AI found $count things to check.',
      one: 'Cloud AI found 1 thing to check.',
    );
    return '$_temp0';
  }

  @override
  String cvReasonDiffers(String value) {
    return 'Cloud AI read “$value” on the page. Please check.';
  }

  @override
  String get cvReasonUnreadable =>
      'Cloud AI couldn’t read this on the page. Please check.';

  @override
  String get cvReasonNotFound =>
      'Cloud AI did not find this value on the page. Please check.';

  @override
  String cvReasonAmbiguous(String what) {
    return 'Cloud AI was unsure about the $what. Please check.';
  }

  @override
  String get cvAmbDecimal => 'decimal point';

  @override
  String get cvAmbUnit => 'unit';

  @override
  String get cvAmbDosage => 'dose';

  @override
  String get cvAmbNegation => '“no” or “not”';

  @override
  String get cvAmbAssociation => 'label this value belongs to';

  @override
  String get cvAmbOther => 'reading';

  @override
  String cvAutoCorrected(String from, String to) {
    return 'Cloud AI read the page as “$to” (the phone read “$from”).';
  }

  @override
  String get cvMissingTitle => 'Cloud AI: text to check';

  @override
  String cvMissingItem(int page, String text) {
    return 'Page $page: “$text” is on the page but was not read by the phone.';
  }

  @override
  String cvRowDiffersItem(int page, String ocr, String image) {
    return 'Page $page: the phone read “$ocr”, cloud AI read “$image”.';
  }

  @override
  String get cvAddToNotes => 'Add to notes';

  @override
  String get cvDismiss => 'Dismiss';

  @override
  String get cvAddedToNotes => 'Added to notes.';

  @override
  String get cvStatusCloudChecked => 'Checked by cloud AI';

  @override
  String get cvStatusPending => 'Cloud check pending';

  @override
  String get cvStatusFailed =>
      'Cloud check didn’t finish. Values checked on this phone.';

  @override
  String get cvStatusUnavailable =>
      'Cloud check unavailable. Values checked on this phone.';

  @override
  String get cvStatusNotChecked => 'Saved before the cloud check';

  @override
  String get cvStatusLocal => 'Checked on this phone';

  @override
  String cvValuesToCheck(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count values to check',
      one: '1 value to check',
    );
    return '$_temp0';
  }

  @override
  String get cvValuesToCheckBody =>
      'The cloud check read these differently from what was saved. Saved values were not changed.';

  @override
  String get cvUseCloudReading => 'Use cloud reading';

  @override
  String get cvKeepSaved => 'Keep saved value';

  @override
  String cvSavedValue(String value) {
    return 'Saved: $value';
  }

  @override
  String cvCloudValue(String value) {
    return 'Cloud AI: $value';
  }

  @override
  String get cvUpdated => 'Updated.';

  @override
  String get cvDevModeTitle => 'Cloud check mode';

  @override
  String get cvModeEconomy => 'Economy: only doubtful pages and values';

  @override
  String get cvModeBalanced =>
      'Balanced: doubtful items, plus full lab reports, prescriptions and discharge summaries';

  @override
  String get cvModeHigh => 'High accuracy: every page';
}

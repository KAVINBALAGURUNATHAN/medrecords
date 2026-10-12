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
      'Optional cloud reading: only when you tap “Read with cloud AI” for a document and agree, that one document’s extracted text (or its photo, when the text is unusable) is sent to the developer’s server, which passes it to an AI provider to be read and returns the details. The server does not store the document and does not log its content. The AI provider receives the document under its own terms. Cloud reading is off unless you choose it.';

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
  String get shareUnsupported =>
      'Medical Records can import PDFs and photos (JPG, PNG, WebP).';

  @override
  String get shareFailed =>
      'Unable to open a shared file. Please try sharing it again.';

  @override
  String shareSavedCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n records saved',
      one: 'Record saved',
    );
    return '$_temp0';
  }

  @override
  String shareAddDocuments(int n) {
    return 'Add $n documents';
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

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
  String medTimesADay(int count) {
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
  String get medOnlyWhenNeeded => 'Only when needed (SOS)';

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
  String get medEveryone => 'Everyone';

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
  String get medMissedAndSkipped => 'Missed and skipped';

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
  String medUntilDate(String date) {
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
      'Found in this record. You can schedule an appointment for it.';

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
  String get medScheduleAppointment => 'Schedule appointment';

  @override
  String get medSetTimes => 'Set times';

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

  @override
  String get todayTitle => 'Today';

  @override
  String todayTitleFor(String name) {
    return 'Today — $name';
  }

  @override
  String get todayLoadError => 'Unable to load today’s plan.';

  @override
  String get todayEveryone => 'Everyone';

  @override
  String get todayMedicinesToday => 'Medicines today';

  @override
  String get todayNoMedicineReminders => 'No medicine reminders today';

  @override
  String get todayNoMedicineRemindersMessage =>
      'Medicines with reminder times show here, with buttons to mark them taken.';

  @override
  String get todaySetMedicineReminders => 'Set medicine reminders';

  @override
  String get todayNotAssignedToAnyone => 'Not assigned to anyone';

  @override
  String get todayNotAssigned => 'Not assigned';

  @override
  String get todayThisWeek => 'This week';

  @override
  String get todayNextAppointment => 'Next appointment';

  @override
  String get todayDueSoon => 'Due soon';

  @override
  String todayNoRepeatTestsDue(int days) {
    return 'No repeat tests due in the next $days days.';
  }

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
  String get todayTakenButton => 'Taken';

  @override
  String todayMarkSkipped(String name, String time) {
    return 'Mark $name at $time as skipped';
  }

  @override
  String get todaySkipButton => 'Skip';

  @override
  String todayUndoDose(String name, String time) {
    return 'Undo $name at $time';
  }

  @override
  String get todayUndoButton => 'Undo';

  @override
  String get todayTimeNotSet => 'Time not set';

  @override
  String todayForPerson(String name) {
    return 'For $name';
  }

  @override
  String get todayView => 'View';

  @override
  String get todayNoUpcomingAppointments => 'No upcoming appointments';

  @override
  String get todayAddReport => 'Add a report';

  @override
  String get todayAddReportText =>
      'Take a photo of a prescription or lab report, or pick a PDF.';

  @override
  String get todaySetRemindersText =>
      'Get a reminder at each time, and mark doses taken here.';

  @override
  String get todayAddAppointment => 'Add an appointment';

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
  String get trendsTitle => 'Trends';

  @override
  String get trendsTestResultsTab => 'Test results';

  @override
  String get trendsMedicinesTakenTab => 'Medicines taken';

  @override
  String get trendsLoadError => 'Unable to load your records.';

  @override
  String get trendsEmptyTitle => 'No trends yet';

  @override
  String get trendsEmptyMessage =>
      'You will see a chart here when the same test, with a number result, is in two or more reports that have a date.';

  @override
  String get trendsAddRecord => 'Add record';

  @override
  String get trendsFootnote =>
      'Only results written as plain numbers in dated reports are shown. Reference ranges can differ between labs.';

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
  String get trendsEveryone => 'Everyone';

  @override
  String get trendsNoDosesTitle => 'No doses to show yet';

  @override
  String get trendsNoDosesMessage =>
      'Each medicine with reminder times shows here, with how many doses were taken each week.';

  @override
  String trendsForPerson(String name) {
    return 'For $name';
  }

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
}

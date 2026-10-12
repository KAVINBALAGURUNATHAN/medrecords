import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ta.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ta'),
  ];

  /// App name (task switcher).
  ///
  /// In en, this message translates to:
  /// **'Medical Records'**
  String get appTitle;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// Retry button (title case).
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get tryAgain;

  /// Retry button (sentence case).
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgainLower;

  /// No description provided for @relToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get relToday;

  /// No description provided for @relYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get relYesterday;

  /// No description provided for @relTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get relTomorrow;

  /// No description provided for @relDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{days} days ago'**
  String relDaysAgo(int days);

  /// No description provided for @relInDays.
  ///
  /// In en, this message translates to:
  /// **'In {days} days'**
  String relInDays(int days);

  /// 12-hour time before noon, e.g. 9:05 AM.
  ///
  /// In en, this message translates to:
  /// **'{time} AM'**
  String clockAm(String time);

  /// 12-hour time from noon, e.g. 4:30 PM.
  ///
  /// In en, this message translates to:
  /// **'{time} PM'**
  String clockPm(String time);

  /// No description provided for @searchRecordsHint.
  ///
  /// In en, this message translates to:
  /// **'Search medical records…'**
  String get searchRecordsHint;

  /// No description provided for @searchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchLabel;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @medicalDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Not medical advice — check with your doctor.'**
  String get medicalDisclaimer;

  /// No description provided for @notSpecified.
  ///
  /// In en, this message translates to:
  /// **'Not specified'**
  String get notSpecified;

  /// No description provided for @removeFilter.
  ///
  /// In en, this message translates to:
  /// **'Remove filter: {label}'**
  String removeFilter(String label);

  /// No description provided for @errorLabel.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get errorLabel;

  /// No description provided for @loadingRecords.
  ///
  /// In en, this message translates to:
  /// **'Loading your records'**
  String get loadingRecords;

  /// No description provided for @startupErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Records could not be opened'**
  String get startupErrorTitle;

  /// No description provided for @startupMigrationFailed.
  ///
  /// In en, this message translates to:
  /// **'Your records could not be converted to the new encrypted format. They were kept exactly as they were. Make sure the phone has free storage space, then try again.'**
  String get startupMigrationFailed;

  /// No description provided for @startupKeyStoreUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The phone’s secure key storage could not be read. Unlock the phone and try again; restarting the phone can also help.'**
  String get startupKeyStoreUnavailable;

  /// No description provided for @startupKeyMissing.
  ///
  /// In en, this message translates to:
  /// **'The key that protects your records is no longer available on this phone, so they cannot be opened. They have not been deleted. If you have a backup, you can restore it after reinstalling the app.'**
  String get startupKeyMissing;

  /// No description provided for @startupOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Your records could not be opened. They have not been deleted. Please try again.'**
  String get startupOpenFailed;

  /// Bottom tab. Must fit 5 tabs at 360dp: keep very short.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get navToday;

  /// No description provided for @navRecords.
  ///
  /// In en, this message translates to:
  /// **'Records'**
  String get navRecords;

  /// Bottom tab for appointments (short).
  ///
  /// In en, this message translates to:
  /// **'Visits'**
  String get navVisits;

  /// No description provided for @navVisitsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Appointments'**
  String get navVisitsTooltip;

  /// No description provided for @navMedicines.
  ///
  /// In en, this message translates to:
  /// **'Medicines'**
  String get navMedicines;

  /// No description provided for @navMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get navMore;

  /// No description provided for @moreTitle.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreTitle;

  /// No description provided for @moreTrends.
  ///
  /// In en, this message translates to:
  /// **'Trends'**
  String get moreTrends;

  /// No description provided for @moreMedicineHistory.
  ///
  /// In en, this message translates to:
  /// **'Medicine history'**
  String get moreMedicineHistory;

  /// No description provided for @moreEmergencyCard.
  ///
  /// In en, this message translates to:
  /// **'Emergency card'**
  String get moreEmergencyCard;

  /// No description provided for @moreShareWithDoctor.
  ///
  /// In en, this message translates to:
  /// **'Share with doctor'**
  String get moreShareWithDoctor;

  /// No description provided for @medDoseStatusTaken.
  ///
  /// In en, this message translates to:
  /// **'Taken'**
  String get medDoseStatusTaken;

  /// No description provided for @medDoseStatusSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get medDoseStatusSkipped;

  /// No description provided for @medDoseStatusMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get medDoseStatusMissed;

  /// No description provided for @medDayPartMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get medDayPartMorning;

  /// No description provided for @medDayPartAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get medDayPartAfternoon;

  /// No description provided for @medDayPartEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get medDayPartEvening;

  /// No description provided for @medDayPartNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get medDayPartNight;

  /// No description provided for @medAdherenceNoneYet.
  ///
  /// In en, this message translates to:
  /// **'No doses to count in the last {days} days yet.'**
  String medAdherenceNoneYet(int days);

  /// No description provided for @medAdherenceLine.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{{taken} of {total} dose taken in the last {days} days} other{{taken} of {total} doses taken in the last {days} days}}'**
  String medAdherenceLine(int taken, int total, int days);

  /// No description provided for @medSummaryDoseLine.
  ///
  /// In en, this message translates to:
  /// **'Doses taken in the last {days} days: {taken} of {total}'**
  String medSummaryDoseLine(int taken, int total, int days);

  /// No description provided for @medDayStatusAllTaken.
  ///
  /// In en, this message translates to:
  /// **'All taken'**
  String get medDayStatusAllTaken;

  /// No description provided for @medDayStatusNoneMissed.
  ///
  /// In en, this message translates to:
  /// **'None missed'**
  String get medDayStatusNoneMissed;

  /// No description provided for @medDayStatusSomeMissed.
  ///
  /// In en, this message translates to:
  /// **'Some missed'**
  String get medDayStatusSomeMissed;

  /// No description provided for @medDayStatusAllMissed.
  ///
  /// In en, this message translates to:
  /// **'All missed'**
  String get medDayStatusAllMissed;

  /// No description provided for @medDayStatusNothingDue.
  ///
  /// In en, this message translates to:
  /// **'Nothing due'**
  String get medDayStatusNothingDue;

  /// No description provided for @medDayStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get medDayStatusInProgress;

  /// No description provided for @medCountTaken.
  ///
  /// In en, this message translates to:
  /// **'{count} taken'**
  String medCountTaken(int count);

  /// No description provided for @medCountSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count} skipped'**
  String medCountSkipped(int count);

  /// No description provided for @medCountMissed.
  ///
  /// In en, this message translates to:
  /// **'{count} missed'**
  String medCountMissed(int count);

  /// No description provided for @medCountStillDue.
  ///
  /// In en, this message translates to:
  /// **'{count} still due'**
  String medCountStillDue(int count);

  /// No description provided for @medLabelWithDetails.
  ///
  /// In en, this message translates to:
  /// **'{label}: {details}'**
  String medLabelWithDetails(String label, String details);

  /// No description provided for @medWithBrackets.
  ///
  /// In en, this message translates to:
  /// **'{text} ({details})'**
  String medWithBrackets(String text, String details);

  /// No description provided for @medMissedThisWeek.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No doses missed this week} =1{1 dose missed this week} other{{count} doses missed this week}}'**
  String medMissedThisWeek(int count);

  /// No description provided for @medMissedInLastDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None missed in the last {days} days} other{{count} missed in the last {days} days}}'**
  String medMissedInLastDays(int count, int days);

  /// No description provided for @medDoseChartSummary.
  ///
  /// In en, this message translates to:
  /// **'Last {days} days: {taken} taken, {missed} missed, {skipped} skipped'**
  String medDoseChartSummary(int days, int taken, int missed, int skipped);

  /// No description provided for @medTakenOfTotal.
  ///
  /// In en, this message translates to:
  /// **'{taken} of {total} taken'**
  String medTakenOfTotal(int taken, int total);

  /// No description provided for @medWeekCountsLine.
  ///
  /// In en, this message translates to:
  /// **'Week of {week}: {taken} of {total}'**
  String medWeekCountsLine(String week, int taken, int total);

  /// No description provided for @medNoMissedInLastDays.
  ///
  /// In en, this message translates to:
  /// **'No missed doses in the last {days} days.'**
  String medNoMissedInLastDays(int days);

  /// No description provided for @medReminderKindFollowUp.
  ///
  /// In en, this message translates to:
  /// **'Follow-up visit'**
  String get medReminderKindFollowUp;

  /// No description provided for @medReminderKindRepeatTest.
  ///
  /// In en, this message translates to:
  /// **'Repeat test'**
  String get medReminderKindRepeatTest;

  /// No description provided for @medReminderKindCustom.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get medReminderKindCustom;

  /// No description provided for @medNotifMedicineTitle.
  ///
  /// In en, this message translates to:
  /// **'Medicine reminder'**
  String get medNotifMedicineTitle;

  /// No description provided for @medNotifHiddenMedicineBody.
  ///
  /// In en, this message translates to:
  /// **'Time for a medicine. Open the app to see which.'**
  String get medNotifHiddenMedicineBody;

  /// No description provided for @medNotifReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Health reminder'**
  String get medNotifReminderTitle;

  /// No description provided for @medNotifHiddenReminderBody.
  ///
  /// In en, this message translates to:
  /// **'You have a reminder. Open the app to see it.'**
  String get medNotifHiddenReminderBody;

  /// No description provided for @medNotifAppointmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Appointment reminder'**
  String get medNotifAppointmentTitle;

  /// No description provided for @medNotifMissedTitle.
  ///
  /// In en, this message translates to:
  /// **'Missed doses today'**
  String get medNotifMissedTitle;

  /// No description provided for @medNotifMissedBodyHidden.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 dose today was not marked as taken. Open the app to see which.} other{{count} doses today were not marked as taken. Open the app to see which.}}'**
  String medNotifMissedBodyHidden(int count);

  /// No description provided for @medNotifMissedBodyNames.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 dose today was not marked as taken: {names}.} other{{count} doses today were not marked as taken: {names}.}}'**
  String medNotifMissedBodyNames(int count, String names);

  /// No description provided for @medNotifPrescribedByOn.
  ///
  /// In en, this message translates to:
  /// **'as prescribed by {doctor} on {date}'**
  String medNotifPrescribedByOn(String doctor, String date);

  /// No description provided for @medNotifPrescribedBy.
  ///
  /// In en, this message translates to:
  /// **'as prescribed by {doctor}'**
  String medNotifPrescribedBy(String doctor);

  /// No description provided for @medNotifPrescribedOn.
  ///
  /// In en, this message translates to:
  /// **'as prescribed on {date}'**
  String medNotifPrescribedOn(String date);

  /// No description provided for @medNotifMedicineBody.
  ///
  /// In en, this message translates to:
  /// **'Reminder: {medicine}'**
  String medNotifMedicineBody(String medicine);

  /// No description provided for @medNotifMedicineBodyWithOrigin.
  ///
  /// In en, this message translates to:
  /// **'Reminder: {medicine} ({origin})'**
  String medNotifMedicineBodyWithOrigin(String medicine, String origin);

  /// No description provided for @medVisitInMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{in 1 minute} other{in {minutes} minutes}}'**
  String medVisitInMinutes(int minutes);

  /// No description provided for @medVisitInHours.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{in 1 hour} other{in {hours} hours}}'**
  String medVisitInHours(int hours);

  /// No description provided for @medVisitTodayAt.
  ///
  /// In en, this message translates to:
  /// **'today at {time}'**
  String medVisitTodayAt(String time);

  /// No description provided for @medVisitToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get medVisitToday;

  /// No description provided for @medVisitTomorrowAt.
  ///
  /// In en, this message translates to:
  /// **'tomorrow at {time}'**
  String medVisitTomorrowAt(String time);

  /// No description provided for @medVisitTomorrow.
  ///
  /// In en, this message translates to:
  /// **'tomorrow'**
  String get medVisitTomorrow;

  /// No description provided for @medVisitOnDateAt.
  ///
  /// In en, this message translates to:
  /// **'on {date} at {time}'**
  String medVisitOnDateAt(String date, String time);

  /// No description provided for @medVisitOnDate.
  ///
  /// In en, this message translates to:
  /// **'on {date}'**
  String medVisitOnDate(String date);

  /// No description provided for @medNotifVisitBody.
  ///
  /// In en, this message translates to:
  /// **'Doctor visit {when}'**
  String medNotifVisitBody(String when);

  /// No description provided for @medNotifActionTaken.
  ///
  /// In en, this message translates to:
  /// **'Taken'**
  String get medNotifActionTaken;

  /// No description provided for @medNotifActionSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get medNotifActionSkip;

  /// No description provided for @medNotifChannelReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get medNotifChannelReminders;

  /// No description provided for @medNotifChannelRemindersDescription.
  ///
  /// In en, this message translates to:
  /// **'Medicine, follow-up and repeat-test reminders you set up'**
  String get medNotifChannelRemindersDescription;

  /// No description provided for @medNotifChannelAlarms.
  ///
  /// In en, this message translates to:
  /// **'Medicine alarms'**
  String get medNotifChannelAlarms;

  /// No description provided for @medNotifChannelAlarmsDescription.
  ///
  /// In en, this message translates to:
  /// **'Medicine reminders in alarm mode: they ring until you tap Taken or Skip'**
  String get medNotifChannelAlarmsDescription;

  /// No description provided for @medTakenAt.
  ///
  /// In en, this message translates to:
  /// **'Taken {time}'**
  String medTakenAt(String time);

  /// No description provided for @medDueAt.
  ///
  /// In en, this message translates to:
  /// **'Due at {time}'**
  String medDueAt(String time);

  /// No description provided for @medDueNow.
  ///
  /// In en, this message translates to:
  /// **'Due now ({time})'**
  String medDueNow(String time);

  /// No description provided for @medOverdueSince.
  ///
  /// In en, this message translates to:
  /// **'Overdue since {time}'**
  String medOverdueSince(String time);

  /// No description provided for @medAlarmDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn on alarm mode?'**
  String get medAlarmDialogTitle;

  /// No description provided for @medAlarmDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Medicine reminders will ring with the alarm sound and show on the full screen, and keep ringing until you tap Taken or Skip.\n\nThe phone may ask you to allow notifications and full-screen alerts for this app. Reminders can still arrive a few minutes late when the phone is saving battery.'**
  String get medAlarmDialogBody;

  /// No description provided for @medTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get medTurnOn;

  /// No description provided for @medAlarmNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Alarm mode is on, but the phone has not allowed full-screen alerts or notifications. You can allow them in the phone’s settings for this app.'**
  String get medAlarmNotAllowed;

  /// No description provided for @medShowNamesTitle.
  ///
  /// In en, this message translates to:
  /// **'Show medicine names in notifications'**
  String get medShowNamesTitle;

  /// No description provided for @medShowNamesOn.
  ///
  /// In en, this message translates to:
  /// **'Notifications name the medicine or reminder. Anyone who can see your lock screen may read them.'**
  String get medShowNamesOn;

  /// No description provided for @medShowNamesOff.
  ///
  /// In en, this message translates to:
  /// **'Off: notifications only say “{text}”'**
  String medShowNamesOff(String text);

  /// No description provided for @medAutoRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Set reminders automatically from new documents'**
  String get medAutoRemindersTitle;

  /// No description provided for @medAutoRemindersOn.
  ///
  /// In en, this message translates to:
  /// **'On: after you save a record, its medicine times and visit reminders are turned on. You can review or undo them right away. Suggested dates are never set automatically.'**
  String get medAutoRemindersOn;

  /// No description provided for @medAutoRemindersOff.
  ///
  /// In en, this message translates to:
  /// **'Off: after you save a record, you are asked which reminders to turn on.'**
  String get medAutoRemindersOff;

  /// No description provided for @medAlarmModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Alarm mode for medicines'**
  String get medAlarmModeTitle;

  /// No description provided for @medAlarmModeOn.
  ///
  /// In en, this message translates to:
  /// **'On: medicine reminders ring like an alarm and keep ringing until you tap Taken or Skip.'**
  String get medAlarmModeOn;

  /// No description provided for @medAlarmModeOff.
  ///
  /// In en, this message translates to:
  /// **'Off: medicine reminders are normal notifications.'**
  String get medAlarmModeOff;

  /// No description provided for @medMissedNudgeTitle.
  ///
  /// In en, this message translates to:
  /// **'Missed doses today, at 9 PM'**
  String get medMissedNudgeTitle;

  /// No description provided for @medMissedNudgeOnNames.
  ///
  /// In en, this message translates to:
  /// **'On: at 9 PM, if a dose of the day was not marked, a notification says how many. It names the medicines.'**
  String get medMissedNudgeOnNames;

  /// No description provided for @medMissedNudgeOnHidden.
  ///
  /// In en, this message translates to:
  /// **'On: at 9 PM, if a dose of the day was not marked, a notification says how many. It does not name the medicines.'**
  String get medMissedNudgeOnHidden;

  /// No description provided for @medMissedNudgeOff.
  ///
  /// In en, this message translates to:
  /// **'Off: no end-of-day notification.'**
  String get medMissedNudgeOff;

  /// No description provided for @medAllowNotifications.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get medAllowNotifications;

  /// No description provided for @medAllowNotificationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Needed for reminders to appear on this phone.'**
  String get medAllowNotificationsSubtitle;

  /// No description provided for @medNotificationsAllowed.
  ///
  /// In en, this message translates to:
  /// **'Notifications are allowed.'**
  String get medNotificationsAllowed;

  /// No description provided for @medNotificationsOff.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off. You can allow them in the phone’s settings for this app.'**
  String get medNotificationsOff;

  /// No description provided for @medDateRowSemantics.
  ///
  /// In en, this message translates to:
  /// **'{label}: {value}. Change'**
  String medDateRowSemantics(String label, String value);

  /// No description provided for @medClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get medClear;

  /// No description provided for @medMedicinesTitle.
  ///
  /// In en, this message translates to:
  /// **'Medicines'**
  String get medMedicinesTitle;

  /// No description provided for @medRemindersTab.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get medRemindersTab;

  /// No description provided for @medLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load your medicines.'**
  String get medLoadError;

  /// No description provided for @medAsPrescribedByOn.
  ///
  /// In en, this message translates to:
  /// **'As prescribed by {doctor} on {date}'**
  String medAsPrescribedByOn(String doctor, String date);

  /// No description provided for @medAsPrescribedBy.
  ///
  /// In en, this message translates to:
  /// **'As prescribed by {doctor}'**
  String medAsPrescribedBy(String doctor);

  /// No description provided for @medAsPrescribedOn.
  ///
  /// In en, this message translates to:
  /// **'As prescribed on {date}'**
  String medAsPrescribedOn(String date);

  /// No description provided for @medFromPrescription.
  ///
  /// In en, this message translates to:
  /// **'From a prescription'**
  String get medFromPrescription;

  /// No description provided for @medTabIntro.
  ///
  /// In en, this message translates to:
  /// **'Reminders repeat what is written on the prescription and what you confirm. They are not medical advice.'**
  String get medTabIntro;

  /// No description provided for @medCurrentMedicines.
  ///
  /// In en, this message translates to:
  /// **'Current medicines'**
  String get medCurrentMedicines;

  /// No description provided for @medMissedDoses.
  ///
  /// In en, this message translates to:
  /// **'Missed doses'**
  String get medMissedDoses;

  /// No description provided for @medNoRemindersYet.
  ///
  /// In en, this message translates to:
  /// **'No medicine reminders yet'**
  String get medNoRemindersYet;

  /// No description provided for @medNoRemindersAddHint.
  ///
  /// In en, this message translates to:
  /// **'Add a medicine to get a reminder when it is time to take it.'**
  String get medNoRemindersAddHint;

  /// No description provided for @medNoRemindersSetUpHint.
  ///
  /// In en, this message translates to:
  /// **'Tap “Set up reminders” on a recently prescribed medicine below, or add one yourself.'**
  String get medNoRemindersSetUpHint;

  /// No description provided for @medAddMedicine.
  ///
  /// In en, this message translates to:
  /// **'Add a medicine'**
  String get medAddMedicine;

  /// No description provided for @medRecentlyPrescribed.
  ///
  /// In en, this message translates to:
  /// **'Recently prescribed'**
  String get medRecentlyPrescribed;

  /// No description provided for @medFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get medFinished;

  /// No description provided for @medRemindersPausedFor.
  ///
  /// In en, this message translates to:
  /// **'Reminders paused for {name}.'**
  String medRemindersPausedFor(String name);

  /// No description provided for @medRemindersResumedFor.
  ///
  /// In en, this message translates to:
  /// **'Reminders resumed for {name}.'**
  String medRemindersResumedFor(String name);

  /// No description provided for @medCourseFinishedQuestion.
  ///
  /// In en, this message translates to:
  /// **'Course finished?'**
  String get medCourseFinishedQuestion;

  /// No description provided for @medCourseFinishedMessage.
  ///
  /// In en, this message translates to:
  /// **'Reminders for {name} stop. It moves to Finished.'**
  String medCourseFinishedMessage(String name);

  /// No description provided for @medCourseFinished.
  ///
  /// In en, this message translates to:
  /// **'Course finished'**
  String get medCourseFinished;

  /// No description provided for @medDeletePlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String medDeletePlanTitle(String name);

  /// No description provided for @medDeletePlanMessage.
  ///
  /// In en, this message translates to:
  /// **'Its reminders are removed. Your records are not changed.'**
  String get medDeletePlanMessage;

  /// No description provided for @medChangeError.
  ///
  /// In en, this message translates to:
  /// **'Unable to change this medicine. Please try again.'**
  String get medChangeError;

  /// No description provided for @medAsNeededNoReminders.
  ///
  /// In en, this message translates to:
  /// **'As needed — no reminders'**
  String get medAsNeededNoReminders;

  /// No description provided for @medNoReminderTimes.
  ///
  /// In en, this message translates to:
  /// **'No reminder times'**
  String get medNoReminderTimes;

  /// No description provided for @medTimesADay.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Once a day} other{{count} times a day}}'**
  String medTimesADay(int count);

  /// No description provided for @medSinceDate.
  ///
  /// In en, this message translates to:
  /// **'Since {date}'**
  String medSinceDate(String date);

  /// No description provided for @medDateRange.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String medDateRange(String start, String end);

  /// No description provided for @medPausedNoReminders.
  ///
  /// In en, this message translates to:
  /// **'Paused — no reminders'**
  String get medPausedNoReminders;

  /// No description provided for @medPlanMissedSemantics.
  ///
  /// In en, this message translates to:
  /// **'{name}: {missed}. Open missed doses'**
  String medPlanMissedSemantics(String name, String missed);

  /// No description provided for @medDoseHistoryFor.
  ///
  /// In en, this message translates to:
  /// **'Dose history for {name}, last 30 days'**
  String medDoseHistoryFor(String name);

  /// No description provided for @medDoseHistory.
  ///
  /// In en, this message translates to:
  /// **'Dose history'**
  String get medDoseHistory;

  /// No description provided for @medOptionsFor.
  ///
  /// In en, this message translates to:
  /// **'Options for {name}'**
  String medOptionsFor(String name);

  /// No description provided for @medPauseReminders.
  ///
  /// In en, this message translates to:
  /// **'Pause reminders'**
  String get medPauseReminders;

  /// No description provided for @medResumeReminders.
  ///
  /// In en, this message translates to:
  /// **'Resume reminders'**
  String get medResumeReminders;

  /// No description provided for @medSetUpRemindersFor.
  ///
  /// In en, this message translates to:
  /// **'Set up reminders for {name}'**
  String medSetUpRemindersFor(String name);

  /// No description provided for @medSetUpReminders.
  ///
  /// In en, this message translates to:
  /// **'Set up reminders'**
  String get medSetUpReminders;

  /// No description provided for @medUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get medUpcoming;

  /// No description provided for @medNoRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'No reminders yet'**
  String get medNoRemindersTitle;

  /// No description provided for @medNoRemindersMessage.
  ///
  /// In en, this message translates to:
  /// **'Add one here. You can also add one from a record that has a next visit date or test results.'**
  String get medNoRemindersMessage;

  /// No description provided for @medAddReminder.
  ///
  /// In en, this message translates to:
  /// **'Add a reminder'**
  String get medAddReminder;

  /// No description provided for @medDoneSection.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get medDoneSection;

  /// No description provided for @medReminderChangeError.
  ///
  /// In en, this message translates to:
  /// **'Unable to change this reminder. Please try again.'**
  String get medReminderChangeError;

  /// No description provided for @medNoNotification.
  ///
  /// In en, this message translates to:
  /// **'no notification'**
  String get medNoNotification;

  /// No description provided for @medMarkNotDone.
  ///
  /// In en, this message translates to:
  /// **'Mark {title} as not done'**
  String medMarkNotDone(String title);

  /// No description provided for @medMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Mark {title} as done'**
  String medMarkDone(String title);

  /// No description provided for @medDatePassed.
  ///
  /// In en, this message translates to:
  /// **'Date passed'**
  String get medDatePassed;

  /// No description provided for @medDeleteReminderTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete reminder {title}'**
  String medDeleteReminderTooltip(String title);

  /// No description provided for @medDeleteReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this reminder?'**
  String get medDeleteReminderTitle;

  /// No description provided for @medSavedNotificationsOff.
  ///
  /// In en, this message translates to:
  /// **'{message} Notifications are off for this app, so it is only listed here. You can allow notifications in the phone’s settings.'**
  String medSavedNotificationsOff(String message);

  /// No description provided for @medSaveError.
  ///
  /// In en, this message translates to:
  /// **'Unable to save. Please try again.'**
  String get medSaveError;

  /// No description provided for @medRemindersSaved.
  ///
  /// In en, this message translates to:
  /// **'Reminders saved.'**
  String get medRemindersSaved;

  /// No description provided for @medMedicineSaved.
  ///
  /// In en, this message translates to:
  /// **'Medicine saved.'**
  String get medMedicineSaved;

  /// No description provided for @medChangesSaved.
  ///
  /// In en, this message translates to:
  /// **'Changes saved.'**
  String get medChangesSaved;

  /// No description provided for @medReminderSaved.
  ///
  /// In en, this message translates to:
  /// **'Reminder saved.'**
  String get medReminderSaved;

  /// No description provided for @medInMonths.
  ///
  /// In en, this message translates to:
  /// **'{months, plural, =1{In 1 month} other{In {months} months}}'**
  String medInMonths(int months);

  /// No description provided for @medRepeatTestNote.
  ///
  /// In en, this message translates to:
  /// **'Choose when to be reminded. Ask your doctor when this test should be repeated.'**
  String get medRepeatTestNote;

  /// No description provided for @medRepeatTitle.
  ///
  /// In en, this message translates to:
  /// **'Repeat: {title}'**
  String medRepeatTitle(String title);

  /// No description provided for @medReminderDate.
  ///
  /// In en, this message translates to:
  /// **'Reminder date'**
  String get medReminderDate;

  /// No description provided for @medReminderTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get medReminderTime;

  /// No description provided for @medReminderTitleMissing.
  ///
  /// In en, this message translates to:
  /// **'Enter what the reminder is for.'**
  String get medReminderTitleMissing;

  /// No description provided for @medReminderPastError.
  ///
  /// In en, this message translates to:
  /// **'Choose a date and time in the future.'**
  String get medReminderPastError;

  /// No description provided for @medRemindMe.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get medRemindMe;

  /// No description provided for @medReminderField.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get medReminderField;

  /// No description provided for @medReminderFieldHelp.
  ///
  /// In en, this message translates to:
  /// **'What to remember, for example “Blood test”.'**
  String get medReminderFieldHelp;

  /// No description provided for @medDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get medDate;

  /// No description provided for @medTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get medTime;

  /// No description provided for @medPhoneNotification.
  ///
  /// In en, this message translates to:
  /// **'Phone notification'**
  String get medPhoneNotification;

  /// No description provided for @medPhoneNotificationOn.
  ///
  /// In en, this message translates to:
  /// **'On: your phone shows a notification at this time.'**
  String get medPhoneNotificationOn;

  /// No description provided for @medPhoneNotificationOff.
  ///
  /// In en, this message translates to:
  /// **'Off: the reminder is only listed in the app.'**
  String get medPhoneNotificationOff;

  /// No description provided for @medSaveReminder.
  ///
  /// In en, this message translates to:
  /// **'Save reminder'**
  String get medSaveReminder;

  /// No description provided for @medAddReminderTime.
  ///
  /// In en, this message translates to:
  /// **'Add reminder time'**
  String get medAddReminderTime;

  /// No description provided for @medChangeReminderTime.
  ///
  /// In en, this message translates to:
  /// **'Change reminder time'**
  String get medChangeReminderTime;

  /// No description provided for @medStartDate.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get medStartDate;

  /// No description provided for @medLastDayOfReminders.
  ///
  /// In en, this message translates to:
  /// **'Last day of reminders'**
  String get medLastDayOfReminders;

  /// No description provided for @medEditReminders.
  ///
  /// In en, this message translates to:
  /// **'Edit reminders'**
  String get medEditReminders;

  /// No description provided for @medSuggestedFromPrescription.
  ///
  /// In en, this message translates to:
  /// **'Suggested from the prescription — check with the prescription/doctor.'**
  String get medSuggestedFromPrescription;

  /// No description provided for @medWrittenOnPrescription.
  ///
  /// In en, this message translates to:
  /// **' Written: “{text}”.'**
  String medWrittenOnPrescription(String text);

  /// No description provided for @medMedicineField.
  ///
  /// In en, this message translates to:
  /// **'Medicine'**
  String get medMedicineField;

  /// No description provided for @medMedicineNameMissing.
  ///
  /// In en, this message translates to:
  /// **'Enter the medicine name'**
  String get medMedicineNameMissing;

  /// No description provided for @medDoseOptional.
  ///
  /// In en, this message translates to:
  /// **'Dose (optional)'**
  String get medDoseOptional;

  /// No description provided for @medDoseHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 1 tablet'**
  String get medDoseHint;

  /// No description provided for @medInstructionsOptional.
  ///
  /// In en, this message translates to:
  /// **'Instructions (optional)'**
  String get medInstructionsOptional;

  /// No description provided for @medInstructionsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. after food'**
  String get medInstructionsHint;

  /// No description provided for @medOnlyWhenNeeded.
  ///
  /// In en, this message translates to:
  /// **'Only when needed (SOS)'**
  String get medOnlyWhenNeeded;

  /// No description provided for @medOnlyWhenNeededSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No reminders; the medicine is listed as “as needed”.'**
  String get medOnlyWhenNeededSubtitle;

  /// No description provided for @medReminderTimesSuggested.
  ///
  /// In en, this message translates to:
  /// **'Reminder times (suggested)'**
  String get medReminderTimesSuggested;

  /// No description provided for @medReminderTimes.
  ///
  /// In en, this message translates to:
  /// **'Reminder times'**
  String get medReminderTimes;

  /// No description provided for @medNoTimesYet.
  ///
  /// In en, this message translates to:
  /// **'No times yet. Add the times you take this medicine to get reminders.'**
  String get medNoTimesYet;

  /// No description provided for @medChangeTimeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Change {time}'**
  String medChangeTimeTooltip(String time);

  /// No description provided for @medRemoveTimeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove {time}'**
  String medRemoveTimeTooltip(String time);

  /// No description provided for @medAddTime.
  ///
  /// In en, this message translates to:
  /// **'Add time'**
  String get medAddTime;

  /// No description provided for @medLastDaySuggested.
  ///
  /// In en, this message translates to:
  /// **'Last day (suggested)'**
  String get medLastDaySuggested;

  /// No description provided for @medLastDay.
  ///
  /// In en, this message translates to:
  /// **'Last day'**
  String get medLastDay;

  /// No description provided for @medNoEndDate.
  ///
  /// In en, this message translates to:
  /// **'No end date'**
  String get medNoEndDate;

  /// No description provided for @medRemoveEndDate.
  ///
  /// In en, this message translates to:
  /// **'Remove end date'**
  String get medRemoveEndDate;

  /// No description provided for @medLastDayPassed.
  ///
  /// In en, this message translates to:
  /// **'This last day has passed, so no reminders will be shown.'**
  String get medLastDayPassed;

  /// No description provided for @medSetupDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Reminders repeat what you enter here. They are not medical advice; follow your doctor’s instructions.'**
  String get medSetupDisclaimer;

  /// No description provided for @medDoseHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Dose history — {name}'**
  String medDoseHistoryTitle(String name);

  /// No description provided for @medDoseHistoryLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load the dose history.'**
  String get medDoseHistoryLoadError;

  /// No description provided for @medLastDays.
  ///
  /// In en, this message translates to:
  /// **'Last {days} days'**
  String medLastDays(int days);

  /// No description provided for @medMissedExplanation.
  ///
  /// In en, this message translates to:
  /// **'Missed means the dose was not marked within {hours} hours of its time. Days before reminders were set up or while they were paused are not counted.'**
  String medMissedExplanation(int hours);

  /// No description provided for @medNoDosesYet.
  ///
  /// In en, this message translates to:
  /// **'No doses yet'**
  String get medNoDosesYet;

  /// No description provided for @medNoDosesYetMessage.
  ///
  /// In en, this message translates to:
  /// **'Doses appear here once their time has passed.'**
  String get medNoDosesYetMessage;

  /// No description provided for @medRemindersPaused.
  ///
  /// In en, this message translates to:
  /// **'Reminders paused'**
  String get medRemindersPaused;

  /// No description provided for @medListedAsNeeded.
  ///
  /// In en, this message translates to:
  /// **'Listed as needed — no reminders'**
  String get medListedAsNeeded;

  /// No description provided for @medRemindersAt.
  ///
  /// In en, this message translates to:
  /// **'Reminders: {times}'**
  String medRemindersAt(String times);

  /// No description provided for @medEditRemindersFor.
  ///
  /// In en, this message translates to:
  /// **'Edit reminders for {name}'**
  String medEditRemindersFor(String name);

  /// No description provided for @medRepeatTestSetFor.
  ///
  /// In en, this message translates to:
  /// **'Repeat-test reminder set for {when}'**
  String medRepeatTestSetFor(String when);

  /// No description provided for @medRepeatTestHint.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One reminder to get this test done again, for example in 3 months.} other{One reminder to get all {count} tests in this report done again, for example in 3 months.}}'**
  String medRepeatTestHint(int count);

  /// No description provided for @medRemindRepeatReport.
  ///
  /// In en, this message translates to:
  /// **'Remind me to repeat this report'**
  String get medRemindRepeatReport;

  /// No description provided for @medTodayPrefix.
  ///
  /// In en, this message translates to:
  /// **'Today, {date}'**
  String medTodayPrefix(String date);

  /// No description provided for @medWeekTakenSemantics.
  ///
  /// In en, this message translates to:
  /// **'{line} taken'**
  String medWeekTakenSemantics(String line);

  /// No description provided for @medWeekOf.
  ///
  /// In en, this message translates to:
  /// **'Week of {week}: '**
  String medWeekOf(String week);

  /// No description provided for @medCountOfTotal.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total}'**
  String medCountOfTotal(int count, int total);

  /// No description provided for @medNoDoseHistory.
  ///
  /// In en, this message translates to:
  /// **'No dose history'**
  String get medNoDoseHistory;

  /// No description provided for @medNoDoseHistoryMessage.
  ///
  /// In en, this message translates to:
  /// **'Doses marked in medicine reminders appear here.'**
  String get medNoDoseHistoryMessage;

  /// No description provided for @medEveryone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get medEveryone;

  /// No description provided for @medOnlyPlan.
  ///
  /// In en, this message translates to:
  /// **'Only {name}'**
  String medOnlyPlan(String name);

  /// No description provided for @medDaysCount.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String medDaysCount(int days);

  /// No description provided for @medTakenAndMissedLastDays.
  ///
  /// In en, this message translates to:
  /// **'Taken and missed, last {days} days'**
  String medTakenAndMissedLastDays(int days);

  /// No description provided for @medByMedicine.
  ///
  /// In en, this message translates to:
  /// **'By medicine'**
  String get medByMedicine;

  /// No description provided for @medMissedAndSkipped.
  ///
  /// In en, this message translates to:
  /// **'Missed and skipped'**
  String get medMissedAndSkipped;

  /// No description provided for @medMissedListEmpty.
  ///
  /// In en, this message translates to:
  /// **'Doses that were missed or skipped will be listed here by day.'**
  String get medMissedListEmpty;

  /// No description provided for @medSetRemindersError.
  ///
  /// In en, this message translates to:
  /// **'Unable to set reminders. Please try again.'**
  String get medSetRemindersError;

  /// No description provided for @medNotificationsOffListed.
  ///
  /// In en, this message translates to:
  /// **' Notifications are off for this app, so they are only listed.'**
  String get medNotificationsOffListed;

  /// No description provided for @medTurnedOnReminders.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Turned on 1 reminder.} other{Turned on {count} reminders.}}'**
  String medTurnedOnReminders(int count);

  /// No description provided for @medRemindersSetFromDocument.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 reminder set from this document.} other{{count} reminders set from this document.}}'**
  String medRemindersSetFromDocument(int count);

  /// No description provided for @medReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get medReview;

  /// No description provided for @medUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get medUndo;

  /// No description provided for @medRemindersRemoved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Reminder removed.} other{Reminders removed.}}'**
  String medRemindersRemoved(int count);

  /// No description provided for @medUntilDate.
  ///
  /// In en, this message translates to:
  /// **'until {date}'**
  String medUntilDate(String date);

  /// No description provided for @medTimesNotClear.
  ///
  /// In en, this message translates to:
  /// **'Times are not clear from the prescription. Tap “Set times”.'**
  String get medTimesNotClear;

  /// No description provided for @medFollowUp.
  ///
  /// In en, this message translates to:
  /// **'Follow-up'**
  String get medFollowUp;

  /// No description provided for @medSetRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Set reminders'**
  String get medSetRemindersTitle;

  /// No description provided for @medFoundInRecordReminders.
  ///
  /// In en, this message translates to:
  /// **'Found in this record. Untick anything you do not want; tap an item to change it.'**
  String get medFoundInRecordReminders;

  /// No description provided for @medFoundInRecordFollowUp.
  ///
  /// In en, this message translates to:
  /// **'Found in this record. You can schedule an appointment for it.'**
  String get medFoundInRecordFollowUp;

  /// No description provided for @medTurnOnReminders.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Turn on 1 reminder} other{Turn on {count} reminders}}'**
  String medTurnOnReminders(int count);

  /// No description provided for @medScheduleAppointment.
  ///
  /// In en, this message translates to:
  /// **'Schedule appointment'**
  String get medScheduleAppointment;

  /// No description provided for @medSetTimes.
  ///
  /// In en, this message translates to:
  /// **'Set times'**
  String get medSetTimes;

  /// No description provided for @onboardingWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to {appName}'**
  String onboardingWelcomeTitle(String appName);

  /// No description provided for @onboardingWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Keep all your family’s medical records in one place: reports, prescriptions, bills and scans, sorted by person and date.'**
  String get onboardingWelcomeBody;

  /// No description provided for @onboardingPrivateTitle.
  ///
  /// In en, this message translates to:
  /// **'Private by design'**
  String get onboardingPrivateTitle;

  /// No description provided for @onboardingPrivateBodyCloud.
  ///
  /// In en, this message translates to:
  /// **'Your records are stored only on this phone, encrypted. There is no account. Documents are read on the phone. A document is sent away for reading only when you choose “Read with cloud AI” for it.'**
  String get onboardingPrivateBodyCloud;

  /// No description provided for @onboardingPrivateBodyLocal.
  ///
  /// In en, this message translates to:
  /// **'Your records are stored only on this phone, encrypted. There is no account and nothing is uploaded. Documents are read on the phone.'**
  String get onboardingPrivateBodyLocal;

  /// No description provided for @onboardingAdviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Not medical advice'**
  String get onboardingAdviceTitle;

  /// No description provided for @onboardingAdviceBody.
  ///
  /// In en, this message translates to:
  /// **'{appName} stores and organises what your documents say. It does not diagnose or give medical advice. Always check with your doctor.'**
  String onboardingAdviceBody(String appName);

  /// No description provided for @onboardingSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Who is this for?'**
  String get onboardingSetupTitle;

  /// No description provided for @onboardingSetupBody.
  ///
  /// In en, this message translates to:
  /// **'Add yourself to start. You can add family members later.'**
  String get onboardingSetupBody;

  /// No description provided for @onboardingSetupDoneBody.
  ///
  /// In en, this message translates to:
  /// **'You can add family members any time.'**
  String get onboardingSetupDoneBody;

  /// Name saved for the user when they leave the name field empty.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get onboardingDefaultMeName;

  /// No description provided for @onboardingAddMeFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not add you. You can do this later.'**
  String get onboardingAddMeFailed;

  /// No description provided for @onboardingPageOf.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {count}'**
  String onboardingPageOf(int page, int count);

  /// No description provided for @onboardingStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {count}'**
  String onboardingStepOf(int step, int count);

  /// No description provided for @onboardingGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingGetStarted;

  /// No description provided for @onboardingAdded.
  ///
  /// In en, this message translates to:
  /// **'Added {name}'**
  String onboardingAdded(String name);

  /// No description provided for @onboardingNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Your name (optional)'**
  String get onboardingNameLabel;

  /// No description provided for @onboardingNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Priya'**
  String get onboardingNameHint;

  /// No description provided for @onboardingAdding.
  ///
  /// In en, this message translates to:
  /// **'Adding…'**
  String get onboardingAdding;

  /// No description provided for @onboardingAddMe.
  ///
  /// In en, this message translates to:
  /// **'Add me'**
  String get onboardingAddMe;

  /// No description provided for @onboardingLockOn.
  ///
  /// In en, this message translates to:
  /// **'App lock is on'**
  String get onboardingLockOn;

  /// No description provided for @onboardingLockBody.
  ///
  /// In en, this message translates to:
  /// **'Optional: ask for your fingerprint, face or phone PIN each time the app opens.'**
  String get onboardingLockBody;

  /// No description provided for @onboardingLockTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on app lock'**
  String get onboardingLockTurnOn;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsLanguageHeader.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageHeader;

  /// Kept in both languages in every locale so it can always be found.
  ///
  /// In en, this message translates to:
  /// **'Language / மொழி'**
  String get languageRowTitle;

  /// No description provided for @settingsPrivacyHeader.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settingsPrivacyHeader;

  /// No description provided for @settingsRemindersHeader.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get settingsRemindersHeader;

  /// No description provided for @settingsSecurityHeader.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get settingsSecurityHeader;

  /// No description provided for @settingsCloudHeader.
  ///
  /// In en, this message translates to:
  /// **'Reading documents with AI'**
  String get settingsCloudHeader;

  /// No description provided for @settingsAboutHeader.
  ///
  /// In en, this message translates to:
  /// **'About & privacy'**
  String get settingsAboutHeader;

  /// No description provided for @privacyCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Your records stay on this phone.'**
  String get privacyCardTitle;

  /// No description provided for @privacyPointEncrypted.
  ///
  /// In en, this message translates to:
  /// **'Records and document files are kept in this app’s private storage and are encrypted (locked) on this phone. The keys are kept in the phone’s secure key storage.'**
  String get privacyPointEncrypted;

  /// No description provided for @privacyPointNoBackups.
  ///
  /// In en, this message translates to:
  /// **'They are not included in phone or cloud backups. There is no account.'**
  String get privacyPointNoBackups;

  /// No description provided for @privacyPointUploadCloud.
  ///
  /// In en, this message translates to:
  /// **'Nothing is uploaded unless you tap “Read with cloud AI” for a document and agree. Then only that document’s text (or its photo, if the text cannot be read) is sent to this app’s cloud AI service to be read. The app does not store it.'**
  String get privacyPointUploadCloud;

  /// No description provided for @privacyPointUploadNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing is uploaded: reading and organising documents happens only on this phone.'**
  String get privacyPointUploadNone;

  /// No description provided for @privacyPointBackupPassword.
  ///
  /// In en, this message translates to:
  /// **'Backups you make are locked with your password. Anyone who knows the password can open them.'**
  String get privacyPointBackupPassword;

  /// No description provided for @privacyPointRooted.
  ///
  /// In en, this message translates to:
  /// **'Encryption cannot protect records on a rooted, jailbroken or otherwise compromised phone.'**
  String get privacyPointRooted;

  /// No description provided for @privacyTechnical.
  ///
  /// In en, this message translates to:
  /// **'Technical details: database encrypted with SQLCipher, each document file with AES-256; keys protected by Android Keystore / iOS Keychain.'**
  String get privacyTechnical;

  /// No description provided for @cloudAiHeader.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI'**
  String get cloudAiHeader;

  /// No description provided for @cloudAiTitle.
  ///
  /// In en, this message translates to:
  /// **'Read with cloud AI (optional)'**
  String get cloudAiTitle;

  /// No description provided for @cloudAiWhat.
  ///
  /// In en, this message translates to:
  /// **'When the built-in reading misses details or a photo is hard to read, you can ask a cloud AI to read that one document and suggest the details. You still review and confirm everything before it is saved.'**
  String get cloudAiWhat;

  /// No description provided for @cloudAiWhen.
  ///
  /// In en, this message translates to:
  /// **'It is used only when you tap “Read with cloud AI” (or “Read handwriting with cloud AI”) on a document. Nothing is sent automatically.'**
  String get cloudAiWhen;

  /// No description provided for @cloudAiSent.
  ///
  /// In en, this message translates to:
  /// **'What is sent: only the text read from the document on this phone, or, when that text is unusable or the document looks handwritten or scanned, the photo or pictures of its pages (up to 6). It goes to this app’s cloud AI service, which passes it to an AI provider chosen by the app owner. The app does not store it.'**
  String get cloudAiSent;

  /// No description provided for @cloudAiAskTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask before sending handwriting'**
  String get cloudAiAskTitle;

  /// No description provided for @cloudAiAskSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show what will be sent and to whom before page pictures leave this phone (recommended).'**
  String get cloudAiAskSubtitle;

  /// No description provided for @todayTitle.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayTitle;

  /// No description provided for @todayTitleFor.
  ///
  /// In en, this message translates to:
  /// **'Today — {name}'**
  String todayTitleFor(String name);

  /// No description provided for @todayLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load today’s plan.'**
  String get todayLoadError;

  /// No description provided for @todayEveryone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get todayEveryone;

  /// No description provided for @todayMedicinesToday.
  ///
  /// In en, this message translates to:
  /// **'Medicines today'**
  String get todayMedicinesToday;

  /// No description provided for @todayNoMedicineReminders.
  ///
  /// In en, this message translates to:
  /// **'No medicine reminders today'**
  String get todayNoMedicineReminders;

  /// No description provided for @todayNoMedicineRemindersMessage.
  ///
  /// In en, this message translates to:
  /// **'Medicines with reminder times show here, with buttons to mark them taken.'**
  String get todayNoMedicineRemindersMessage;

  /// No description provided for @todaySetMedicineReminders.
  ///
  /// In en, this message translates to:
  /// **'Set medicine reminders'**
  String get todaySetMedicineReminders;

  /// No description provided for @todayNotAssignedToAnyone.
  ///
  /// In en, this message translates to:
  /// **'Not assigned to anyone'**
  String get todayNotAssignedToAnyone;

  /// No description provided for @todayNotAssigned.
  ///
  /// In en, this message translates to:
  /// **'Not assigned'**
  String get todayNotAssigned;

  /// No description provided for @todayThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get todayThisWeek;

  /// No description provided for @todayNextAppointment.
  ///
  /// In en, this message translates to:
  /// **'Next appointment'**
  String get todayNextAppointment;

  /// No description provided for @todayDueSoon.
  ///
  /// In en, this message translates to:
  /// **'Due soon'**
  String get todayDueSoon;

  /// No description provided for @todayNoRepeatTestsDue.
  ///
  /// In en, this message translates to:
  /// **'No repeat tests due in the next {days} days.'**
  String todayNoRepeatTestsDue(int days);

  /// No description provided for @todayRepeatTestWasDue.
  ///
  /// In en, this message translates to:
  /// **'Repeat test · was due on {date}'**
  String todayRepeatTestWasDue(String date);

  /// No description provided for @todayRepeatTestDueOn.
  ///
  /// In en, this message translates to:
  /// **'Repeat test · due on {date}'**
  String todayRepeatTestDueOn(String date);

  /// No description provided for @todayRepeatTestDueRelative.
  ///
  /// In en, this message translates to:
  /// **'Repeat test · due {when} ({date})'**
  String todayRepeatTestDueRelative(String when, String date);

  /// No description provided for @todayOpenMissedSemantics.
  ///
  /// In en, this message translates to:
  /// **'{line}. Open missed doses'**
  String todayOpenMissedSemantics(String line);

  /// No description provided for @todayOpenMissedSemanticsFor.
  ///
  /// In en, this message translates to:
  /// **'{name}: {line}. Open missed doses'**
  String todayOpenMissedSemanticsFor(String name, String line);

  /// No description provided for @todaySaveError.
  ///
  /// In en, this message translates to:
  /// **'Unable to save. Please try again.'**
  String get todaySaveError;

  /// No description provided for @todayUndoError.
  ///
  /// In en, this message translates to:
  /// **'Unable to undo. Please try again.'**
  String get todayUndoError;

  /// No description provided for @todayMarkTaken.
  ///
  /// In en, this message translates to:
  /// **'Mark {name} at {time} as taken'**
  String todayMarkTaken(String name, String time);

  /// No description provided for @todayTakenButton.
  ///
  /// In en, this message translates to:
  /// **'Taken'**
  String get todayTakenButton;

  /// No description provided for @todayMarkSkipped.
  ///
  /// In en, this message translates to:
  /// **'Mark {name} at {time} as skipped'**
  String todayMarkSkipped(String name, String time);

  /// No description provided for @todaySkipButton.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get todaySkipButton;

  /// No description provided for @todayUndoDose.
  ///
  /// In en, this message translates to:
  /// **'Undo {name} at {time}'**
  String todayUndoDose(String name, String time);

  /// No description provided for @todayUndoButton.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get todayUndoButton;

  /// No description provided for @todayTimeNotSet.
  ///
  /// In en, this message translates to:
  /// **'Time not set'**
  String get todayTimeNotSet;

  /// No description provided for @todayForPerson.
  ///
  /// In en, this message translates to:
  /// **'For {name}'**
  String todayForPerson(String name);

  /// No description provided for @todayView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get todayView;

  /// No description provided for @todayNoUpcomingAppointments.
  ///
  /// In en, this message translates to:
  /// **'No upcoming appointments'**
  String get todayNoUpcomingAppointments;

  /// No description provided for @todayAddReport.
  ///
  /// In en, this message translates to:
  /// **'Add a report'**
  String get todayAddReport;

  /// No description provided for @todayAddReportText.
  ///
  /// In en, this message translates to:
  /// **'Take a photo of a prescription or lab report, or pick a PDF.'**
  String get todayAddReportText;

  /// No description provided for @todaySetRemindersText.
  ///
  /// In en, this message translates to:
  /// **'Get a reminder at each time, and mark doses taken here.'**
  String get todaySetRemindersText;

  /// No description provided for @todayAddAppointment.
  ///
  /// In en, this message translates to:
  /// **'Add an appointment'**
  String get todayAddAppointment;

  /// No description provided for @todayAddAppointmentText.
  ///
  /// In en, this message translates to:
  /// **'Keep the next doctor visit in one place.'**
  String get todayAddAppointmentText;

  /// No description provided for @todayWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome! Let’s get started'**
  String get todayWelcome;

  /// No description provided for @todayThreeSteps.
  ///
  /// In en, this message translates to:
  /// **'Three simple steps. You can do them in any order.'**
  String get todayThreeSteps;

  /// No description provided for @todayStep.
  ///
  /// In en, this message translates to:
  /// **'Step {step}: {title}'**
  String todayStep(int step, String title);

  /// No description provided for @trendsTitle.
  ///
  /// In en, this message translates to:
  /// **'Trends'**
  String get trendsTitle;

  /// No description provided for @trendsTestResultsTab.
  ///
  /// In en, this message translates to:
  /// **'Test results'**
  String get trendsTestResultsTab;

  /// No description provided for @trendsMedicinesTakenTab.
  ///
  /// In en, this message translates to:
  /// **'Medicines taken'**
  String get trendsMedicinesTakenTab;

  /// No description provided for @trendsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load your records.'**
  String get trendsLoadError;

  /// No description provided for @trendsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No trends yet'**
  String get trendsEmptyTitle;

  /// No description provided for @trendsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'You will see a chart here when the same test, with a number result, is in two or more reports that have a date.'**
  String get trendsEmptyMessage;

  /// No description provided for @trendsAddRecord.
  ///
  /// In en, this message translates to:
  /// **'Add record'**
  String get trendsAddRecord;

  /// No description provided for @trendsFootnote.
  ///
  /// In en, this message translates to:
  /// **'Only results written as plain numbers in dated reports are shown. Reference ranges can differ between labs.'**
  String get trendsFootnote;

  /// No description provided for @trendsDiscussWithDoctor.
  ///
  /// In en, this message translates to:
  /// **'Discuss results with your doctor.'**
  String get trendsDiscussWithDoctor;

  /// No description provided for @trendsResultsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 result} other{{count} results}}'**
  String trendsResultsCount(int count);

  /// No description provided for @trendsShadedRange.
  ///
  /// In en, this message translates to:
  /// **'Shaded: reference range on the latest report ({range})'**
  String trendsShadedRange(String range);

  /// No description provided for @trendsLatestRange.
  ///
  /// In en, this message translates to:
  /// **'Latest reference range: {range}'**
  String trendsLatestRange(String range);

  /// No description provided for @trendsChartSemantics.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Chart of {name}: 1 result from {from} to {to}. Values are listed below.} other{Chart of {name}: {count} results from {from} to {to}. Values are listed below.}}'**
  String trendsChartSemantics(String name, int count, String from, String to);

  /// No description provided for @trendsDoseHistoryLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load the dose history.'**
  String get trendsDoseHistoryLoadError;

  /// No description provided for @trendsEveryone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get trendsEveryone;

  /// No description provided for @trendsNoDosesTitle.
  ///
  /// In en, this message translates to:
  /// **'No doses to show yet'**
  String get trendsNoDosesTitle;

  /// No description provided for @trendsNoDosesMessage.
  ///
  /// In en, this message translates to:
  /// **'Each medicine with reminder times shows here, with how many doses were taken each week.'**
  String get trendsNoDosesMessage;

  /// No description provided for @trendsForPerson.
  ///
  /// In en, this message translates to:
  /// **'For {name}'**
  String trendsForPerson(String name);

  /// No description provided for @trendsDosesEachWeek.
  ///
  /// In en, this message translates to:
  /// **'Doses taken each week (Monday to Sunday)'**
  String get trendsDosesEachWeek;

  /// No description provided for @trendsWeeksFootnote.
  ///
  /// In en, this message translates to:
  /// **'Weeks with no doses due are left out. A dose not marked within {hours} hours of its time counts as missed.'**
  String trendsWeeksFootnote(int hours);

  /// No description provided for @trendsPage.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String trendsPage(int page);

  /// No description provided for @trendsSpecimen.
  ///
  /// In en, this message translates to:
  /// **'Specimen: {specimen}'**
  String trendsSpecimen(String specimen);

  /// No description provided for @trendsMethod.
  ///
  /// In en, this message translates to:
  /// **'Method: {method}'**
  String trendsMethod(String method);

  /// No description provided for @trendsAnotherResult.
  ///
  /// In en, this message translates to:
  /// **'Another result for this test is listed too'**
  String get trendsAnotherResult;

  /// No description provided for @trendsAlsoPrintedOn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Also printed on page {pages}} other{Also printed on pages {pages}}}'**
  String trendsAlsoPrintedOn(int count, String pages);

  /// No description provided for @trendsPrintedTimes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =2{Printed twice in this report} other{Printed {count} times in this report}}'**
  String trendsPrintedTimes(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ta'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ta':
      return AppLocalizationsTa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

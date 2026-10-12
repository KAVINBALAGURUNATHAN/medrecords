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

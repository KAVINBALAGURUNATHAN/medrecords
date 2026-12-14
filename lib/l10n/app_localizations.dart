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

  /// No description provided for @reminderOffsetSameDay.
  ///
  /// In en, this message translates to:
  /// **'Same day'**
  String get reminderOffsetSameDay;

  /// No description provided for @reminderOffsetDayBefore.
  ///
  /// In en, this message translates to:
  /// **'1 day before'**
  String get reminderOffsetDayBefore;

  /// No description provided for @reminderOffsetCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get reminderOffsetCustom;

  /// No description provided for @apptReminderOff.
  ///
  /// In en, this message translates to:
  /// **'Reminder off'**
  String get apptReminderOff;

  /// No description provided for @apptReminderSummarySameDay.
  ///
  /// In en, this message translates to:
  /// **'Reminder: same day, {time}'**
  String apptReminderSummarySameDay(String time);

  /// No description provided for @apptReminderSummaryDayBefore.
  ///
  /// In en, this message translates to:
  /// **'Reminder: 1 day before, {time}'**
  String apptReminderSummaryDayBefore(String time);

  /// No description provided for @apptReminderSummaryCustom.
  ///
  /// In en, this message translates to:
  /// **'Reminder: {date}, {time}'**
  String apptReminderSummaryCustom(String date, String time);

  /// Inside the appointment notification: 'Appointment today'.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get apptNotifWhenToday;

  /// No description provided for @apptNotifWhenTomorrow.
  ///
  /// In en, this message translates to:
  /// **'tomorrow'**
  String get apptNotifWhenTomorrow;

  /// No description provided for @apptNotifWhenOn.
  ///
  /// In en, this message translates to:
  /// **'on {date}'**
  String apptNotifWhenOn(String date);

  /// Notification text. {who} is empty or ' (Dr. A, City Hospital)'.
  ///
  /// In en, this message translates to:
  /// **'Appointment {when}{who}.'**
  String apptNotifBody(String when, String who);

  /// No description provided for @apptNotifBodyAt.
  ///
  /// In en, this message translates to:
  /// **'Appointment {when} at {time}{who}.'**
  String apptNotifBodyAt(String when, String time, String who);

  /// No description provided for @apptWarnBeforeDocTitle.
  ///
  /// In en, this message translates to:
  /// **'Before the document date'**
  String get apptWarnBeforeDocTitle;

  /// No description provided for @apptWarnBeforeDoc.
  ///
  /// In en, this message translates to:
  /// **'This visit is before the document date ({date}). Save anyway?'**
  String apptWarnBeforeDoc(String date);

  /// No description provided for @apptSaveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Save anyway'**
  String get apptSaveAnyway;

  /// No description provided for @apptWarnPastTitle.
  ///
  /// In en, this message translates to:
  /// **'Date has passed'**
  String get apptWarnPastTitle;

  /// No description provided for @apptWarnPast.
  ///
  /// In en, this message translates to:
  /// **'This date has passed. Save as a past visit?'**
  String get apptWarnPast;

  /// No description provided for @apptSaveAsPast.
  ///
  /// In en, this message translates to:
  /// **'Save as past'**
  String get apptSaveAsPast;

  /// No description provided for @apptReminderPassed.
  ///
  /// In en, this message translates to:
  /// **'The reminder time has already passed; no notification will be sent.'**
  String get apptReminderPassed;

  /// No description provided for @apptDateNotSpecified.
  ///
  /// In en, this message translates to:
  /// **'date not specified'**
  String get apptDateNotSpecified;

  /// Default notes of an appointment scheduled from a document.
  ///
  /// In en, this message translates to:
  /// **'Follow-up from {source}'**
  String apptFollowUpFrom(String source);

  /// No description provided for @apptSuggestionNote.
  ///
  /// In en, this message translates to:
  /// **'Suggested date. {basis}. Check it with your doctor.'**
  String apptSuggestionNote(String basis);

  /// No description provided for @apptNextVisit.
  ///
  /// In en, this message translates to:
  /// **'Next visit: {when}'**
  String apptNextVisit(String when);

  /// No description provided for @apptSuggestedDate.
  ///
  /// In en, this message translates to:
  /// **'Suggested: {date}'**
  String apptSuggestedDate(String date);

  /// No description provided for @apptSuggestionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Suggested date not available — the document date is not known'**
  String get apptSuggestionUnavailable;

  /// No description provided for @apptFollowUp.
  ///
  /// In en, this message translates to:
  /// **'Follow-up'**
  String get apptFollowUp;

  /// No description provided for @apptAsWritten.
  ///
  /// In en, this message translates to:
  /// **'As written: “{text}”'**
  String apptAsWritten(String text);

  /// No description provided for @apptCheckOriginal.
  ///
  /// In en, this message translates to:
  /// **'Check this against the original document.'**
  String get apptCheckOriginal;

  /// No description provided for @apptSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule a visit'**
  String get apptSchedule;

  /// No description provided for @apptNoFollowUp.
  ///
  /// In en, this message translates to:
  /// **'No next visit written on this record'**
  String get apptNoFollowUp;

  /// No description provided for @apptScheduled.
  ///
  /// In en, this message translates to:
  /// **'Visit scheduled: {when}'**
  String apptScheduled(String when);

  /// No description provided for @apptViewAppointment.
  ///
  /// In en, this message translates to:
  /// **'View scheduled visit'**
  String get apptViewAppointment;

  /// No description provided for @apptTitle.
  ///
  /// In en, this message translates to:
  /// **'Visit Schedule'**
  String get apptTitle;

  /// No description provided for @apptNew.
  ///
  /// In en, this message translates to:
  /// **'Schedule a visit'**
  String get apptNew;

  /// No description provided for @apptNewTooltip.
  ///
  /// In en, this message translates to:
  /// **'Schedule a new doctor visit'**
  String get apptNewTooltip;

  /// No description provided for @apptLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load your Visit Schedule.'**
  String get apptLoadError;

  /// No description provided for @apptEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No visits scheduled yet'**
  String get apptEmptyTitle;

  /// No description provided for @apptEmptyFor.
  ///
  /// In en, this message translates to:
  /// **'No visits scheduled for {name}'**
  String apptEmptyFor(String name);

  /// No description provided for @apptEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Schedule a doctor visit here, or open a record and tap “Schedule a visit”.'**
  String get apptEmptyMessage;

  /// No description provided for @apptUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get apptUpcoming;

  /// No description provided for @apptPast.
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get apptPast;

  /// No description provided for @apptNoUpcoming.
  ///
  /// In en, this message translates to:
  /// **'No upcoming visits.'**
  String get apptNoUpcoming;

  /// No description provided for @apptTimeNotSet.
  ///
  /// In en, this message translates to:
  /// **'Time not set'**
  String get apptTimeNotSet;

  /// No description provided for @apptForPerson.
  ///
  /// In en, this message translates to:
  /// **'For {name}'**
  String apptForPerson(String name);

  /// No description provided for @apptNoReminder.
  ///
  /// In en, this message translates to:
  /// **'No reminder'**
  String get apptNoReminder;

  /// No description provided for @apptViewOn.
  ///
  /// In en, this message translates to:
  /// **'View visit on {date}'**
  String apptViewOn(String date);

  /// No description provided for @apptView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get apptView;

  /// No description provided for @apptDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this scheduled visit?'**
  String get apptDeleteTitle;

  /// No description provided for @apptDeleteWithReminder.
  ///
  /// In en, this message translates to:
  /// **'The scheduled visit and its reminder will be removed. Your records are not changed.'**
  String get apptDeleteWithReminder;

  /// No description provided for @apptDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The scheduled visit will be removed. Your records are not changed.'**
  String get apptDeleteMessage;

  /// No description provided for @apptDeleted.
  ///
  /// In en, this message translates to:
  /// **'Scheduled visit deleted.'**
  String get apptDeleted;

  /// No description provided for @apptDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to delete. Please try again.'**
  String get apptDeleteFailed;

  /// No description provided for @apptLoadOneError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load this scheduled visit.'**
  String get apptLoadOneError;

  /// No description provided for @apptSingle.
  ///
  /// In en, this message translates to:
  /// **'Scheduled visit'**
  String get apptSingle;

  /// No description provided for @apptNotFound.
  ///
  /// In en, this message translates to:
  /// **'Scheduled visit not found'**
  String get apptNotFound;

  /// No description provided for @apptMaybeDeleted.
  ///
  /// In en, this message translates to:
  /// **'It may have been deleted.'**
  String get apptMaybeDeleted;

  /// No description provided for @apptDoctor.
  ///
  /// In en, this message translates to:
  /// **'Doctor'**
  String get apptDoctor;

  /// No description provided for @apptHospital.
  ///
  /// In en, this message translates to:
  /// **'Hospital / clinic'**
  String get apptHospital;

  /// No description provided for @apptNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get apptNotes;

  /// No description provided for @apptEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit scheduled visit'**
  String get apptEdit;

  /// No description provided for @apptMoreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get apptMoreOptions;

  /// No description provided for @apptDeleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete scheduled visit'**
  String get apptDeleteAction;

  /// No description provided for @apptNoReminderSet.
  ///
  /// In en, this message translates to:
  /// **'No reminder set'**
  String get apptNoReminderSet;

  /// No description provided for @apptSetReminder.
  ///
  /// In en, this message translates to:
  /// **'Set reminder'**
  String get apptSetReminder;

  /// No description provided for @apptChangeReminder.
  ///
  /// In en, this message translates to:
  /// **'Change reminder'**
  String get apptChangeReminder;

  /// No description provided for @apptSourceDeleted.
  ///
  /// In en, this message translates to:
  /// **'Source document deleted'**
  String get apptSourceDeleted;

  /// No description provided for @apptAddedByYou.
  ///
  /// In en, this message translates to:
  /// **'Added by you (no source document)'**
  String get apptAddedByYou;

  /// No description provided for @apptOpenRecord.
  ///
  /// In en, this message translates to:
  /// **'Open record'**
  String get apptOpenRecord;

  /// No description provided for @apptViewOriginal.
  ///
  /// In en, this message translates to:
  /// **'View original document'**
  String get apptViewOriginal;

  /// No description provided for @apptDateHelp.
  ///
  /// In en, this message translates to:
  /// **'Visit date'**
  String get apptDateHelp;

  /// No description provided for @apptTimeHelp.
  ///
  /// In en, this message translates to:
  /// **'Visit time'**
  String get apptTimeHelp;

  /// No description provided for @apptReminderTimeHelp.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get apptReminderTimeHelp;

  /// No description provided for @apptReminderDateHelp.
  ///
  /// In en, this message translates to:
  /// **'Reminder date'**
  String get apptReminderDateHelp;

  /// No description provided for @apptSaved.
  ///
  /// In en, this message translates to:
  /// **'Visit scheduled.'**
  String get apptSaved;

  /// No description provided for @apptChangesSaved.
  ///
  /// In en, this message translates to:
  /// **'Changes saved.'**
  String get apptChangesSaved;

  /// No description provided for @apptNotificationsOff.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for this app, so the reminder is only listed here.'**
  String get apptNotificationsOff;

  /// No description provided for @apptSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to save. Please try again.'**
  String get apptSaveFailed;

  /// No description provided for @apptDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get apptDate;

  /// No description provided for @apptChooseADate.
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get apptChooseADate;

  /// No description provided for @apptChooseDate.
  ///
  /// In en, this message translates to:
  /// **'Choose date'**
  String get apptChooseDate;

  /// No description provided for @apptChangeDate.
  ///
  /// In en, this message translates to:
  /// **'Change date'**
  String get apptChangeDate;

  /// No description provided for @apptDateError.
  ///
  /// In en, this message translates to:
  /// **'Choose the visit date.'**
  String get apptDateError;

  /// No description provided for @apptTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get apptTime;

  /// No description provided for @apptNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get apptNotSet;

  /// No description provided for @apptSetTime.
  ///
  /// In en, this message translates to:
  /// **'Set time'**
  String get apptSetTime;

  /// No description provided for @apptChangeTime.
  ///
  /// In en, this message translates to:
  /// **'Change time'**
  String get apptChangeTime;

  /// No description provided for @apptClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get apptClear;

  /// No description provided for @apptChangePerson.
  ///
  /// In en, this message translates to:
  /// **'Change family member'**
  String get apptChangePerson;

  /// No description provided for @apptSave.
  ///
  /// In en, this message translates to:
  /// **'Save visit'**
  String get apptSave;

  /// No description provided for @apptReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get apptReminder;

  /// No description provided for @apptReminderOnSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A notification before the visit'**
  String get apptReminderOnSubtitle;

  /// No description provided for @apptOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get apptOff;

  /// No description provided for @apptChooseDateTime.
  ///
  /// In en, this message translates to:
  /// **'Choose date and time'**
  String get apptChooseDateTime;

  /// No description provided for @apptReminderTimeIs.
  ///
  /// In en, this message translates to:
  /// **'Reminder time: {time}'**
  String apptReminderTimeIs(String time);

  /// No description provided for @apptOnTheDay.
  ///
  /// In en, this message translates to:
  /// **'On the day of the visit'**
  String get apptOnTheDay;

  /// No description provided for @apptTheDayBefore.
  ///
  /// In en, this message translates to:
  /// **'The day before'**
  String get apptTheDayBefore;

  /// No description provided for @peopleAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get peopleAll;

  /// No description provided for @peopleUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get peopleUnassigned;

  /// No description provided for @peopleUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get peopleUnknown;

  /// No description provided for @peopleFamilyMember.
  ///
  /// In en, this message translates to:
  /// **'Family member'**
  String get peopleFamilyMember;

  /// No description provided for @peopleAddPerson.
  ///
  /// In en, this message translates to:
  /// **'Add person'**
  String get peopleAddPerson;

  /// No description provided for @peopleAddTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add a family member'**
  String get peopleAddTooltip;

  /// No description provided for @peopleEditPeople.
  ///
  /// In en, this message translates to:
  /// **'Edit people'**
  String get peopleEditPeople;

  /// No description provided for @peopleEditTooltip.
  ///
  /// In en, this message translates to:
  /// **'Rename or remove family members'**
  String get peopleEditTooltip;

  /// No description provided for @peopleAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add family member'**
  String get peopleAddTitle;

  /// No description provided for @peopleEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit family member'**
  String get peopleEditTitle;

  /// No description provided for @peopleName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get peopleName;

  /// No description provided for @peopleEnterName.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get peopleEnterName;

  /// No description provided for @peopleRelationOptional.
  ///
  /// In en, this message translates to:
  /// **'Relation (optional)'**
  String get peopleRelationOptional;

  /// No description provided for @peopleRelationHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Me, Mother'**
  String get peopleRelationHint;

  /// No description provided for @peopleRelationTooltip.
  ///
  /// In en, this message translates to:
  /// **'Relation: {relation}'**
  String peopleRelationTooltip(String relation);

  /// Relation suggestion; the shown label is stored as typed.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get relationMe;

  /// No description provided for @relationMother.
  ///
  /// In en, this message translates to:
  /// **'Mother'**
  String get relationMother;

  /// No description provided for @relationFather.
  ///
  /// In en, this message translates to:
  /// **'Father'**
  String get relationFather;

  /// No description provided for @relationGrandmother.
  ///
  /// In en, this message translates to:
  /// **'Grandmother'**
  String get relationGrandmother;

  /// No description provided for @relationGrandfather.
  ///
  /// In en, this message translates to:
  /// **'Grandfather'**
  String get relationGrandfather;

  /// No description provided for @relationSpouse.
  ///
  /// In en, this message translates to:
  /// **'Spouse'**
  String get relationSpouse;

  /// No description provided for @relationSon.
  ///
  /// In en, this message translates to:
  /// **'Son'**
  String get relationSon;

  /// No description provided for @relationDaughter.
  ///
  /// In en, this message translates to:
  /// **'Daughter'**
  String get relationDaughter;

  /// No description provided for @relationBrother.
  ///
  /// In en, this message translates to:
  /// **'Brother'**
  String get relationBrother;

  /// No description provided for @relationSister.
  ///
  /// In en, this message translates to:
  /// **'Sister'**
  String get relationSister;

  /// No description provided for @peopleAddFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to add this person. Please try again.'**
  String get peopleAddFailed;

  /// No description provided for @peopleDuplicateName.
  ///
  /// In en, this message translates to:
  /// **'This person already exists. Please select the existing family member instead.'**
  String get peopleDuplicateName;

  /// No description provided for @peopleDuplicatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Family members with the same name'**
  String get peopleDuplicatesTitle;

  /// No description provided for @peopleDuplicatesGroup.
  ///
  /// In en, this message translates to:
  /// **'Same name: {names}'**
  String peopleDuplicatesGroup(String names);

  /// No description provided for @peopleDuplicatesHint.
  ///
  /// In en, this message translates to:
  /// **'Rename or remove one of them. Their records are kept.'**
  String get peopleDuplicatesHint;

  /// No description provided for @peopleFamilyMembers.
  ///
  /// In en, this message translates to:
  /// **'Family members'**
  String get peopleFamilyMembers;

  /// No description provided for @peopleRemovingNote.
  ///
  /// In en, this message translates to:
  /// **'Removing a person keeps their records; they move to Unassigned.'**
  String get peopleRemovingNote;

  /// No description provided for @peopleRename.
  ///
  /// In en, this message translates to:
  /// **'Rename {name}'**
  String peopleRename(String name);

  /// No description provided for @peopleRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String peopleRemove(String name);

  /// No description provided for @peopleRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String peopleRemoveTitle(String name);

  /// No description provided for @peopleRemoveMessage.
  ///
  /// In en, this message translates to:
  /// **'Their records stay in the app and move to Unassigned. Their emergency card, if any, is deleted.'**
  String get peopleRemoveMessage;

  /// No description provided for @peopleSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get peopleSelected;

  /// No description provided for @peopleWhoseRecord.
  ///
  /// In en, this message translates to:
  /// **'Whose record is this?'**
  String get peopleWhoseRecord;

  /// No description provided for @emergCallFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the phone app. The number is shown on the card.'**
  String get emergCallFailed;

  /// No description provided for @emergShareTitle.
  ///
  /// In en, this message translates to:
  /// **'Share card'**
  String get emergShareTitle;

  /// No description provided for @emergShareIntro.
  ///
  /// In en, this message translates to:
  /// **'This is the text that will be shared. You choose the app and the person in the next step. MedRecords uploads nothing.'**
  String get emergShareIntro;

  /// No description provided for @emergShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get emergShare;

  /// No description provided for @emergShareSubject.
  ///
  /// In en, this message translates to:
  /// **'Emergency information'**
  String get emergShareSubject;

  /// No description provided for @emergCopyTitle.
  ///
  /// In en, this message translates to:
  /// **'Copy to phone\'s emergency info'**
  String get emergCopyTitle;

  /// No description provided for @emergCopyIntro.
  ///
  /// In en, this message translates to:
  /// **'MedRecords cannot change your phone\'s emergency information. Copy this text and paste it there yourself:'**
  String get emergCopyIntro;

  /// No description provided for @emergCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get emergCopy;

  /// No description provided for @emergCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied. Now paste it into your phone\'s emergency information.'**
  String get emergCopied;

  /// No description provided for @emergLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load the emergency card.'**
  String get emergLoadError;

  /// No description provided for @emergNoPeopleTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a family member first'**
  String get emergNoPeopleTitle;

  /// No description provided for @emergNoPeopleMessage.
  ///
  /// In en, this message translates to:
  /// **'An emergency card belongs to one person. Add yourself (relation \"Me\") or a family member.'**
  String get emergNoPeopleMessage;

  /// No description provided for @emergWhoseCard.
  ///
  /// In en, this message translates to:
  /// **'Whose card'**
  String get emergWhoseCard;

  /// No description provided for @emergFillIn.
  ///
  /// In en, this message translates to:
  /// **'Fill in emergency card'**
  String get emergFillIn;

  /// No description provided for @emergEditCard.
  ///
  /// In en, this message translates to:
  /// **'Edit card'**
  String get emergEditCard;

  /// No description provided for @emergTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency card'**
  String get emergTitle;

  /// No description provided for @emergEditTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit emergency card'**
  String get emergEditTooltip;

  /// No description provided for @emergHeader.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get emergHeader;

  /// No description provided for @emergAge.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get emergAge;

  /// No description provided for @emergSex.
  ///
  /// In en, this message translates to:
  /// **'Sex'**
  String get emergSex;

  /// No description provided for @emergBloodGroup.
  ///
  /// In en, this message translates to:
  /// **'Blood group'**
  String get emergBloodGroup;

  /// No description provided for @emergConditions.
  ///
  /// In en, this message translates to:
  /// **'Conditions'**
  String get emergConditions;

  /// No description provided for @emergCurrentMedicines.
  ///
  /// In en, this message translates to:
  /// **'Current medicines'**
  String get emergCurrentMedicines;

  /// No description provided for @emergRecentlyPrescribed.
  ///
  /// In en, this message translates to:
  /// **'Recently prescribed'**
  String get emergRecentlyPrescribed;

  /// No description provided for @emergRecentSource.
  ///
  /// In en, this message translates to:
  /// **'From saved prescriptions (last {days} days)'**
  String emergRecentSource(int days);

  /// No description provided for @emergImplants.
  ///
  /// In en, this message translates to:
  /// **'Implants / devices'**
  String get emergImplants;

  /// No description provided for @emergContactN.
  ///
  /// In en, this message translates to:
  /// **'Emergency contact {n}'**
  String emergContactN(int n);

  /// No description provided for @emergContact.
  ///
  /// In en, this message translates to:
  /// **'Emergency contact'**
  String get emergContact;

  /// No description provided for @emergDoctor.
  ///
  /// In en, this message translates to:
  /// **'Doctor'**
  String get emergDoctor;

  /// No description provided for @emergNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get emergNotes;

  /// No description provided for @emergEmpty.
  ///
  /// In en, this message translates to:
  /// **'No emergency information entered yet.'**
  String get emergEmpty;

  /// No description provided for @emergAsWrittenUndated.
  ///
  /// In en, this message translates to:
  /// **'As written on an undated document'**
  String get emergAsWrittenUndated;

  /// No description provided for @emergAsWrittenOn.
  ///
  /// In en, this message translates to:
  /// **'As written on {date}'**
  String emergAsWrittenOn(String date);

  /// No description provided for @emergAllergy.
  ///
  /// In en, this message translates to:
  /// **'Allergy: {text}'**
  String emergAllergy(String text);

  /// No description provided for @emergAllergies.
  ///
  /// In en, this message translates to:
  /// **'Allergies'**
  String get emergAllergies;

  /// No description provided for @emergPhoneOf.
  ///
  /// In en, this message translates to:
  /// **'Phone number of {who}: {phone}'**
  String emergPhoneOf(String who, String phone);

  /// No description provided for @emergCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get emergCall;

  /// No description provided for @emergCallWho.
  ///
  /// In en, this message translates to:
  /// **'Call {who}, {phone}'**
  String emergCallWho(String who, String phone);

  /// No description provided for @emergCurrentSource.
  ///
  /// In en, this message translates to:
  /// **'From medicine plans set up in MedRecords'**
  String get emergCurrentSource;

  /// No description provided for @emergRecentlyPrescribedSource.
  ///
  /// In en, this message translates to:
  /// **'Recently prescribed (last {days} days), from saved prescriptions'**
  String emergRecentlyPrescribedSource(int days);

  /// No description provided for @emergFooter.
  ///
  /// In en, this message translates to:
  /// **'Entered by the user in MedRecords. Not checked by a doctor.'**
  String get emergFooter;

  /// No description provided for @emergLastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last updated {date}'**
  String emergLastUpdated(String date);

  /// No description provided for @emergAsPrescribedOn.
  ///
  /// In en, this message translates to:
  /// **'(as prescribed on {date})'**
  String emergAsPrescribedOn(String date);

  /// No description provided for @emergTextHeading.
  ///
  /// In en, this message translates to:
  /// **'EMERGENCY INFORMATION'**
  String get emergTextHeading;

  /// No description provided for @emergTextAllergies.
  ///
  /// In en, this message translates to:
  /// **'ALLERGIES'**
  String get emergTextAllergies;

  /// No description provided for @emergTextCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current medicines (from medicine plans set up in MedRecords):'**
  String get emergTextCurrent;

  /// No description provided for @emergTextContacts.
  ///
  /// In en, this message translates to:
  /// **'Emergency contacts:'**
  String get emergTextContacts;

  /// No description provided for @emergOnlyWhenNeeded.
  ///
  /// In en, this message translates to:
  /// **'only when needed'**
  String get emergOnlyWhenNeeded;

  /// No description provided for @emergStep1.
  ///
  /// In en, this message translates to:
  /// **'Tap Copy below.'**
  String get emergStep1;

  /// No description provided for @emergStep2.
  ///
  /// In en, this message translates to:
  /// **'Open the phone\'s Settings → Safety & emergency → Medical information (on some phones: Settings → About phone → Emergency information, or the Health app\'s Medical ID on iPhone).'**
  String get emergStep2;

  /// No description provided for @emergStep3.
  ///
  /// In en, this message translates to:
  /// **'Paste into the field you want, for example Medical notes, and save.'**
  String get emergStep3;

  /// No description provided for @emergActionFailed.
  ///
  /// In en, this message translates to:
  /// **'That did not work. Please try again.'**
  String get emergActionFailed;

  /// No description provided for @emergSaved.
  ///
  /// In en, this message translates to:
  /// **'Emergency card saved'**
  String get emergSaved;

  /// No description provided for @emergClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear the emergency card?'**
  String get emergClearTitle;

  /// No description provided for @emergClearMessage.
  ///
  /// In en, this message translates to:
  /// **'Every field you entered for {name} is removed. Records and medicines are not changed.'**
  String emergClearMessage(String name);

  /// No description provided for @emergClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get emergClear;

  /// No description provided for @emergEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency card — {name}'**
  String emergEditTitle(String name);

  /// No description provided for @emergClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get emergClearAll;

  /// No description provided for @emergEditIntro.
  ///
  /// In en, this message translates to:
  /// **'Only what you type here is shown on the card. Leave a field empty to hide it.'**
  String get emergEditIntro;

  /// No description provided for @emergBloodGroupTooltip.
  ///
  /// In en, this message translates to:
  /// **'Blood group {group}'**
  String emergBloodGroupTooltip(String group);

  /// No description provided for @emergNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get emergNotSet;

  /// No description provided for @emergBloodNotSet.
  ///
  /// In en, this message translates to:
  /// **'Blood group not set'**
  String get emergBloodNotSet;

  /// No description provided for @emergBloodUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get emergBloodUnknown;

  /// No description provided for @emergHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get emergHealth;

  /// No description provided for @emergAllergiesHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Penicillin'**
  String get emergAllergiesHint;

  /// No description provided for @emergConditionsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Type 2 diabetes'**
  String get emergConditionsHint;

  /// No description provided for @emergImplantsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Pacemaker'**
  String get emergImplantsHint;

  /// No description provided for @emergPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get emergPhone;

  /// No description provided for @emergRelation.
  ///
  /// In en, this message translates to:
  /// **'Relation'**
  String get emergRelation;

  /// No description provided for @emergDoctorName.
  ///
  /// In en, this message translates to:
  /// **'Doctor\'s name'**
  String get emergDoctorName;

  /// No description provided for @emergDoctorPhone.
  ///
  /// In en, this message translates to:
  /// **'Doctor\'s phone'**
  String get emergDoctorPhone;

  /// No description provided for @emergSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get emergSaving;

  /// No description provided for @apptLinkedRecord.
  ///
  /// In en, this message translates to:
  /// **'Linked record: {label}'**
  String apptLinkedRecord(String label);

  /// No description provided for @apptDateOriginExact.
  ///
  /// In en, this message translates to:
  /// **'Date from the document'**
  String get apptDateOriginExact;

  /// No description provided for @apptDateOriginSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested from “{basis}”'**
  String apptDateOriginSuggested(String basis);

  /// No description provided for @apptDateOriginSuggestedGeneral.
  ///
  /// In en, this message translates to:
  /// **'Date suggested from the document’s follow-up'**
  String get apptDateOriginSuggestedGeneral;

  /// No description provided for @apptDateOriginUser.
  ///
  /// In en, this message translates to:
  /// **'Date chosen by you'**
  String get apptDateOriginUser;

  /// No description provided for @apptReminderAlsoMorning.
  ///
  /// In en, this message translates to:
  /// **'also on the day, {time}'**
  String apptReminderAlsoMorning(String time);

  /// No description provided for @apptMorningAlertOption.
  ///
  /// In en, this message translates to:
  /// **'Also remind me on the day at {time}'**
  String apptMorningAlertOption(String time);

  /// No description provided for @todayAppointmentToday.
  ///
  /// In en, this message translates to:
  /// **'Visit today'**
  String get todayAppointmentToday;

  /// No description provided for @todayTodayTimeNotSet.
  ///
  /// In en, this message translates to:
  /// **'Today, time not set'**
  String get todayTodayTimeNotSet;

  /// No description provided for @apptDupTitle.
  ///
  /// In en, this message translates to:
  /// **'This visit may already be scheduled'**
  String get apptDupTitle;

  /// No description provided for @apptDupMessage.
  ///
  /// In en, this message translates to:
  /// **'Your Visit Schedule already has a visit for the same person, day and place:'**
  String get apptDupMessage;

  /// No description provided for @apptDupOpenExisting.
  ///
  /// In en, this message translates to:
  /// **'Open existing'**
  String get apptDupOpenExisting;

  /// No description provided for @apptDupScheduleAnyway.
  ///
  /// In en, this message translates to:
  /// **'Schedule anyway'**
  String get apptDupScheduleAnyway;

  /// No description provided for @apptAlreadyLinkedTitle.
  ///
  /// In en, this message translates to:
  /// **'A visit is already scheduled from this record'**
  String get apptAlreadyLinkedTitle;

  /// No description provided for @apptAlreadyLinkedMessage.
  ///
  /// In en, this message translates to:
  /// **'Open it instead of scheduling another visit?'**
  String get apptAlreadyLinkedMessage;

  /// No description provided for @apptReminderPassedAt.
  ///
  /// In en, this message translates to:
  /// **'Reminder time has passed: {date} at {time}. No notification will be sent for that time.'**
  String apptReminderPassedAt(String date, String time);

  /// No description provided for @apptReminderWillFire.
  ///
  /// In en, this message translates to:
  /// **'You\'ll be reminded on {date} at {time}.'**
  String apptReminderWillFire(String date, String time);

  /// No description provided for @apptReminderDayOfWillFire.
  ///
  /// In en, this message translates to:
  /// **'You\'ll also be reminded on the day of the visit: {date} at {time}.'**
  String apptReminderDayOfWillFire(String date, String time);

  /// No description provided for @apptReminderDayOfStillSet.
  ///
  /// In en, this message translates to:
  /// **'The reminder on the day of the visit is still set: {date} at {time}.'**
  String apptReminderDayOfStillSet(String date, String time);

  /// No description provided for @apptReminderDayOfPassed.
  ///
  /// In en, this message translates to:
  /// **'Day-of-visit reminder time has passed: {date} at {time}. No notification will be sent for that time.'**
  String apptReminderDayOfPassed(String date, String time);

  /// No description provided for @apptReminderSuggestOnDay.
  ///
  /// In en, this message translates to:
  /// **'Remind on {date} at {time} instead'**
  String apptReminderSuggestOnDay(String date, String time);

  /// No description provided for @apptReminderPassedDayOfStill.
  ///
  /// In en, this message translates to:
  /// **'The first reminder time has passed; you\'ll still be reminded on {date} at {time}.'**
  String apptReminderPassedDayOfStill(String date, String time);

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

  /// No description provided for @hdTitle.
  ///
  /// In en, this message translates to:
  /// **'Hybrid extraction debugger'**
  String get hdTitle;

  /// No description provided for @hdRecentRuns.
  ///
  /// In en, this message translates to:
  /// **'Extraction runs'**
  String get hdRecentRuns;

  /// No description provided for @hdNoRuns.
  ///
  /// In en, this message translates to:
  /// **'No extraction runs yet. With developer options on, runs are kept when a record is saved.'**
  String get hdNoRuns;

  /// No description provided for @hdRun.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get hdRun;

  /// No description provided for @hdTabOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get hdTabOverview;

  /// No description provided for @hdTabOcr.
  ///
  /// In en, this message translates to:
  /// **'OCR'**
  String get hdTabOcr;

  /// No description provided for @hdTabRules.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get hdTabRules;

  /// No description provided for @hdTabVerification.
  ///
  /// In en, this message translates to:
  /// **'Local check'**
  String get hdTabVerification;

  /// No description provided for @hdTabGemini.
  ///
  /// In en, this message translates to:
  /// **'Gemini'**
  String get hdTabGemini;

  /// No description provided for @hdTabReconciliation.
  ///
  /// In en, this message translates to:
  /// **'Reconciliation'**
  String get hdTabReconciliation;

  /// No description provided for @hdModePhone.
  ///
  /// In en, this message translates to:
  /// **'Phone only'**
  String get hdModePhone;

  /// No description provided for @hdModeHybrid.
  ///
  /// In en, this message translates to:
  /// **'Rules + cloud AI'**
  String get hdModeHybrid;

  /// No description provided for @hdDocument.
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get hdDocument;

  /// No description provided for @hdDocumentType.
  ///
  /// In en, this message translates to:
  /// **'Document type'**
  String get hdDocumentType;

  /// No description provided for @hdInput.
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get hdInput;

  /// No description provided for @hdStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get hdStatus;

  /// No description provided for @hdRunId.
  ///
  /// In en, this message translates to:
  /// **'Run id'**
  String get hdRunId;

  /// No description provided for @hdModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get hdModel;

  /// No description provided for @hdTotalTime.
  ///
  /// In en, this message translates to:
  /// **'Total time'**
  String get hdTotalTime;

  /// No description provided for @hdFields.
  ///
  /// In en, this message translates to:
  /// **'Fields'**
  String get hdFields;

  /// No description provided for @hdUncertain.
  ///
  /// In en, this message translates to:
  /// **'Uncertain'**
  String get hdUncertain;

  /// No description provided for @hdConflicting.
  ///
  /// In en, this message translates to:
  /// **'Conflicting'**
  String get hdConflicting;

  /// No description provided for @hdPreserved.
  ///
  /// In en, this message translates to:
  /// **'Preserved'**
  String get hdPreserved;

  /// No description provided for @hdModified.
  ///
  /// In en, this message translates to:
  /// **'Modified'**
  String get hdModified;

  /// No description provided for @hdRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get hdRemoved;

  /// No description provided for @hdAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get hdAdded;

  /// No description provided for @hdMissing.
  ///
  /// In en, this message translates to:
  /// **'Missing'**
  String get hdMissing;

  /// No description provided for @hdStages.
  ///
  /// In en, this message translates to:
  /// **'Stages'**
  String get hdStages;

  /// No description provided for @hdStageFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed: {error}'**
  String hdStageFailed(String error);

  /// No description provided for @hdMs.
  ///
  /// In en, this message translates to:
  /// **'{ms} ms'**
  String hdMs(int ms);

  /// No description provided for @hdNotRecorded.
  ///
  /// In en, this message translates to:
  /// **'This stage was not recorded for this run.'**
  String get hdNotRecorded;

  /// No description provided for @hdRawText.
  ///
  /// In en, this message translates to:
  /// **'Raw text'**
  String get hdRawText;

  /// No description provided for @hdLinesAndBoxes.
  ///
  /// In en, this message translates to:
  /// **'Lines and boxes'**
  String get hdLinesAndBoxes;

  /// No description provided for @hdConfidenceNative.
  ///
  /// In en, this message translates to:
  /// **'Confidence (reported by the engine)'**
  String get hdConfidenceNative;

  /// No description provided for @hdConfidenceApp.
  ///
  /// In en, this message translates to:
  /// **'Text quality (calculated by the app)'**
  String get hdConfidenceApp;

  /// No description provided for @hdNoConfidence.
  ///
  /// In en, this message translates to:
  /// **'No confidence reported'**
  String get hdNoConfidence;

  /// No description provided for @hdFindings.
  ///
  /// In en, this message translates to:
  /// **'Findings'**
  String get hdFindings;

  /// No description provided for @hdNoFindings.
  ///
  /// In en, this message translates to:
  /// **'The local check reported nothing.'**
  String get hdNoFindings;

  /// No description provided for @hdRequest.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get hdRequest;

  /// No description provided for @hdRawResponse.
  ///
  /// In en, this message translates to:
  /// **'Raw response (identifiers removed)'**
  String get hdRawResponse;

  /// No description provided for @hdParsed.
  ///
  /// In en, this message translates to:
  /// **'Parsed reading'**
  String get hdParsed;

  /// No description provided for @hdTokenUsage.
  ///
  /// In en, this message translates to:
  /// **'Token usage and cost are not reported by the service.'**
  String get hdTokenUsage;

  /// No description provided for @hdColField.
  ///
  /// In en, this message translates to:
  /// **'Field'**
  String get hdColField;

  /// No description provided for @hdColRule.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get hdColRule;

  /// No description provided for @hdColGemini.
  ///
  /// In en, this message translates to:
  /// **'Gemini'**
  String get hdColGemini;

  /// No description provided for @hdColFinal.
  ///
  /// In en, this message translates to:
  /// **'Final'**
  String get hdColFinal;

  /// No description provided for @hdColDecision.
  ///
  /// In en, this message translates to:
  /// **'Decision'**
  String get hdColDecision;

  /// No description provided for @hdIssues.
  ///
  /// In en, this message translates to:
  /// **'Issues'**
  String get hdIssues;

  /// No description provided for @hdHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get hdHistory;

  /// No description provided for @hdSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get hdSummary;

  /// No description provided for @evTitle.
  ///
  /// In en, this message translates to:
  /// **'Hybrid evaluation'**
  String get evTitle;

  /// No description provided for @evIntro.
  ///
  /// In en, this message translates to:
  /// **'Compares the stored phone-only and hybrid runs of a record with a ground-truth file (benchmark annotation JSON). Scoring follows the PC benchmark exactly.'**
  String get evIntro;

  /// No description provided for @evUncertainNote.
  ///
  /// In en, this message translates to:
  /// **'Uncertain values are scored by the value shown on the review screen, like any other value, and are also counted separately.'**
  String get evUncertainNote;

  /// No description provided for @evLoadGroundTruth.
  ///
  /// In en, this message translates to:
  /// **'Load ground truth'**
  String get evLoadGroundTruth;

  /// No description provided for @evGroundTruthInvalid.
  ///
  /// In en, this message translates to:
  /// **'This file is not a benchmark annotation.'**
  String get evGroundTruthInvalid;

  /// No description provided for @evNoDocuments.
  ///
  /// In en, this message translates to:
  /// **'No records with stored runs.'**
  String get evNoDocuments;

  /// No description provided for @evNeedsBothRuns.
  ///
  /// In en, this message translates to:
  /// **'Needs a phone-only and a hybrid run.'**
  String get evNeedsBothRuns;

  /// No description provided for @evNoGroundTruth.
  ///
  /// In en, this message translates to:
  /// **'No ground truth loaded'**
  String get evNoGroundTruth;

  /// No description provided for @evFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get evFilterAll;

  /// No description provided for @evFilterDischarge.
  ///
  /// In en, this message translates to:
  /// **'Discharge'**
  String get evFilterDischarge;

  /// No description provided for @evFilterLab.
  ///
  /// In en, this message translates to:
  /// **'Lab'**
  String get evFilterLab;

  /// No description provided for @evFilterPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get evFilterPhoto;

  /// No description provided for @evFilterPdf.
  ///
  /// In en, this message translates to:
  /// **'Digital PDF'**
  String get evFilterPdf;

  /// No description provided for @evPhoneOnly.
  ///
  /// In en, this message translates to:
  /// **'Phone only'**
  String get evPhoneOnly;

  /// No description provided for @evHybrid.
  ///
  /// In en, this message translates to:
  /// **'Hybrid'**
  String get evHybrid;

  /// No description provided for @evAccuracy.
  ///
  /// In en, this message translates to:
  /// **'Accuracy'**
  String get evAccuracy;

  /// No description provided for @evPrecision.
  ///
  /// In en, this message translates to:
  /// **'Precision'**
  String get evPrecision;

  /// No description provided for @evRecall.
  ///
  /// In en, this message translates to:
  /// **'Recall'**
  String get evRecall;

  /// No description provided for @evF1.
  ///
  /// In en, this message translates to:
  /// **'F1'**
  String get evF1;

  /// No description provided for @evMissingRate.
  ///
  /// In en, this message translates to:
  /// **'Missing'**
  String get evMissingRate;

  /// No description provided for @evIncorrectRate.
  ///
  /// In en, this message translates to:
  /// **'Incorrect'**
  String get evIncorrectRate;

  /// No description provided for @evUncertainRate.
  ///
  /// In en, this message translates to:
  /// **'Uncertain'**
  String get evUncertainRate;

  /// No description provided for @evLost.
  ///
  /// In en, this message translates to:
  /// **'Correct on the phone, lost by hybrid'**
  String get evLost;

  /// No description provided for @evCorrected.
  ///
  /// In en, this message translates to:
  /// **'Wrong on the phone, corrected by hybrid'**
  String get evCorrected;

  /// No description provided for @evProcessingTime.
  ///
  /// In en, this message translates to:
  /// **'Processing time'**
  String get evProcessingTime;

  /// No description provided for @evErrorDistribution.
  ///
  /// In en, this message translates to:
  /// **'Field results'**
  String get evErrorDistribution;

  /// No description provided for @evCorrectBoth.
  ///
  /// In en, this message translates to:
  /// **'Correct in both'**
  String get evCorrectBoth;

  /// No description provided for @evOnlyPhone.
  ///
  /// In en, this message translates to:
  /// **'Only phone correct'**
  String get evOnlyPhone;

  /// No description provided for @evOnlyHybrid.
  ///
  /// In en, this message translates to:
  /// **'Only hybrid correct'**
  String get evOnlyHybrid;

  /// No description provided for @evWrongBoth.
  ///
  /// In en, this message translates to:
  /// **'Wrong in both'**
  String get evWrongBoth;

  /// No description provided for @evMissingBoth.
  ///
  /// In en, this message translates to:
  /// **'Missing in both'**
  String get evMissingBoth;

  /// No description provided for @evDocumentsScored.
  ///
  /// In en, this message translates to:
  /// **'{n} documents scored'**
  String evDocumentsScored(int n);

  /// No description provided for @evUncertainCounts.
  ///
  /// In en, this message translates to:
  /// **'Uncertain: phone {phone}, hybrid {hybrid}'**
  String evUncertainCounts(int phone, int hybrid);

  /// No description provided for @iaPageHeading.
  ///
  /// In en, this message translates to:
  /// **'Page heading'**
  String get iaPageHeading;

  /// No description provided for @iaDocumentNote.
  ///
  /// In en, this message translates to:
  /// **'Note on the document'**
  String get iaDocumentNote;

  /// No description provided for @hdTabFields.
  ///
  /// In en, this message translates to:
  /// **'Fields'**
  String get hdTabFields;

  /// No description provided for @hdSentToGemini.
  ///
  /// In en, this message translates to:
  /// **'What was sent to cloud AI'**
  String get hdSentToGemini;

  /// No description provided for @hdPhoneValuesSent.
  ///
  /// In en, this message translates to:
  /// **'Phone\'s values sent'**
  String get hdPhoneValuesSent;

  /// No description provided for @hdIndependentReply.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI\'s independent reply'**
  String get hdIndependentReply;

  /// No description provided for @hdCleanedReply.
  ///
  /// In en, this message translates to:
  /// **'Cleaned reply'**
  String get hdCleanedReply;

  /// No description provided for @hdCleanupLog.
  ///
  /// In en, this message translates to:
  /// **'What the clean-up changed'**
  String get hdCleanupLog;

  /// No description provided for @hdCompleteness.
  ///
  /// In en, this message translates to:
  /// **'Completeness audit'**
  String get hdCompleteness;

  /// No description provided for @hdLinesNotCaptured.
  ///
  /// In en, this message translates to:
  /// **'Printed lines no field holds'**
  String get hdLinesNotCaptured;

  /// No description provided for @hdFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get hdFilterAll;

  /// No description provided for @hdAgreement.
  ///
  /// In en, this message translates to:
  /// **'Agreement'**
  String get hdAgreement;

  /// No description provided for @hdPhoneOnly.
  ///
  /// In en, this message translates to:
  /// **'Phone only'**
  String get hdPhoneOnly;

  /// No description provided for @hdGeminiOnly.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI only'**
  String get hdGeminiOnly;

  /// No description provided for @hdConflict.
  ///
  /// In en, this message translates to:
  /// **'Conflict'**
  String get hdConflict;

  /// No description provided for @hdNotExtracted.
  ///
  /// In en, this message translates to:
  /// **'Not extracted'**
  String get hdNotExtracted;

  /// No description provided for @hdPhoneValue.
  ///
  /// In en, this message translates to:
  /// **'Phone reading'**
  String get hdPhoneValue;

  /// No description provided for @hdGeminiOriginal.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI, as received'**
  String get hdGeminiOriginal;

  /// No description provided for @hdGeminiCleaned.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI, cleaned'**
  String get hdGeminiCleaned;

  /// No description provided for @hdEvidence.
  ///
  /// In en, this message translates to:
  /// **'Evidence'**
  String get hdEvidence;

  /// No description provided for @hdAction.
  ///
  /// In en, this message translates to:
  /// **'Decision'**
  String get hdAction;

  /// No description provided for @hdReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get hdReason;

  /// No description provided for @hdSectionName.
  ///
  /// In en, this message translates to:
  /// **'Section'**
  String get hdSectionName;

  /// No description provided for @addRecordImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to import this file.'**
  String get addRecordImportFailed;

  /// No description provided for @addRecordUnsupportedFormat.
  ///
  /// In en, this message translates to:
  /// **'Only PDF files and images (JPG, PNG or WebP) are supported.'**
  String get addRecordUnsupportedFormat;

  /// No description provided for @addRecordCameraFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to open the camera.'**
  String get addRecordCameraFailed;

  /// No description provided for @addRecordCameraPermission.
  ///
  /// In en, this message translates to:
  /// **'Check that camera access is allowed for this app in your device settings.'**
  String get addRecordCameraPermission;

  /// No description provided for @addRecordPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing document…'**
  String get addRecordPreparing;

  /// No description provided for @addRecordTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Medical Record'**
  String get addRecordTitle;

  /// No description provided for @addRecordWhere.
  ///
  /// In en, this message translates to:
  /// **'Where is the report?'**
  String get addRecordWhere;

  /// No description provided for @addRecordScanCamera.
  ///
  /// In en, this message translates to:
  /// **'Scan with camera'**
  String get addRecordScanCamera;

  /// No description provided for @addRecordScanCameraHint.
  ///
  /// In en, this message translates to:
  /// **'Take a photo of a paper report.'**
  String get addRecordScanCameraHint;

  /// No description provided for @addRecordChoosePdf.
  ///
  /// In en, this message translates to:
  /// **'Choose PDF'**
  String get addRecordChoosePdf;

  /// No description provided for @addRecordChoosePdfHint.
  ///
  /// In en, this message translates to:
  /// **'A report saved as a PDF file.'**
  String get addRecordChoosePdfHint;

  /// No description provided for @addRecordChoosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose photo from gallery'**
  String get addRecordChoosePhoto;

  /// No description provided for @addRecordChoosePhotoHint.
  ///
  /// In en, this message translates to:
  /// **'A photo already on this phone (JPG, PNG or WebP).'**
  String get addRecordChoosePhotoHint;

  /// No description provided for @addRecordPrivateCopy.
  ///
  /// In en, this message translates to:
  /// **'A copy is saved in this app’s private storage on this device.'**
  String get addRecordPrivateCopy;

  /// No description provided for @medFormTablet.
  ///
  /// In en, this message translates to:
  /// **'Tablet'**
  String get medFormTablet;

  /// No description provided for @medFormCapsule.
  ///
  /// In en, this message translates to:
  /// **'Capsule'**
  String get medFormCapsule;

  /// No description provided for @medFormSyrup.
  ///
  /// In en, this message translates to:
  /// **'Syrup'**
  String get medFormSyrup;

  /// No description provided for @medFormSuspension.
  ///
  /// In en, this message translates to:
  /// **'Suspension'**
  String get medFormSuspension;

  /// No description provided for @medFormInjection.
  ///
  /// In en, this message translates to:
  /// **'Injection'**
  String get medFormInjection;

  /// No description provided for @medFormEyeDrops.
  ///
  /// In en, this message translates to:
  /// **'Eye drops'**
  String get medFormEyeDrops;

  /// No description provided for @medFormEarDrops.
  ///
  /// In en, this message translates to:
  /// **'Ear drops'**
  String get medFormEarDrops;

  /// No description provided for @medFormNasalDrops.
  ///
  /// In en, this message translates to:
  /// **'Nose drops'**
  String get medFormNasalDrops;

  /// No description provided for @medFormDrops.
  ///
  /// In en, this message translates to:
  /// **'Drops'**
  String get medFormDrops;

  /// No description provided for @medFormOintment.
  ///
  /// In en, this message translates to:
  /// **'Ointment'**
  String get medFormOintment;

  /// No description provided for @medFormCream.
  ///
  /// In en, this message translates to:
  /// **'Cream'**
  String get medFormCream;

  /// No description provided for @medFormGel.
  ///
  /// In en, this message translates to:
  /// **'Gel'**
  String get medFormGel;

  /// No description provided for @medFormLotion.
  ///
  /// In en, this message translates to:
  /// **'Lotion'**
  String get medFormLotion;

  /// No description provided for @medFormInhaler.
  ///
  /// In en, this message translates to:
  /// **'Inhaler'**
  String get medFormInhaler;

  /// No description provided for @medFormNasalSpray.
  ///
  /// In en, this message translates to:
  /// **'Nasal spray'**
  String get medFormNasalSpray;

  /// No description provided for @medFormSachet.
  ///
  /// In en, this message translates to:
  /// **'Sachet'**
  String get medFormSachet;

  /// No description provided for @medFormPowder.
  ///
  /// In en, this message translates to:
  /// **'Powder'**
  String get medFormPowder;

  /// No description provided for @medSlotMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get medSlotMorning;

  /// No description provided for @medSlotAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get medSlotAfternoon;

  /// No description provided for @medSlotEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get medSlotEvening;

  /// No description provided for @medSlotNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get medSlotNight;

  /// No description provided for @medSlotMorningPhrase.
  ///
  /// In en, this message translates to:
  /// **'in the morning'**
  String get medSlotMorningPhrase;

  /// No description provided for @medSlotAfternoonPhrase.
  ///
  /// In en, this message translates to:
  /// **'in the afternoon'**
  String get medSlotAfternoonPhrase;

  /// No description provided for @medSlotEveningPhrase.
  ///
  /// In en, this message translates to:
  /// **'in the evening'**
  String get medSlotEveningPhrase;

  /// No description provided for @medSlotNightPhrase.
  ///
  /// In en, this message translates to:
  /// **'at night'**
  String get medSlotNightPhrase;

  /// No description provided for @medUnitTablet.
  ///
  /// In en, this message translates to:
  /// **'{n} tablet'**
  String medUnitTablet(String n);

  /// No description provided for @medUnitTablets.
  ///
  /// In en, this message translates to:
  /// **'{n} tablets'**
  String medUnitTablets(String n);

  /// No description provided for @medUnitCapsule.
  ///
  /// In en, this message translates to:
  /// **'{n} capsule'**
  String medUnitCapsule(String n);

  /// No description provided for @medUnitCapsules.
  ///
  /// In en, this message translates to:
  /// **'{n} capsules'**
  String medUnitCapsules(String n);

  /// No description provided for @medUnitPuff.
  ///
  /// In en, this message translates to:
  /// **'{n} puff'**
  String medUnitPuff(String n);

  /// No description provided for @medUnitPuffs.
  ///
  /// In en, this message translates to:
  /// **'{n} puffs'**
  String medUnitPuffs(String n);

  /// No description provided for @medUnitDrop.
  ///
  /// In en, this message translates to:
  /// **'{n} drop'**
  String medUnitDrop(String n);

  /// No description provided for @medUnitDrops.
  ///
  /// In en, this message translates to:
  /// **'{n} drops'**
  String medUnitDrops(String n);

  /// No description provided for @medUnitSpray.
  ///
  /// In en, this message translates to:
  /// **'{n} spray'**
  String medUnitSpray(String n);

  /// No description provided for @medUnitSprays.
  ///
  /// In en, this message translates to:
  /// **'{n} sprays'**
  String medUnitSprays(String n);

  /// No description provided for @medUnitSachet.
  ///
  /// In en, this message translates to:
  /// **'{n} sachet'**
  String medUnitSachet(String n);

  /// No description provided for @medUnitSachets.
  ///
  /// In en, this message translates to:
  /// **'{n} sachets'**
  String medUnitSachets(String n);

  /// No description provided for @medUnitUnits.
  ///
  /// In en, this message translates to:
  /// **'{n} units'**
  String medUnitUnits(String n);

  /// No description provided for @medSlotDose.
  ///
  /// In en, this message translates to:
  /// **'{amount} {slot}'**
  String medSlotDose(String amount, String slot);

  /// No description provided for @medListAnd.
  ///
  /// In en, this message translates to:
  /// **'{first} and {last}'**
  String medListAnd(String first, String last);

  /// No description provided for @medWithAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} {schedule}'**
  String medWithAmount(String amount, String schedule);

  /// No description provided for @medOnlyWhenNeeded.
  ///
  /// In en, this message translates to:
  /// **'Only when needed{tag}'**
  String medOnlyWhenNeeded(String tag);

  /// No description provided for @medStat.
  ///
  /// In en, this message translates to:
  /// **'One dose straight away{tag}'**
  String medStat(String tag);

  /// No description provided for @medEveryHours.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Every hour} other{Every {n} hours}}'**
  String medEveryHours(int n);

  /// No description provided for @medOnceAWeek.
  ///
  /// In en, this message translates to:
  /// **'Once a week'**
  String get medOnceAWeek;

  /// No description provided for @medEveryOtherDay.
  ///
  /// In en, this message translates to:
  /// **'Every other day'**
  String get medEveryOtherDay;

  /// No description provided for @medBedtimeOnce.
  ///
  /// In en, this message translates to:
  /// **'Once a day at bedtime'**
  String get medBedtimeOnce;

  /// No description provided for @medBedtimeAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} at bedtime, once a day'**
  String medBedtimeAmount(String amount);

  /// No description provided for @medTimesADay.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Once a day} =2{Twice a day} other{{n} times a day}}'**
  String medTimesADay(int n);

  /// No description provided for @medBeforeFood.
  ///
  /// In en, this message translates to:
  /// **'Before food'**
  String get medBeforeFood;

  /// No description provided for @medAfterFood.
  ///
  /// In en, this message translates to:
  /// **'After food'**
  String get medAfterFood;

  /// No description provided for @medWithFood.
  ///
  /// In en, this message translates to:
  /// **'With food'**
  String get medWithFood;

  /// No description provided for @medEmptyStomach.
  ///
  /// In en, this message translates to:
  /// **'On an empty stomach'**
  String get medEmptyStomach;

  /// No description provided for @medFoodBefore.
  ///
  /// In en, this message translates to:
  /// **'{what, select, breakfast{Before breakfast} lunch{Before lunch} dinner{Before dinner} other{Before {what}}}'**
  String medFoodBefore(String what);

  /// No description provided for @medFoodAfter.
  ///
  /// In en, this message translates to:
  /// **'{what, select, breakfast{After breakfast} lunch{After lunch} dinner{After dinner} other{After {what}}}'**
  String medFoodAfter(String what);

  /// No description provided for @medFoodWith.
  ///
  /// In en, this message translates to:
  /// **'{what, select, milk{With milk} other{With {what}}}'**
  String medFoodWith(String what);

  /// No description provided for @medForDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{For 1 day} other{For {n} days}}'**
  String medForDays(int n);

  /// No description provided for @medForWeeks.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{For 1 week} other{For {n} weeks}}'**
  String medForWeeks(int n);

  /// No description provided for @medForMonths.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{For 1 month} other{For {n} months}}'**
  String medForMonths(int n);

  /// No description provided for @medTillNextVisit.
  ///
  /// In en, this message translates to:
  /// **'Till your next doctor visit'**
  String get medTillNextVisit;

  /// No description provided for @medContinueUntilDoctor.
  ///
  /// In en, this message translates to:
  /// **'Continue until your doctor says'**
  String get medContinueUntilDoctor;

  /// No description provided for @medUntilDate.
  ///
  /// In en, this message translates to:
  /// **'{duration}, until {date}'**
  String medUntilDate(String duration, String date);

  /// No description provided for @medRouteEye.
  ///
  /// In en, this message translates to:
  /// **'Put in the eye'**
  String get medRouteEye;

  /// No description provided for @medRouteEar.
  ///
  /// In en, this message translates to:
  /// **'Put in the ear'**
  String get medRouteEar;

  /// No description provided for @medRouteNose.
  ///
  /// In en, this message translates to:
  /// **'Use in the nose'**
  String get medRouteNose;

  /// No description provided for @medRouteSkin.
  ///
  /// In en, this message translates to:
  /// **'Apply on the skin'**
  String get medRouteSkin;

  /// No description provided for @medOnPrescription.
  ///
  /// In en, this message translates to:
  /// **'On prescription: {original}'**
  String medOnPrescription(String original);

  /// No description provided for @medCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 medicine} other{{n} medicines}}'**
  String medCount(int n);

  /// No description provided for @docIntervalDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day} other{{n} days}}'**
  String docIntervalDays(int n);

  /// No description provided for @docIntervalWeeks.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 week} other{{n} weeks}}'**
  String docIntervalWeeks(int n);

  /// No description provided for @docIntervalMonths.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 month} other{{n} months}}'**
  String docIntervalMonths(int n);

  /// No description provided for @docReviewAfter.
  ///
  /// In en, this message translates to:
  /// **'Review after {interval}'**
  String docReviewAfter(String interval);

  /// No description provided for @docSuggestionBasis.
  ///
  /// In en, this message translates to:
  /// **'Based on {interval} after {date}'**
  String docSuggestionBasis(String interval, String date);

  /// No description provided for @docTypePrescription.
  ///
  /// In en, this message translates to:
  /// **'Prescription'**
  String get docTypePrescription;

  /// No description provided for @docTypeLabReport.
  ///
  /// In en, this message translates to:
  /// **'Lab Report'**
  String get docTypeLabReport;

  /// No description provided for @docTypeDoctorVisit.
  ///
  /// In en, this message translates to:
  /// **'Doctor Visit'**
  String get docTypeDoctorVisit;

  /// No description provided for @docTypeScan.
  ///
  /// In en, this message translates to:
  /// **'Scan / Imaging'**
  String get docTypeScan;

  /// No description provided for @docTypeDischargeSummary.
  ///
  /// In en, this message translates to:
  /// **'Discharge Summary'**
  String get docTypeDischargeSummary;

  /// No description provided for @docTypeAppointment.
  ///
  /// In en, this message translates to:
  /// **'Appointment'**
  String get docTypeAppointment;

  /// No description provided for @docTypeInvoice.
  ///
  /// In en, this message translates to:
  /// **'Bill / Invoice'**
  String get docTypeInvoice;

  /// No description provided for @docTypeVaccination.
  ///
  /// In en, this message translates to:
  /// **'Vaccination'**
  String get docTypeVaccination;

  /// No description provided for @docTypeReferral.
  ///
  /// In en, this message translates to:
  /// **'Referral'**
  String get docTypeReferral;

  /// No description provided for @docTypeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get docTypeOther;

  /// No description provided for @docSuggestionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Suggested date not available — the document date is not known'**
  String get docSuggestionUnavailable;

  /// No description provided for @docNextVisit.
  ///
  /// In en, this message translates to:
  /// **'Next visit: {when}'**
  String docNextVisit(String when);

  /// No description provided for @docSuggestedDate.
  ///
  /// In en, this message translates to:
  /// **'Suggested: {date}'**
  String docSuggestedDate(String date);

  /// No description provided for @docFollowUp.
  ///
  /// In en, this message translates to:
  /// **'Follow-up'**
  String get docFollowUp;

  /// No description provided for @docAsWrittenQuoted.
  ///
  /// In en, this message translates to:
  /// **'As written: “{text}”'**
  String docAsWrittenQuoted(String text);

  /// No description provided for @docCheckAgainstOriginal.
  ///
  /// In en, this message translates to:
  /// **'Check this against the original document.'**
  String get docCheckAgainstOriginal;

  /// No description provided for @docScheduleAppointment.
  ///
  /// In en, this message translates to:
  /// **'Schedule a visit'**
  String get docScheduleAppointment;

  /// No description provided for @docNoFollowUp.
  ///
  /// In en, this message translates to:
  /// **'No next visit written on this record'**
  String get docNoFollowUp;

  /// No description provided for @docAppointmentScheduled.
  ///
  /// In en, this message translates to:
  /// **'Visit scheduled: {when}'**
  String docAppointmentScheduled(String when);

  /// No description provided for @docViewAppointment.
  ///
  /// In en, this message translates to:
  /// **'View scheduled visit'**
  String get docViewAppointment;

  /// No description provided for @dateFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get dateFilterAll;

  /// No description provided for @dateFilterThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get dateFilterThisMonth;

  /// No description provided for @dateFilterLast3Months.
  ///
  /// In en, this message translates to:
  /// **'Last 3 months'**
  String get dateFilterLast3Months;

  /// No description provided for @dateFilterThisYear.
  ///
  /// In en, this message translates to:
  /// **'This year'**
  String get dateFilterThisYear;

  /// No description provided for @dateFilterCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get dateFilterCustom;

  /// No description provided for @docFileImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get docFileImage;

  /// No description provided for @docFollowUpLine.
  ///
  /// In en, this message translates to:
  /// **'Follow-up: {text}'**
  String docFollowUpLine(String text);

  /// No description provided for @docTotalLine.
  ///
  /// In en, this message translates to:
  /// **'Total: {amount}'**
  String docTotalLine(String amount);

  /// No description provided for @docDateNotSpecified.
  ///
  /// In en, this message translates to:
  /// **'Date not specified'**
  String get docDateNotSpecified;

  /// No description provided for @docCardSemanticsPerson.
  ///
  /// In en, this message translates to:
  /// **'{label}, Family member: {name}'**
  String docCardSemanticsPerson(String label, String name);

  /// No description provided for @docCardHint.
  ///
  /// In en, this message translates to:
  /// **'Opens record details'**
  String get docCardHint;

  /// No description provided for @docHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get docHigh;

  /// No description provided for @docLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get docLow;

  /// No description provided for @labSemResult.
  ///
  /// In en, this message translates to:
  /// **'result {value}'**
  String labSemResult(String value);

  /// No description provided for @labSemNoResult.
  ///
  /// In en, this message translates to:
  /// **'no result'**
  String get labSemNoResult;

  /// No description provided for @labSemRange.
  ///
  /// In en, this message translates to:
  /// **'range on report {range}'**
  String labSemRange(String range);

  /// No description provided for @labSemHigh.
  ///
  /// In en, this message translates to:
  /// **'High compared with the printed range'**
  String get labSemHigh;

  /// No description provided for @labSemLow.
  ///
  /// In en, this message translates to:
  /// **'Low compared with the printed range'**
  String get labSemLow;

  /// No description provided for @labSemWithin.
  ///
  /// In en, this message translates to:
  /// **'Within the printed range'**
  String get labSemWithin;

  /// No description provided for @labSemFlag.
  ///
  /// In en, this message translates to:
  /// **'flag on report {flag}'**
  String labSemFlag(String flag);

  /// No description provided for @labSemMethod.
  ///
  /// In en, this message translates to:
  /// **'method {method}'**
  String labSemMethod(String method);

  /// No description provided for @labColTest.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get labColTest;

  /// No description provided for @labColResult.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get labColResult;

  /// No description provided for @labColUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get labColUnit;

  /// No description provided for @labColRange.
  ///
  /// In en, this message translates to:
  /// **'Range on report'**
  String get labColRange;

  /// No description provided for @labColMethod.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get labColMethod;

  /// No description provided for @labOnReport.
  ///
  /// In en, this message translates to:
  /// **'On report: {name}'**
  String labOnReport(String name);

  /// No description provided for @labFlagOnReport.
  ///
  /// In en, this message translates to:
  /// **'Flag on report: {flag}'**
  String labFlagOnReport(String flag);

  /// No description provided for @labMethodLine.
  ///
  /// In en, this message translates to:
  /// **'Method: {method}'**
  String labMethodLine(String method);

  /// No description provided for @labWithinRange.
  ///
  /// In en, this message translates to:
  /// **'Within range'**
  String get labWithinRange;

  /// No description provided for @labRangeOnReport.
  ///
  /// In en, this message translates to:
  /// **'Range on report: {range}'**
  String labRangeOnReport(String range);

  /// No description provided for @docMedicinesHeader.
  ///
  /// In en, this message translates to:
  /// **'Medicines ({count})'**
  String docMedicinesHeader(int count);

  /// No description provided for @docAsWritten.
  ///
  /// In en, this message translates to:
  /// **'As written: {text}'**
  String docAsWritten(String text);

  /// No description provided for @docDurationAsWritten.
  ///
  /// In en, this message translates to:
  /// **'Duration as written: {text}'**
  String docDurationAsWritten(String text);

  /// No description provided for @evidenceSemantics.
  ///
  /// In en, this message translates to:
  /// **'From the document: picture of where {label} was read, page {page}. Tap to enlarge.'**
  String evidenceSemantics(String label, int page);

  /// No description provided for @evidenceFromDocument.
  ///
  /// In en, this message translates to:
  /// **'From the document:'**
  String get evidenceFromDocument;

  /// No description provided for @evidenceTitle.
  ///
  /// In en, this message translates to:
  /// **'{label}: page {page}'**
  String evidenceTitle(String label, int page);

  /// No description provided for @viewerOpenError.
  ///
  /// In en, this message translates to:
  /// **'Unable to open this document.'**
  String get viewerOpenError;

  /// No description provided for @viewerOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening document…'**
  String get viewerOpening;

  /// No description provided for @viewerImageLabel.
  ///
  /// In en, this message translates to:
  /// **'Original document image'**
  String get viewerImageLabel;

  /// No description provided for @viewerZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get viewerZoomOut;

  /// No description provided for @viewerZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get viewerZoomIn;

  /// No description provided for @viewerFit.
  ///
  /// In en, this message translates to:
  /// **'Fit to screen'**
  String get viewerFit;

  /// No description provided for @detChangesSaved.
  ///
  /// In en, this message translates to:
  /// **'Changes saved.'**
  String get detChangesSaved;

  /// No description provided for @detPersonChangeFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to change the family member. Please try again.'**
  String get detPersonChangeFailed;

  /// No description provided for @detDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this record?'**
  String get detDeleteTitle;

  /// No description provided for @detDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The record and the copy of the document saved in this app will be deleted. This cannot be undone.\n\nThe original file elsewhere on your phone (for example in Downloads or WhatsApp) is not affected.'**
  String get detDeleteMessage;

  /// No description provided for @detDeleted.
  ///
  /// In en, this message translates to:
  /// **'Record deleted'**
  String get detDeleted;

  /// No description provided for @detDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to delete this record. Please try again.'**
  String get detDeleteFailed;

  /// No description provided for @detEditRecord.
  ///
  /// In en, this message translates to:
  /// **'Edit record'**
  String get detEditRecord;

  /// No description provided for @detMoreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get detMoreOptions;

  /// No description provided for @detDeleteRecord.
  ///
  /// In en, this message translates to:
  /// **'Delete record'**
  String get detDeleteRecord;

  /// No description provided for @detDiagnosis.
  ///
  /// In en, this message translates to:
  /// **'Diagnosis'**
  String get detDiagnosis;

  /// No description provided for @detTestResults.
  ///
  /// In en, this message translates to:
  /// **'Test results'**
  String get detTestResults;

  /// No description provided for @detSeeTrends.
  ///
  /// In en, this message translates to:
  /// **'See in Health Insights'**
  String get detSeeTrends;

  /// No description provided for @detTestHistory.
  ///
  /// In en, this message translates to:
  /// **'View history'**
  String get detTestHistory;

  /// No description provided for @detTestHistorySem.
  ///
  /// In en, this message translates to:
  /// **'View history of {test} in Health'**
  String detTestHistorySem(String test);

  /// No description provided for @detImaging.
  ///
  /// In en, this message translates to:
  /// **'Imaging'**
  String get detImaging;

  /// No description provided for @detImpression.
  ///
  /// In en, this message translates to:
  /// **'Impression'**
  String get detImpression;

  /// No description provided for @detFindings.
  ///
  /// In en, this message translates to:
  /// **'Findings'**
  String get detFindings;

  /// No description provided for @detScanType.
  ///
  /// In en, this message translates to:
  /// **'Scan type'**
  String get detScanType;

  /// No description provided for @detBodyPart.
  ///
  /// In en, this message translates to:
  /// **'Body part'**
  String get detBodyPart;

  /// No description provided for @detBill.
  ///
  /// In en, this message translates to:
  /// **'Bill'**
  String get detBill;

  /// No description provided for @detTestsOrdered.
  ///
  /// In en, this message translates to:
  /// **'Tests ordered'**
  String get detTestsOrdered;

  /// No description provided for @detNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get detNotes;

  /// No description provided for @detViewOriginal.
  ///
  /// In en, this message translates to:
  /// **'View original document'**
  String get detViewOriginal;

  /// No description provided for @detReadPdf.
  ///
  /// In en, this message translates to:
  /// **'read from the text in the PDF'**
  String get detReadPdf;

  /// No description provided for @detReadOcr.
  ///
  /// In en, this message translates to:
  /// **'read from the picture on this phone (OCR)'**
  String get detReadOcr;

  /// No description provided for @detEnteredManually.
  ///
  /// In en, this message translates to:
  /// **'Details entered manually.'**
  String get detEnteredManually;

  /// No description provided for @detByOnDeviceAi.
  ///
  /// In en, this message translates to:
  /// **', suggested by on-device AI'**
  String get detByOnDeviceAi;

  /// No description provided for @detByCloudAi.
  ///
  /// In en, this message translates to:
  /// **', suggested by cloud AI'**
  String get detByCloudAi;

  /// No description provided for @detByRules.
  ///
  /// In en, this message translates to:
  /// **', suggested by built-in rules'**
  String get detByRules;

  /// No description provided for @detByHybrid.
  ///
  /// In en, this message translates to:
  /// **', suggested by built-in rules and on-device AI'**
  String get detByHybrid;

  /// No description provided for @detSourceSentence.
  ///
  /// In en, this message translates to:
  /// **'Details {read}{by}, and checked by you.'**
  String detSourceSentence(String read, String by);

  /// No description provided for @detBillNumber.
  ///
  /// In en, this message translates to:
  /// **'Bill number'**
  String get detBillNumber;

  /// No description provided for @detTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get detTotal;

  /// No description provided for @detMoreDetails.
  ///
  /// In en, this message translates to:
  /// **'More details'**
  String get detMoreDetails;

  /// No description provided for @detMoreDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'Record details and the text read from the document'**
  String get detMoreDetailsHint;

  /// No description provided for @detType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get detType;

  /// No description provided for @detDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get detDate;

  /// No description provided for @detReportDate.
  ///
  /// In en, this message translates to:
  /// **'Report date'**
  String get detReportDate;

  /// No description provided for @detDoctor.
  ///
  /// In en, this message translates to:
  /// **'Doctor'**
  String get detDoctor;

  /// No description provided for @detDoctorWithRole.
  ///
  /// In en, this message translates to:
  /// **'Doctor ({role})'**
  String detDoctorWithRole(String role);

  /// No description provided for @detHospital.
  ///
  /// In en, this message translates to:
  /// **'Hospital'**
  String get detHospital;

  /// No description provided for @detLocation.
  ///
  /// In en, this message translates to:
  /// **'Hospital / Lab location'**
  String get detLocation;

  /// No description provided for @detDepartment.
  ///
  /// In en, this message translates to:
  /// **'Department'**
  String get detDepartment;

  /// No description provided for @detPatient.
  ///
  /// In en, this message translates to:
  /// **'Patient'**
  String get detPatient;

  /// No description provided for @detAge.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get detAge;

  /// No description provided for @detGender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get detGender;

  /// No description provided for @detFileType.
  ///
  /// In en, this message translates to:
  /// **'File type'**
  String get detFileType;

  /// No description provided for @detAddedOn.
  ///
  /// In en, this message translates to:
  /// **'Uploaded on'**
  String get detAddedOn;

  /// No description provided for @detHowRead.
  ///
  /// In en, this message translates to:
  /// **'How the details were read'**
  String get detHowRead;

  /// No description provided for @detExtractedText.
  ///
  /// In en, this message translates to:
  /// **'Text read from the document'**
  String get detExtractedText;

  /// No description provided for @detWhoFor.
  ///
  /// In en, this message translates to:
  /// **'Who is this for?'**
  String get detWhoFor;

  /// No description provided for @detForName.
  ///
  /// In en, this message translates to:
  /// **'For: {name}'**
  String detForName(String name);

  /// No description provided for @detPersonSemantics.
  ///
  /// In en, this message translates to:
  /// **'Family member: {name}. Change family member'**
  String detPersonSemantics(String name);

  /// No description provided for @detUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get detUnassigned;

  /// No description provided for @tlRecordSaved.
  ///
  /// In en, this message translates to:
  /// **'Record saved'**
  String get tlRecordSaved;

  /// No description provided for @tlLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load your records.'**
  String get tlLoadError;

  /// No description provided for @tlNoUnassigned.
  ///
  /// In en, this message translates to:
  /// **'No unassigned records'**
  String get tlNoUnassigned;

  /// No description provided for @tlNoRecordsFor.
  ///
  /// In en, this message translates to:
  /// **'No records for {name} yet'**
  String tlNoRecordsFor(String name);

  /// No description provided for @tlAssignHint.
  ///
  /// In en, this message translates to:
  /// **'Open a record and choose “Family member” to assign it, or tap Add record.'**
  String get tlAssignHint;

  /// No description provided for @tlNoMatching.
  ///
  /// In en, this message translates to:
  /// **'No matching records'**
  String get tlNoMatching;

  /// No description provided for @tlNoMatchFilters.
  ///
  /// In en, this message translates to:
  /// **'No records match the selected filters.'**
  String get tlNoMatchFilters;

  /// No description provided for @tlClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get tlClearFilters;

  /// No description provided for @tlFilterOn.
  ///
  /// In en, this message translates to:
  /// **'Filter records (filters on)'**
  String get tlFilterOn;

  /// No description provided for @tlFilterRecords.
  ///
  /// In en, this message translates to:
  /// **'Filter records'**
  String get tlFilterRecords;

  /// No description provided for @tlFilterViewing.
  ///
  /// In en, this message translates to:
  /// **'Viewing: {name}'**
  String tlFilterViewing(String name);

  /// No description provided for @tlAddRecord.
  ///
  /// In en, this message translates to:
  /// **'Add record'**
  String get tlAddRecord;

  /// No description provided for @tlAddRecordTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add a medical record'**
  String get tlAddRecordTooltip;

  /// No description provided for @tlEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your medical history'**
  String get tlEmptyTitle;

  /// No description provided for @tlEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Your medical reports will appear here, organized by date'**
  String get tlEmptyMessage;

  /// No description provided for @tlAddReport.
  ///
  /// In en, this message translates to:
  /// **'Add report'**
  String get tlAddReport;

  /// No description provided for @tlDocumentType.
  ///
  /// In en, this message translates to:
  /// **'Document type'**
  String get tlDocumentType;

  /// No description provided for @tlAllTypes.
  ///
  /// In en, this message translates to:
  /// **'All types'**
  String get tlAllTypes;

  /// No description provided for @tlRecordCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 record} other{{count} records}}'**
  String tlRecordCount(int count);

  /// No description provided for @tlClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get tlClearAll;

  /// No description provided for @tlEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get tlEmergency;

  /// No description provided for @tlOpenEmergency.
  ///
  /// In en, this message translates to:
  /// **'Open emergency card'**
  String get tlOpenEmergency;

  /// No description provided for @tlTimeNotSet.
  ///
  /// In en, this message translates to:
  /// **'time not set'**
  String get tlTimeNotSet;

  /// No description provided for @tlSelectDateRange.
  ///
  /// In en, this message translates to:
  /// **'Select date range'**
  String get tlSelectDateRange;

  /// No description provided for @tlTypeOfRecord.
  ///
  /// In en, this message translates to:
  /// **'Type of record'**
  String get tlTypeOfRecord;

  /// No description provided for @tlAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get tlAll;

  /// No description provided for @tlCustomEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Custom…'**
  String get tlCustomEllipsis;

  /// No description provided for @tlReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get tlReset;

  /// No description provided for @tlShowResults.
  ///
  /// In en, this message translates to:
  /// **'Show results'**
  String get tlShowResults;

  /// No description provided for @srchEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Search your records'**
  String get srchEmptyTitle;

  /// No description provided for @srchEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Type a doctor, hospital, test or medicine name, or any word from a record.'**
  String get srchEmptyHint;

  /// No description provided for @srchError.
  ///
  /// In en, this message translates to:
  /// **'Unable to search right now.'**
  String get srchError;

  /// No description provided for @srchSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching…'**
  String get srchSearching;

  /// No description provided for @srchNoMatch.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches “{text}”. Try a different word or check the spelling.'**
  String srchNoMatch(String text);

  /// No description provided for @srchFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 record found} other{{count} records found}}'**
  String srchFound(int count);

  /// No description provided for @shareUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Medical Records can import PDFs and photos (JPG, PNG, WebP).'**
  String get shareUnsupported;

  /// No description provided for @shareFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to open a shared file. Please try sharing it again.'**
  String get shareFailed;

  /// No description provided for @shareSaved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Record saved} other{{count} records saved}}'**
  String shareSaved(int count);

  /// No description provided for @shareAddDocuments.
  ///
  /// In en, this message translates to:
  /// **'Add {count} documents'**
  String shareAddDocuments(int count);

  /// No description provided for @shareNext.
  ///
  /// In en, this message translates to:
  /// **'Next: document {n} of {total}.'**
  String shareNext(int n, int total);

  /// No description provided for @shareCheckEach.
  ///
  /// In en, this message translates to:
  /// **'You will check each one before it is saved.'**
  String get shareCheckEach;

  /// No description provided for @sharePdfN.
  ///
  /// In en, this message translates to:
  /// **'PDF {n}'**
  String sharePdfN(int n);

  /// No description provided for @sharePhotoN.
  ///
  /// In en, this message translates to:
  /// **'Photo {n}'**
  String sharePhotoN(int n);

  /// No description provided for @shareReviewNext.
  ///
  /// In en, this message translates to:
  /// **'Review next'**
  String get shareReviewNext;

  /// No description provided for @shareReviewOneByOne.
  ///
  /// In en, this message translates to:
  /// **'Review one by one'**
  String get shareReviewOneByOne;

  /// No description provided for @shareStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get shareStop;

  /// No description provided for @shareFilesStay.
  ///
  /// In en, this message translates to:
  /// **'Files stay on this device.'**
  String get shareFilesStay;

  /// No description provided for @detReferenceInfo.
  ///
  /// In en, this message translates to:
  /// **'Reference information on this report ({count})'**
  String detReferenceInfo(int count);

  /// No description provided for @detReferenceInfoHint.
  ///
  /// In en, this message translates to:
  /// **'Printed by the lab for comparison. These are not your results.'**
  String get detReferenceInfoHint;

  /// No description provided for @detRefColCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get detRefColCategory;

  /// No description provided for @detRefColDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get detRefColDescription;

  /// No description provided for @detRefColRange.
  ///
  /// In en, this message translates to:
  /// **'Range'**
  String get detRefColRange;

  /// No description provided for @detRefColRangeUnit.
  ///
  /// In en, this message translates to:
  /// **'Range ({unit})'**
  String detRefColRangeUnit(String unit);

  /// No description provided for @detPrintedTitle.
  ///
  /// In en, this message translates to:
  /// **'Printed title'**
  String get detPrintedTitle;

  /// No description provided for @detDateLine.
  ///
  /// In en, this message translates to:
  /// **'{kind}: {date}'**
  String detDateLine(String kind, String date);

  /// No description provided for @detConfirmPatient.
  ///
  /// In en, this message translates to:
  /// **'Confirm patient'**
  String get detConfirmPatient;

  /// No description provided for @detPatientMismatch.
  ///
  /// In en, this message translates to:
  /// **'The name on this document ({docName}) is different from {name}\'s profile name.'**
  String detPatientMismatch(String docName, String name);

  /// No description provided for @detInvestigations.
  ///
  /// In en, this message translates to:
  /// **'Investigations'**
  String get detInvestigations;

  /// No description provided for @detShowMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get detShowMore;

  /// No description provided for @detShowLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get detShowLess;

  /// No description provided for @detKindEcg.
  ///
  /// In en, this message translates to:
  /// **'ECG'**
  String get detKindEcg;

  /// No description provided for @detKindEcho.
  ///
  /// In en, this message translates to:
  /// **'ECHO'**
  String get detKindEcho;

  /// No description provided for @anzAnalyze.
  ///
  /// In en, this message translates to:
  /// **'Analyze'**
  String get anzAnalyze;

  /// No description provided for @anzNotAnalyzed.
  ///
  /// In en, this message translates to:
  /// **'Not analyzed'**
  String get anzNotAnalyzed;

  /// No description provided for @anzProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing…'**
  String get anzProcessing;

  /// No description provided for @anzCompleted.
  ///
  /// In en, this message translates to:
  /// **'Analysis completed'**
  String get anzCompleted;

  /// No description provided for @anzFailed.
  ///
  /// In en, this message translates to:
  /// **'Analysis failed'**
  String get anzFailed;

  /// No description provided for @anzFailedBody.
  ///
  /// In en, this message translates to:
  /// **'The details could not be read from this document. Your original file is safe.'**
  String get anzFailedBody;

  /// No description provided for @anzFileMissing.
  ///
  /// In en, this message translates to:
  /// **'The saved file could not be opened. It may be missing or damaged.'**
  String get anzFileMissing;

  /// No description provided for @anzSavedHint.
  ///
  /// In en, this message translates to:
  /// **'Tap Analyze to read the details.'**
  String get anzSavedHint;

  /// No description provided for @anzSavedForOther.
  ///
  /// In en, this message translates to:
  /// **'This exact file is already saved for someone else, or for no one. Add it again?'**
  String get anzSavedForOther;

  /// No description provided for @foAiRead.
  ///
  /// In en, this message translates to:
  /// **'AI-read'**
  String get foAiRead;

  /// No description provided for @foSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by type of record or date.'**
  String get foSearchHint;

  /// No description provided for @foReading.
  ///
  /// In en, this message translates to:
  /// **'Reading type and date… This can take a minute or two.'**
  String get foReading;

  /// No description provided for @foReadRetry.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read type and date yet. Will try again.'**
  String get foReadRetry;

  /// No description provided for @foReadConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Read type and date with AI?'**
  String get foReadConsentTitle;

  /// No description provided for @foReadConsentIntro.
  ///
  /// In en, this message translates to:
  /// **'{appName} can send each document you add to a cloud AI service (Google Gemini) to find what kind of document it is and its date.'**
  String foReadConsentIntro(String appName);

  /// No description provided for @foReadConsentWhat.
  ///
  /// In en, this message translates to:
  /// **'What is sent: the first pages of each document you add, as they are. Nothing is blacked out: names, hospital numbers and test results on the page are sent.'**
  String get foReadConsentWhat;

  /// No description provided for @foReadConsentKept.
  ///
  /// In en, this message translates to:
  /// **'Only the type, the date and the patient name printed on it are kept, on this phone. The name is used only to ask you whose record it is; nothing is assigned until you confirm. Nothing else the AI reads is saved or shown. Your original file is never changed.'**
  String get foReadConsentKept;

  /// No description provided for @foReadConsentLimits.
  ///
  /// In en, this message translates to:
  /// **'AI can be wrong. A type or date it reads is marked “AI-read”. When it is not sure, the record stays “Other” or “Date not known”.'**
  String get foReadConsentLimits;

  /// No description provided for @foReadConsentNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get foReadConsentNotNow;

  /// No description provided for @foReadSetting.
  ///
  /// In en, this message translates to:
  /// **'Read type and date with AI'**
  String get foReadSetting;

  /// No description provided for @foReadSettingHint.
  ///
  /// In en, this message translates to:
  /// **'Sends the first pages of each document you add to Google Gemini, as they are. Only the type, date and printed patient name are kept.'**
  String get foReadSettingHint;

  /// No description provided for @frCheckValue.
  ///
  /// In en, this message translates to:
  /// **'Please check this value.'**
  String get frCheckValue;

  /// No description provided for @frUnreadable.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t read this. Try a clearer photo, or type the value.'**
  String get frUnreadable;

  /// No description provided for @frReasonNoRowEvidence.
  ///
  /// In en, this message translates to:
  /// **'Please check this value. It is not printed next to its test name.'**
  String get frReasonNoRowEvidence;

  /// No description provided for @frReasonFarOutsideRange.
  ///
  /// In en, this message translates to:
  /// **'Please check this value. It is very far from the printed range.'**
  String get frReasonFarOutsideRange;

  /// No description provided for @frReasonLowConfidence.
  ///
  /// In en, this message translates to:
  /// **'Please check this value. This line was hard to read.'**
  String get frReasonLowConfidence;

  /// No description provided for @frTwoReadings.
  ///
  /// In en, this message translates to:
  /// **'Two different readings. Choose one, or type the value.'**
  String get frTwoReadings;

  /// No description provided for @frStatePassed.
  ///
  /// In en, this message translates to:
  /// **'Checked'**
  String get frStatePassed;

  /// No description provided for @frStateNeedsReview.
  ///
  /// In en, this message translates to:
  /// **'Please check'**
  String get frStateNeedsReview;

  /// No description provided for @frStateConflicting.
  ///
  /// In en, this message translates to:
  /// **'Two readings'**
  String get frStateConflicting;

  /// No description provided for @frStateUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read'**
  String get frStateUnreadable;

  /// No description provided for @frStateAutoCorrected.
  ///
  /// In en, this message translates to:
  /// **'Corrected automatically'**
  String get frStateAutoCorrected;

  /// No description provided for @frStateUserVerified.
  ///
  /// In en, this message translates to:
  /// **'Confirmed by you'**
  String get frStateUserVerified;

  /// No description provided for @frStateUserCorrected.
  ///
  /// In en, this message translates to:
  /// **'Changed by you'**
  String get frStateUserCorrected;

  /// No description provided for @frStateNotFound.
  ///
  /// In en, this message translates to:
  /// **'Not found'**
  String get frStateNotFound;

  /// No description provided for @frAutoCorrectedSwap.
  ///
  /// In en, this message translates to:
  /// **'The results of {first} and {second} looked swapped. They now match the ranges printed on the report.'**
  String frAutoCorrectedSwap(String first, String second);

  /// No description provided for @frAutoCorrectedGlyph.
  ///
  /// In en, this message translates to:
  /// **'A misread character was fixed: {from} is now {to}.'**
  String frAutoCorrectedGlyph(String from, String to);

  /// No description provided for @frAutoCorrectedUnit.
  ///
  /// In en, this message translates to:
  /// **'The unit was tidied: {from} is now {to}.'**
  String frAutoCorrectedUnit(String from, String to);

  /// No description provided for @frUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get frUndo;

  /// No description provided for @frUndoDone.
  ///
  /// In en, this message translates to:
  /// **'Changed back to the value as read.'**
  String get frUndoDone;

  /// No description provided for @frDetails.
  ///
  /// In en, this message translates to:
  /// **'Technical details'**
  String get frDetails;

  /// No description provided for @frLeaveUnresolved.
  ///
  /// In en, this message translates to:
  /// **'Leave unresolved'**
  String get frLeaveUnresolved;

  /// No description provided for @frLeftUnresolved.
  ///
  /// In en, this message translates to:
  /// **'Left unresolved. Not used in Test Results, charts or summaries.'**
  String get frLeftUnresolved;

  /// No description provided for @frCheckNow.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get frCheckNow;

  /// No description provided for @frUseThis.
  ///
  /// In en, this message translates to:
  /// **'Use this'**
  String get frUseThis;

  /// No description provided for @frReadBy.
  ///
  /// In en, this message translates to:
  /// **'{source}: {value}'**
  String frReadBy(String source, String value);

  /// No description provided for @frSourceRules.
  ///
  /// In en, this message translates to:
  /// **'Read on this phone'**
  String get frSourceRules;

  /// No description provided for @frSourceCloud.
  ///
  /// In en, this message translates to:
  /// **'Read by cloud AI'**
  String get frSourceCloud;

  /// No description provided for @frDetailOriginal.
  ///
  /// In en, this message translates to:
  /// **'As read'**
  String get frDetailOriginal;

  /// No description provided for @frDetailSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested'**
  String get frDetailSuggested;

  /// No description provided for @frDetailFinal.
  ///
  /// In en, this message translates to:
  /// **'Saved value'**
  String get frDetailFinal;

  /// No description provided for @frDetailEvidence.
  ///
  /// In en, this message translates to:
  /// **'From the document'**
  String get frDetailEvidence;

  /// No description provided for @frDetailPage.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String frDetailPage(int page);

  /// No description provided for @frDetailMethod.
  ///
  /// In en, this message translates to:
  /// **'How it was read'**
  String get frDetailMethod;

  /// No description provided for @frDetailReason.
  ///
  /// In en, this message translates to:
  /// **'Why it was flagged'**
  String get frDetailReason;

  /// No description provided for @frDetailAction.
  ///
  /// In en, this message translates to:
  /// **'What you did'**
  String get frDetailAction;

  /// No description provided for @frDetailWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get frDetailWhen;

  /// No description provided for @frActionConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get frActionConfirmed;

  /// No description provided for @frActionEdited.
  ///
  /// In en, this message translates to:
  /// **'Edited'**
  String get frActionEdited;

  /// No description provided for @frActionAccepted.
  ///
  /// In en, this message translates to:
  /// **'Suggestion accepted'**
  String get frActionAccepted;

  /// No description provided for @frActionRejected.
  ///
  /// In en, this message translates to:
  /// **'Suggestion rejected'**
  String get frActionRejected;

  /// No description provided for @frActionLeft.
  ///
  /// In en, this message translates to:
  /// **'Left unresolved'**
  String get frActionLeft;

  /// No description provided for @frValuesToCheck.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 value to check} other{{count} values to check}}'**
  String frValuesToCheck(int count);

  /// No description provided for @frReviewHistory.
  ///
  /// In en, this message translates to:
  /// **'Review history'**
  String get frReviewHistory;

  /// No description provided for @frReviewHistoryHint.
  ///
  /// In en, this message translates to:
  /// **'Values that were checked or changed, with what was first read.'**
  String get frReviewHistoryHint;

  /// No description provided for @frUnresolvedResults.
  ///
  /// In en, this message translates to:
  /// **'Results to check'**
  String get frUnresolvedResults;

  /// No description provided for @frUnresolvedResultsHint.
  ///
  /// In en, this message translates to:
  /// **'These results were left unresolved. They are not used in Test Results, charts or summaries. Edit the record to check them.'**
  String get frUnresolvedResultsHint;

  /// No description provided for @frFieldLabValue.
  ///
  /// In en, this message translates to:
  /// **'{test}: result'**
  String frFieldLabValue(String test);

  /// No description provided for @frFieldLabUnit.
  ///
  /// In en, this message translates to:
  /// **'{test}: unit'**
  String frFieldLabUnit(String test);

  /// No description provided for @frFieldLabRow.
  ///
  /// In en, this message translates to:
  /// **'{test}'**
  String frFieldLabRow(String test);

  /// No description provided for @fndBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item to review} other{{count} items to review}}'**
  String fndBannerTitle(int count);

  /// No description provided for @fndBannerBody.
  ///
  /// In en, this message translates to:
  /// **'Medicines and follow-ups read by AI from your documents.'**
  String get fndBannerBody;

  /// No description provided for @fndSectionToReview.
  ///
  /// In en, this message translates to:
  /// **'Items to review'**
  String get fndSectionToReview;

  /// No description provided for @fndScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'To review'**
  String get fndScreenTitle;

  /// No description provided for @fndScreenIntro.
  ///
  /// In en, this message translates to:
  /// **'Read by AI from the original documents. Check each one against the original before you set anything up. Nothing is created until you confirm.'**
  String get fndScreenIntro;

  /// No description provided for @fndEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing to review'**
  String get fndEmptyTitle;

  /// No description provided for @fndEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Medicines and follow-ups read from new documents appear here for you to check.'**
  String get fndEmptyMessage;

  /// No description provided for @fndUnassignedGroup.
  ///
  /// In en, this message translates to:
  /// **'Not assigned to a family member'**
  String get fndUnassignedGroup;

  /// No description provided for @fndViewSource.
  ///
  /// In en, this message translates to:
  /// **'View source (page {page})'**
  String fndViewSource(int page);

  /// No description provided for @fndViewSourceNoPage.
  ///
  /// In en, this message translates to:
  /// **'View source'**
  String get fndViewSourceNoPage;

  /// No description provided for @fndFrom.
  ///
  /// In en, this message translates to:
  /// **'From: {type}, {date}'**
  String fndFrom(String type, String date);

  /// No description provided for @fndFromPage.
  ///
  /// In en, this message translates to:
  /// **'From: {type}, {date}, page {page}'**
  String fndFromPage(String type, String date, int page);

  /// No description provided for @fndDateUnknown.
  ///
  /// In en, this message translates to:
  /// **'date not known'**
  String get fndDateUnknown;

  /// No description provided for @fndAiLabel.
  ///
  /// In en, this message translates to:
  /// **'Read by AI — check against the original'**
  String get fndAiLabel;

  /// No description provided for @fndHandwritten.
  ///
  /// In en, this message translates to:
  /// **'Handwritten — not verified'**
  String get fndHandwritten;

  /// No description provided for @fndUnclear.
  ///
  /// In en, this message translates to:
  /// **'Unclear — not verified'**
  String get fndUnclear;

  /// No description provided for @fndConflict.
  ///
  /// In en, this message translates to:
  /// **'Conflicting instructions in the document'**
  String get fndConflict;

  /// No description provided for @fndHistorical.
  ///
  /// In en, this message translates to:
  /// **'Mentioned as a past medicine'**
  String get fndHistorical;

  /// No description provided for @fndDiscontinued.
  ///
  /// In en, this message translates to:
  /// **'Marked as stopped in the document'**
  String get fndDiscontinued;

  /// No description provided for @fndPastNote.
  ///
  /// In en, this message translates to:
  /// **'This medicine is mentioned as past or stopped, not as a current prescription, so a reminder can\'t be set up from it. You can dismiss it.'**
  String get fndPastNote;

  /// No description provided for @fndFieldName.
  ///
  /// In en, this message translates to:
  /// **'Medicine name'**
  String get fndFieldName;

  /// No description provided for @fndFieldStrength.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get fndFieldStrength;

  /// No description provided for @fndFieldDose.
  ///
  /// In en, this message translates to:
  /// **'Dose'**
  String get fndFieldDose;

  /// No description provided for @fndFieldFrequency.
  ///
  /// In en, this message translates to:
  /// **'How often'**
  String get fndFieldFrequency;

  /// No description provided for @fndFieldDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration (optional)'**
  String get fndFieldDuration;

  /// No description provided for @fndDurationOptional.
  ///
  /// In en, this message translates to:
  /// **'Leave blank if not written'**
  String get fndDurationOptional;

  /// No description provided for @fndStrengthOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional. Leave blank if it isn’t written.'**
  String get fndStrengthOptional;

  /// No description provided for @fndRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get fndRequired;

  /// No description provided for @fndStartDate.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get fndStartDate;

  /// No description provided for @fndChooseStart.
  ///
  /// In en, this message translates to:
  /// **'Choose when to start (required)'**
  String get fndChooseStart;

  /// No description provided for @fndFillRequired.
  ///
  /// In en, this message translates to:
  /// **'To set up a reminder, fill in the medicine name and how often, choose a start date, and tick the box above.'**
  String get fndFillRequired;

  /// No description provided for @fndCheckedAll.
  ///
  /// In en, this message translates to:
  /// **'I checked all the above details against the original prescription.'**
  String get fndCheckedAll;

  /// No description provided for @fndCheckedAllUnverified.
  ///
  /// In en, this message translates to:
  /// **'Read from handwriting or unclear text: it stays unverified until you check it in the original and tick this box.'**
  String get fndCheckedAllUnverified;

  /// No description provided for @fndSectionSource.
  ///
  /// In en, this message translates to:
  /// **'Source document'**
  String get fndSectionSource;

  /// No description provided for @fndSectionRead.
  ///
  /// In en, this message translates to:
  /// **'Read by AI'**
  String get fndSectionRead;

  /// No description provided for @fndSectionReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder details'**
  String get fndSectionReminder;

  /// No description provided for @fndSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'{type} · {date}'**
  String fndSourceTitle(String type, String date);

  /// No description provided for @fndOwnerAndPage.
  ///
  /// In en, this message translates to:
  /// **'{owner} · Page {page}'**
  String fndOwnerAndPage(String owner, int page);

  /// No description provided for @fndViewOriginal.
  ///
  /// In en, this message translates to:
  /// **'View original'**
  String get fndViewOriginal;

  /// No description provided for @fndViewOriginalPage.
  ///
  /// In en, this message translates to:
  /// **'View original (page {page})'**
  String fndViewOriginalPage(int page);

  /// No description provided for @fndWrittenOnPrescription.
  ///
  /// In en, this message translates to:
  /// **'Written on the prescription'**
  String get fndWrittenOnPrescription;

  /// No description provided for @fndFieldNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Medicine name (required)'**
  String get fndFieldNameRequired;

  /// No description provided for @fndFieldStrengthOptional.
  ///
  /// In en, this message translates to:
  /// **'Strength (optional)'**
  String get fndFieldStrengthOptional;

  /// No description provided for @fndFieldDoseRequired.
  ///
  /// In en, this message translates to:
  /// **'Dose (required)'**
  String get fndFieldDoseRequired;

  /// No description provided for @fndFieldDoseOptional.
  ///
  /// In en, this message translates to:
  /// **'Dose (optional)'**
  String get fndFieldDoseOptional;

  /// No description provided for @fndFieldFrequencyRequired.
  ///
  /// In en, this message translates to:
  /// **'How often (required)'**
  String get fndFieldFrequencyRequired;

  /// No description provided for @fndFieldDurationShort.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get fndFieldDurationShort;

  /// No description provided for @fndStartDateRequired.
  ///
  /// In en, this message translates to:
  /// **'Start date (required)'**
  String get fndStartDateRequired;

  /// No description provided for @fndChooseDate.
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get fndChooseDate;

  /// No description provided for @fndCheckedAllHint.
  ///
  /// In en, this message translates to:
  /// **'Compare each detail with the original before ticking.'**
  String get fndCheckedAllHint;

  /// No description provided for @fndCheckedFields.
  ///
  /// In en, this message translates to:
  /// **'Checked: {fields}'**
  String fndCheckedFields(String fields);

  /// No description provided for @fndNotWritten.
  ///
  /// In en, this message translates to:
  /// **'Not written'**
  String get fndNotWritten;

  /// No description provided for @fndMatchesOriginal.
  ///
  /// In en, this message translates to:
  /// **'I checked this against the original'**
  String get fndMatchesOriginal;

  /// No description provided for @fndCheckAllFirst.
  ///
  /// In en, this message translates to:
  /// **'Check every field against the original before setting up a reminder.'**
  String get fndCheckAllFirst;

  /// No description provided for @fndOldDocument.
  ///
  /// In en, this message translates to:
  /// **'This prescription is from {date} — is it still current?'**
  String fndOldDocument(String date);

  /// No description provided for @fndStillCurrent.
  ///
  /// In en, this message translates to:
  /// **'Yes, it is to be taken now'**
  String get fndStillCurrent;

  /// No description provided for @fndOwnerFirst.
  ///
  /// In en, this message translates to:
  /// **'Confirm whose record this is first'**
  String get fndOwnerFirst;

  /// No description provided for @fndSetUpReminder.
  ///
  /// In en, this message translates to:
  /// **'Set up medicine reminder'**
  String get fndSetUpReminder;

  /// No description provided for @fndDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get fndDismiss;

  /// No description provided for @fndDismissed.
  ///
  /// In en, this message translates to:
  /// **'Dismissed'**
  String get fndDismissed;

  /// No description provided for @fndReminderSet.
  ///
  /// In en, this message translates to:
  /// **'Medicine reminder set up'**
  String get fndReminderSet;

  /// No description provided for @fndMedicineTitle.
  ///
  /// In en, this message translates to:
  /// **'Check medicine'**
  String get fndMedicineTitle;

  /// No description provided for @fndFollowUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Check follow-up'**
  String get fndFollowUpTitle;

  /// No description provided for @fndFollowUpLabel.
  ///
  /// In en, this message translates to:
  /// **'Follow-up'**
  String get fndFollowUpLabel;

  /// No description provided for @fndFollowUpExplicit.
  ///
  /// In en, this message translates to:
  /// **'Date written: {date}'**
  String fndFollowUpExplicit(String date);

  /// No description provided for @fndFollowUpRelative.
  ///
  /// In en, this message translates to:
  /// **'Timing written: {timing}'**
  String fndFollowUpRelative(String timing);

  /// No description provided for @fndFollowUpNoDate.
  ///
  /// In en, this message translates to:
  /// **'Follow-up written without a date'**
  String get fndFollowUpNoDate;

  /// No description provided for @fndFollowUpUnclear.
  ///
  /// In en, this message translates to:
  /// **'The date or timing can\'t be read clearly'**
  String get fndFollowUpUnclear;

  /// No description provided for @fndPickDateNote.
  ///
  /// In en, this message translates to:
  /// **'No date is written. You choose the date in the next step.'**
  String get fndPickDateNote;

  /// No description provided for @fndFieldDoctor.
  ///
  /// In en, this message translates to:
  /// **'Doctor'**
  String get fndFieldDoctor;

  /// No description provided for @fndFieldDepartment.
  ///
  /// In en, this message translates to:
  /// **'Department'**
  String get fndFieldDepartment;

  /// No description provided for @fndFieldHospital.
  ///
  /// In en, this message translates to:
  /// **'Hospital or clinic'**
  String get fndFieldHospital;

  /// No description provided for @fndFieldInstructions.
  ///
  /// In en, this message translates to:
  /// **'Instructions'**
  String get fndFieldInstructions;

  /// No description provided for @fndScheduleVisit.
  ///
  /// In en, this message translates to:
  /// **'Schedule appointment'**
  String get fndScheduleVisit;

  /// No description provided for @fndScheduled.
  ///
  /// In en, this message translates to:
  /// **'Appointment scheduled'**
  String get fndScheduled;

  /// No description provided for @fndSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save. Please try again.'**
  String get fndSaveFailed;

  /// No description provided for @fndAiExtracted.
  ///
  /// In en, this message translates to:
  /// **'AI extracted · Not verified'**
  String get fndAiExtracted;

  /// No description provided for @fndNotExtracted.
  ///
  /// In en, this message translates to:
  /// **'Not extracted'**
  String get fndNotExtracted;

  /// No description provided for @fndNotExtractedFields.
  ///
  /// In en, this message translates to:
  /// **'Not extracted: {fields}'**
  String fndNotExtractedFields(String fields);

  /// No description provided for @fndNoDetailsExtracted.
  ///
  /// In en, this message translates to:
  /// **'Details not extracted'**
  String get fndNoDetailsExtracted;

  /// No description provided for @fndStatusVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get fndStatusVerified;

  /// No description provided for @fndStatusNeedsReview.
  ///
  /// In en, this message translates to:
  /// **'Needs review'**
  String get fndStatusNeedsReview;

  /// No description provided for @fndStatusMismatch.
  ///
  /// In en, this message translates to:
  /// **'Mismatch'**
  String get fndStatusMismatch;

  /// No description provided for @fndOpensCheck.
  ///
  /// In en, this message translates to:
  /// **'Opens Check medicine'**
  String get fndOpensCheck;

  /// No description provided for @fndNameCheck.
  ///
  /// In en, this message translates to:
  /// **'Name check'**
  String get fndNameCheck;

  /// No description provided for @fndNameChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the name online…'**
  String get fndNameChecking;

  /// No description provided for @fndNameFound.
  ///
  /// In en, this message translates to:
  /// **'Found online: {name}'**
  String fndNameFound(String name);

  /// No description provided for @fndNameFoundGeneric.
  ///
  /// In en, this message translates to:
  /// **'Found online: {name} ({generic})'**
  String fndNameFoundGeneric(String name, String generic);

  /// No description provided for @fndNameDidYouMean.
  ///
  /// In en, this message translates to:
  /// **'Did you mean {name}?'**
  String fndNameDidYouMean(String name);

  /// No description provided for @fndNameUseSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Use this name'**
  String get fndNameUseSuggestion;

  /// No description provided for @fndNameNotFound.
  ///
  /// In en, this message translates to:
  /// **'Not found online — check the spelling against the original'**
  String get fndNameNotFound;

  /// No description provided for @fndNameUnclear.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check the name online'**
  String get fndNameUnclear;

  /// No description provided for @fndNameHintOnly.
  ///
  /// In en, this message translates to:
  /// **'Only a hint. Still check the original and tick the box below.'**
  String get fndNameHintOnly;

  /// No description provided for @fndNameOpenSource.
  ///
  /// In en, this message translates to:
  /// **'Open {site}'**
  String fndNameOpenSource(String site);

  /// No description provided for @dsPrompt.
  ///
  /// In en, this message translates to:
  /// **'Date not confirmed — is it {date}?'**
  String dsPrompt(String date);

  /// No description provided for @dsWritten.
  ///
  /// In en, this message translates to:
  /// **'Written on the document: “{text}”'**
  String dsWritten(String text);

  /// No description provided for @dsWrittenByHand.
  ///
  /// In en, this message translates to:
  /// **'Handwritten on the document: “{text}”'**
  String dsWrittenByHand(String text);

  /// No description provided for @dsYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get dsYes;

  /// No description provided for @dsYesSemantics.
  ///
  /// In en, this message translates to:
  /// **'Yes, the date is {date}'**
  String dsYesSemantics(String date);

  /// No description provided for @dsChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get dsChange;

  /// No description provided for @dsNotKnown.
  ///
  /// In en, this message translates to:
  /// **'Not known'**
  String get dsNotKnown;

  /// No description provided for @dsPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Date of this document'**
  String get dsPickTitle;

  /// No description provided for @dsSaved.
  ///
  /// In en, this message translates to:
  /// **'Date saved'**
  String get dsSaved;

  /// No description provided for @dsKeptUnknown.
  ///
  /// In en, this message translates to:
  /// **'Kept as “Date not known”'**
  String get dsKeptUnknown;

  /// No description provided for @dsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save. Please try again.'**
  String get dsSaveFailed;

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

  /// No description provided for @navReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get navReminders;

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
  /// **'Health'**
  String get moreTrends;

  /// No description provided for @moreAppointments.
  ///
  /// In en, this message translates to:
  /// **'Visit Schedule'**
  String get moreAppointments;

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

  /// Title of the Records (timeline) screen; short in Tamil so it fits next to the actions.
  ///
  /// In en, this message translates to:
  /// **'Medical Records'**
  String get recordsScreenTitle;

  /// No description provided for @idNameOnDocument.
  ///
  /// In en, this message translates to:
  /// **'Name on document: {name}'**
  String idNameOnDocument(String name);

  /// No description provided for @idSelectedPerson.
  ///
  /// In en, this message translates to:
  /// **'Selected: {name}'**
  String idSelectedPerson(String name);

  /// No description provided for @idMatchesProfile.
  ///
  /// In en, this message translates to:
  /// **'Matches the profile name'**
  String get idMatchesProfile;

  /// No description provided for @idMismatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Patient name mismatch'**
  String get idMismatchTitle;

  /// No description provided for @idMismatchBody.
  ///
  /// In en, this message translates to:
  /// **'This document seems to be for someone else. Choose the right family member before saving.'**
  String get idMismatchBody;

  /// No description provided for @idChooseAnother.
  ///
  /// In en, this message translates to:
  /// **'Assign to another family member'**
  String get idChooseAnother;

  /// No description provided for @idCancelImport.
  ///
  /// In en, this message translates to:
  /// **'Cancel import'**
  String get idCancelImport;

  /// No description provided for @idConfirmDespite.
  ///
  /// In en, this message translates to:
  /// **'Keep it for {name} anyway'**
  String idConfirmDespite(String name);

  /// No description provided for @idMoveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Move to {name} anyway'**
  String idMoveAnyway(String name);

  /// No description provided for @idConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Save under {name}?'**
  String idConfirmTitle(String name);

  /// No description provided for @idConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The name on the document ({docName}) is different from the name in {name}\'s profile. Continue only if you are sure this is {name}\'s record, for example when the hospital spelled the name differently.'**
  String idConfirmBody(String docName, String name);

  /// No description provided for @idConfirmYes.
  ///
  /// In en, this message translates to:
  /// **'Yes, it is {name}\'s record'**
  String idConfirmYes(String name);

  /// No description provided for @idConfirmedDespite.
  ///
  /// In en, this message translates to:
  /// **'You confirmed this is {name}\'s record.'**
  String idConfirmedDespite(String name);

  /// No description provided for @idNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Patient name not found on the document'**
  String get idNotFoundTitle;

  /// No description provided for @idUnclearTitle.
  ///
  /// In en, this message translates to:
  /// **'Patient name couldn\'t be read clearly'**
  String get idUnclearTitle;

  /// No description provided for @idReadAs.
  ///
  /// In en, this message translates to:
  /// **'Read as: {name}'**
  String idReadAs(String name);

  /// No description provided for @idCheckPersonHint.
  ///
  /// In en, this message translates to:
  /// **'Check that this record is for the right person before saving.'**
  String get idCheckPersonHint;

  /// No description provided for @idThisIsFor.
  ///
  /// In en, this message translates to:
  /// **'This is for {name}'**
  String idThisIsFor(String name);

  /// No description provided for @idConfirmedFor.
  ///
  /// In en, this message translates to:
  /// **'Confirmed: this record is for {name}.'**
  String idConfirmedFor(String name);

  /// No description provided for @idSaveBlocked.
  ///
  /// In en, this message translates to:
  /// **'Check whose record this is before saving.'**
  String get idSaveBlocked;

  /// No description provided for @idNameMatches.
  ///
  /// In en, this message translates to:
  /// **'Name matches'**
  String get idNameMatches;

  /// No description provided for @idMoveBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The name on this record is different from {name}\'s profile name.} other{The names on {count} of these records are different from {name}\'s profile name.}}'**
  String idMoveBody(int count, String name);

  /// No description provided for @idBelongsTo.
  ///
  /// In en, this message translates to:
  /// **'This document appears to belong to {docPerson}, but you are viewing {person}.'**
  String idBelongsTo(String docPerson, String person);

  /// No description provided for @idSwitchTo.
  ///
  /// In en, this message translates to:
  /// **'Switch to {name}'**
  String idSwitchTo(String name);

  /// No description provided for @idSeveralMatch.
  ///
  /// In en, this message translates to:
  /// **'The name on this document matches more than one family member. Choose who it is for.'**
  String get idSeveralMatch;

  /// No description provided for @dupAlreadySavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Already saved'**
  String get dupAlreadySavedTitle;

  /// No description provided for @dupAlreadySavedFor.
  ///
  /// In en, this message translates to:
  /// **'This file is already saved for {name}.'**
  String dupAlreadySavedFor(String name);

  /// No description provided for @dupOpenExisting.
  ///
  /// In en, this message translates to:
  /// **'Open existing record'**
  String get dupOpenExisting;

  /// No description provided for @dupSavedForOther.
  ///
  /// In en, this message translates to:
  /// **'This exact file is already saved for {name}. Saving it for someone else could be a mistake, for example a file shared in the wrong chat.'**
  String dupSavedForOther(String name);

  /// No description provided for @dupNearTitle.
  ///
  /// In en, this message translates to:
  /// **'Possible duplicate'**
  String get dupNearTitle;

  /// No description provided for @dupNearBody.
  ///
  /// In en, this message translates to:
  /// **'This looks like a document you already saved on {date} ({title}).'**
  String dupNearBody(String date, String title);

  /// No description provided for @dupSaveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Save anyway'**
  String get dupSaveAnyway;

  /// No description provided for @idAutoAssigned.
  ///
  /// In en, this message translates to:
  /// **'Assigned to {name} — name on document: {docName}'**
  String idAutoAssigned(String name, String docName);

  /// No description provided for @idAutoUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Saved as Unassigned — patient not confirmed (name on document: {docName})'**
  String idAutoUnassigned(String docName);

  /// No description provided for @idAutoUnassignedNoName.
  ///
  /// In en, this message translates to:
  /// **'Saved as Unassigned — patient not confirmed (no name found)'**
  String get idAutoUnassignedNoName;

  /// No description provided for @idChoosePerson.
  ///
  /// In en, this message translates to:
  /// **'Choose person'**
  String get idChoosePerson;

  /// No description provided for @idPatientNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Patient not confirmed'**
  String get idPatientNotConfirmed;

  /// No description provided for @idOwnerConfirmQuestion.
  ///
  /// In en, this message translates to:
  /// **'This report is for {docName}. Save it under {member}?'**
  String idOwnerConfirmQuestion(String docName, String member);

  /// No description provided for @idOwnerConfirmYes.
  ///
  /// In en, this message translates to:
  /// **'Yes, {name}'**
  String idOwnerConfirmYes(String name);

  /// No description provided for @idOwnerChooseAnother.
  ///
  /// In en, this message translates to:
  /// **'Choose another person'**
  String get idOwnerChooseAnother;

  /// No description provided for @idOwnerConfirmNeeded.
  ///
  /// In en, this message translates to:
  /// **'Confirm who this record is for'**
  String get idOwnerConfirmNeeded;

  /// No description provided for @idConfirmOwner.
  ///
  /// In en, this message translates to:
  /// **'Confirm whose record this is'**
  String get idConfirmOwner;

  /// No description provided for @idDocumentSays.
  ///
  /// In en, this message translates to:
  /// **'The document says: {name}'**
  String idDocumentSays(String name);

  /// No description provided for @idLeaveUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Leave Unassigned'**
  String get idLeaveUnassigned;

  /// No description provided for @idOwnerMismatchFlag.
  ///
  /// In en, this message translates to:
  /// **'Name on document doesn’t match {name} — check'**
  String idOwnerMismatchFlag(String name);

  /// No description provided for @idOwnerNameFound.
  ///
  /// In en, this message translates to:
  /// **'A patient name was found on this document. Nothing is assigned until you confirm.'**
  String get idOwnerNameFound;

  /// No description provided for @idKeptUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Kept in Unassigned'**
  String get idKeptUnassigned;

  /// No description provided for @idMovedToUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Moved to Unassigned'**
  String get idMovedToUnassigned;

  /// No description provided for @foSavedUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Saved to Unassigned. After it is read, you’ll be asked to confirm whose record it is.'**
  String get foSavedUnassigned;

  /// No description provided for @medDoseStatusTaken.
  ///
  /// In en, this message translates to:
  /// **'Taken'**
  String get medDoseStatusTaken;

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
  /// **'Last {days} days: {taken} taken, {missed} missed'**
  String medDoseChartSummary(int days, int taken, int missed);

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
  /// **'Appointment'**
  String get medReminderKindFollowUp;

  /// No description provided for @medReminderKindRepeatTest.
  ///
  /// In en, this message translates to:
  /// **'Lab test'**
  String get medReminderKindRepeatTest;

  /// No description provided for @medReminderKindCustom.
  ///
  /// In en, this message translates to:
  /// **'Other'**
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

  /// No description provided for @medPlanTimesADay.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Once a day} other{{count} times a day}}'**
  String medPlanTimesADay(int count);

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

  /// No description provided for @medDoseAdherence.
  ///
  /// In en, this message translates to:
  /// **'Dose adherence'**
  String get medDoseAdherence;

  /// No description provided for @medMissedRule.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{A dose is marked missed if it isn\'t confirmed within 1 hour of its scheduled time.} other{A dose is marked missed if it isn\'t confirmed within {hours} hours of its scheduled time.}}'**
  String medMissedRule(int hours);

  /// No description provided for @medDoseCountPill.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 dose} other{{count} doses}}'**
  String medDoseCountPill(int count);

  /// No description provided for @medNoDosesDueLastDays.
  ///
  /// In en, this message translates to:
  /// **'No doses due in the last {days} days'**
  String medNoDosesDueLastDays(int days);

  /// No description provided for @medDoseTrackingError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load dose tracking'**
  String get medDoseTrackingError;

  /// No description provided for @medDoseTrackingLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get medDoseTrackingLoading;

  /// No description provided for @medDoseHistoryHint.
  ///
  /// In en, this message translates to:
  /// **'Taken and skipped doses for each medicine'**
  String get medDoseHistoryHint;

  /// No description provided for @medStartedOn.
  ///
  /// In en, this message translates to:
  /// **'Started {date}'**
  String medStartedOn(String date);

  /// No description provided for @medEndsOn.
  ///
  /// In en, this message translates to:
  /// **'until {date}'**
  String medEndsOn(String date);

  /// No description provided for @medStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get medStatusActive;

  /// No description provided for @medStatusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get medStatusPaused;

  /// No description provided for @medViewPdf.
  ///
  /// In en, this message translates to:
  /// **'View original'**
  String get medViewPdf;

  /// No description provided for @medSourcePage.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String medSourcePage(int page);

  /// No description provided for @medDoseTrackingSection.
  ///
  /// In en, this message translates to:
  /// **'Dose tracking'**
  String get medDoseTrackingSection;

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

  /// No description provided for @medPlanOnlyWhenNeeded.
  ///
  /// In en, this message translates to:
  /// **'Only when needed (SOS)'**
  String get medPlanOnlyWhenNeeded;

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

  /// No description provided for @medPlanUntilDate.
  ///
  /// In en, this message translates to:
  /// **'until {date}'**
  String medPlanUntilDate(String date);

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
  /// **'Found in this record. You can schedule a visit for it.'**
  String get medFoundInRecordFollowUp;

  /// No description provided for @medTurnOnReminders.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Turn on 1 reminder} other{Turn on {count} reminders}}'**
  String medTurnOnReminders(int count);

  /// No description provided for @medScheduleAppointment.
  ///
  /// In en, this message translates to:
  /// **'Schedule a visit'**
  String get medScheduleAppointment;

  /// No description provided for @medSetTimes.
  ///
  /// In en, this message translates to:
  /// **'Set times'**
  String get medSetTimes;

  /// No description provided for @medStatTaken.
  ///
  /// In en, this message translates to:
  /// **'Taken'**
  String get medStatTaken;

  /// No description provided for @medStatMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get medStatMissed;

  /// No description provided for @medStillDue.
  ///
  /// In en, this message translates to:
  /// **'Still due'**
  String get medStillDue;

  /// No description provided for @medShowMoreCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show 1 more} other{Show {count} more}}'**
  String medShowMoreCount(int count);

  /// No description provided for @medShowFewer.
  ///
  /// In en, this message translates to:
  /// **'Show fewer'**
  String get medShowFewer;

  /// No description provided for @medDayDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'Show this day\'s doses'**
  String get medDayDetailsHint;

  /// No description provided for @medWhenTakeIt.
  ///
  /// In en, this message translates to:
  /// **'When do you take it?'**
  String get medWhenTakeIt;

  /// No description provided for @medSlotTileSemantics.
  ///
  /// In en, this message translates to:
  /// **'{part}, {time}'**
  String medSlotTileSemantics(String part, String time);

  /// No description provided for @medChangeSlotTime.
  ///
  /// In en, this message translates to:
  /// **'Change {part} time, {time}'**
  String medChangeSlotTime(String part, String time);

  /// No description provided for @medTimesSummary.
  ///
  /// In en, this message translates to:
  /// **'Reminders at {times}'**
  String medTimesSummary(String times);

  /// No description provided for @medTimesSummaryDetails.
  ///
  /// In en, this message translates to:
  /// **'Reminders at {times} ({details})'**
  String medTimesSummaryDetails(String times, String details);

  /// No description provided for @medNoTimesChosenHint.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one time, or turn on “Only when needed (SOS)”.'**
  String get medNoTimesChosenHint;

  /// No description provided for @medOtherTime.
  ///
  /// In en, this message translates to:
  /// **'Other time…'**
  String get medOtherTime;

  /// No description provided for @medOtherTimesLabel.
  ///
  /// In en, this message translates to:
  /// **'Other times'**
  String get medOtherTimesLabel;

  /// No description provided for @medAmountEachTime.
  ///
  /// In en, this message translates to:
  /// **'Amount each time (optional)'**
  String get medAmountEachTime;

  /// No description provided for @medFoodQuestion.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get medFoodQuestion;

  /// No description provided for @medFoodNoMatter.
  ///
  /// In en, this message translates to:
  /// **'Doesn’t matter'**
  String get medFoodNoMatter;

  /// No description provided for @medUsualTimesTitle.
  ///
  /// In en, this message translates to:
  /// **'Usual times'**
  String get medUsualTimesTitle;

  /// No description provided for @medUsualTimesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Used when you set up a new medicine. Medicines already saved keep their times.'**
  String get medUsualTimesSubtitle;

  /// No description provided for @medUsualTimeOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'{part} times are between {from} and {to}.'**
  String medUsualTimeOutOfRange(String part, String from, String to);

  /// No description provided for @medUsualTimeSaved.
  ///
  /// In en, this message translates to:
  /// **'{part}: {time}. New medicines will use this time.'**
  String medUsualTimeSaved(String part, String time);

  /// No description provided for @medNotifMedicineTitleAt.
  ///
  /// In en, this message translates to:
  /// **'Medicine reminder · {time}'**
  String medNotifMedicineTitleAt(String time);

  /// No description provided for @medChooseTimeFor.
  ///
  /// In en, this message translates to:
  /// **'Choose the time for {part}'**
  String medChooseTimeFor(String part);

  /// No description provided for @medTapToChooseTime.
  ///
  /// In en, this message translates to:
  /// **'Tap to choose a time'**
  String get medTapToChooseTime;

  /// No description provided for @medTimeNeeded.
  ///
  /// In en, this message translates to:
  /// **'Choose a time'**
  String get medTimeNeeded;

  /// No description provided for @medPendingTimesHint.
  ///
  /// In en, this message translates to:
  /// **'The prescription says {parts}. Tap each one to choose the exact time.'**
  String medPendingTimesHint(String parts);

  /// No description provided for @medReminderKindDocument.
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get medReminderKindDocument;

  /// No description provided for @medNotifActionSnooze.
  ///
  /// In en, this message translates to:
  /// **'Snooze 1 hour'**
  String get medNotifActionSnooze;

  /// No description provided for @medReminderDateMissing.
  ///
  /// In en, this message translates to:
  /// **'Choose a due date.'**
  String get medReminderDateMissing;

  /// No description provided for @medReminderPastDateError.
  ///
  /// In en, this message translates to:
  /// **'Choose today or a later date.'**
  String get medReminderPastDateError;

  /// No description provided for @medReminderTooLong.
  ///
  /// In en, this message translates to:
  /// **'Keep it to {max} characters or fewer.'**
  String medReminderTooLong(int max);

  /// No description provided for @medRemindersViewGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get medRemindersViewGeneral;

  /// No description provided for @medNewReminder.
  ///
  /// In en, this message translates to:
  /// **'New reminder'**
  String get medNewReminder;

  /// No description provided for @medEditReminder.
  ///
  /// In en, this message translates to:
  /// **'Edit reminder'**
  String get medEditReminder;

  /// No description provided for @medReminderTitleField.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get medReminderTitleField;

  /// No description provided for @medReminderDescriptionField.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get medReminderDescriptionField;

  /// No description provided for @medReminderCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get medReminderCategory;

  /// No description provided for @medDueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get medDueDate;

  /// No description provided for @medChooseADate.
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get medChooseADate;

  /// No description provided for @medNoTimeSet.
  ///
  /// In en, this message translates to:
  /// **'No time set'**
  String get medNoTimeSet;

  /// No description provided for @medTimeOptional.
  ///
  /// In en, this message translates to:
  /// **'Time (optional)'**
  String get medTimeOptional;

  /// No description provided for @medSetTime.
  ///
  /// In en, this message translates to:
  /// **'Set time'**
  String get medSetTime;

  /// No description provided for @medUntimedNoAlertHint.
  ///
  /// In en, this message translates to:
  /// **'Without a time there is no notification until you choose an alert time for reminders without a time in Settings.'**
  String get medUntimedNoAlertHint;

  /// No description provided for @medUntimedAlertHint.
  ///
  /// In en, this message translates to:
  /// **'Without a time the notification comes at {time} on the due date.'**
  String medUntimedAlertHint(String time);

  /// No description provided for @medReminderFor.
  ///
  /// In en, this message translates to:
  /// **'For'**
  String get medReminderFor;

  /// No description provided for @medReminderHospital.
  ///
  /// In en, this message translates to:
  /// **'Hospital or clinic (optional)'**
  String get medReminderHospital;

  /// No description provided for @medNotChosen.
  ///
  /// In en, this message translates to:
  /// **'Not chosen'**
  String get medNotChosen;

  /// No description provided for @medReminderCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get medReminderCompleted;

  /// No description provided for @medSnooze.
  ///
  /// In en, this message translates to:
  /// **'Snooze'**
  String get medSnooze;

  /// No description provided for @medSnoozeTitle.
  ///
  /// In en, this message translates to:
  /// **'Snooze until'**
  String get medSnoozeTitle;

  /// No description provided for @medSnoozeOneHour.
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get medSnoozeOneHour;

  /// No description provided for @medSnoozeTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get medSnoozeTomorrow;

  /// No description provided for @medSnoozePick.
  ///
  /// In en, this message translates to:
  /// **'Pick a time'**
  String get medSnoozePick;

  /// No description provided for @medSnoozeNeedsSetting.
  ///
  /// In en, this message translates to:
  /// **'Choose an alert time for reminders without a time in Settings first.'**
  String get medSnoozeNeedsSetting;

  /// No description provided for @medSnoozedUntil.
  ///
  /// In en, this message translates to:
  /// **'Snoozed until {when}'**
  String medSnoozedUntil(String when);

  /// No description provided for @medSnoozePastError.
  ///
  /// In en, this message translates to:
  /// **'Choose a time in the future.'**
  String get medSnoozePastError;

  /// No description provided for @medUntimedAlertTitle.
  ///
  /// In en, this message translates to:
  /// **'Alert time for reminders without a time'**
  String get medUntimedAlertTitle;

  /// No description provided for @medUntimedAlertNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set: reminders without a time give no notification.'**
  String get medUntimedAlertNotSet;

  /// No description provided for @medUntimedAlertSetTo.
  ///
  /// In en, this message translates to:
  /// **'{time} on the due date.'**
  String medUntimedAlertSetTo(String time);

  /// No description provided for @dhDayCounts.
  ///
  /// In en, this message translates to:
  /// **'{taken} Taken · {missed} Missed'**
  String dhDayCounts(int taken, int missed);

  /// No description provided for @sumIntro.
  ///
  /// In en, this message translates to:
  /// **'Prepared from records saved in MedRecords. Values are copied from the original reports; check the originals for details.'**
  String get sumIntro;

  /// No description provided for @sumDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Not medical advice. Discuss results with your doctor.'**
  String get sumDisclaimer;

  /// No description provided for @sumDateNotWritten.
  ///
  /// In en, this message translates to:
  /// **'Date not written'**
  String get sumDateNotWritten;

  /// No description provided for @sumGeneratedOn.
  ///
  /// In en, this message translates to:
  /// **'Generated on {date}'**
  String sumGeneratedOn(String date);

  /// No description provided for @sumWrittenUndated.
  ///
  /// In en, this message translates to:
  /// **'{value} (as written on an undated document)'**
  String sumWrittenUndated(String value);

  /// No description provided for @sumWrittenOn.
  ///
  /// In en, this message translates to:
  /// **'{value} (as written on {date})'**
  String sumWrittenOn(String value, String date);

  /// No description provided for @sumPrescribedOn.
  ///
  /// In en, this message translates to:
  /// **'As prescribed on {date}'**
  String sumPrescribedOn(String date);

  /// No description provided for @sumPrescribedOnBy.
  ///
  /// In en, this message translates to:
  /// **'As prescribed on {date} by {doctor}'**
  String sumPrescribedOnBy(String date, String doctor);

  /// No description provided for @sumCountTestResults.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 test result} other{{n} test results}}'**
  String sumCountTestResults(int n);

  /// No description provided for @sumCountMedicines.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 medicine} other{{n} medicines}}'**
  String sumCountMedicines(int n);

  /// No description provided for @sumCountDiagnoses.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 diagnosis} other{{n} diagnoses}}'**
  String sumCountDiagnoses(int n);

  /// No description provided for @sumCountDocuments.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 document} other{{n} documents}}'**
  String sumCountDocuments(int n);

  /// No description provided for @sumCountRecords.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 record} other{{n} records}}'**
  String sumCountRecords(int n);

  /// No description provided for @sumIncludedNote.
  ///
  /// In en, this message translates to:
  /// **'The PDF will include: patient details as written, {tests}, {medicines} prescribed in the last {days} days, {diagnoses} written in documents, and a list of {documents}. The original files are not attached.'**
  String sumIncludedNote(
    String tests,
    String medicines,
    int days,
    String diagnoses,
    String documents,
  );

  /// No description provided for @sumItemPatient.
  ///
  /// In en, this message translates to:
  /// **'Patient details as written'**
  String get sumItemPatient;

  /// No description provided for @sumItemMedicines.
  ///
  /// In en, this message translates to:
  /// **'{medicines} prescribed in the last {days} days'**
  String sumItemMedicines(String medicines, int days);

  /// No description provided for @sumItemRecords.
  ///
  /// In en, this message translates to:
  /// **'A list of {records}'**
  String sumItemRecords(String records);

  /// No description provided for @sumUndatedLab.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 report has results but no date, so its values are not in this table. See \"Documents included\".} other{{n} reports have results but no date, so their values are not in this table. See \"Documents included\".}}'**
  String sumUndatedLab(int n);

  /// No description provided for @sumUndatedRx.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 prescription has no date and is not listed here.} other{{n} prescriptions have no date and are not listed here.}}'**
  String sumUndatedRx(int n);

  /// No description provided for @sumMissedLine.
  ///
  /// In en, this message translates to:
  /// **'{name}: {missed} of {total} doses missed'**
  String sumMissedLine(String name, int missed, int total);

  /// No description provided for @sumMissedHeading.
  ///
  /// In en, this message translates to:
  /// **'Missed doses by medicine'**
  String get sumMissedHeading;

  /// No description provided for @sumDoseSourceNote.
  ///
  /// In en, this message translates to:
  /// **'Counted from doses marked in the app\'s medicine reminders. A dose not marked within 2 hours of its time counts as missed.'**
  String get sumDoseSourceNote;

  /// No description provided for @sumFlagHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get sumFlagHigh;

  /// No description provided for @sumFlagLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get sumFlagLow;

  /// No description provided for @sumUnassignedRecords.
  ///
  /// In en, this message translates to:
  /// **'Unassigned records'**
  String get sumUnassignedRecords;

  /// No description provided for @sumAllRecords.
  ///
  /// In en, this message translates to:
  /// **'All records'**
  String get sumAllRecords;

  /// No description provided for @sumTitle.
  ///
  /// In en, this message translates to:
  /// **'Health summary — {name}'**
  String sumTitle(String name);

  /// No description provided for @sumHealthSummary.
  ///
  /// In en, this message translates to:
  /// **'Health summary'**
  String get sumHealthSummary;

  /// No description provided for @sumWhoFor.
  ///
  /// In en, this message translates to:
  /// **'Who is this summary for?'**
  String get sumWhoFor;

  /// No description provided for @sumPreviewFirst.
  ///
  /// In en, this message translates to:
  /// **'You will see a preview before anything is shared.'**
  String get sumPreviewFirst;

  /// No description provided for @sumPdfFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the PDF. Please try again.'**
  String get sumPdfFailed;

  /// No description provided for @sumLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load your records.'**
  String get sumLoadError;

  /// No description provided for @sumNoRecordsFor.
  ///
  /// In en, this message translates to:
  /// **'No records for {name}'**
  String sumNoRecordsFor(String name);

  /// No description provided for @sumNoRecordsMessage.
  ///
  /// In en, this message translates to:
  /// **'Add a record or assign existing records to {name} to make a summary.'**
  String sumNoRecordsMessage(String name);

  /// No description provided for @sumScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Share with doctor'**
  String get sumScreenTitle;

  /// No description provided for @sumSharePdf.
  ///
  /// In en, this message translates to:
  /// **'Share PDF'**
  String get sumSharePdf;

  /// No description provided for @sumPreparingPdf.
  ///
  /// In en, this message translates to:
  /// **'Preparing PDF…'**
  String get sumPreparingPdf;

  /// No description provided for @sumPdfWillInclude.
  ///
  /// In en, this message translates to:
  /// **'The PDF will include:'**
  String get sumPdfWillInclude;

  /// No description provided for @sumOriginalsNotAttached.
  ///
  /// In en, this message translates to:
  /// **'The original files are not attached.'**
  String get sumOriginalsNotAttached;

  /// No description provided for @sumNothingUploaded.
  ///
  /// In en, this message translates to:
  /// **'Nothing is uploaded. Share PDF opens your phone’s share menu, and you choose who receives it.'**
  String get sumNothingUploaded;

  /// No description provided for @sumSharingUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Sharing is not available on this device. This preview shows what the summary contains.'**
  String get sumSharingUnavailable;

  /// No description provided for @sumPatient.
  ///
  /// In en, this message translates to:
  /// **'Patient'**
  String get sumPatient;

  /// No description provided for @sumName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get sumName;

  /// No description provided for @sumRelation.
  ///
  /// In en, this message translates to:
  /// **'Relation'**
  String get sumRelation;

  /// No description provided for @sumAge.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get sumAge;

  /// No description provided for @sumGender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get sumGender;

  /// No description provided for @sumNotWritten.
  ///
  /// In en, this message translates to:
  /// **'Not written in the documents'**
  String get sumNotWritten;

  /// No description provided for @sumRecordsDated.
  ///
  /// In en, this message translates to:
  /// **'Records dated'**
  String get sumRecordsDated;

  /// No description provided for @sumNoDated.
  ///
  /// In en, this message translates to:
  /// **'No dated documents'**
  String get sumNoDated;

  /// No description provided for @sumRecentTests.
  ///
  /// In en, this message translates to:
  /// **'Recent test results'**
  String get sumRecentTests;

  /// No description provided for @sumNoTests.
  ///
  /// In en, this message translates to:
  /// **'No test results in dated reports.'**
  String get sumNoTests;

  /// No description provided for @sumFlagNote.
  ///
  /// In en, this message translates to:
  /// **'Flag: High / Low only where the value and the printed range are plain numbers. Ranges are from the latest report; they can differ between labs.'**
  String get sumFlagNote;

  /// No description provided for @sumMedicinesRecent.
  ///
  /// In en, this message translates to:
  /// **'Medicines prescribed recently'**
  String get sumMedicinesRecent;

  /// No description provided for @sumMedicinesNote.
  ///
  /// In en, this message translates to:
  /// **'From prescriptions dated in the last {days} days. This does not show whether they are still being taken.'**
  String sumMedicinesNote(int days);

  /// No description provided for @sumNoMedicines.
  ///
  /// In en, this message translates to:
  /// **'No medicines on prescriptions from the last {days} days.'**
  String sumNoMedicines(int days);

  /// No description provided for @sumDiagnoses.
  ///
  /// In en, this message translates to:
  /// **'Diagnoses written in documents'**
  String get sumDiagnoses;

  /// No description provided for @sumNoDiagnoses.
  ///
  /// In en, this message translates to:
  /// **'No diagnosis is written in the saved documents.'**
  String get sumNoDiagnoses;

  /// No description provided for @sumDocumentsIncluded.
  ///
  /// In en, this message translates to:
  /// **'Documents included'**
  String get sumDocumentsIncluded;

  /// No description provided for @sumRange.
  ///
  /// In en, this message translates to:
  /// **'Range: {range}'**
  String sumRange(String range);

  /// No description provided for @sumPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous: {values}'**
  String sumPrevious(String values);

  /// No description provided for @sumColTest.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get sumColTest;

  /// No description provided for @sumColLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest value'**
  String get sumColLatest;

  /// No description provided for @sumColRange.
  ///
  /// In en, this message translates to:
  /// **'Range'**
  String get sumColRange;

  /// No description provided for @sumColFlag.
  ///
  /// In en, this message translates to:
  /// **'Flag'**
  String get sumColFlag;

  /// No description provided for @sumColPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous values'**
  String get sumColPrevious;

  /// No description provided for @sumColDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get sumColDate;

  /// No description provided for @sumColType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get sumColType;

  /// No description provided for @sumColTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get sumColTitle;

  /// No description provided for @sumColHospital.
  ///
  /// In en, this message translates to:
  /// **'Hospital / lab'**
  String get sumColHospital;

  /// No description provided for @sumFontNote.
  ///
  /// In en, this message translates to:
  /// **'Some characters (for example emoji or some scripts) cannot be shown in this PDF and appear as \"{placeholder}\". See the original documents or the app.'**
  String sumFontNote(String placeholder);

  /// No description provided for @sumPage.
  ///
  /// In en, this message translates to:
  /// **'Page {page}/{pages}'**
  String sumPage(int page, int pages);

  /// No description provided for @aboutPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get aboutPrivacyPolicy;

  /// No description provided for @aboutPrivacySubtitle.
  ///
  /// In en, this message translates to:
  /// **'What the app stores, and where'**
  String get aboutPrivacySubtitle;

  /// No description provided for @aboutLicences.
  ///
  /// In en, this message translates to:
  /// **'Open-source licences'**
  String get aboutLicences;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String aboutVersion(String version);

  /// No description provided for @ppTitle.
  ///
  /// In en, this message translates to:
  /// **'{app} privacy policy'**
  String ppTitle(String app);

  /// No description provided for @ppLastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last updated {date}'**
  String ppLastUpdated(String date);

  /// No description provided for @ppPermissionsHeading.
  ///
  /// In en, this message translates to:
  /// **'Permissions (Android)'**
  String get ppPermissionsHeading;

  /// No description provided for @ppPermissionsIntro.
  ///
  /// In en, this message translates to:
  /// **'The app does not ask for camera, storage, location or contacts permissions. Photos and files come from the phone’s own camera and file pickers, which give the app only what you choose.'**
  String get ppPermissionsIntro;

  /// No description provided for @permInternetLabel.
  ///
  /// In en, this message translates to:
  /// **'Internet'**
  String get permInternetLabel;

  /// No description provided for @permInternetReason.
  ///
  /// In en, this message translates to:
  /// **'Used only in builds that offer cloud reading, to send one document for cloud reading after you choose it. Your records are never uploaded otherwise.'**
  String get permInternetReason;

  /// No description provided for @permNetworkLabel.
  ///
  /// In en, this message translates to:
  /// **'View network connections'**
  String get permNetworkLabel;

  /// No description provided for @permNetworkReason.
  ///
  /// In en, this message translates to:
  /// **'Added by Google’s ML Kit text-recognition library (its data-transport component), which can check whether the phone is online. The app itself does not use it.'**
  String get permNetworkReason;

  /// No description provided for @permBiometricLabel.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint / face unlock'**
  String get permBiometricLabel;

  /// No description provided for @permBiometricReason.
  ///
  /// In en, this message translates to:
  /// **'For the optional app lock. The phone checks your fingerprint, face, PIN or pattern; the app never sees or stores them.'**
  String get permBiometricReason;

  /// No description provided for @permFingerprintLabel.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint unlock (older Android)'**
  String get permFingerprintLabel;

  /// No description provided for @permFingerprintReason.
  ///
  /// In en, this message translates to:
  /// **'Added by Android’s biometric library: fingerprint unlock for the optional app lock on older Android versions. The phone checks your fingerprint; the app never sees or stores it.'**
  String get permFingerprintReason;

  /// No description provided for @permNotificationsLabel.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get permNotificationsLabel;

  /// No description provided for @permNotificationsReason.
  ///
  /// In en, this message translates to:
  /// **'For medicine and follow-up reminders you set up. You can refuse it; reminders are then only listed in the app.'**
  String get permNotificationsReason;

  /// No description provided for @permBootLabel.
  ///
  /// In en, this message translates to:
  /// **'Run at startup'**
  String get permBootLabel;

  /// No description provided for @permBootReason.
  ///
  /// In en, this message translates to:
  /// **'Puts your reminders back after the phone restarts. Nothing else runs at startup.'**
  String get permBootReason;

  /// No description provided for @permFullScreenLabel.
  ///
  /// In en, this message translates to:
  /// **'Full-screen alerts'**
  String get permFullScreenLabel;

  /// No description provided for @permFullScreenReason.
  ///
  /// In en, this message translates to:
  /// **'Only for the optional medicine alarm mode (off by default): a medicine reminder shows on the full screen and rings until you tap Taken or Skip. Asked for only when you turn alarm mode on. Nothing from your records is shown before you unlock the phone.'**
  String get permFullScreenReason;

  /// No description provided for @permVibrateLabel.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get permVibrateLabel;

  /// No description provided for @permVibrateReason.
  ///
  /// In en, this message translates to:
  /// **'Added by the notifications library so a reminder can vibrate.'**
  String get permVibrateReason;

  /// No description provided for @ppShortTitle.
  ///
  /// In en, this message translates to:
  /// **'In short'**
  String get ppShortTitle;

  /// No description provided for @ppShort1.
  ///
  /// In en, this message translates to:
  /// **'{app} keeps your family’s medical records on this phone. There is no account, no advertising and no analytics. We (the developer) cannot see your records.'**
  String ppShort1(String app);

  /// No description provided for @ppStoredTitle.
  ///
  /// In en, this message translates to:
  /// **'What is stored, and where'**
  String get ppStoredTitle;

  /// No description provided for @ppStored1.
  ///
  /// In en, this message translates to:
  /// **'Documents you add (photos, PDFs, files shared from other apps), the details you or the app fill in (dates, doctors, tests, medicines), family members, emergency cards, reminders and the doses you mark as taken or skipped are stored only in this app’s private storage on this phone.'**
  String get ppStored1;

  /// No description provided for @ppStored2.
  ///
  /// In en, this message translates to:
  /// **'The database is encrypted with SQLCipher and every document file with AES-256-GCM. The keys are protected by the phone’s secure key storage (Android Keystore, iOS Keychain).'**
  String get ppStored2;

  /// No description provided for @ppStored3.
  ///
  /// In en, this message translates to:
  /// **'Records are excluded from the phone’s automatic device and cloud backups. Encryption cannot protect records on a rooted, jailbroken or otherwise compromised phone.'**
  String get ppStored3;

  /// No description provided for @ppReadingTitle.
  ///
  /// In en, this message translates to:
  /// **'How documents are read'**
  String get ppReadingTitle;

  /// No description provided for @ppReading1.
  ///
  /// In en, this message translates to:
  /// **'Text is read from documents on the phone: PDF text directly, and photos with on-device text recognition. The app then suggests details for you to check.'**
  String get ppReading1;

  /// No description provided for @ppReadingCloud.
  ///
  /// In en, this message translates to:
  /// **'Cloud check and cloud reading: after you agreed at setup, pages are sent to the developer’s server to be checked by Google Gemini: pages the phone found hard to read, and pages of lab reports, prescriptions and discharge summaries. What is sent: the page photo and the text the phone read from it. Lines with hospital identifiers are blacked out where the phone finds them; other details on the page, such as names, may still be visible. The server currently uses Google’s free Gemini tier: Google may use what is sent to improve its products, and people at Google may review it. You can also tap “Read with cloud AI” for a document to have that document read in the cloud. The server does not store the documents it receives and does not log their content. Cloud AI can make mistakes: for important values its reading is only a suggestion for you to confirm.'**
  String get ppReadingCloud;

  /// No description provided for @ppReadingNoCloud.
  ///
  /// In en, this message translates to:
  /// **'Cloud reading is not available in this version: no document leaves the phone to be read.'**
  String get ppReadingNoCloud;

  /// No description provided for @ppBackupsTitle.
  ///
  /// In en, this message translates to:
  /// **'Backups'**
  String get ppBackupsTitle;

  /// No description provided for @ppBackups1.
  ///
  /// In en, this message translates to:
  /// **'Backups are made only when you ask. A backup is a single .mrbak file encrypted with a password you choose (Argon2id and AES-256-GCM). You choose where it goes: saved on the phone or shared to an app or location you pick. Anyone with the file and the password can open it; the developer cannot recover a forgotten password.'**
  String get ppBackups1;

  /// No description provided for @ppLockTitle.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get ppLockTitle;

  /// No description provided for @ppLock1.
  ///
  /// In en, this message translates to:
  /// **'App lock is optional and off by default. It uses the phone’s own fingerprint, face, PIN or pattern. The app never sees or stores them. It can also hide the app in recent apps and block screenshots on Android.'**
  String get ppLock1;

  /// No description provided for @ppNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get ppNotificationsTitle;

  /// No description provided for @ppNotifications1.
  ///
  /// In en, this message translates to:
  /// **'Reminders are shown as phone notifications, which can appear on the lock screen. Medicine names are hidden in notifications by default; you can choose to show them in Settings.'**
  String get ppNotifications1;

  /// No description provided for @ppNotifications2.
  ///
  /// In en, this message translates to:
  /// **'Medicine reminders have Taken and Skip buttons. A tap on them while the app is closed is kept in the phone’s secure storage (only which reminder and when, no names) until the app next opens.'**
  String get ppNotifications2;

  /// No description provided for @ppSharingTitle.
  ///
  /// In en, this message translates to:
  /// **'Sharing'**
  String get ppSharingTitle;

  /// No description provided for @ppSharing1.
  ///
  /// In en, this message translates to:
  /// **'The app shares something only when you tap Share: for example a doctor summary PDF, an emergency card or a backup file. You choose who receives it through your phone’s share menu.'**
  String get ppSharing1;

  /// No description provided for @ppTrackingTitle.
  ///
  /// In en, this message translates to:
  /// **'No tracking'**
  String get ppTrackingTitle;

  /// No description provided for @ppTracking1.
  ///
  /// In en, this message translates to:
  /// **'The app contains no advertising, analytics or crash-reporting services, and keeps no logs in released versions.'**
  String get ppTracking1;

  /// No description provided for @ppAdviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Not medical advice'**
  String get ppAdviceTitle;

  /// No description provided for @ppAdvice1.
  ///
  /// In en, this message translates to:
  /// **'{app} stores and organises what your documents say. It does not diagnose or give medical advice. Always check with your doctor.'**
  String ppAdvice1(String app);

  /// No description provided for @ppDeletingTitle.
  ///
  /// In en, this message translates to:
  /// **'Deleting your data'**
  String get ppDeletingTitle;

  /// No description provided for @ppDeleting1.
  ///
  /// In en, this message translates to:
  /// **'Deleting a record removes it and its file from the phone. Uninstalling the app deletes all records stored in it. Backup files you saved elsewhere stay where you put them.'**
  String get ppDeleting1;

  /// No description provided for @ppChildrenTitle.
  ///
  /// In en, this message translates to:
  /// **'Children'**
  String get ppChildrenTitle;

  /// No description provided for @ppChildren1.
  ///
  /// In en, this message translates to:
  /// **'Parents and carers can keep records for their children. All of it stays on the phone as described above.'**
  String get ppChildren1;

  /// No description provided for @ppContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get ppContactTitle;

  /// No description provided for @ppContact1.
  ///
  /// In en, this message translates to:
  /// **'Questions about privacy: {contact}. If this policy changes, the new version will be in the app and at the same web address.'**
  String ppContact1(String contact);

  /// No description provided for @bkEncrypting.
  ///
  /// In en, this message translates to:
  /// **'Encrypting backup…'**
  String get bkEncrypting;

  /// No description provided for @bkCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'The backup could not be created. Please try again.'**
  String get bkCreateFailed;

  /// No description provided for @bkShareFailed.
  ///
  /// In en, this message translates to:
  /// **'Sharing failed. Try “Save to device” instead.'**
  String get bkShareFailed;

  /// No description provided for @bkSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved.'**
  String get bkSaved;

  /// No description provided for @bkSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Saving failed. Try “Share” instead.'**
  String get bkSaveFailed;

  /// No description provided for @bkFileOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'The file could not be opened.'**
  String get bkFileOpenFailed;

  /// No description provided for @bkChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking backup…'**
  String get bkChecking;

  /// No description provided for @bkWrongPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Wrong password'**
  String get bkWrongPasswordTitle;

  /// No description provided for @bkWrongPasswordBody.
  ///
  /// In en, this message translates to:
  /// **'That password does not open this backup. Check it and try again.'**
  String get bkWrongPasswordBody;

  /// No description provided for @bkRestoring.
  ///
  /// In en, this message translates to:
  /// **'Restoring…'**
  String get bkRestoring;

  /// No description provided for @bkRestoreComplete.
  ///
  /// In en, this message translates to:
  /// **'Restore complete: {counts}.'**
  String bkRestoreComplete(String counts);

  /// No description provided for @bkRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Restore failed. Your current records were not changed.'**
  String get bkRestoreFailed;

  /// No description provided for @bkTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup & restore'**
  String get bkTitle;

  /// No description provided for @bkBackupHeader.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get bkBackupHeader;

  /// No description provided for @bkBackupIntro.
  ///
  /// In en, this message translates to:
  /// **'Saves all records, family members and document files into one file, encrypted with a password you choose. Keep it somewhere safe, for example on a computer or a USB drive. The app does not upload it anywhere.'**
  String get bkBackupIntro;

  /// No description provided for @bkCreate.
  ///
  /// In en, this message translates to:
  /// **'Create backup'**
  String get bkCreate;

  /// No description provided for @bkReady.
  ///
  /// In en, this message translates to:
  /// **'Backup ready: {file}'**
  String bkReady(String file);

  /// No description provided for @bkShare.
  ///
  /// In en, this message translates to:
  /// **'Share…'**
  String get bkShare;

  /// No description provided for @bkSaveToDevice.
  ///
  /// In en, this message translates to:
  /// **'Save to device…'**
  String get bkSaveToDevice;

  /// No description provided for @bkRestoreHeader.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get bkRestoreHeader;

  /// No description provided for @bkRestoreIntro.
  ///
  /// In en, this message translates to:
  /// **'Opens a .mrbak backup file. You will see what it contains before anything is changed. Restoring replaces all records on this phone.'**
  String get bkRestoreIntro;

  /// No description provided for @bkRestoreButton.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup…'**
  String get bkRestoreButton;

  /// No description provided for @bkCountPeople.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 family member} other{{n} family members}}'**
  String bkCountPeople(int n);

  /// No description provided for @bkCountFiles.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 document file} other{{n} document files}}'**
  String bkCountFiles(int n);

  /// No description provided for @bkErrWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong password. Check it and try again.'**
  String get bkErrWrongPassword;

  /// No description provided for @bkErrDamaged.
  ///
  /// In en, this message translates to:
  /// **'This backup file is damaged or was changed, so it cannot be restored. Your current records were not changed.'**
  String get bkErrDamaged;

  /// No description provided for @bkErrNewer.
  ///
  /// In en, this message translates to:
  /// **'This backup was made by a newer version of Medical Records. Update the app, then restore it.'**
  String get bkErrNewer;

  /// No description provided for @bkErrInvalid.
  ///
  /// In en, this message translates to:
  /// **'This is not a Medical Records backup file.'**
  String get bkErrInvalid;

  /// No description provided for @bkErrUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The backup could not be read. Your current records were not changed.'**
  String get bkErrUnreadable;

  /// No description provided for @bkReplaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace all records?'**
  String get bkReplaceTitle;

  /// No description provided for @bkContains.
  ///
  /// In en, this message translates to:
  /// **'Backup from {date} contains:'**
  String bkContains(String date);

  /// No description provided for @bkReplaceWarning.
  ///
  /// In en, this message translates to:
  /// **'This replaces all records on this phone. Records added since the backup will be removed.'**
  String get bkReplaceWarning;

  /// No description provided for @bkReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get bkReplace;

  /// No description provided for @bkChoosePassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a backup password'**
  String get bkChoosePassword;

  /// No description provided for @bkPasswordWarning.
  ///
  /// In en, this message translates to:
  /// **'This password cannot be recovered. Without it the backup cannot be opened, by you or by anyone else. Anyone who knows it can open the backup.'**
  String get bkPasswordWarning;

  /// No description provided for @bkPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password (at least 8 characters)'**
  String get bkPasswordLabel;

  /// No description provided for @bkShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get bkShowPassword;

  /// No description provided for @bkHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get bkHidePassword;

  /// No description provided for @bkPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least {n} characters'**
  String bkPasswordTooShort(int n);

  /// No description provided for @bkPasswordRepeat.
  ///
  /// In en, this message translates to:
  /// **'Enter the password again'**
  String get bkPasswordRepeat;

  /// No description provided for @bkPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords do not match'**
  String get bkPasswordMismatch;

  /// No description provided for @bkPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup password'**
  String get bkPasswordTitle;

  /// No description provided for @bkPasswordUsed.
  ///
  /// In en, this message translates to:
  /// **'Password used for this backup'**
  String get bkPasswordUsed;

  /// No description provided for @bkOpen.
  ///
  /// In en, this message translates to:
  /// **'Open backup'**
  String get bkOpen;

  /// No description provided for @bkShareTitle.
  ///
  /// In en, this message translates to:
  /// **'MedRecords backup'**
  String get bkShareTitle;

  /// No description provided for @bkSaveDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Save backup'**
  String get bkSaveDialogTitle;

  /// No description provided for @lockDelayImmediately.
  ///
  /// In en, this message translates to:
  /// **'Immediately'**
  String get lockDelayImmediately;

  /// No description provided for @lockDelayOneMinute.
  ///
  /// In en, this message translates to:
  /// **'After 1 minute'**
  String get lockDelayOneMinute;

  /// No description provided for @lockDelayFiveMinutes.
  ///
  /// In en, this message translates to:
  /// **'After 5 minutes'**
  String get lockDelayFiveMinutes;

  /// No description provided for @lockReasonEnable.
  ///
  /// In en, this message translates to:
  /// **'Confirm to turn on app lock'**
  String get lockReasonEnable;

  /// No description provided for @lockReasonDisable.
  ///
  /// In en, this message translates to:
  /// **'Confirm to turn off app lock'**
  String get lockReasonDisable;

  /// No description provided for @lockReasonUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock Medical Records'**
  String get lockReasonUnlock;

  /// No description provided for @secBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup & restore'**
  String get secBackupTitle;

  /// No description provided for @secBackupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Encrypted with a password you choose'**
  String get secBackupSubtitle;

  /// No description provided for @secNoScreenLockTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up a screen lock first'**
  String get secNoScreenLockTitle;

  /// No description provided for @secNoScreenLockBody.
  ///
  /// In en, this message translates to:
  /// **'App lock uses your phone’s own fingerprint, face unlock, PIN, pattern or password. This phone has none set up, so app lock was not turned on.\n\nAdd a screen lock in your phone’s Settings, then try again.'**
  String get secNoScreenLockBody;

  /// No description provided for @secTooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in a moment.'**
  String get secTooManyAttempts;

  /// No description provided for @secEnableFailed.
  ///
  /// In en, this message translates to:
  /// **'App lock could not be turned on. Please try again.'**
  String get secEnableFailed;

  /// No description provided for @secAppLock.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get secAppLock;

  /// No description provided for @secAppLockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock with your fingerprint, face, or phone PIN / pattern'**
  String get secAppLockSubtitle;

  /// No description provided for @secLockAgain.
  ///
  /// In en, this message translates to:
  /// **'Lock again after leaving the app'**
  String get secLockAgain;

  /// No description provided for @secHideRecents.
  ///
  /// In en, this message translates to:
  /// **'Hide in recent apps'**
  String get secHideRecents;

  /// No description provided for @secHideRecentsIos.
  ///
  /// In en, this message translates to:
  /// **'Covers the app in the app switcher. Screenshots are not blocked on iPhone.'**
  String get secHideRecentsIos;

  /// No description provided for @secHideRecentsAndroid.
  ///
  /// In en, this message translates to:
  /// **'Shows a blank preview in recent apps and blocks screenshots.'**
  String get secHideRecentsAndroid;

  /// No description provided for @lockTooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a moment, or unlock your phone first, then try again.'**
  String get lockTooManyAttempts;

  /// No description provided for @lockNoScreenLock.
  ///
  /// In en, this message translates to:
  /// **'This phone no longer has a screen lock. Set a PIN, pattern or password in the phone’s settings to unlock.'**
  String get lockNoScreenLock;

  /// No description provided for @lockCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not check your identity. Please try again.'**
  String get lockCheckFailed;

  /// No description provided for @lockTitle.
  ///
  /// In en, this message translates to:
  /// **'Medical Records is locked'**
  String get lockTitle;

  /// No description provided for @lockBody.
  ///
  /// In en, this message translates to:
  /// **'Use your fingerprint, face, or phone PIN, pattern or password to open your records.'**
  String get lockBody;

  /// No description provided for @lockUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get lockUnlock;

  /// No description provided for @lockUnlocking.
  ///
  /// In en, this message translates to:
  /// **'Unlocking…'**
  String get lockUnlocking;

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
  /// **'Your records are stored only on this phone, encrypted. There is no account. Documents are read on the phone, and some pages are also checked by cloud AI (explained in the next step).'**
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

  /// No description provided for @pagesReadingPage.
  ///
  /// In en, this message translates to:
  /// **'Reading page {page} of {total}'**
  String pagesReadingPage(int page, int total);

  /// No description provided for @pagesCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 page} other{{n} pages}}'**
  String pagesCount(int n);

  /// No description provided for @pagesPageN.
  ///
  /// In en, this message translates to:
  /// **'Page {n}'**
  String pagesPageN(int n);

  /// No description provided for @pagesPageOf.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {total}'**
  String pagesPageOf(int page, int total);

  /// No description provided for @pagesTitle.
  ///
  /// In en, this message translates to:
  /// **'Pages of this document'**
  String get pagesTitle;

  /// No description provided for @pagesHint.
  ///
  /// In en, this message translates to:
  /// **'Put the pages in order. Remove any photo that is not part of this document.'**
  String get pagesHint;

  /// No description provided for @pagesAddCamera.
  ///
  /// In en, this message translates to:
  /// **'Add another page'**
  String get pagesAddCamera;

  /// No description provided for @pagesAddGallery.
  ///
  /// In en, this message translates to:
  /// **'Add photos from gallery'**
  String get pagesAddGallery;

  /// No description provided for @pagesCombine.
  ///
  /// In en, this message translates to:
  /// **'Combine into one document'**
  String get pagesCombine;

  /// No description provided for @pagesMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move page {n} up'**
  String pagesMoveUp(int n);

  /// No description provided for @pagesMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move page {n} down'**
  String pagesMoveDown(int n);

  /// No description provided for @pagesRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove page {n}'**
  String pagesRemove(int n);

  /// No description provided for @pagesGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Are these pages one document?'**
  String get pagesGroupTitle;

  /// No description provided for @pagesGroupBody.
  ///
  /// In en, this message translates to:
  /// **'These pages may be from different documents:'**
  String get pagesGroupBody;

  /// No description provided for @pagesReasonPatients.
  ///
  /// In en, this message translates to:
  /// **'Different patient names on different pages.'**
  String get pagesReasonPatients;

  /// No description provided for @pagesReasonHospitals.
  ///
  /// In en, this message translates to:
  /// **'Different hospitals or labs.'**
  String get pagesReasonHospitals;

  /// No description provided for @pagesReasonDates.
  ///
  /// In en, this message translates to:
  /// **'Different dates on different pages.'**
  String get pagesReasonDates;

  /// No description provided for @pagesReasonTypes.
  ///
  /// In en, this message translates to:
  /// **'Different kinds of document (for example a prescription and a lab report).'**
  String get pagesReasonTypes;

  /// No description provided for @pagesReasonPageNumbers.
  ///
  /// In en, this message translates to:
  /// **'The printed page numbers do not follow one another.'**
  String get pagesReasonPageNumbers;

  /// No description provided for @pagesReasonEachComplete.
  ///
  /// In en, this message translates to:
  /// **'Each page looks like a complete document of its own.'**
  String get pagesReasonEachComplete;

  /// No description provided for @pagesReasonUnclear.
  ///
  /// In en, this message translates to:
  /// **'The app could not tell whether the pages belong together.'**
  String get pagesReasonUnclear;

  /// No description provided for @pagesKeepOne.
  ///
  /// In en, this message translates to:
  /// **'Keep as one document'**
  String get pagesKeepOne;

  /// No description provided for @pagesSaveSeparately.
  ///
  /// In en, this message translates to:
  /// **'Save as separate documents'**
  String get pagesSaveSeparately;

  /// No description provided for @pagesDuplicateTitle.
  ///
  /// In en, this message translates to:
  /// **'Same page twice?'**
  String get pagesDuplicateTitle;

  /// No description provided for @pagesDuplicateBody.
  ///
  /// In en, this message translates to:
  /// **'Page {page} looks the same as page {same}.'**
  String pagesDuplicateBody(int page, int same);

  /// No description provided for @pagesRemoveDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Remove the repeated page'**
  String get pagesRemoveDuplicate;

  /// No description provided for @pagesKeepBoth.
  ///
  /// In en, this message translates to:
  /// **'Keep both'**
  String get pagesKeepBoth;

  /// No description provided for @pagesSeparateProgress.
  ///
  /// In en, this message translates to:
  /// **'Document {n} of {total}'**
  String pagesSeparateProgress(int n, int total);

  /// No description provided for @pagesRotate.
  ///
  /// In en, this message translates to:
  /// **'Rotate page'**
  String get pagesRotate;

  /// No description provided for @pagesReorder.
  ///
  /// In en, this message translates to:
  /// **'Change page order'**
  String get pagesReorder;

  /// No description provided for @pagesReorderDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get pagesReorderDone;

  /// No description provided for @pagesPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get pagesPrevious;

  /// No description provided for @pagesNext.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get pagesNext;

  /// No description provided for @pagesOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to open this page.'**
  String get pagesOpenFailed;

  /// No description provided for @combineAction.
  ///
  /// In en, this message translates to:
  /// **'Combine with another record'**
  String get combineAction;

  /// No description provided for @combinePickTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the record to add'**
  String get combinePickTitle;

  /// No description provided for @combinePickHint.
  ///
  /// In en, this message translates to:
  /// **'Only this person\'s records are shown. Its pages are added after this record\'s pages.'**
  String get combinePickHint;

  /// No description provided for @combineNone.
  ///
  /// In en, this message translates to:
  /// **'There is no other record of this person to combine.'**
  String get combineNone;

  /// No description provided for @combineConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Combine these records?'**
  String get combineConfirmTitle;

  /// No description provided for @combineConfirmKept.
  ///
  /// In en, this message translates to:
  /// **'Kept, with its details'**
  String get combineConfirmKept;

  /// No description provided for @combineConfirmAdded.
  ///
  /// In en, this message translates to:
  /// **'Its pages are added'**
  String get combineConfirmAdded;

  /// No description provided for @combineConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Test results, medicines and listed items of the second record are added (repeats skipped). Its other details (title, date, doctor, hospital, diagnosis, notes) will be removed. This cannot be undone.'**
  String get combineConfirmBody;

  /// No description provided for @combineButton.
  ///
  /// In en, this message translates to:
  /// **'Combine'**
  String get combineButton;

  /// No description provided for @combineDone.
  ///
  /// In en, this message translates to:
  /// **'Records combined.'**
  String get combineDone;

  /// No description provided for @combineFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to combine the records.'**
  String get combineFailed;

  /// No description provided for @recordsTitleFor.
  ///
  /// In en, this message translates to:
  /// **'Records — {name}'**
  String recordsTitleFor(String name);

  /// No description provided for @peopleViewing.
  ///
  /// In en, this message translates to:
  /// **'Viewing: {name}'**
  String peopleViewing(String name);

  /// No description provided for @peopleViewingSemantics.
  ///
  /// In en, this message translates to:
  /// **'Viewing: {name}. Tap to change'**
  String peopleViewingSemantics(String name);

  /// No description provided for @peopleUnassignedHint.
  ///
  /// In en, this message translates to:
  /// **'Records not assigned to anyone yet'**
  String get peopleUnassignedHint;

  /// No description provided for @peopleSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Whose records to show?'**
  String get peopleSwitchTitle;

  /// No description provided for @peopleSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'Choose whose records to look through.'**
  String get peopleSwitchHint;

  /// No description provided for @peopleForPerson.
  ///
  /// In en, this message translates to:
  /// **'For: {name}'**
  String peopleForPerson(String name);

  /// No description provided for @peopleForSemantics.
  ///
  /// In en, this message translates to:
  /// **'This record is for {name}. Tap to change'**
  String peopleForSemantics(String name);

  /// No description provided for @peopleWhoIsThisFor.
  ///
  /// In en, this message translates to:
  /// **'Who is this for?'**
  String get peopleWhoIsThisFor;

  /// No description provided for @peopleWhoIsThisForHint.
  ///
  /// In en, this message translates to:
  /// **'Choose the family member. The record is saved in their records.'**
  String get peopleWhoIsThisForHint;

  /// No description provided for @peopleDecideLater.
  ///
  /// In en, this message translates to:
  /// **'Not sure — decide later'**
  String get peopleDecideLater;

  /// No description provided for @peopleSavedTo.
  ///
  /// In en, this message translates to:
  /// **'Saved to {name}\'s records'**
  String peopleSavedTo(String name);

  /// No description provided for @peopleSavedUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Saved · not assigned to anyone yet'**
  String get peopleSavedUnassigned;

  /// No description provided for @peopleAssign.
  ///
  /// In en, this message translates to:
  /// **'Assign'**
  String get peopleAssign;

  /// No description provided for @peopleAssignTitle.
  ///
  /// In en, this message translates to:
  /// **'Assign records'**
  String get peopleAssignTitle;

  /// No description provided for @peopleAssignHint.
  ///
  /// In en, this message translates to:
  /// **'Select records, then choose who they belong to.'**
  String get peopleAssignHint;

  /// No description provided for @peopleSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get peopleSelectAll;

  /// No description provided for @peopleAssignCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Assign 1 record} other{Assign {count} records}}'**
  String peopleAssignCount(int count);

  /// No description provided for @peopleAssignWho.
  ///
  /// In en, this message translates to:
  /// **'Assign to whom?'**
  String get peopleAssignWho;

  /// No description provided for @peopleAssigned.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 record assigned to {name}} other{{count} records assigned to {name}}}'**
  String peopleAssigned(int count, String name);

  /// No description provided for @peopleAssignFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to assign the records. Please try again.'**
  String get peopleAssignFailed;

  /// No description provided for @peopleNothingToAssign.
  ///
  /// In en, this message translates to:
  /// **'Every record is assigned to someone.'**
  String get peopleNothingToAssign;

  /// No description provided for @peopleSuggestCard.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 record may belong to {name}} other{{count} records may belong to {name}}}'**
  String peopleSuggestCard(int count, String name);

  /// No description provided for @peopleSuggestReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get peopleSuggestReview;

  /// No description provided for @peopleSuggestTitle.
  ///
  /// In en, this message translates to:
  /// **'Records for {name}?'**
  String peopleSuggestTitle(String name);

  /// No description provided for @peopleSuggestHint.
  ///
  /// In en, this message translates to:
  /// **'The name on these records matches {name}. Nothing is moved until you confirm each one.'**
  String peopleSuggestHint(String name);

  /// No description provided for @peopleSuggestKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep unassigned'**
  String get peopleSuggestKeep;

  /// No description provided for @peopleSuggestDone.
  ///
  /// In en, this message translates to:
  /// **'Nothing left to check.'**
  String get peopleSuggestDone;

  /// No description provided for @peopleSuggestNoDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get peopleSuggestNoDate;

  /// No description provided for @recViewByCategory.
  ///
  /// In en, this message translates to:
  /// **'By category'**
  String get recViewByCategory;

  /// No description provided for @recViewTimeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get recViewTimeline;

  /// No description provided for @recViewSwitchLabel.
  ///
  /// In en, this message translates to:
  /// **'How to show records'**
  String get recViewSwitchLabel;

  /// No description provided for @recCatLabTests.
  ///
  /// In en, this message translates to:
  /// **'Lab reports'**
  String get recCatLabTests;

  /// No description provided for @recCatLabTestsHint.
  ///
  /// In en, this message translates to:
  /// **'Blood, urine and other test results'**
  String get recCatLabTestsHint;

  /// No description provided for @recCatImaging.
  ///
  /// In en, this message translates to:
  /// **'Imaging & scans'**
  String get recCatImaging;

  /// No description provided for @recCatImagingHint.
  ///
  /// In en, this message translates to:
  /// **'X-ray, ultrasound, CT, MRI'**
  String get recCatImagingHint;

  /// No description provided for @recCatBills.
  ///
  /// In en, this message translates to:
  /// **'Bills & receipts'**
  String get recCatBills;

  /// No description provided for @recCatBillsHint.
  ///
  /// In en, this message translates to:
  /// **'Hospital bills, pharmacy receipts'**
  String get recCatBillsHint;

  /// No description provided for @recCatPrescriptions.
  ///
  /// In en, this message translates to:
  /// **'Prescriptions'**
  String get recCatPrescriptions;

  /// No description provided for @recCatPrescriptionsHint.
  ///
  /// In en, this message translates to:
  /// **'Medicines written by doctors'**
  String get recCatPrescriptionsHint;

  /// No description provided for @recCatConsultations.
  ///
  /// In en, this message translates to:
  /// **'Consultation notes'**
  String get recCatConsultations;

  /// No description provided for @recCatConsultationsHint.
  ///
  /// In en, this message translates to:
  /// **'Doctor visit notes without medicines'**
  String get recCatConsultationsHint;

  /// No description provided for @recCatDischarge.
  ///
  /// In en, this message translates to:
  /// **'Discharge summaries'**
  String get recCatDischarge;

  /// No description provided for @recCatDischargeHint.
  ///
  /// In en, this message translates to:
  /// **'Summaries of a hospital stay'**
  String get recCatDischargeHint;

  /// No description provided for @recCatVaccinations.
  ///
  /// In en, this message translates to:
  /// **'Vaccination records'**
  String get recCatVaccinations;

  /// No description provided for @recCatVaccinationsHint.
  ///
  /// In en, this message translates to:
  /// **'Vaccines and vaccination cards'**
  String get recCatVaccinationsHint;

  /// No description provided for @recCatOther.
  ///
  /// In en, this message translates to:
  /// **'Other documents'**
  String get recCatOther;

  /// No description provided for @recCatOtherHint.
  ///
  /// In en, this message translates to:
  /// **'Referrals, appointment slips and documents of an unknown type'**
  String get recCatOtherHint;

  /// No description provided for @recUnassignedHeader.
  ///
  /// In en, this message translates to:
  /// **'Viewing: Unassigned — records not yet assigned to a family member'**
  String get recUnassignedHeader;

  /// No description provided for @recAssignRecord.
  ///
  /// In en, this message translates to:
  /// **'Assign {title} to a family member'**
  String recAssignRecord(String title);

  /// No description provided for @recCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No records} =1{1 record} other{{count} records}}'**
  String recCount(int count);

  /// No description provided for @recHospitalUnknown.
  ///
  /// In en, this message translates to:
  /// **'Hospital not known'**
  String get recHospitalUnknown;

  /// No description provided for @recHospitalUnknownHint.
  ///
  /// In en, this message translates to:
  /// **'No hospital name on these records'**
  String get recHospitalUnknownHint;

  /// No description provided for @recLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest: {date}'**
  String recLatest(String date);

  /// No description provided for @recDateUnknown.
  ///
  /// In en, this message translates to:
  /// **'Date not known'**
  String get recDateUnknown;

  /// No description provided for @recDateUnknownHint.
  ///
  /// In en, this message translates to:
  /// **'No date on these records'**
  String get recDateUnknownHint;

  /// No description provided for @recKindCollection.
  ///
  /// In en, this message translates to:
  /// **'Collection date'**
  String get recKindCollection;

  /// No description provided for @recKindReport.
  ///
  /// In en, this message translates to:
  /// **'Report date'**
  String get recKindReport;

  /// No description provided for @recKindBill.
  ///
  /// In en, this message translates to:
  /// **'Bill date'**
  String get recKindBill;

  /// No description provided for @recKindAppointment.
  ///
  /// In en, this message translates to:
  /// **'Appointment date'**
  String get recKindAppointment;

  /// No description provided for @recKindPrinted.
  ///
  /// In en, this message translates to:
  /// **'Date on document'**
  String get recKindPrinted;

  /// No description provided for @recAddedOn.
  ///
  /// In en, this message translates to:
  /// **'Uploaded on {date}'**
  String recAddedOn(String date);

  /// No description provided for @recSourcePdf.
  ///
  /// In en, this message translates to:
  /// **'Read from the PDF text'**
  String get recSourcePdf;

  /// No description provided for @recSourceOcr.
  ///
  /// In en, this message translates to:
  /// **'Read by text recognition on this phone'**
  String get recSourceOcr;

  /// No description provided for @recSourceCloud.
  ///
  /// In en, this message translates to:
  /// **'Read by cloud AI'**
  String get recSourceCloud;

  /// No description provided for @recSourceManual.
  ///
  /// In en, this message translates to:
  /// **'Typed by you'**
  String get recSourceManual;

  /// No description provided for @recCheckedByYou.
  ///
  /// In en, this message translates to:
  /// **'Checked by you'**
  String get recCheckedByYou;

  /// No description provided for @recPartOfVisit.
  ///
  /// In en, this message translates to:
  /// **'Part of visit · {name}'**
  String recPartOfVisit(String name);

  /// No description provided for @recVisitUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Visit'**
  String get recVisitUnnamed;

  /// No description provided for @recEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No records yet'**
  String get recEmptyTitle;

  /// No description provided for @recEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Add a record and it will be sorted here by type, hospital and date.'**
  String get recEmptyHint;

  /// No description provided for @recEmptyCategory.
  ///
  /// In en, this message translates to:
  /// **'Nothing in this category yet'**
  String get recEmptyCategory;

  /// No description provided for @recEmptyCategoryHint.
  ///
  /// In en, this message translates to:
  /// **'Records of this type will appear here.'**
  String get recEmptyCategoryHint;

  /// No description provided for @recEmptyHere.
  ///
  /// In en, this message translates to:
  /// **'No records here'**
  String get recEmptyHere;

  /// No description provided for @recEmptyHereHint.
  ///
  /// In en, this message translates to:
  /// **'They may have been moved or deleted.'**
  String get recEmptyHereHint;

  /// No description provided for @recFamilyTitle.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get recFamilyTitle;

  /// No description provided for @recSuggestVisit.
  ///
  /// In en, this message translates to:
  /// **'{count} records from {hospital} on {date} look like one visit'**
  String recSuggestVisit(int count, String hospital, String date);

  /// No description provided for @recLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get recLink;

  /// No description provided for @recLinkConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Link these records as one visit?'**
  String get recLinkConfirmTitle;

  /// No description provided for @recLinkConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'You can take records out of the visit later. No record is deleted.'**
  String get recLinkConfirmBody;

  /// No description provided for @recVisitLinked.
  ///
  /// In en, this message translates to:
  /// **'Linked as one visit'**
  String get recVisitLinked;

  /// No description provided for @recCreateVisit.
  ///
  /// In en, this message translates to:
  /// **'Create visit from these records'**
  String get recCreateVisit;

  /// No description provided for @recVisitCreated.
  ///
  /// In en, this message translates to:
  /// **'Visit created'**
  String get recVisitCreated;

  /// No description provided for @recVisitTitle.
  ///
  /// In en, this message translates to:
  /// **'Hospital visit'**
  String get recVisitTitle;

  /// No description provided for @recVisitRecords.
  ///
  /// In en, this message translates to:
  /// **'Records in this visit'**
  String get recVisitRecords;

  /// No description provided for @recVisitScheduled.
  ///
  /// In en, this message translates to:
  /// **'From your Visit Schedule'**
  String get recVisitScheduled;

  /// No description provided for @recVisitDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete visit'**
  String get recVisitDelete;

  /// No description provided for @recVisitDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this visit?'**
  String get recVisitDeleteTitle;

  /// No description provided for @recVisitDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The records stay in your records. They are only taken out of this visit.'**
  String get recVisitDeleteBody;

  /// No description provided for @recVisitDeleted.
  ///
  /// In en, this message translates to:
  /// **'Visit deleted. Records kept.'**
  String get recVisitDeleted;

  /// No description provided for @recVisitEmpty.
  ///
  /// In en, this message translates to:
  /// **'No records in this visit'**
  String get recVisitEmpty;

  /// No description provided for @recVisitEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Open a record and tap “Add to a visit…”.'**
  String get recVisitEmptyHint;

  /// No description provided for @recVisitGone.
  ///
  /// In en, this message translates to:
  /// **'This visit is no longer here.'**
  String get recVisitGone;

  /// No description provided for @recVisitRemove.
  ///
  /// In en, this message translates to:
  /// **'Take out of visit'**
  String get recVisitRemove;

  /// No description provided for @recEditVisit.
  ///
  /// In en, this message translates to:
  /// **'Edit visit'**
  String get recEditVisit;

  /// No description provided for @recChooseDate.
  ///
  /// In en, this message translates to:
  /// **'Choose date'**
  String get recChooseDate;

  /// No description provided for @recSameVisit.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Same visit: 1 record} other{Same visit: {count} records}}'**
  String recSameVisit(int count);

  /// No description provided for @recAddToVisit.
  ///
  /// In en, this message translates to:
  /// **'Add to a visit…'**
  String get recAddToVisit;

  /// No description provided for @recAddToVisitTitle.
  ///
  /// In en, this message translates to:
  /// **'Add to which visit?'**
  String get recAddToVisitTitle;

  /// No description provided for @recNewVisit.
  ///
  /// In en, this message translates to:
  /// **'New visit'**
  String get recNewVisit;

  /// No description provided for @recAddedToVisit.
  ///
  /// In en, this message translates to:
  /// **'Added to the visit'**
  String get recAddedToVisit;

  /// No description provided for @recNoVisitsYet.
  ///
  /// In en, this message translates to:
  /// **'No visits yet. Start a new one.'**
  String get recNoVisitsYet;

  /// No description provided for @recCrossPatient.
  ///
  /// In en, this message translates to:
  /// **'This record belongs to someone else. It can only be added to their own visits.'**
  String get recCrossPatient;

  /// No description provided for @recNeedsPerson.
  ///
  /// In en, this message translates to:
  /// **'Assign this record to a family member first.'**
  String get recNeedsPerson;

  /// No description provided for @recVisitFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not change the visit. Please try again.'**
  String get recVisitFailed;

  /// No description provided for @recPickHospital.
  ///
  /// In en, this message translates to:
  /// **'Choose hospital'**
  String get recPickHospital;

  /// No description provided for @recSearchHospitals.
  ///
  /// In en, this message translates to:
  /// **'Search hospitals and clinics'**
  String get recSearchHospitals;

  /// No description provided for @recAddNewHospital.
  ///
  /// In en, this message translates to:
  /// **'Add new'**
  String get recAddNewHospital;

  /// No description provided for @recNewHospitalTitle.
  ///
  /// In en, this message translates to:
  /// **'New hospital or clinic'**
  String get recNewHospitalTitle;

  /// No description provided for @recHospitalName.
  ///
  /// In en, this message translates to:
  /// **'Hospital or clinic name'**
  String get recHospitalName;

  /// No description provided for @recHospitalLocation.
  ///
  /// In en, this message translates to:
  /// **'Location (optional)'**
  String get recHospitalLocation;

  /// No description provided for @recLooksLike.
  ///
  /// In en, this message translates to:
  /// **'This looks like {name} — use it?'**
  String recLooksLike(String name);

  /// No description provided for @recUseIt.
  ///
  /// In en, this message translates to:
  /// **'Use it'**
  String get recUseIt;

  /// No description provided for @recPrintedOnDocument.
  ///
  /// In en, this message translates to:
  /// **'Printed on the document: {text}'**
  String recPrintedOnDocument(String text);

  /// No description provided for @recUseNameOnRecord.
  ///
  /// In en, this message translates to:
  /// **'Also write “{name}” as the hospital name on this record'**
  String recUseNameOnRecord(String name);

  /// No description provided for @recFiledUnder.
  ///
  /// In en, this message translates to:
  /// **'Filed under: {name}'**
  String recFiledUnder(String name);

  /// No description provided for @recNoHospitalsYet.
  ///
  /// In en, this message translates to:
  /// **'No hospitals saved yet.'**
  String get recNoHospitalsYet;

  /// No description provided for @recNoHospitalMatch.
  ///
  /// In en, this message translates to:
  /// **'No saved hospital matches.'**
  String get recNoHospitalMatch;

  /// No description provided for @recHospitalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Hospitals & clinics'**
  String get recHospitalsTitle;

  /// No description provided for @recByHospitalTitle.
  ///
  /// In en, this message translates to:
  /// **'All records by hospital'**
  String get recByHospitalTitle;

  /// No description provided for @recByHospitalHint.
  ///
  /// In en, this message translates to:
  /// **'Every category, grouped by hospital or clinic'**
  String get recByHospitalHint;

  /// No description provided for @recHospitalsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Edit names, merge duplicates'**
  String get recHospitalsSubtitle;

  /// No description provided for @recHospitalsHint.
  ///
  /// In en, this message translates to:
  /// **'Records are sorted under these names. The names printed on records never change.'**
  String get recHospitalsHint;

  /// No description provided for @recHospitalsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No hospitals yet'**
  String get recHospitalsEmpty;

  /// No description provided for @recHospitalsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Hospitals are added from your records and Visit Schedule.'**
  String get recHospitalsEmptyHint;

  /// No description provided for @recEditHospital.
  ///
  /// In en, this message translates to:
  /// **'Edit hospital'**
  String get recEditHospital;

  /// No description provided for @recMergeDuplicates.
  ///
  /// In en, this message translates to:
  /// **'Merge duplicates'**
  String get recMergeDuplicates;

  /// No description provided for @recMergeSelectHint.
  ///
  /// In en, this message translates to:
  /// **'Select the hospitals that are the same place.'**
  String get recMergeSelectHint;

  /// No description provided for @recMergeChooseTarget.
  ///
  /// In en, this message translates to:
  /// **'Keep which name?'**
  String get recMergeChooseTarget;

  /// No description provided for @recMergeTargetHint.
  ///
  /// In en, this message translates to:
  /// **'The others are merged into it. Their records move with them.'**
  String get recMergeTargetHint;

  /// No description provided for @recMerge.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get recMerge;

  /// No description provided for @recMerged.
  ///
  /// In en, this message translates to:
  /// **'Hospitals merged'**
  String get recMerged;

  /// No description provided for @recNameConflictTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} already exists'**
  String recNameConflictTitle(String name);

  /// No description provided for @recNameConflictBody.
  ///
  /// In en, this message translates to:
  /// **'Merge the two so their records are together?'**
  String get recNameConflictBody;

  /// No description provided for @recDeleteHospitalTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String recDeleteHospitalTitle(String name);

  /// No description provided for @recDeleteHospitalBody.
  ///
  /// In en, this message translates to:
  /// **'Its records are kept. They will show under “Hospital not known” until you choose another hospital.'**
  String get recDeleteHospitalBody;

  /// No description provided for @recHospitalDeleted.
  ///
  /// In en, this message translates to:
  /// **'Hospital deleted. Records kept.'**
  String get recHospitalDeleted;

  /// No description provided for @recHospitalSaved.
  ///
  /// In en, this message translates to:
  /// **'Hospital saved'**
  String get recHospitalSaved;

  /// No description provided for @recHospitalFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not change the hospital. Please try again.'**
  String get recHospitalFailed;

  /// No description provided for @recNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Write a name'**
  String get recNameRequired;

  /// No description provided for @recFilterCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get recFilterCategory;

  /// No description provided for @recFilterHospital.
  ///
  /// In en, this message translates to:
  /// **'Hospital or clinic'**
  String get recFilterHospital;

  /// No description provided for @recAnyHospital.
  ///
  /// In en, this message translates to:
  /// **'Any hospital'**
  String get recAnyHospital;

  /// No description provided for @recKindConsultation.
  ///
  /// In en, this message translates to:
  /// **'Consultation date'**
  String get recKindConsultation;

  /// No description provided for @recKindPrescription.
  ///
  /// In en, this message translates to:
  /// **'Prescription date'**
  String get recKindPrescription;

  /// No description provided for @recKindStudy.
  ///
  /// In en, this message translates to:
  /// **'Study date'**
  String get recKindStudy;

  /// No description provided for @recKindDischarge.
  ///
  /// In en, this message translates to:
  /// **'Discharge date'**
  String get recKindDischarge;

  /// No description provided for @recNameOnDocument.
  ///
  /// In en, this message translates to:
  /// **'Name on document: {name}'**
  String recNameOnDocument(String name);

  /// No description provided for @rvReasonFutureDate.
  ///
  /// In en, this message translates to:
  /// **'This date is after today. Check the document date.'**
  String get rvReasonFutureDate;

  /// No description provided for @rvReasonTwoDigitFutureYear.
  ///
  /// In en, this message translates to:
  /// **'The year is written with two digits and reads as a future year. Check the date.'**
  String get rvReasonTwoDigitFutureYear;

  /// No description provided for @rvReasonEarlyDate.
  ///
  /// In en, this message translates to:
  /// **'This date is before 1950. Check the year.'**
  String get rvReasonEarlyDate;

  /// No description provided for @rvReasonFollowUpBefore.
  ///
  /// In en, this message translates to:
  /// **'The follow-up date is before the document date. Check both dates.'**
  String get rvReasonFollowUpBefore;

  /// No description provided for @rvReasonFollowUpSameDay.
  ///
  /// In en, this message translates to:
  /// **'The follow-up date is the same day as the document date. Check both dates.'**
  String get rvReasonFollowUpSameDay;

  /// No description provided for @rvReasonFollowUpFar.
  ///
  /// In en, this message translates to:
  /// **'The follow-up date is more than 2 years after the document date. Check both dates.'**
  String get rvReasonFollowUpFar;

  /// No description provided for @rvReasonReportBefore.
  ///
  /// In en, this message translates to:
  /// **'The report date is before the document (collection) date. Check both dates.'**
  String get rvReasonReportBefore;

  /// No description provided for @rvReasonReportLate.
  ///
  /// In en, this message translates to:
  /// **'The report date is more than 90 days after the document (collection) date. Check both dates.'**
  String get rvReasonReportLate;

  /// No description provided for @rvReasonNotANumber.
  ///
  /// In en, this message translates to:
  /// **'A number was expected for this test. Check the result against the original.'**
  String get rvReasonNotANumber;

  /// No description provided for @rvReasonUnknownUnit.
  ///
  /// In en, this message translates to:
  /// **'This unit is not written in the document. Check it against the original.'**
  String get rvReasonUnknownUnit;

  /// No description provided for @rvReasonOddRange.
  ///
  /// In en, this message translates to:
  /// **'The reference range looks unusual. Check it against the original.'**
  String get rvReasonOddRange;

  /// No description provided for @rvReasonSeveralDates.
  ///
  /// In en, this message translates to:
  /// **'Several different dates are written in this document ({dates}). Check which one is the document date.'**
  String rvReasonSeveralDates(String dates);

  /// No description provided for @rvAndMore.
  ///
  /// In en, this message translates to:
  /// **'{shown} and {count} more'**
  String rvAndMore(String shown, int count);

  /// No description provided for @rvAlsoOnPage.
  ///
  /// In en, this message translates to:
  /// **'Also written on page {page}.'**
  String rvAlsoOnPage(int page);

  /// No description provided for @rvAlsoOnPageDifferentDose.
  ///
  /// In en, this message translates to:
  /// **'Also written on page {page} with a different dose. Check which one is right.'**
  String rvAlsoOnPageDifferentDose(int page);

  /// No description provided for @rvSeveralDocuments.
  ///
  /// In en, this message translates to:
  /// **'This file seems to contain more than one document ({headings})'**
  String rvSeveralDocuments(String headings);

  /// No description provided for @rvReasonUnknownType.
  ///
  /// In en, this message translates to:
  /// **'Could not determine the document type'**
  String get rvReasonUnknownType;

  /// No description provided for @rvAiEmpty.
  ///
  /// In en, this message translates to:
  /// **'The AI returned nothing usable, so built-in rules were used.'**
  String get rvAiEmpty;

  /// No description provided for @rvAiTimeout.
  ///
  /// In en, this message translates to:
  /// **'The AI took too long, so built-in rules were used.'**
  String get rvAiTimeout;

  /// No description provided for @rvAiSkipped.
  ///
  /// In en, this message translates to:
  /// **'You chose not to wait for the AI, so built-in rules were used.'**
  String get rvAiSkipped;

  /// No description provided for @rvAiFailed.
  ///
  /// In en, this message translates to:
  /// **'The AI could not read this document, so built-in rules were used.'**
  String get rvAiFailed;

  /// No description provided for @rvExtractionFailed.
  ///
  /// In en, this message translates to:
  /// **'Automatic extraction failed. Please enter the details.'**
  String get rvExtractionFailed;

  /// No description provided for @rvReasonConflict.
  ///
  /// In en, this message translates to:
  /// **'The built-in rules and the AI read this differently. Check it against the original.'**
  String get rvReasonConflict;

  /// No description provided for @rvReasonNotInText.
  ///
  /// In en, this message translates to:
  /// **'Not found word for word in the document. Check it against the original.'**
  String get rvReasonNotInText;

  /// No description provided for @rvReasonMaybeFollowUpDate.
  ///
  /// In en, this message translates to:
  /// **'This may be the follow-up date. Check the document date.'**
  String get rvReasonMaybeFollowUpDate;

  /// No description provided for @rvReasonMaybePharmacy.
  ///
  /// In en, this message translates to:
  /// **'This may be a pharmacy or lab, not the hospital. Please check.'**
  String get rvReasonMaybePharmacy;

  /// No description provided for @rvReasonAiAlternative.
  ///
  /// In en, this message translates to:
  /// **'The built-in rules and the AI read this differently. The AI read \"{other}\". Check it against the original.'**
  String rvReasonAiAlternative(String other);

  /// No description provided for @rvReasonDaySwap.
  ///
  /// In en, this message translates to:
  /// **'Day and month could be swapped. Check the date.'**
  String get rvReasonDaySwap;

  /// No description provided for @rvReasonOcrSplitDate.
  ///
  /// In en, this message translates to:
  /// **'OCR split the date; check it'**
  String get rvReasonOcrSplitDate;

  /// No description provided for @rvReasonDatesDifferAi.
  ///
  /// In en, this message translates to:
  /// **'The built-in rules and the AI found different dates. The AI read {date}. Check the date.'**
  String rvReasonDatesDifferAi(String date);

  /// No description provided for @rvReasonDatesDiffer.
  ///
  /// In en, this message translates to:
  /// **'The built-in rules and the AI found different dates. Check the date.'**
  String get rvReasonDatesDiffer;

  /// No description provided for @rvReasonCheckType.
  ///
  /// In en, this message translates to:
  /// **'Please check the document type.'**
  String get rvReasonCheckType;

  /// No description provided for @rvReasonTypesDiffer.
  ///
  /// In en, this message translates to:
  /// **'The built-in rules and the AI suggest different types. Please choose.'**
  String get rvReasonTypesDiffer;

  /// No description provided for @rvReasonTypeSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested from the content. Please confirm the type.'**
  String get rvReasonTypeSuggested;

  /// No description provided for @rvReasonTypeUnclear.
  ///
  /// In en, this message translates to:
  /// **'The document type is unclear. Please choose it.'**
  String get rvReasonTypeUnclear;

  /// No description provided for @rvReasonOcrUnclear.
  ///
  /// In en, this message translates to:
  /// **'The scan is unclear here. Check it against the original.'**
  String get rvReasonOcrUnclear;

  /// No description provided for @rvReasonListConflict.
  ///
  /// In en, this message translates to:
  /// **'The built-in rules and the AI read this differently ({notes}). Check it against the original.'**
  String rvReasonListConflict(String notes);

  /// No description provided for @rvNoteAiRead.
  ///
  /// In en, this message translates to:
  /// **'{field}: the AI read \"{value}\"'**
  String rvNoteAiRead(String field, String value);

  /// No description provided for @rvNoteDiffers.
  ///
  /// In en, this message translates to:
  /// **'{field} differs'**
  String rvNoteDiffers(String field);

  /// No description provided for @rvFieldResult.
  ///
  /// In en, this message translates to:
  /// **'result'**
  String get rvFieldResult;

  /// No description provided for @rvFieldUnit.
  ///
  /// In en, this message translates to:
  /// **'unit'**
  String get rvFieldUnit;

  /// No description provided for @rvFieldRange.
  ///
  /// In en, this message translates to:
  /// **'range'**
  String get rvFieldRange;

  /// No description provided for @rvFieldMethod.
  ///
  /// In en, this message translates to:
  /// **'method'**
  String get rvFieldMethod;

  /// No description provided for @rvFieldStrength.
  ///
  /// In en, this message translates to:
  /// **'strength'**
  String get rvFieldStrength;

  /// No description provided for @rvFieldFrequency.
  ///
  /// In en, this message translates to:
  /// **'frequency'**
  String get rvFieldFrequency;

  /// No description provided for @rvFieldDuration.
  ///
  /// In en, this message translates to:
  /// **'duration'**
  String get rvFieldDuration;

  /// No description provided for @rvFieldInstructions.
  ///
  /// In en, this message translates to:
  /// **'instructions'**
  String get rvFieldInstructions;

  /// No description provided for @rvReasonUnverified.
  ///
  /// In en, this message translates to:
  /// **'Read from the photo by cloud AI. Check it against the original.'**
  String get rvReasonUnverified;

  /// No description provided for @rvReasonAiUnsure.
  ///
  /// In en, this message translates to:
  /// **'The AI was not sure how to read this. Check it against the original.'**
  String get rvReasonAiUnsure;

  /// No description provided for @rvReasonGarbled.
  ///
  /// In en, this message translates to:
  /// **'Some characters were unclear. Check this against the original.'**
  String get rvReasonGarbled;

  /// No description provided for @rvReasonLowConfidence.
  ///
  /// In en, this message translates to:
  /// **'The text recognition was not confident here.'**
  String get rvReasonLowConfidence;

  /// No description provided for @rvReasonPoorScan.
  ///
  /// In en, this message translates to:
  /// **'The scan is hard to read. Check this against the original.'**
  String get rvReasonPoorScan;

  /// No description provided for @rvReasonOcrDigits.
  ///
  /// In en, this message translates to:
  /// **'The scan is unclear here (letters and digits look alike). Check it against the original.'**
  String get rvReasonOcrDigits;

  /// No description provided for @rvReasonOcrSuggested.
  ///
  /// In en, this message translates to:
  /// **'The scan is unclear here (the AI read it as \"{suggested}\"). Check it against the original.'**
  String rvReasonOcrSuggested(String suggested);

  /// No description provided for @rvReasonCheckDate.
  ///
  /// In en, this message translates to:
  /// **'Check this date against the original.'**
  String get rvReasonCheckDate;

  /// No description provided for @rvReasonCheckTime.
  ///
  /// In en, this message translates to:
  /// **'Check this time against the original.'**
  String get rvReasonCheckTime;

  /// No description provided for @rvReasonNoMeridiemCheckTime.
  ///
  /// In en, this message translates to:
  /// **'AM or PM is not written. Check this time against the original.'**
  String get rvReasonNoMeridiemCheckTime;

  /// No description provided for @rvReasonNoMeridiem.
  ///
  /// In en, this message translates to:
  /// **'AM or PM is not written. Check the time.'**
  String get rvReasonNoMeridiem;

  /// No description provided for @rvReasonUnlabelledDate.
  ///
  /// In en, this message translates to:
  /// **'This date is not labelled. Check it is the document date.'**
  String get rvReasonUnlabelledDate;

  /// No description provided for @rvReasonSeveralDoctors.
  ///
  /// In en, this message translates to:
  /// **'Several doctors are named in this document. Check which one this is.'**
  String get rvReasonSeveralDoctors;

  /// No description provided for @rvReasonImpression.
  ///
  /// In en, this message translates to:
  /// **'Taken from the impression, not a labelled diagnosis. Check it.'**
  String get rvReasonImpression;

  /// No description provided for @rvReasonSeveralHospitals.
  ///
  /// In en, this message translates to:
  /// **'Several hospitals are named in this document. Check which one this is.'**
  String get rvReasonSeveralHospitals;

  /// No description provided for @rvReasonGapInNumber.
  ///
  /// In en, this message translates to:
  /// **'The number has a gap in it. Check the value against the original.'**
  String get rvReasonGapInNumber;

  /// No description provided for @rvReasonColumns.
  ///
  /// In en, this message translates to:
  /// **'Rebuilt from separate columns of names and values. Check each value belongs to its test.'**
  String get rvReasonColumns;

  /// No description provided for @rvReasonMisreadInstruction.
  ///
  /// In en, this message translates to:
  /// **'The instruction looks misread in the scan. Check it against the original.'**
  String get rvReasonMisreadInstruction;

  /// No description provided for @rvReasonLookalike.
  ///
  /// In en, this message translates to:
  /// **'Letters and digits look mixed up (e.g. O for 0, l for 1). Check this against the original.'**
  String get rvReasonLookalike;

  /// No description provided for @rvStageImporting.
  ///
  /// In en, this message translates to:
  /// **'Importing…'**
  String get rvStageImporting;

  /// No description provided for @rvStageExtractingText.
  ///
  /// In en, this message translates to:
  /// **'Extracting text…'**
  String get rvStageExtractingText;

  /// No description provided for @rvStageAnalyzing.
  ///
  /// In en, this message translates to:
  /// **'Analyzing document…'**
  String get rvStageAnalyzing;

  /// No description provided for @rvStagePreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing record…'**
  String get rvStagePreparing;

  /// No description provided for @rvStageReady.
  ///
  /// In en, this message translates to:
  /// **'Ready for review'**
  String get rvStageReady;

  /// No description provided for @rvReadingImageText.
  ///
  /// In en, this message translates to:
  /// **'Reading text from image…'**
  String get rvReadingImageText;

  /// No description provided for @rvCloudNoContent.
  ///
  /// In en, this message translates to:
  /// **'This document has no text or photo that can be sent'**
  String get rvCloudNoContent;

  /// No description provided for @rvCloudPhotoNotOpened.
  ///
  /// In en, this message translates to:
  /// **'The photo could not be opened'**
  String get rvCloudPhotoNotOpened;

  /// No description provided for @rvCloudPdfNotPrepared.
  ///
  /// In en, this message translates to:
  /// **'The pages of this PDF could not be prepared'**
  String get rvCloudPdfNotPrepared;

  /// No description provided for @rvCloudNoText.
  ///
  /// In en, this message translates to:
  /// **'There is no text to send'**
  String get rvCloudNoText;

  /// No description provided for @rvCloudImageKind.
  ///
  /// In en, this message translates to:
  /// **'This kind of image cannot be sent to cloud AI'**
  String get rvCloudImageKind;

  /// No description provided for @rvCloudPhotoEmpty.
  ///
  /// In en, this message translates to:
  /// **'The photo is empty'**
  String get rvCloudPhotoEmpty;

  /// No description provided for @rvCloudPhotoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This photo is too large to send (over 8 MB). Try a smaller photo'**
  String get rvCloudPhotoTooLarge;

  /// No description provided for @rvCloudNoPages.
  ///
  /// In en, this message translates to:
  /// **'There are no pages to send'**
  String get rvCloudNoPages;

  /// No description provided for @rvCloudTooManyPages.
  ///
  /// In en, this message translates to:
  /// **'Too many pages to send at once'**
  String get rvCloudTooManyPages;

  /// No description provided for @rvCloudPagesTooLarge.
  ///
  /// In en, this message translates to:
  /// **'These pages are too large to send (over 8 MB together)'**
  String get rvCloudPagesTooLarge;

  /// No description provided for @rvCloudUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the cloud AI service. Check your internet connection'**
  String get rvCloudUnreachable;

  /// No description provided for @rvCloudUnexpectedReply.
  ///
  /// In en, this message translates to:
  /// **'The cloud AI service sent an unexpected reply'**
  String get rvCloudUnexpectedReply;

  /// No description provided for @rvCloudNotAccepted.
  ///
  /// In en, this message translates to:
  /// **'The cloud AI service did not accept this app'**
  String get rvCloudNotAccepted;

  /// No description provided for @rvCloudCannotUse.
  ///
  /// In en, this message translates to:
  /// **'The cloud AI service could not use this document'**
  String get rvCloudCannotUse;

  /// No description provided for @rvCloudDocTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This document is too large for cloud AI'**
  String get rvCloudDocTooLarge;

  /// No description provided for @rvCloudBusy.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI is busy. Please try again in a few minutes'**
  String get rvCloudBusy;

  /// No description provided for @rvCloudProblem.
  ///
  /// In en, this message translates to:
  /// **'The cloud AI service had a problem reading this document'**
  String get rvCloudProblem;

  /// No description provided for @cloudConsentTitlePhoto.
  ///
  /// In en, this message translates to:
  /// **'Send this photo to cloud AI?'**
  String get cloudConsentTitlePhoto;

  /// No description provided for @cloudConsentTitleText.
  ///
  /// In en, this message translates to:
  /// **'Send this document\'s text to cloud AI?'**
  String get cloudConsentTitleText;

  /// No description provided for @cloudConsentWhatPhoto.
  ///
  /// In en, this message translates to:
  /// **'What is sent: the photo of this document itself, because its text could not be read well on this phone.'**
  String get cloudConsentWhatPhoto;

  /// No description provided for @cloudConsentWhatText.
  ///
  /// In en, this message translates to:
  /// **'What is sent: only the text extracted from this document (about {count} characters). The original file is not sent.'**
  String cloudConsentWhatText(String count);

  /// No description provided for @cloudConsentWho.
  ///
  /// In en, this message translates to:
  /// **'Who receives it: this app\'s cloud AI service, which passes it to an AI provider chosen by the app owner to read it. The app does not store it.'**
  String get cloudConsentWho;

  /// No description provided for @cloudConsentCheckPhoto.
  ///
  /// In en, this message translates to:
  /// **'The AI only suggests details, and each one must be checked against the original. You review and confirm everything before it is saved.'**
  String get cloudConsentCheckPhoto;

  /// No description provided for @cloudConsentCheckText.
  ///
  /// In en, this message translates to:
  /// **'The AI only suggests details, and only details written in the text are kept. You review and confirm everything before it is saved.'**
  String get cloudConsentCheckText;

  /// No description provided for @cloudConsentOnlyThis.
  ///
  /// In en, this message translates to:
  /// **'This choice applies to this document only. You will be asked again for any other document.'**
  String get cloudConsentOnlyThis;

  /// No description provided for @cloudConsentCancelHint.
  ///
  /// In en, this message translates to:
  /// **'If you don\'t want this document to leave your phone, tap Cancel.'**
  String get cloudConsentCancelHint;

  /// No description provided for @cloudConsentSendPhotoTooltip.
  ///
  /// In en, this message translates to:
  /// **'Send this document\'s photo to the app\'s cloud AI service'**
  String get cloudConsentSendPhotoTooltip;

  /// No description provided for @cloudConsentSendTextTooltip.
  ///
  /// In en, this message translates to:
  /// **'Send this document\'s extracted text to the app\'s cloud AI service'**
  String get cloudConsentSendTextTooltip;

  /// No description provided for @cloudConsentSendPhoto.
  ///
  /// In en, this message translates to:
  /// **'Send photo'**
  String get cloudConsentSendPhoto;

  /// No description provided for @cloudConsentSendText.
  ///
  /// In en, this message translates to:
  /// **'Send text'**
  String get cloudConsentSendText;

  /// No description provided for @handwritingWhatPhoto.
  ///
  /// In en, this message translates to:
  /// **'What is sent: the photo of this document itself, so the handwriting can be read. Nothing else from your records.'**
  String get handwritingWhatPhoto;

  /// No description provided for @handwritingWhatPages.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{What is sent: a picture of the page of this document, so the handwriting can be read. Nothing else from your records.} other{What is sent: pictures of the {n} pages of this document, so the handwriting can be read. Nothing else from your records.}}'**
  String handwritingWhatPages(int n);

  /// No description provided for @handwritingOnlyFirstPages.
  ///
  /// In en, this message translates to:
  /// **'Only the first {n} of {total} pages are sent; check the rest yourself.'**
  String handwritingOnlyFirstPages(int n, int total);

  /// No description provided for @handwritingWhoUnknown.
  ///
  /// In en, this message translates to:
  /// **'Who receives it: your app\'s server, which passes it to an AI provider chosen by the app owner to read it. The server does not store it.'**
  String get handwritingWhoUnknown;

  /// No description provided for @handwritingWhoProvider.
  ///
  /// In en, this message translates to:
  /// **'Who receives it: your app\'s server, which passes it to the AI provider it is set up with ({provider}) to read it. The server does not store it.'**
  String handwritingWhoProvider(String provider);

  /// No description provided for @handwritingSendPages.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Send page} other{Send {n} pages}}'**
  String handwritingSendPages(int n);

  /// No description provided for @handwritingTitlePages.
  ///
  /// In en, this message translates to:
  /// **'Send these pages to cloud AI?'**
  String get handwritingTitlePages;

  /// No description provided for @handwritingCheckEach.
  ///
  /// In en, this message translates to:
  /// **'The AI only suggests what it reads. Each value stays marked \"Check this\" until you compare it with the original and confirm it. Nothing is saved until you do.'**
  String get handwritingCheckEach;

  /// No description provided for @handwritingAlwaysAsk.
  ///
  /// In en, this message translates to:
  /// **'Always ask'**
  String get handwritingAlwaysAsk;

  /// No description provided for @handwritingAlwaysAskHint.
  ///
  /// In en, this message translates to:
  /// **'Show this before sending each document (recommended)'**
  String get handwritingAlwaysAskHint;

  /// No description provided for @handwritingDontAsk.
  ///
  /// In en, this message translates to:
  /// **'Don\'t ask again on this phone'**
  String get handwritingDontAsk;

  /// No description provided for @handwritingDontAskHint.
  ///
  /// In en, this message translates to:
  /// **'Send when you tap \"{button}\"'**
  String handwritingDontAskHint(String button);

  /// No description provided for @rvReadHandwriting.
  ///
  /// In en, this message translates to:
  /// **'Read handwriting with cloud AI'**
  String get rvReadHandwriting;

  /// No description provided for @rvSeveralDocumentsHint.
  ///
  /// In en, this message translates to:
  /// **'This PDF may contain several documents. You can save it as one record, or add the pages separately later.'**
  String get rvSeveralDocumentsHint;

  /// No description provided for @rvDuplicateTitle.
  ///
  /// In en, this message translates to:
  /// **'This document may already be saved'**
  String get rvDuplicateTitle;

  /// No description provided for @rvDuplicateBody.
  ///
  /// In en, this message translates to:
  /// **'This file is identical to \"{title}\", which is already in your records.'**
  String rvDuplicateBody(String title);

  /// No description provided for @rvDuplicateBodyDated.
  ///
  /// In en, this message translates to:
  /// **'This file is identical to \"{title}\" ({date}), which is already in your records.'**
  String rvDuplicateBodyDated(String title, String date);

  /// No description provided for @rvOpenSavedRecord.
  ///
  /// In en, this message translates to:
  /// **'Open saved record'**
  String get rvOpenSavedRecord;

  /// No description provided for @rvAddAnyway.
  ///
  /// In en, this message translates to:
  /// **'Add anyway'**
  String get rvAddAnyway;

  /// No description provided for @rvRequiredEmpty.
  ///
  /// In en, this message translates to:
  /// **'Some required values are empty. Please complete the highlighted fields.'**
  String get rvRequiredEmpty;

  /// No description provided for @rvPendingBeforeSave.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Please confirm or correct the highlighted item before saving.} other{Please confirm or correct the {count} highlighted items before saving.}}'**
  String rvPendingBeforeSave(int count);

  /// No description provided for @rvNotSavedTryAgain.
  ///
  /// In en, this message translates to:
  /// **'The record was not saved. Please try again.'**
  String get rvNotSavedTryAgain;

  /// No description provided for @rvSaveWithoutDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Save without details?'**
  String get rvSaveWithoutDetailsTitle;

  /// No description provided for @rvSaveWithoutDetailsBody.
  ///
  /// In en, this message translates to:
  /// **'Only the file, its type, its title and the family member are saved. None of the suggested details are kept. You can add details later with Edit.'**
  String get rvSaveWithoutDetailsBody;

  /// No description provided for @rvSaveFileOnly.
  ///
  /// In en, this message translates to:
  /// **'Save file only'**
  String get rvSaveFileOnly;

  /// No description provided for @rvFileNotSaved.
  ///
  /// In en, this message translates to:
  /// **'The file could not be saved. Please try again.'**
  String get rvFileNotSaved;

  /// No description provided for @rvDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this record?'**
  String get rvDiscardTitle;

  /// No description provided for @rvDiscardEditBody.
  ///
  /// In en, this message translates to:
  /// **'Your changes will not be saved.'**
  String get rvDiscardEditBody;

  /// No description provided for @rvDiscardNewBody.
  ///
  /// In en, this message translates to:
  /// **'The details read from this document and any changes you made will not be saved.'**
  String get rvDiscardNewBody;

  /// No description provided for @rvKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get rvKeepEditing;

  /// No description provided for @rvDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get rvDiscard;

  /// No description provided for @rvCloudUpdatedPartial.
  ///
  /// In en, this message translates to:
  /// **'Updated from the first {sent} of {total} pages. Check the other pages yourself, and verify everything before saving.'**
  String rvCloudUpdatedPartial(int sent, int total);

  /// No description provided for @rvCloudUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated with cloud AI suggestions. Please verify them before saving.'**
  String get rvCloudUpdated;

  /// No description provided for @rvCloudFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI could not read this document.'**
  String get rvCloudFailedTitle;

  /// No description provided for @rvCloudFailedReason.
  ///
  /// In en, this message translates to:
  /// **'{reason}. Your current suggestions are unchanged.'**
  String rvCloudFailedReason(String reason);

  /// No description provided for @rvSuggestionsUnchanged.
  ///
  /// In en, this message translates to:
  /// **'Your current suggestions are unchanged.'**
  String get rvSuggestionsUnchanged;

  /// No description provided for @rvEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Medical Record'**
  String get rvEditTitle;

  /// No description provided for @rvReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review Medical Record'**
  String get rvReviewTitle;

  /// No description provided for @rvSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get rvSaveChanges;

  /// No description provided for @rvSaveRecord.
  ///
  /// In en, this message translates to:
  /// **'Save Record'**
  String get rvSaveRecord;

  /// No description provided for @rvSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get rvSaving;

  /// No description provided for @rvEditingInfo.
  ///
  /// In en, this message translates to:
  /// **'Editing a saved record. Changes are saved only when you tap Save changes.'**
  String get rvEditingInfo;

  /// No description provided for @rvSectionDocument.
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get rvSectionDocument;

  /// No description provided for @rvOtherNeedsReview.
  ///
  /// In en, this message translates to:
  /// **'Other / Needs review'**
  String get rvOtherNeedsReview;

  /// No description provided for @rvCheckType.
  ///
  /// In en, this message translates to:
  /// **'Check the document type'**
  String get rvCheckType;

  /// No description provided for @rvKeepAs.
  ///
  /// In en, this message translates to:
  /// **'Keep as {type}'**
  String rvKeepAs(String type);

  /// No description provided for @rvTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get rvTitleLabel;

  /// No description provided for @rvEnterTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter a title'**
  String get rvEnterTitle;

  /// No description provided for @rvDateCollection.
  ///
  /// In en, this message translates to:
  /// **'Date / Collection date'**
  String get rvDateCollection;

  /// No description provided for @rvDocumentDate.
  ///
  /// In en, this message translates to:
  /// **'Document date'**
  String get rvDocumentDate;

  /// No description provided for @rvPatientName.
  ///
  /// In en, this message translates to:
  /// **'Patient name'**
  String get rvPatientName;

  /// No description provided for @rvSectionDoctor.
  ///
  /// In en, this message translates to:
  /// **'Doctor & hospital'**
  String get rvSectionDoctor;

  /// No description provided for @rvDoctorSlashRole.
  ///
  /// In en, this message translates to:
  /// **'Doctor / {role}'**
  String rvDoctorSlashRole(String role);

  /// No description provided for @rvAddDoctor.
  ///
  /// In en, this message translates to:
  /// **'Add doctor'**
  String get rvAddDoctor;

  /// No description provided for @rvSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Source label: {label}'**
  String rvSourceLabel(String label);

  /// No description provided for @rvRoleNotSpecified.
  ///
  /// In en, this message translates to:
  /// **'Role not specified in the document'**
  String get rvRoleNotSpecified;

  /// No description provided for @rvHospitalClinic.
  ///
  /// In en, this message translates to:
  /// **'Hospital / Clinic'**
  String get rvHospitalClinic;

  /// No description provided for @rvAddHospital.
  ///
  /// In en, this message translates to:
  /// **'Add hospital'**
  String get rvAddHospital;

  /// No description provided for @rvSectionNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes & next visit'**
  String get rvSectionNotes;

  /// No description provided for @rvDiagnosisLabel.
  ///
  /// In en, this message translates to:
  /// **'Diagnosis (only if written in the document)'**
  String get rvDiagnosisLabel;

  /// No description provided for @rvNextVisitLabel.
  ///
  /// In en, this message translates to:
  /// **'Next doctor visit (follow-up date)'**
  String get rvNextVisitLabel;

  /// No description provided for @rvNextVisitHelp.
  ///
  /// In en, this message translates to:
  /// **'Next doctor visit'**
  String get rvNextVisitHelp;

  /// No description provided for @rvVisitTime.
  ///
  /// In en, this message translates to:
  /// **'Visit time'**
  String get rvVisitTime;

  /// No description provided for @rvFollowUpInstructions.
  ///
  /// In en, this message translates to:
  /// **'Follow-up instructions'**
  String get rvFollowUpInstructions;

  /// No description provided for @rvPdfDocument.
  ///
  /// In en, this message translates to:
  /// **'PDF document'**
  String get rvPdfDocument;

  /// No description provided for @rvPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get rvPhoto;

  /// No description provided for @rvCompareBelow.
  ///
  /// In en, this message translates to:
  /// **'Compare the details below with the original.'**
  String get rvCompareBelow;

  /// No description provided for @rvViewOriginal.
  ///
  /// In en, this message translates to:
  /// **'View original'**
  String get rvViewOriginal;

  /// No description provided for @rvSaveFileOnlyLater.
  ///
  /// In en, this message translates to:
  /// **'Save file only, add details later'**
  String get rvSaveFileOnlyLater;

  /// No description provided for @rvPersonSemantics.
  ///
  /// In en, this message translates to:
  /// **'Family member: {name}. Change'**
  String rvPersonSemantics(String name);

  /// No description provided for @rvFamilyMember.
  ///
  /// In en, this message translates to:
  /// **'Family member'**
  String get rvFamilyMember;

  /// No description provided for @rvDidYouMean.
  ///
  /// In en, this message translates to:
  /// **'Did you mean {name}?'**
  String rvDidYouMean(String name);

  /// No description provided for @rvUseNameTooltip.
  ///
  /// In en, this message translates to:
  /// **'Use the name \"{name}\". You still need to confirm it.'**
  String rvUseNameTooltip(String name);

  /// No description provided for @rvShowWhere.
  ///
  /// In en, this message translates to:
  /// **'Show where \"{label}\" is in the document'**
  String rvShowWhere(String label);

  /// No description provided for @rvClearField.
  ///
  /// In en, this message translates to:
  /// **'Clear {label}'**
  String rvClearField(String label);

  /// No description provided for @rvVisitTimeHelp.
  ///
  /// In en, this message translates to:
  /// **'Time of the doctor visit'**
  String get rvVisitTimeHelp;

  /// No description provided for @rvNoTestsFound.
  ///
  /// In en, this message translates to:
  /// **'No test results were found. Add them if needed.'**
  String get rvNoTestsFound;

  /// No description provided for @rvTestRepeated.
  ///
  /// In en, this message translates to:
  /// **'Test {n} · repeated (same as Test {m})'**
  String rvTestRepeated(int n, int m);

  /// No description provided for @rvTestN.
  ///
  /// In en, this message translates to:
  /// **'Test {n}'**
  String rvTestN(int n);

  /// No description provided for @rvTestName.
  ///
  /// In en, this message translates to:
  /// **'Test name'**
  String get rvTestName;

  /// No description provided for @rvAddTestResult.
  ///
  /// In en, this message translates to:
  /// **'Add test result'**
  String get rvAddTestResult;

  /// No description provided for @rvMedicines.
  ///
  /// In en, this message translates to:
  /// **'Medicines'**
  String get rvMedicines;

  /// No description provided for @rvNoMedicinesFound.
  ///
  /// In en, this message translates to:
  /// **'No medicines were found. Add them if needed.'**
  String get rvNoMedicinesFound;

  /// No description provided for @rvMedicineN.
  ///
  /// In en, this message translates to:
  /// **'Medicine {n}'**
  String rvMedicineN(int n);

  /// No description provided for @rvMedicineName.
  ///
  /// In en, this message translates to:
  /// **'Medicine name'**
  String get rvMedicineName;

  /// No description provided for @rvDosage.
  ///
  /// In en, this message translates to:
  /// **'Dosage'**
  String get rvDosage;

  /// No description provided for @rvDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get rvDuration;

  /// No description provided for @rvFrequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get rvFrequency;

  /// No description provided for @rvInstructions.
  ///
  /// In en, this message translates to:
  /// **'Instructions'**
  String get rvInstructions;

  /// No description provided for @rvAddMedicine.
  ///
  /// In en, this message translates to:
  /// **'Add medicine'**
  String get rvAddMedicine;

  /// No description provided for @rvImagingReport.
  ///
  /// In en, this message translates to:
  /// **'Imaging report'**
  String get rvImagingReport;

  /// No description provided for @rvItemN.
  ///
  /// In en, this message translates to:
  /// **'Item {n}'**
  String rvItemN(int n);

  /// No description provided for @rvDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get rvDescription;

  /// No description provided for @rvAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get rvAmount;

  /// No description provided for @rvAddItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get rvAddItem;

  /// No description provided for @rvTotalAmount.
  ///
  /// In en, this message translates to:
  /// **'Total amount'**
  String get rvTotalAmount;

  /// No description provided for @rvRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get rvRequired;

  /// No description provided for @rvChipFound.
  ///
  /// In en, this message translates to:
  /// **'Found in document'**
  String get rvChipFound;

  /// No description provided for @rvChipConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed by you'**
  String get rvChipConfirmed;

  /// No description provided for @rvChipMissing.
  ///
  /// In en, this message translates to:
  /// **'Not found in document'**
  String get rvChipMissing;

  /// No description provided for @rvChipCheck.
  ///
  /// In en, this message translates to:
  /// **'Check this'**
  String get rvChipCheck;

  /// No description provided for @rvConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get rvConfirm;

  /// No description provided for @rvThisSection.
  ///
  /// In en, this message translates to:
  /// **'this section'**
  String get rvThisSection;

  /// No description provided for @rvRemoveItem.
  ///
  /// In en, this message translates to:
  /// **'Remove {title}'**
  String rvRemoveItem(String title);

  /// No description provided for @rvItemsToCheck.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item to check} other{{count} items to check}}'**
  String rvItemsToCheck(int count);

  /// No description provided for @rvGoToNext.
  ///
  /// In en, this message translates to:
  /// **'Go to the next item to check'**
  String get rvGoToNext;

  /// No description provided for @rvCloudOfferHandwriting.
  ///
  /// In en, this message translates to:
  /// **'This looks handwritten or scanned, and this phone cannot read handwriting. Read it with cloud AI?'**
  String get rvCloudOfferHandwriting;

  /// No description provided for @rvCloudOfferMissing.
  ///
  /// In en, this message translates to:
  /// **'Some details are missing or unclear. Read with cloud AI?'**
  String get rvCloudOfferMissing;

  /// No description provided for @rvCloudAsksFirst.
  ///
  /// In en, this message translates to:
  /// **'Nothing is sent unless you agree on the next screen.'**
  String get rvCloudAsksFirst;

  /// No description provided for @rvCloudSendsDirectly.
  ///
  /// In en, this message translates to:
  /// **'Tapping the button sends the page pictures (you chose not to be asked each time; change this in Settings).'**
  String get rvCloudSendsDirectly;

  /// No description provided for @rvReadingWithCloud.
  ///
  /// In en, this message translates to:
  /// **'Reading with cloud AI…'**
  String get rvReadingWithCloud;

  /// No description provided for @rvReadWithCloud.
  ///
  /// In en, this message translates to:
  /// **'Read with cloud AI'**
  String get rvReadWithCloud;

  /// No description provided for @rvWhereFrom.
  ///
  /// In en, this message translates to:
  /// **'Where \"{label}\" comes from'**
  String rvWhereFrom(String label);

  /// No description provided for @rvNotInDocumentText.
  ///
  /// In en, this message translates to:
  /// **'This exact text is not in the document text. It may have been typed in, read across several lines, or read differently by the scan. Compare it with the original.'**
  String get rvNotInDocumentText;

  /// No description provided for @rvLineOfText.
  ///
  /// In en, this message translates to:
  /// **'Line {n} of the document text'**
  String rvLineOfText(int n);

  /// No description provided for @rvProblemUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This file could not be read as a PDF; it may be damaged or password-protected. You can still save it and enter the details yourself.'**
  String get rvProblemUnreadable;

  /// No description provided for @rvProblemEmpty.
  ///
  /// In en, this message translates to:
  /// **'This PDF has no pages.'**
  String get rvProblemEmpty;

  /// No description provided for @rvProblemNoText.
  ///
  /// In en, this message translates to:
  /// **'No readable text was found. Please enter the details manually.'**
  String get rvProblemNoText;

  /// No description provided for @rvProblemOcrFailed.
  ///
  /// In en, this message translates to:
  /// **'Text recognition failed or is not available on this device. Please enter the details manually.'**
  String get rvProblemOcrFailed;

  /// No description provided for @rvEnterManually.
  ///
  /// In en, this message translates to:
  /// **'Please enter the details manually.'**
  String get rvEnterManually;

  /// No description provided for @rvSourceCloudPhoto.
  ///
  /// In en, this message translates to:
  /// **'Details read by cloud AI{model} from the photo you chose to send. Each one must be checked against the original.'**
  String rvSourceCloudPhoto(String model);

  /// No description provided for @rvSourceOcr.
  ///
  /// In en, this message translates to:
  /// **'Read with on-device text recognition (OCR).'**
  String get rvSourceOcr;

  /// No description provided for @rvSourcePdf.
  ///
  /// In en, this message translates to:
  /// **'Read from the PDF text.'**
  String get rvSourcePdf;

  /// No description provided for @rvSourceOnDeviceAi.
  ///
  /// In en, this message translates to:
  /// **'Details suggested by on-device AI; nothing left this phone.'**
  String get rvSourceOnDeviceAi;

  /// No description provided for @rvSourceCloudText.
  ///
  /// In en, this message translates to:
  /// **'Details read by cloud AI{model} from the text you chose to send, and checked against it.'**
  String rvSourceCloudText(String model);

  /// No description provided for @rvSourceRules.
  ///
  /// In en, this message translates to:
  /// **'Details suggested by built-in rules.'**
  String get rvSourceRules;

  /// No description provided for @rvSourceHybrid.
  ///
  /// In en, this message translates to:
  /// **'Details suggested by built-in rules and on-device AI, checked against the document; nothing left this phone.'**
  String get rvSourceHybrid;

  /// No description provided for @rvRejectedAiValues.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 AI suggestion was discarded because it is not written in the document.} other{{count} AI suggestions were discarded because they are not written in the document.}}'**
  String rvRejectedAiValues(int count);

  /// No description provided for @rvTruncated.
  ///
  /// In en, this message translates to:
  /// **'The document was long, so only its beginning was read by the AI.'**
  String get rvTruncated;

  /// No description provided for @rvPoorQuality.
  ///
  /// In en, this message translates to:
  /// **'The scan is hard to read, so values need careful checking.'**
  String get rvPoorQuality;

  /// No description provided for @rvPagesRead.
  ///
  /// In en, this message translates to:
  /// **'Only the first {read} of {total} pages were read.'**
  String rvPagesRead(int read, int total);

  /// No description provided for @rvNoDetails.
  ///
  /// In en, this message translates to:
  /// **'No details could be recognised; please enter them manually.'**
  String get rvNoDetails;

  /// No description provided for @rvExtractFailedHeadline.
  ///
  /// In en, this message translates to:
  /// **'Could not automatically extract information.'**
  String get rvExtractFailedHeadline;

  /// No description provided for @rvVerifyHeadline.
  ///
  /// In en, this message translates to:
  /// **'Please verify the extracted information before saving.'**
  String get rvVerifyHeadline;

  /// No description provided for @rvDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get rvDetails;

  /// No description provided for @rvHideDetails.
  ///
  /// In en, this message translates to:
  /// **'Hide reading details'**
  String get rvHideDetails;

  /// No description provided for @rvShowDetails.
  ///
  /// In en, this message translates to:
  /// **'Show reading details'**
  String get rvShowDetails;

  /// No description provided for @rvHintImporting.
  ///
  /// In en, this message translates to:
  /// **'Making a private copy on this phone.'**
  String get rvHintImporting;

  /// No description provided for @rvHintExtracting.
  ///
  /// In en, this message translates to:
  /// **'Finding the words on each page.'**
  String get rvHintExtracting;

  /// No description provided for @rvHintAnalyzing.
  ///
  /// In en, this message translates to:
  /// **'Looking for dates, doctors, results and medicines.'**
  String get rvHintAnalyzing;

  /// No description provided for @rvHintPreparing.
  ///
  /// In en, this message translates to:
  /// **'Filling in the form for you to check.'**
  String get rvHintPreparing;

  /// No description provided for @rvHintReady.
  ///
  /// In en, this message translates to:
  /// **'Ready for you to check.'**
  String get rvHintReady;

  /// No description provided for @rvReadingDocument.
  ///
  /// In en, this message translates to:
  /// **'Reading your document'**
  String get rvReadingDocument;

  /// No description provided for @rvNothingSavedUntil.
  ///
  /// In en, this message translates to:
  /// **'Nothing is saved until you check the details and tap Save.'**
  String get rvNothingSavedUntil;

  /// No description provided for @rvPreviewPdf.
  ///
  /// In en, this message translates to:
  /// **'Preview of the first page of the selected PDF'**
  String get rvPreviewPdf;

  /// No description provided for @rvPreviewImage.
  ///
  /// In en, this message translates to:
  /// **'Preview of the selected image'**
  String get rvPreviewImage;

  /// No description provided for @rvPreviewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Preview not available'**
  String get rvPreviewUnavailable;

  /// No description provided for @rvOriginalDocument.
  ///
  /// In en, this message translates to:
  /// **'Original document'**
  String get rvOriginalDocument;

  /// No description provided for @rvReferenceInfo.
  ///
  /// In en, this message translates to:
  /// **'Reference information on this report'**
  String get rvReferenceInfo;

  /// No description provided for @rvReferenceInfoHint.
  ///
  /// In en, this message translates to:
  /// **'Printed by the lab for comparison. Not saved as your results.'**
  String get rvReferenceInfoHint;

  /// No description provided for @rvKeepAsReference.
  ///
  /// In en, this message translates to:
  /// **'Keep as reference'**
  String get rvKeepAsReference;

  /// No description provided for @rvTheseAreMyResults.
  ///
  /// In en, this message translates to:
  /// **'These are my results'**
  String get rvTheseAreMyResults;

  /// No description provided for @rvMoveToReference.
  ///
  /// In en, this message translates to:
  /// **'Move to reference information'**
  String get rvMoveToReference;

  /// No description provided for @rvReasonMaybeReferenceTable.
  ///
  /// In en, this message translates to:
  /// **'This may be from a table the lab printed for comparison, not your result. Check it against the original.'**
  String get rvReasonMaybeReferenceTable;

  /// No description provided for @rvReasonRangeBelowResult.
  ///
  /// In en, this message translates to:
  /// **'This range was printed on the line below the result. Check it against the original.'**
  String get rvReasonRangeBelowResult;

  /// No description provided for @rvReasonCheckReferenceInfo.
  ///
  /// In en, this message translates to:
  /// **'This looks like information the lab printed for comparison. Check that these are not your results.'**
  String get rvReasonCheckReferenceInfo;

  /// No description provided for @rvReasonReferenceTableUnclear.
  ///
  /// In en, this message translates to:
  /// **'Some lines of this table could not be read clearly. Check it against the original.'**
  String get rvReasonReferenceTableUnclear;

  /// No description provided for @rvDateKindAsPrinted.
  ///
  /// In en, this message translates to:
  /// **'{kind} (as printed)'**
  String rvDateKindAsPrinted(String kind);

  /// No description provided for @rvDateKindLabel.
  ///
  /// In en, this message translates to:
  /// **'Kind of date'**
  String get rvDateKindLabel;

  /// No description provided for @rvDateKindHint.
  ///
  /// In en, this message translates to:
  /// **'Optional. Choose what this date is, if you know.'**
  String get rvDateKindHint;

  /// No description provided for @rvReasonConflictingDates.
  ///
  /// In en, this message translates to:
  /// **'Different dates are printed for this ({dates}). Check which one is right.'**
  String rvReasonConflictingDates(String dates);

  /// No description provided for @rvReasonAbbreviationAmbiguous.
  ///
  /// In en, this message translates to:
  /// **'This abbreviation can mean different things. Check it against the original.'**
  String get rvReasonAbbreviationAmbiguous;

  /// No description provided for @rvReasonAbbreviationUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown abbreviation, kept as written. Check it against the original.'**
  String get rvReasonAbbreviationUnknown;

  /// No description provided for @dsClinicalSummary.
  ///
  /// In en, this message translates to:
  /// **'Clinical summary'**
  String get dsClinicalSummary;

  /// No description provided for @dsAdmissionDate.
  ///
  /// In en, this message translates to:
  /// **'Admission date'**
  String get dsAdmissionDate;

  /// No description provided for @dsDischargeDate.
  ///
  /// In en, this message translates to:
  /// **'Discharge date'**
  String get dsDischargeDate;

  /// No description provided for @dsWard.
  ///
  /// In en, this message translates to:
  /// **'Ward'**
  String get dsWard;

  /// No description provided for @dsBriefHistory.
  ///
  /// In en, this message translates to:
  /// **'Brief history'**
  String get dsBriefHistory;

  /// No description provided for @dsPresentingComplaints.
  ///
  /// In en, this message translates to:
  /// **'Presenting complaints'**
  String get dsPresentingComplaints;

  /// No description provided for @dsPastHistory.
  ///
  /// In en, this message translates to:
  /// **'Past medical history'**
  String get dsPastHistory;

  /// No description provided for @dsHospitalCourse.
  ///
  /// In en, this message translates to:
  /// **'Course in hospital'**
  String get dsHospitalCourse;

  /// No description provided for @dsExamination.
  ///
  /// In en, this message translates to:
  /// **'On examination'**
  String get dsExamination;

  /// No description provided for @dsVitals.
  ///
  /// In en, this message translates to:
  /// **'Vital signs'**
  String get dsVitals;

  /// No description provided for @dsDischargeCondition.
  ///
  /// In en, this message translates to:
  /// **'Condition at discharge'**
  String get dsDischargeCondition;

  /// No description provided for @dsDiagnoses.
  ///
  /// In en, this message translates to:
  /// **'Diagnoses'**
  String get dsDiagnoses;

  /// No description provided for @dsDiagnosisN.
  ///
  /// In en, this message translates to:
  /// **'Diagnosis {n}'**
  String dsDiagnosisN(int n);

  /// No description provided for @dsProcedures.
  ///
  /// In en, this message translates to:
  /// **'Procedures'**
  String get dsProcedures;

  /// No description provided for @dsProcedureN.
  ///
  /// In en, this message translates to:
  /// **'Procedure {n}'**
  String dsProcedureN(int n);

  /// No description provided for @dsEcgEcho.
  ///
  /// In en, this message translates to:
  /// **'ECG and ECHO'**
  String get dsEcgEcho;

  /// No description provided for @dsEcgN.
  ///
  /// In en, this message translates to:
  /// **'ECG {n}'**
  String dsEcgN(int n);

  /// No description provided for @dsEchoN.
  ///
  /// In en, this message translates to:
  /// **'ECHO {n}'**
  String dsEchoN(int n);

  /// No description provided for @dsInvestigations.
  ///
  /// In en, this message translates to:
  /// **'Other investigations'**
  String get dsInvestigations;

  /// No description provided for @dsInvestigationN.
  ///
  /// In en, this message translates to:
  /// **'Investigation {n}'**
  String dsInvestigationN(int n);

  /// No description provided for @dsFollowUpInstructions.
  ///
  /// In en, this message translates to:
  /// **'Follow-up instructions'**
  String get dsFollowUpInstructions;

  /// No description provided for @dsInstructionN.
  ///
  /// In en, this message translates to:
  /// **'Instruction {n}'**
  String dsInstructionN(int n);

  /// No description provided for @dsMedicinesAtDischarge.
  ///
  /// In en, this message translates to:
  /// **'Medicines at discharge'**
  String get dsMedicinesAtDischarge;

  /// No description provided for @dsAsWritten.
  ///
  /// In en, this message translates to:
  /// **'As written'**
  String get dsAsWritten;

  /// No description provided for @dsFindings.
  ///
  /// In en, this message translates to:
  /// **'Findings'**
  String get dsFindings;

  /// No description provided for @dsItemDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get dsItemDate;

  /// No description provided for @dsStageAdmission.
  ///
  /// In en, this message translates to:
  /// **'On admission'**
  String get dsStageAdmission;

  /// No description provided for @dsStageProvisional.
  ///
  /// In en, this message translates to:
  /// **'Provisional'**
  String get dsStageProvisional;

  /// No description provided for @dsStageFinal.
  ///
  /// In en, this message translates to:
  /// **'Final'**
  String get dsStageFinal;

  /// No description provided for @dsStageLabel.
  ///
  /// In en, this message translates to:
  /// **'Diagnosis kind'**
  String get dsStageLabel;

  /// No description provided for @dsAddDiagnosis.
  ///
  /// In en, this message translates to:
  /// **'Add diagnosis'**
  String get dsAddDiagnosis;

  /// No description provided for @dsAddProcedure.
  ///
  /// In en, this message translates to:
  /// **'Add procedure'**
  String get dsAddProcedure;

  /// No description provided for @dsAddEcg.
  ///
  /// In en, this message translates to:
  /// **'Add ECG'**
  String get dsAddEcg;

  /// No description provided for @dsAddEcho.
  ///
  /// In en, this message translates to:
  /// **'Add ECHO'**
  String get dsAddEcho;

  /// No description provided for @dsAddInvestigation.
  ///
  /// In en, this message translates to:
  /// **'Add investigation'**
  String get dsAddInvestigation;

  /// No description provided for @dsAddInstruction.
  ///
  /// In en, this message translates to:
  /// **'Add instruction'**
  String get dsAddInstruction;

  /// No description provided for @dsAddVitals.
  ///
  /// In en, this message translates to:
  /// **'Add vital signs'**
  String get dsAddVitals;

  /// No description provided for @dsNoneFound.
  ///
  /// In en, this message translates to:
  /// **'None found in the document. Add one if it is written.'**
  String get dsNoneFound;

  /// No description provided for @dsRoute.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get dsRoute;

  /// No description provided for @rvReasonOtherDetailUnrecognised.
  ///
  /// In en, this message translates to:
  /// **'Read from a label the app does not know. Check it, or remove it.'**
  String get rvReasonOtherDetailUnrecognised;

  /// No description provided for @odOtherDetails.
  ///
  /// In en, this message translates to:
  /// **'Other details found'**
  String get odOtherDetails;

  /// No description provided for @odOtherDetailsHelp.
  ///
  /// In en, this message translates to:
  /// **'Labelled details from the document that have no field of their own. Edit or remove any you do not want to keep.'**
  String get odOtherDetailsHelp;

  /// No description provided for @odLabel.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get odLabel;

  /// No description provided for @odValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get odValue;

  /// No description provided for @odAdd.
  ///
  /// In en, this message translates to:
  /// **'Add detail'**
  String get odAdd;

  /// No description provided for @odRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove detail'**
  String get odRemove;

  /// No description provided for @rvChooseWhoFor.
  ///
  /// In en, this message translates to:
  /// **'Choose who this record is for to save it.'**
  String get rvChooseWhoFor;

  /// No description provided for @rvShowMe.
  ///
  /// In en, this message translates to:
  /// **'Show me'**
  String get rvShowMe;

  /// No description provided for @rvSaveStorageFailed.
  ///
  /// In en, this message translates to:
  /// **'The file could not be stored on this phone. Check free space and try again.'**
  String get rvSaveStorageFailed;

  /// No description provided for @rfCheckReason.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI could not confirm this value. Please check it against the original.'**
  String get rfCheckReason;

  /// No description provided for @rfSuggestionReason.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI suggests a different value: {value}. The value read on this phone is kept until you choose.'**
  String rfSuggestionReason(String value);

  /// No description provided for @rfFoundReason.
  ///
  /// In en, this message translates to:
  /// **'Not read on this phone. Cloud AI found this in the document. Keep it only if it matches the original.'**
  String get rfFoundReason;

  /// No description provided for @rfFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Found by cloud AI'**
  String get rfFoundTitle;

  /// No description provided for @rfAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get rfAccept;

  /// No description provided for @rfDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get rfDismiss;

  /// No description provided for @rfNothingToCheck.
  ///
  /// In en, this message translates to:
  /// **'Every value was read clearly on this phone. Nothing was sent to cloud AI.'**
  String get rfNothingToCheck;

  /// No description provided for @rfSummary.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI checked {sent} values: {confirmed} confirmed, {suggested} suggestions to review, {found} missing values found.'**
  String rfSummary(int sent, int confirmed, int suggested, int found);

  /// No description provided for @rfAddedReason.
  ///
  /// In en, this message translates to:
  /// **'Added by cloud AI from its own reading of the document; not read on this phone. Keep it only if it matches the original.'**
  String get rfAddedReason;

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
  /// **'Some pages are sent to this app’s cloud service to be checked by Google Gemini (page photo and the text read from it; identifier lines blacked out where found), as you agreed at setup. You can also tap “Read with cloud AI” for a document. The app’s cloud service does not store them.'**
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
  /// **'Reading a whole document this way happens only when you tap “Read with cloud AI” (or “Read handwriting with cloud AI”) on it. Separately, the cloud check you agreed to at setup sends some pages automatically to be checked by Google Gemini.'**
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

  /// No description provided for @devModeOn.
  ///
  /// In en, this message translates to:
  /// **'Developer options on'**
  String get devModeOn;

  /// No description provided for @devModeOff.
  ///
  /// In en, this message translates to:
  /// **'Developer options off'**
  String get devModeOff;

  /// No description provided for @devShowReadText.
  ///
  /// In en, this message translates to:
  /// **'Show read text'**
  String get devShowReadText;

  /// No description provided for @devReadTextTitle.
  ///
  /// In en, this message translates to:
  /// **'Read text'**
  String get devReadTextTitle;

  /// Developer-only viewer banner.
  ///
  /// In en, this message translates to:
  /// **'Developer view — contains medical text. It stays on this phone; nothing is sent.'**
  String get devReadTextWarning;

  /// No description provided for @devReadTextStoredNote.
  ///
  /// In en, this message translates to:
  /// **'Text saved with the record (hospital ID numbers removed).'**
  String get devReadTextStoredNote;

  /// No description provided for @devReadTextMethodPdf.
  ///
  /// In en, this message translates to:
  /// **'Method: PDF text'**
  String get devReadTextMethodPdf;

  /// No description provided for @devReadTextMethodOcr.
  ///
  /// In en, this message translates to:
  /// **'Method: OCR'**
  String get devReadTextMethodOcr;

  /// No description provided for @devReadTextQuality.
  ///
  /// In en, this message translates to:
  /// **'Text quality: {percent}%'**
  String devReadTextQuality(int percent);

  /// No description provided for @devReadTextPages.
  ///
  /// In en, this message translates to:
  /// **'Pages: {read} of {total}'**
  String devReadTextPages(int read, int total);

  /// No description provided for @devReadTextLines.
  ///
  /// In en, this message translates to:
  /// **'Lines: {count}'**
  String devReadTextLines(int count);

  /// No description provided for @devReadTextLowConfidence.
  ///
  /// In en, this message translates to:
  /// **'Highlighted: OCR was unsure ({count} lines)'**
  String devReadTextLowConfidence(int count);

  /// No description provided for @devReadTextPage.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String devReadTextPage(int page);

  /// No description provided for @devReadTextEmpty.
  ///
  /// In en, this message translates to:
  /// **'No text was read from this document.'**
  String get devReadTextEmpty;

  /// No description provided for @devCopyAll.
  ///
  /// In en, this message translates to:
  /// **'Copy all'**
  String get devCopyAll;

  /// No description provided for @devTextCopied.
  ///
  /// In en, this message translates to:
  /// **'Text copied to the clipboard'**
  String get devTextCopied;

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

  /// No description provided for @todayMedicinesToday.
  ///
  /// In en, this message translates to:
  /// **'Today’s Medicine Reminders'**
  String get todayMedicinesToday;

  /// No description provided for @todayNoMedicineReminders.
  ///
  /// In en, this message translates to:
  /// **'No medicine reminders scheduled for today.'**
  String get todayNoMedicineReminders;

  /// Small text button under Medicines today when no doses are due; opens medicine reminder setup.
  ///
  /// In en, this message translates to:
  /// **'Manage reminders'**
  String get todayManageReminders;

  /// No description provided for @todaySetMedicineReminders.
  ///
  /// In en, this message translates to:
  /// **'Set medicine reminders'**
  String get todaySetMedicineReminders;

  /// No description provided for @todayThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get todayThisWeek;

  /// No description provided for @todayNextAppointment.
  ///
  /// In en, this message translates to:
  /// **'Next Appointment'**
  String get todayNextAppointment;

  /// Short text button next to the Today appointment heading; opens the list of all appointments.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get todayViewAll;

  /// No description provided for @todayViewAllAppointmentsSemantics.
  ///
  /// In en, this message translates to:
  /// **'View the Visit Schedule'**
  String get todayViewAllAppointmentsSemantics;

  /// No description provided for @todayDueSoon.
  ///
  /// In en, this message translates to:
  /// **'Due soon'**
  String get todayDueSoon;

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

  /// Small text button under the Today appointment heading when nothing is upcoming.
  ///
  /// In en, this message translates to:
  /// **'Schedule a visit'**
  String get todayAddAppointmentAction;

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
  /// **'Schedule a visit'**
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

  /// Today screen section: general reminders due today or earlier and not yet done.
  ///
  /// In en, this message translates to:
  /// **'Reminders today'**
  String get todayRemindersToday;

  /// A reminder due today without a set time.
  ///
  /// In en, this message translates to:
  /// **'Any time'**
  String get todayReminderAnyTime;

  /// Calm note on a reminder whose due time has passed.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get todayReminderOverdue;

  /// When a reminder from an earlier day was due: date, then time or 'Any time'.
  ///
  /// In en, this message translates to:
  /// **'{date} · {time}'**
  String todayReminderOnDay(String date, String time);

  /// No description provided for @todayViewAllRemindersSemantics.
  ///
  /// In en, this message translates to:
  /// **'View all reminders'**
  String get todayViewAllRemindersSemantics;

  /// No description provided for @todayFamilyHint.
  ///
  /// In en, this message translates to:
  /// **'Choose whose records to look through.'**
  String get todayFamilyHint;

  /// Small pill button on the Today Family card; adds a family member.
  ///
  /// In en, this message translates to:
  /// **'Add member'**
  String get todayAddMember;

  /// Status pill on a dose row on Today: not marked yet.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get todayDosePending;

  /// Button on the Today Next Appointment card; opens the appointment details.
  ///
  /// In en, this message translates to:
  /// **'View Details'**
  String get todayViewDetails;

  /// No description provided for @todayViewAllMedicinesSemantics.
  ///
  /// In en, this message translates to:
  /// **'View all medicine reminders'**
  String get todayViewAllMedicinesSemantics;

  /// No description provided for @todayMarkTakenButton.
  ///
  /// In en, this message translates to:
  /// **'Mark as taken'**
  String get todayMarkTakenButton;

  /// Button under free text from a document (Tamil mode only).
  ///
  /// In en, this message translates to:
  /// **'Show in Tamil'**
  String get trShowInTamil;

  /// No description provided for @trHideTranslation.
  ///
  /// In en, this message translates to:
  /// **'Hide translation'**
  String get trHideTranslation;

  /// No description provided for @trMachineLabel.
  ///
  /// In en, this message translates to:
  /// **'Machine translation — may be inaccurate'**
  String get trMachineLabel;

  /// No description provided for @trUnsafe.
  ///
  /// In en, this message translates to:
  /// **'This text could not be translated safely'**
  String get trUnsafe;

  /// No description provided for @trFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not translate. Try again later.'**
  String get trFailed;

  /// No description provided for @trTranslating.
  ///
  /// In en, this message translates to:
  /// **'Translating on this phone…'**
  String get trTranslating;

  /// No description provided for @trDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading the Tamil model (about 30 MB)…'**
  String get trDownloading;

  /// No description provided for @trDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not download the Tamil model. Check the internet connection and try again.'**
  String get trDownloadFailed;

  /// No description provided for @trKeptAsWritten.
  ///
  /// In en, this message translates to:
  /// **'Medicine names, numbers, doses, dates and test names are kept as written.'**
  String get trKeptAsWritten;

  /// No description provided for @trConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Download the Tamil translation model?'**
  String get trConsentTitle;

  /// No description provided for @trConsentSize.
  ///
  /// In en, this message translates to:
  /// **'To translate, the phone needs a Tamil language model from Google ML Kit. It is downloaded once (about 30 MB). Wi-Fi is recommended.'**
  String get trConsentSize;

  /// No description provided for @trConsentOnPhone.
  ///
  /// In en, this message translates to:
  /// **'After that, translation happens on this phone. The text of your records is not sent anywhere.'**
  String get trConsentOnPhone;

  /// No description provided for @trConsentAccuracy.
  ///
  /// In en, this message translates to:
  /// **'Machine translation can be wrong. The original text always stays on screen; check with your doctor.'**
  String get trConsentAccuracy;

  /// No description provided for @trConsentDelete.
  ///
  /// In en, this message translates to:
  /// **'You can delete the model in Settings → Language.'**
  String get trConsentDelete;

  /// No description provided for @trConsentDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get trConsentDownload;

  /// No description provided for @trConsentNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get trConsentNotNow;

  /// No description provided for @trMedicalWords.
  ///
  /// In en, this message translates to:
  /// **'Medical words'**
  String get trMedicalWords;

  /// No description provided for @trNameOnReport.
  ///
  /// In en, this message translates to:
  /// **'Name on report: {name}'**
  String trNameOnReport(String name);

  /// No description provided for @trMeaningTitle.
  ///
  /// In en, this message translates to:
  /// **'What it means'**
  String get trMeaningTitle;

  /// No description provided for @trGlossaryNote.
  ///
  /// In en, this message translates to:
  /// **'A general explanation of the word, not of your result. Ask your doctor about your results.'**
  String get trGlossaryNote;

  /// No description provided for @trGlossarySemantics.
  ///
  /// In en, this message translates to:
  /// **'Tamil name: {tamil}. Tap for the meaning.'**
  String trGlossarySemantics(String tamil);

  /// No description provided for @trModelTitle.
  ///
  /// In en, this message translates to:
  /// **'Tamil translation model'**
  String get trModelTitle;

  /// No description provided for @trModelDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded, on this phone (about 30 MB).'**
  String get trModelDownloaded;

  /// No description provided for @trModelNotDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Not downloaded. It is downloaded only when you tap “Show in Tamil” and agree.'**
  String get trModelNotDownloaded;

  /// No description provided for @trModelDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get trModelDelete;

  /// No description provided for @trModelDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the Tamil translation model?'**
  String get trModelDeleteTitle;

  /// No description provided for @trModelDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'About 30 MB is freed. Your records are not changed. It can be downloaded again from “Show in Tamil”.'**
  String get trModelDeleteMessage;

  /// No description provided for @trModelDeleted.
  ///
  /// In en, this message translates to:
  /// **'Tamil translation model deleted'**
  String get trModelDeleted;

  /// No description provided for @trModelDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the Tamil model'**
  String get trModelDeleteFailed;

  /// No description provided for @ppTranslateTitle.
  ///
  /// In en, this message translates to:
  /// **'Tamil translation'**
  String get ppTranslateTitle;

  /// No description provided for @ppTranslate1.
  ///
  /// In en, this message translates to:
  /// **'When the app is in Tamil, you can tap “Show in Tamil” under text from a document. The first time, and only after you agree, the phone downloads a Tamil language model from Google ML Kit (about 30 MB). Translation then happens on the phone: the text of your records is not sent anywhere. Medicine and test names, numbers, doses and dates are kept as written, the original text is always shown, and translations are kept only in memory until the app closes. You can delete the model in Settings → Language.'**
  String get ppTranslate1;

  /// No description provided for @permInternetReasonTr.
  ///
  /// In en, this message translates to:
  /// **'Used once to download the Tamil translation model, only after you agree, and in builds that offer cloud reading to send one document for cloud reading after you choose it. Your records are never uploaded otherwise.'**
  String get permInternetReasonTr;

  /// No description provided for @permNetworkReasonTr.
  ///
  /// In en, this message translates to:
  /// **'Added by Google’s ML Kit libraries (text recognition and translation), which can check whether the phone is online, for example before downloading the Tamil model. The app itself does not use it.'**
  String get permNetworkReasonTr;

  /// No description provided for @trendsTitle.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get trendsTitle;

  /// No description provided for @trendsTestResultsTab.
  ///
  /// In en, this message translates to:
  /// **'Health Insights'**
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
  /// **'No test results yet'**
  String get trendsEmptyTitle;

  /// No description provided for @trendsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Health Insights appear after a lab report is added in Records and its results are reviewed.'**
  String get trendsEmptyMessage;

  /// No description provided for @trendsAddRecord.
  ///
  /// In en, this message translates to:
  /// **'Add record'**
  String get trendsAddRecord;

  /// No description provided for @trendsFootnote.
  ///
  /// In en, this message translates to:
  /// **'Charts use only results written as plain numbers, from reports with a date. Reference ranges can differ between labs.'**
  String get trendsFootnote;

  /// No description provided for @trendsOpenReport.
  ///
  /// In en, this message translates to:
  /// **'Open report'**
  String get trendsOpenReport;

  /// No description provided for @trendsDateUnknownHint.
  ///
  /// In en, this message translates to:
  /// **'No date on these reports, so they are not in any chart.'**
  String get trendsDateUnknownHint;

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

  /// No description provided for @trendsNoDosesDueTitle.
  ///
  /// In en, this message translates to:
  /// **'No doses due yet'**
  String get trendsNoDosesDueTitle;

  /// No description provided for @trendsNoDosesDueMessage.
  ///
  /// In en, this message translates to:
  /// **'Your medicines appear here after their first dose is due. See your reminders under Reminders.'**
  String get trendsNoDosesDueMessage;

  /// No description provided for @trendsSeeReminders.
  ///
  /// In en, this message translates to:
  /// **'See reminders'**
  String get trendsSeeReminders;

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

  /// No description provided for @trendsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search test or body area'**
  String get trendsSearchHint;

  /// No description provided for @trendsLast6Months.
  ///
  /// In en, this message translates to:
  /// **'Last 6 months'**
  String get trendsLast6Months;

  /// No description provided for @trendsLast12Months.
  ///
  /// In en, this message translates to:
  /// **'Last 12 months'**
  String get trendsLast12Months;

  /// No description provided for @trendsNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching test results'**
  String get trendsNoMatchTitle;

  /// No description provided for @trendsNoMatchMessage.
  ///
  /// In en, this message translates to:
  /// **'Try another name or date range.'**
  String get trendsNoMatchMessage;

  /// No description provided for @trendsClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear search and dates'**
  String get trendsClearFilters;

  /// No description provided for @trendsAllResultsOfTest.
  ///
  /// In en, this message translates to:
  /// **'All results'**
  String get trendsAllResultsOfTest;

  /// No description provided for @trendsChartNeedsTwoDates.
  ///
  /// In en, this message translates to:
  /// **'A chart needs results written as numbers on 2 or more dates.'**
  String get trendsChartNeedsTwoDates;

  /// No description provided for @trendsGroupBloodCount.
  ///
  /// In en, this message translates to:
  /// **'Blood count'**
  String get trendsGroupBloodCount;

  /// No description provided for @trendsGroupSugar.
  ///
  /// In en, this message translates to:
  /// **'Blood sugar'**
  String get trendsGroupSugar;

  /// No description provided for @trendsGroupKidney.
  ///
  /// In en, this message translates to:
  /// **'Kidney function'**
  String get trendsGroupKidney;

  /// No description provided for @trendsGroupLiver.
  ///
  /// In en, this message translates to:
  /// **'Liver function'**
  String get trendsGroupLiver;

  /// No description provided for @trendsGroupThyroid.
  ///
  /// In en, this message translates to:
  /// **'Thyroid'**
  String get trendsGroupThyroid;

  /// No description provided for @trendsGroupElectrolytes.
  ///
  /// In en, this message translates to:
  /// **'Electrolytes'**
  String get trendsGroupElectrolytes;

  /// No description provided for @trendsGroupCholesterol.
  ///
  /// In en, this message translates to:
  /// **'Lipid profile'**
  String get trendsGroupCholesterol;

  /// No description provided for @trendsGroupUrine.
  ///
  /// In en, this message translates to:
  /// **'Urine'**
  String get trendsGroupUrine;

  /// No description provided for @trendsGroupVitaminsMinerals.
  ///
  /// In en, this message translates to:
  /// **'Vitamins & minerals'**
  String get trendsGroupVitaminsMinerals;

  /// No description provided for @trendsGroupBloodChemistry.
  ///
  /// In en, this message translates to:
  /// **'Blood chemistry'**
  String get trendsGroupBloodChemistry;

  /// No description provided for @trendsGroupOther.
  ///
  /// In en, this message translates to:
  /// **'Other tests'**
  String get trendsGroupOther;

  /// No description provided for @trendsGroupTestCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 test} other{{count} tests}}'**
  String trendsGroupTestCount(int count);

  /// No description provided for @trendsResultDate.
  ///
  /// In en, this message translates to:
  /// **'{kind}: {date}'**
  String trendsResultDate(String kind, String date);

  /// No description provided for @trendsResultHospital.
  ///
  /// In en, this message translates to:
  /// **'Hospital: {name}'**
  String trendsResultHospital(String name);

  /// No description provided for @trendsResultFromReport.
  ///
  /// In en, this message translates to:
  /// **'From report: {title}'**
  String trendsResultFromReport(String title);

  /// No description provided for @trendsGroupByTestName.
  ///
  /// In en, this message translates to:
  /// **'Group: {group} (based on the test name)'**
  String trendsGroupByTestName(String group);

  /// No description provided for @trendsGroupByPanel.
  ///
  /// In en, this message translates to:
  /// **'Group: {group} (based on the report\'s panel heading)'**
  String trendsGroupByPanel(String group);

  /// No description provided for @trendsGroupShared.
  ///
  /// In en, this message translates to:
  /// **'Group: {group} (shared test; report panel not printed)'**
  String trendsGroupShared(String group);

  /// No description provided for @trendsGroupInferredNote.
  ///
  /// In en, this message translates to:
  /// **'Groups are added by the app. They are not printed on the report.'**
  String get trendsGroupInferredNote;

  /// No description provided for @trendsGroupBloodChemistryHint.
  ///
  /// In en, this message translates to:
  /// **'Tests shared by several panels'**
  String get trendsGroupBloodChemistryHint;

  /// No description provided for @trendsLatestResult.
  ///
  /// In en, this message translates to:
  /// **'Latest result'**
  String get trendsLatestResult;

  /// No description provided for @trendsNoRangePrinted.
  ///
  /// In en, this message translates to:
  /// **'No reference range printed on this report'**
  String get trendsNoRangePrinted;

  /// No description provided for @trendsUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit: {unit}'**
  String trendsUnit(String unit);

  /// No description provided for @trendsOtherUnitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Also recorded in another unit'**
  String get trendsOtherUnitsTitle;

  /// No description provided for @trendsOtherUnitsHint.
  ///
  /// In en, this message translates to:
  /// **'Values in different units are listed separately and never charted together.'**
  String get trendsOtherUnitsHint;

  /// No description provided for @trendsMedicineInstructions.
  ///
  /// In en, this message translates to:
  /// **'Instructions as saved: {text}'**
  String trendsMedicineInstructions(String text);

  /// No description provided for @trendsOvReports.
  ///
  /// In en, this message translates to:
  /// **'Lab reports'**
  String get trendsOvReports;

  /// No description provided for @trendsOvTests.
  ///
  /// In en, this message translates to:
  /// **'Tests'**
  String get trendsOvTests;

  /// No description provided for @trendsOvLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest report'**
  String get trendsOvLatest;

  /// No description provided for @trendsOvOutside.
  ///
  /// In en, this message translates to:
  /// **'Outside printed range'**
  String get trendsOvOutside;

  /// No description provided for @trendsOverviewSemantics.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get trendsOverviewSemantics;

  /// No description provided for @trendsOneReportNote.
  ///
  /// In en, this message translates to:
  /// **'Comparisons over time appear when you add another lab report for {name}.'**
  String trendsOneReportNote(String name);

  /// No description provided for @trendsOneReportNoteNoName.
  ///
  /// In en, this message translates to:
  /// **'Comparisons over time appear when you add another lab report.'**
  String get trendsOneReportNoteNoName;

  /// No description provided for @trendsOutsideTitle.
  ///
  /// In en, this message translates to:
  /// **'Outside the report\'s range'**
  String get trendsOutsideTitle;

  /// No description provided for @trendsOutsideHint.
  ///
  /// In en, this message translates to:
  /// **'Each result is compared only with the range printed on its own report.'**
  String get trendsOutsideHint;

  /// No description provided for @trendsAboveRange.
  ///
  /// In en, this message translates to:
  /// **'Above the report\'s range'**
  String get trendsAboveRange;

  /// No description provided for @trendsBelowRange.
  ///
  /// In en, this message translates to:
  /// **'Below the report\'s range'**
  String get trendsBelowRange;

  /// No description provided for @trendsChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Changes over time'**
  String get trendsChangesTitle;

  /// No description provided for @trendsChangesHint.
  ///
  /// In en, this message translates to:
  /// **'Tests with numbers on two or more dated reports, in the same unit.'**
  String get trendsChangesHint;

  /// No description provided for @trendsLatestLine.
  ///
  /// In en, this message translates to:
  /// **'Latest: {value} · {date}'**
  String trendsLatestLine(String value, String date);

  /// No description provided for @trendsPreviousLine.
  ///
  /// In en, this message translates to:
  /// **'Previous: {value} · {date}'**
  String trendsPreviousLine(String value, String date);

  /// No description provided for @trendsLatestResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'Latest results'**
  String get trendsLatestResultsTitle;

  /// No description provided for @trendsOpenHistory.
  ///
  /// In en, this message translates to:
  /// **'Open history'**
  String get trendsOpenHistory;

  /// No description provided for @frStateGeminiVerified.
  ///
  /// In en, this message translates to:
  /// **'Checked by cloud AI'**
  String get frStateGeminiVerified;

  /// No description provided for @frStateVerificationFailed.
  ///
  /// In en, this message translates to:
  /// **'Checked on this phone'**
  String get frStateVerificationFailed;

  /// No description provided for @cvConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Cloud check of your documents'**
  String get cvConsentTitle;

  /// No description provided for @cvConsentIntro.
  ///
  /// In en, this message translates to:
  /// **'To catch reading mistakes, {appName} sends some pages to a cloud AI service (Google Gemini) for a second look.'**
  String cvConsentIntro(String appName);

  /// No description provided for @cvConsentWhen.
  ///
  /// In en, this message translates to:
  /// **'When: pages the phone found hard to read, and pages of lab reports, prescriptions and discharge summaries.'**
  String get cvConsentWhen;

  /// No description provided for @cvConsentWhat.
  ///
  /// In en, this message translates to:
  /// **'What is sent: the page photo and the text the phone read from it. Lines with hospital identifiers (UHID, MR number and similar) are blacked out where the phone finds them. Other details on the page, such as names, may still be visible.'**
  String get cvConsentWhat;

  /// No description provided for @cvConsentFreeTier.
  ///
  /// In en, this message translates to:
  /// **'The cloud service currently uses Google’s free Gemini tier. Google may use what is sent to improve its products, and people at Google may review it.'**
  String get cvConsentFreeTier;

  /// No description provided for @cvConsentLimits.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI can make mistakes too. For important values its reading is only a suggestion for you to confirm. Nothing is ever marked as certainly correct.'**
  String get cvConsentLimits;

  /// No description provided for @cvConsentStored.
  ///
  /// In en, this message translates to:
  /// **'Your records stay stored only on this phone. The app’s cloud service does not keep what it receives.'**
  String get cvConsentStored;

  /// No description provided for @cvConsentAgree.
  ///
  /// In en, this message translates to:
  /// **'Agree and continue'**
  String get cvConsentAgree;

  /// No description provided for @cvConsentUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'New: cloud check of your documents'**
  String get cvConsentUpdateTitle;

  /// No description provided for @cvChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking with cloud AI…'**
  String get cvChecking;

  /// No description provided for @cvCheckingPages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Checking 1 page with cloud AI…} other{Checking {count} pages with cloud AI…}}'**
  String cvCheckingPages(int count);

  /// No description provided for @cvSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get cvSkip;

  /// No description provided for @cvSkipHint.
  ///
  /// In en, this message translates to:
  /// **'Skipping is fine: the check finishes later, and nothing you save changes without you.'**
  String get cvSkipHint;

  /// No description provided for @cvReviewChecked.
  ///
  /// In en, this message translates to:
  /// **'Checked by cloud AI. It can still make mistakes, so please look over the values.'**
  String get cvReviewChecked;

  /// No description provided for @cvReviewPending.
  ///
  /// In en, this message translates to:
  /// **'Cloud check not finished. It will run later; anything it finds will be shown on the record for you to check.'**
  String get cvReviewPending;

  /// No description provided for @cvReviewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Cloud check is not available right now. Values were checked on this phone only.'**
  String get cvReviewUnavailable;

  /// No description provided for @cvReviewFindings.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Cloud AI found 1 thing to check.} other{Cloud AI found {count} things to check.}}'**
  String cvReviewFindings(int count);

  /// No description provided for @cvReasonDiffers.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI read “{value}” on the page. Please check.'**
  String cvReasonDiffers(String value);

  /// No description provided for @cvReasonUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI couldn’t read this on the page. Please check.'**
  String get cvReasonUnreadable;

  /// No description provided for @cvReasonNotFound.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI did not find this value on the page. Please check.'**
  String get cvReasonNotFound;

  /// No description provided for @cvReasonAmbiguous.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI was unsure about the {what}. Please check.'**
  String cvReasonAmbiguous(String what);

  /// No description provided for @cvAmbDecimal.
  ///
  /// In en, this message translates to:
  /// **'decimal point'**
  String get cvAmbDecimal;

  /// No description provided for @cvAmbUnit.
  ///
  /// In en, this message translates to:
  /// **'unit'**
  String get cvAmbUnit;

  /// No description provided for @cvAmbDosage.
  ///
  /// In en, this message translates to:
  /// **'dose'**
  String get cvAmbDosage;

  /// No description provided for @cvAmbNegation.
  ///
  /// In en, this message translates to:
  /// **'“no” or “not”'**
  String get cvAmbNegation;

  /// No description provided for @cvAmbAssociation.
  ///
  /// In en, this message translates to:
  /// **'label this value belongs to'**
  String get cvAmbAssociation;

  /// No description provided for @cvAmbOther.
  ///
  /// In en, this message translates to:
  /// **'reading'**
  String get cvAmbOther;

  /// No description provided for @cvAutoCorrected.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI read the page as “{to}” (the phone read “{from}”).'**
  String cvAutoCorrected(String from, String to);

  /// No description provided for @cvMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI: text to check'**
  String get cvMissingTitle;

  /// No description provided for @cvMissingItem.
  ///
  /// In en, this message translates to:
  /// **'Page {page}: “{text}” is on the page but was not read by the phone.'**
  String cvMissingItem(int page, String text);

  /// No description provided for @cvRowDiffersItem.
  ///
  /// In en, this message translates to:
  /// **'Page {page}: the phone read “{ocr}”, cloud AI read “{image}”.'**
  String cvRowDiffersItem(int page, String ocr, String image);

  /// No description provided for @cvAddToNotes.
  ///
  /// In en, this message translates to:
  /// **'Add to notes'**
  String get cvAddToNotes;

  /// No description provided for @cvDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get cvDismiss;

  /// No description provided for @cvAddedToNotes.
  ///
  /// In en, this message translates to:
  /// **'Added to notes.'**
  String get cvAddedToNotes;

  /// No description provided for @cvStatusCloudChecked.
  ///
  /// In en, this message translates to:
  /// **'Checked by cloud AI'**
  String get cvStatusCloudChecked;

  /// No description provided for @cvStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Cloud check pending'**
  String get cvStatusPending;

  /// No description provided for @cvStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Cloud check didn’t finish. Values checked on this phone.'**
  String get cvStatusFailed;

  /// No description provided for @cvStatusUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Cloud check unavailable. Values checked on this phone.'**
  String get cvStatusUnavailable;

  /// No description provided for @cvStatusNotChecked.
  ///
  /// In en, this message translates to:
  /// **'Saved before the cloud check'**
  String get cvStatusNotChecked;

  /// No description provided for @cvStatusLocal.
  ///
  /// In en, this message translates to:
  /// **'Checked on this phone'**
  String get cvStatusLocal;

  /// No description provided for @cvValuesToCheck.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 value to check} other{{count} values to check}}'**
  String cvValuesToCheck(int count);

  /// No description provided for @cvValuesToCheckBody.
  ///
  /// In en, this message translates to:
  /// **'The cloud check read these differently from what was saved. Saved values were not changed.'**
  String get cvValuesToCheckBody;

  /// No description provided for @cvUseCloudReading.
  ///
  /// In en, this message translates to:
  /// **'Use cloud reading'**
  String get cvUseCloudReading;

  /// No description provided for @cvKeepSaved.
  ///
  /// In en, this message translates to:
  /// **'Keep saved value'**
  String get cvKeepSaved;

  /// No description provided for @cvSavedValue.
  ///
  /// In en, this message translates to:
  /// **'Saved: {value}'**
  String cvSavedValue(String value);

  /// No description provided for @cvCloudValue.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI: {value}'**
  String cvCloudValue(String value);

  /// No description provided for @cvUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated.'**
  String get cvUpdated;

  /// No description provided for @cvDevModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Cloud check mode'**
  String get cvDevModeTitle;

  /// No description provided for @cvModeEconomy.
  ///
  /// In en, this message translates to:
  /// **'Economy: only doubtful pages and values'**
  String get cvModeEconomy;

  /// No description provided for @cvModeBalanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced: doubtful items, plus full lab reports, prescriptions and discharge summaries'**
  String get cvModeBalanced;

  /// No description provided for @cvModeHigh.
  ///
  /// In en, this message translates to:
  /// **'High accuracy: every page'**
  String get cvModeHigh;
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

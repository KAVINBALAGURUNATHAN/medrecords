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
  /// **'This appointment is before the document date ({date}). Save anyway?'**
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
  /// **'This date has passed. Save as a past appointment?'**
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
  /// **'Schedule appointment'**
  String get apptSchedule;

  /// No description provided for @apptNoFollowUp.
  ///
  /// In en, this message translates to:
  /// **'No next visit written on this record'**
  String get apptNoFollowUp;

  /// No description provided for @apptScheduled.
  ///
  /// In en, this message translates to:
  /// **'Appointment scheduled: {when}'**
  String apptScheduled(String when);

  /// No description provided for @apptViewAppointment.
  ///
  /// In en, this message translates to:
  /// **'View appointment'**
  String get apptViewAppointment;

  /// No description provided for @apptTitle.
  ///
  /// In en, this message translates to:
  /// **'Appointments'**
  String get apptTitle;

  /// No description provided for @apptNew.
  ///
  /// In en, this message translates to:
  /// **'New appointment'**
  String get apptNew;

  /// No description provided for @apptNewTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add a new appointment'**
  String get apptNewTooltip;

  /// No description provided for @apptLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load your appointments.'**
  String get apptLoadError;

  /// No description provided for @apptEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No appointments yet'**
  String get apptEmptyTitle;

  /// No description provided for @apptEmptyFor.
  ///
  /// In en, this message translates to:
  /// **'No appointments for {name}'**
  String apptEmptyFor(String name);

  /// No description provided for @apptEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Add a doctor appointment, or open a record and tap “Schedule appointment”.'**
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
  /// **'No upcoming appointments.'**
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
  /// **'View appointment on {date}'**
  String apptViewOn(String date);

  /// No description provided for @apptView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get apptView;

  /// No description provided for @apptDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this appointment?'**
  String get apptDeleteTitle;

  /// No description provided for @apptDeleteWithReminder.
  ///
  /// In en, this message translates to:
  /// **'The appointment and its reminder will be removed. Your records are not changed.'**
  String get apptDeleteWithReminder;

  /// No description provided for @apptDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The appointment will be removed. Your records are not changed.'**
  String get apptDeleteMessage;

  /// No description provided for @apptDeleted.
  ///
  /// In en, this message translates to:
  /// **'Appointment deleted.'**
  String get apptDeleted;

  /// No description provided for @apptDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to delete. Please try again.'**
  String get apptDeleteFailed;

  /// No description provided for @apptLoadOneError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load this appointment.'**
  String get apptLoadOneError;

  /// No description provided for @apptSingle.
  ///
  /// In en, this message translates to:
  /// **'Appointment'**
  String get apptSingle;

  /// No description provided for @apptNotFound.
  ///
  /// In en, this message translates to:
  /// **'Appointment not found'**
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
  /// **'Edit appointment'**
  String get apptEdit;

  /// No description provided for @apptMoreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get apptMoreOptions;

  /// No description provided for @apptDeleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete appointment'**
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

  /// No description provided for @apptSourceDocument.
  ///
  /// In en, this message translates to:
  /// **'Source document'**
  String get apptSourceDocument;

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
  /// **'Appointment date'**
  String get apptDateHelp;

  /// No description provided for @apptTimeHelp.
  ///
  /// In en, this message translates to:
  /// **'Appointment time'**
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
  /// **'Appointment saved.'**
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
  /// **'Choose the appointment date.'**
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
  /// **'Save appointment'**
  String get apptSave;

  /// No description provided for @apptReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get apptReminder;

  /// No description provided for @apptReminderOnSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A notification before the appointment'**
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
  /// **'On the day of the appointment'**
  String get apptOnTheDay;

  /// No description provided for @apptTheDayBefore.
  ///
  /// In en, this message translates to:
  /// **'The day before'**
  String get apptTheDayBefore;

  /// No description provided for @apptSourceLine.
  ///
  /// In en, this message translates to:
  /// **'Source: {label}'**
  String apptSourceLine(String label);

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
  /// **'Optional cloud reading: only when you tap “Read with cloud AI” for a document and agree, that one document’s extracted text (or its photo, when the text is unusable) is sent to the developer’s server, which passes it to an AI provider to be read and returns the details. The server does not store the document and does not log its content. The AI provider receives the document under its own terms. Cloud reading is off unless you choose it.'**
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

  /// No description provided for @shareSavedCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Record saved} other{{n} records saved}}'**
  String shareSavedCount(int n);

  /// No description provided for @shareAddDocuments.
  ///
  /// In en, this message translates to:
  /// **'Add {n} documents'**
  String shareAddDocuments(int n);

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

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
  /// **'Schedule appointment'**
  String get docScheduleAppointment;

  /// No description provided for @docNoFollowUp.
  ///
  /// In en, this message translates to:
  /// **'No next visit written on this record'**
  String get docNoFollowUp;

  /// No description provided for @docAppointmentScheduled.
  ///
  /// In en, this message translates to:
  /// **'Appointment scheduled: {when}'**
  String docAppointmentScheduled(String when);

  /// No description provided for @docViewAppointment.
  ///
  /// In en, this message translates to:
  /// **'View appointment'**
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

  /// No description provided for @docMoreTests.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{+1 more test} other{+{n} more tests}}'**
  String docMoreTests(int n);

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
  /// **'See trends over time'**
  String get detSeeTrends;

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
  /// **'Record details, ID numbers and the text read from the document'**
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

  /// No description provided for @detPatientId.
  ///
  /// In en, this message translates to:
  /// **'Hospital patient ID (UHID / MR number)'**
  String get detPatientId;

  /// No description provided for @detVisitId.
  ///
  /// In en, this message translates to:
  /// **'Visit ID'**
  String get detVisitId;

  /// No description provided for @detFileType.
  ///
  /// In en, this message translates to:
  /// **'File type'**
  String get detFileType;

  /// No description provided for @detAddedOn.
  ///
  /// In en, this message translates to:
  /// **'Added to this app on'**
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

  /// No description provided for @tlStepAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a PDF or a photo of a report.'**
  String get tlStepAdd;

  /// No description provided for @tlStepCheck.
  ///
  /// In en, this message translates to:
  /// **'Check the details found, then save.'**
  String get tlStepCheck;

  /// No description provided for @tlStepFind.
  ///
  /// In en, this message translates to:
  /// **'Find it here, sorted by date.'**
  String get tlStepFind;

  /// No description provided for @tlFirstReport.
  ///
  /// In en, this message translates to:
  /// **'Add your first report'**
  String get tlFirstReport;

  /// No description provided for @tlStayOnPhone.
  ///
  /// In en, this message translates to:
  /// **'Your records stay on this phone.'**
  String get tlStayOnPhone;

  /// No description provided for @tlShareHint.
  ///
  /// In en, this message translates to:
  /// **'From WhatsApp or email: tap Share, then choose Medical Records.'**
  String get tlShareHint;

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

  /// No description provided for @tlFromDocument.
  ///
  /// In en, this message translates to:
  /// **'From: {label}'**
  String tlFromDocument(String label);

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

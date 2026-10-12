// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Tamil (`ta`).
class AppLocalizationsTa extends AppLocalizations {
  AppLocalizationsTa([String locale = 'ta']) : super(locale);

  @override
  String get reminderOffsetSameDay => 'அதே நாள்';

  @override
  String get reminderOffsetDayBefore => '1 நாள் முன்';

  @override
  String get reminderOffsetCustom => 'வேறு நாள், நேரம்';

  @override
  String get apptReminderOff => 'நினைவூட்டல் இல்லை';

  @override
  String apptReminderSummarySameDay(String time) {
    return 'நினைவூட்டல்: அதே நாள், $time';
  }

  @override
  String apptReminderSummaryDayBefore(String time) {
    return 'நினைவூட்டல்: 1 நாள் முன், $time';
  }

  @override
  String apptReminderSummaryCustom(String date, String time) {
    return 'நினைவூட்டல்: $date, $time';
  }

  @override
  String get apptNotifWhenToday => 'இன்று';

  @override
  String get apptNotifWhenTomorrow => 'நாளை';

  @override
  String apptNotifWhenOn(String date) {
    return '$date அன்று';
  }

  @override
  String apptNotifBody(String when, String who) {
    return '$when டாக்டர் சந்திப்பு உள்ளது$who.';
  }

  @override
  String apptNotifBodyAt(String when, String time, String who) {
    return '$when $time மணிக்கு டாக்டர் சந்திப்பு உள்ளது$who.';
  }

  @override
  String get apptWarnBeforeDocTitle => 'ஆவணத் தேதிக்கு முன்';

  @override
  String apptWarnBeforeDoc(String date) {
    return 'இந்தச் சந்திப்பு ஆவணத் தேதிக்கு ($date) முன் உள்ளது. இருந்தாலும் சேமிக்கவா?';
  }

  @override
  String get apptSaveAnyway => 'இருந்தாலும் சேமி';

  @override
  String get apptWarnPastTitle => 'தேதி கடந்துவிட்டது';

  @override
  String get apptWarnPast =>
      'இந்தத் தேதி கடந்துவிட்டது. முடிந்த சந்திப்பாகச் சேமிக்கவா?';

  @override
  String get apptSaveAsPast => 'முடிந்ததாகச் சேமி';

  @override
  String get apptReminderPassed =>
      'நினைவூட்டல் நேரம் ஏற்கனவே கடந்துவிட்டது; அறிவிப்பு எதுவும் வராது.';

  @override
  String get apptDateNotSpecified => 'தேதி குறிப்பிடப்படவில்லை';

  @override
  String apptFollowUpFrom(String source) {
    return 'மறு வருகை — $source';
  }

  @override
  String apptSuggestionNote(String basis) {
    return 'பரிந்துரைக்கப்பட்ட தேதி. $basis. உங்கள் டாக்டரிடம் சரிபாருங்கள்.';
  }

  @override
  String apptNextVisit(String when) {
    return 'அடுத்த வருகை: $when';
  }

  @override
  String apptSuggestedDate(String date) {
    return 'பரிந்துரைக்கப்பட்ட தேதி: $date';
  }

  @override
  String get apptSuggestionUnavailable =>
      'பரிந்துரைக்கப்பட்ட தேதி இல்லை — ஆவணத்தின் தேதி தெரியவில்லை';

  @override
  String get apptFollowUp => 'மறு வருகை';

  @override
  String apptAsWritten(String text) {
    return 'எழுதியபடி: “$text”';
  }

  @override
  String get apptCheckOriginal => 'அசல் ஆவணத்துடன் இதைச் சரிபாருங்கள்.';

  @override
  String get apptSchedule => 'சந்திப்பை ஏற்பாடு செய்';

  @override
  String get apptNoFollowUp => 'இந்தப் பதிவில் அடுத்த வருகை எழுதப்படவில்லை';

  @override
  String apptScheduled(String when) {
    return 'சந்திப்பு ஏற்பாடு செய்யப்பட்டது: $when';
  }

  @override
  String get apptViewAppointment => 'சந்திப்பைப் பார்';

  @override
  String get apptTitle => 'டாக்டர் சந்திப்புகள்';

  @override
  String get apptNew => 'புதிய சந்திப்பு';

  @override
  String get apptNewTooltip => 'புதிய சந்திப்பைச் சேர்';

  @override
  String get apptLoadError => 'உங்கள் சந்திப்புகளைக் காட்ட முடியவில்லை.';

  @override
  String get apptEmptyTitle => 'இன்னும் சந்திப்புகள் இல்லை';

  @override
  String apptEmptyFor(String name) {
    return '$name — சந்திப்புகள் இல்லை';
  }

  @override
  String get apptEmptyMessage =>
      'டாக்டர் சந்திப்பைச் சேருங்கள், அல்லது ஒரு பதிவைத் திறந்து “சந்திப்பை ஏற்பாடு செய்” என்பதைத் தட்டுங்கள்.';

  @override
  String get apptUpcoming => 'வரவிருப்பவை';

  @override
  String get apptPast => 'முடிந்தவை';

  @override
  String get apptNoUpcoming => 'வரவிருக்கும் சந்திப்புகள் இல்லை.';

  @override
  String get apptTimeNotSet => 'நேரம் குறிக்கவில்லை';

  @override
  String apptForPerson(String name) {
    return 'நபர்: $name';
  }

  @override
  String get apptNoReminder => 'நினைவூட்டல் இல்லை';

  @override
  String apptViewOn(String date) {
    return '$date சந்திப்பைப் பார்';
  }

  @override
  String get apptView => 'பார்';

  @override
  String get apptDeleteTitle => 'இந்தச் சந்திப்பை நீக்கவா?';

  @override
  String get apptDeleteWithReminder =>
      'சந்திப்பும் அதன் நினைவூட்டலும் நீக்கப்படும். உங்கள் பதிவுகள் மாறாது.';

  @override
  String get apptDeleteMessage =>
      'சந்திப்பு நீக்கப்படும். உங்கள் பதிவுகள் மாறாது.';

  @override
  String get apptDeleted => 'சந்திப்பு நீக்கப்பட்டது.';

  @override
  String get apptDeleteFailed => 'நீக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get apptLoadOneError => 'இந்தச் சந்திப்பைக் காட்ட முடியவில்லை.';

  @override
  String get apptSingle => 'சந்திப்பு';

  @override
  String get apptNotFound => 'சந்திப்பு கிடைக்கவில்லை';

  @override
  String get apptMaybeDeleted => 'அது நீக்கப்பட்டிருக்கலாம்.';

  @override
  String get apptDoctor => 'டாக்டர்';

  @override
  String get apptHospital => 'மருத்துவமனை / கிளினிக்';

  @override
  String get apptNotes => 'குறிப்புகள்';

  @override
  String get apptEdit => 'சந்திப்பைத் திருத்து';

  @override
  String get apptMoreOptions => 'மேலும் விருப்பங்கள்';

  @override
  String get apptDeleteAction => 'சந்திப்பை நீக்கு';

  @override
  String get apptNoReminderSet => 'நினைவூட்டல் அமைக்கவில்லை';

  @override
  String get apptSetReminder => 'நினைவூட்டல் அமை';

  @override
  String get apptChangeReminder => 'நினைவூட்டலை மாற்று';

  @override
  String get apptSourceDeleted => 'மூல ஆவணம் நீக்கப்பட்டது';

  @override
  String get apptAddedByYou => 'நீங்கள் சேர்த்தது (மூல ஆவணம் இல்லை)';

  @override
  String get apptSourceDocument => 'மூல ஆவணம்';

  @override
  String get apptOpenRecord => 'பதிவைத் திற';

  @override
  String get apptViewOriginal => 'அசல் ஆவணத்தைப் பார்';

  @override
  String get apptDateHelp => 'சந்திப்பு தேதி';

  @override
  String get apptTimeHelp => 'சந்திப்பு நேரம்';

  @override
  String get apptReminderTimeHelp => 'நினைவூட்டல் நேரம்';

  @override
  String get apptReminderDateHelp => 'நினைவூட்டல் தேதி';

  @override
  String get apptSaved => 'சந்திப்பு சேமிக்கப்பட்டது.';

  @override
  String get apptChangesSaved => 'மாற்றங்கள் சேமிக்கப்பட்டன.';

  @override
  String get apptNotificationsOff =>
      'இந்த ஆப்பிற்கு அறிவிப்புகள் அணைக்கப்பட்டுள்ளன, எனவே நினைவூட்டல் இங்கே மட்டும் காட்டப்படும்.';

  @override
  String get apptSaveFailed => 'சேமிக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get apptDate => 'தேதி';

  @override
  String get apptChooseADate => 'தேதியைத் தேர்ந்தெடுங்கள்';

  @override
  String get apptChooseDate => 'தேதியைத் தேர்ந்தெடு';

  @override
  String get apptChangeDate => 'தேதியை மாற்று';

  @override
  String get apptDateError => 'சந்திப்பு தேதியைத் தேர்ந்தெடுங்கள்.';

  @override
  String get apptTime => 'நேரம்';

  @override
  String get apptNotSet => 'குறிக்கவில்லை';

  @override
  String get apptSetTime => 'நேரம் குறி';

  @override
  String get apptChangeTime => 'நேரத்தை மாற்று';

  @override
  String get apptClear => 'அழி';

  @override
  String get apptChangePerson => 'குடும்ப உறுப்பினரை மாற்று';

  @override
  String get apptSave => 'சந்திப்பைச் சேமி';

  @override
  String get apptReminder => 'நினைவூட்டல்';

  @override
  String get apptReminderOnSubtitle => 'சந்திப்புக்கு முன் ஒரு அறிவிப்பு';

  @override
  String get apptOff => 'இல்லை';

  @override
  String get apptChooseDateTime => 'தேதி, நேரத்தைத் தேர்ந்தெடுங்கள்';

  @override
  String apptReminderTimeIs(String time) {
    return 'நினைவூட்டல் நேரம்: $time';
  }

  @override
  String get apptOnTheDay => 'சந்திப்பு நாளன்று';

  @override
  String get apptTheDayBefore => 'முந்தைய நாள்';

  @override
  String apptSourceLine(String label) {
    return 'மூலம்: $label';
  }

  @override
  String get peopleAll => 'அனைவரும்';

  @override
  String get peopleUnassigned => 'ஒதுக்கப்படாதவை';

  @override
  String get peopleUnknown => 'தெரியவில்லை';

  @override
  String get peopleFamilyMember => 'குடும்ப உறுப்பினர்';

  @override
  String get peopleAddPerson => 'நபரைச் சேர்';

  @override
  String get peopleAddTooltip => 'குடும்ப உறுப்பினரைச் சேர்';

  @override
  String get peopleEditPeople => 'நபர்களைத் திருத்து';

  @override
  String get peopleEditTooltip =>
      'குடும்ப உறுப்பினர்களின் பெயரை மாற்று அல்லது நீக்கு';

  @override
  String get peopleAddTitle => 'குடும்ப உறுப்பினரைச் சேர்';

  @override
  String get peopleEditTitle => 'குடும்ப உறுப்பினரைத் திருத்து';

  @override
  String get peopleName => 'பெயர்';

  @override
  String get peopleEnterName => 'பெயரை உள்ளிடுங்கள்';

  @override
  String get peopleRelationOptional => 'உறவு (விருப்பப்பட்டால்)';

  @override
  String get peopleRelationHint => 'எ.கா. நான், அம்மா';

  @override
  String peopleRelationTooltip(String relation) {
    return 'உறவு: $relation';
  }

  @override
  String get relationMe => 'நான்';

  @override
  String get relationMother => 'அம்மா';

  @override
  String get relationFather => 'அப்பா';

  @override
  String get relationGrandmother => 'பாட்டி';

  @override
  String get relationGrandfather => 'தாத்தா';

  @override
  String get relationSpouse => 'கணவன் / மனைவி';

  @override
  String get relationSon => 'மகன்';

  @override
  String get relationDaughter => 'மகள்';

  @override
  String get relationBrother => 'சகோதரன்';

  @override
  String get relationSister => 'சகோதரி';

  @override
  String get peopleAddFailed =>
      'இவரைச் சேர்க்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get peopleFamilyMembers => 'குடும்ப உறுப்பினர்கள்';

  @override
  String get peopleRemovingNote =>
      'ஒருவரை நீக்கினாலும் அவரது பதிவுகள் இருக்கும்; அவை “ஒதுக்கப்படாதவை” பகுதிக்குச் செல்லும்.';

  @override
  String peopleRename(String name) {
    return '$name — பெயரை மாற்று';
  }

  @override
  String peopleRemove(String name) {
    return '$name — நீக்கு';
  }

  @override
  String peopleRemoveTitle(String name) {
    return '$name அவர்களை நீக்கவா?';
  }

  @override
  String get peopleRemoveMessage =>
      'அவரது பதிவுகள் ஆப்பில் இருக்கும்; அவை “ஒதுக்கப்படாதவை” பகுதிக்குச் செல்லும். அவசர அட்டை இருந்தால் அது நீக்கப்படும்.';

  @override
  String get peopleSelected => 'தேர்ந்தெடுக்கப்பட்டது';

  @override
  String get peopleWhoseRecord => 'இது யாருடைய பதிவு?';

  @override
  String get emergCallFailed =>
      'ஃபோன் ஆப்பைத் திறக்க முடியவில்லை. எண் அட்டையில் உள்ளது.';

  @override
  String get emergShareTitle => 'அட்டையைப் பகிர்';

  @override
  String get emergShareIntro =>
      'பகிரப்படும் உரை இதுதான். அடுத்த படியில் ஆப்பையும் நபரையும் நீங்களே தேர்ந்தெடுப்பீர்கள். MedRecords எதையும் பதிவேற்றாது.';

  @override
  String get emergShare => 'பகிர்';

  @override
  String get emergShareSubject => 'அவசரத் தகவல்';

  @override
  String get emergCopyTitle => 'ஃபோனின் அவசரத் தகவலுக்கு நகலெடு';

  @override
  String get emergCopyIntro =>
      'MedRecords உங்கள் ஃபோனின் அவசரத் தகவலை மாற்ற முடியாது. இந்த உரையை நகலெடுத்து, அங்கே நீங்களே ஒட்டுங்கள்:';

  @override
  String get emergCopy => 'நகலெடு';

  @override
  String get emergCopied =>
      'நகலெடுக்கப்பட்டது. இப்போது உங்கள் ஃபோனின் அவசரத் தகவலில் ஒட்டுங்கள்.';

  @override
  String get emergLoadError => 'அவசர அட்டையைக் காட்ட முடியவில்லை.';

  @override
  String get emergNoPeopleTitle => 'முதலில் ஒரு குடும்ப உறுப்பினரைச் சேருங்கள்';

  @override
  String get emergNoPeopleMessage =>
      'ஒரு அவசர அட்டை ஒருவருக்கு மட்டுமே. உங்களை (உறவு “நான்”) அல்லது ஒரு குடும்ப உறுப்பினரைச் சேருங்கள்.';

  @override
  String get emergWhoseCard => 'யாருடைய அட்டை';

  @override
  String get emergFillIn => 'அவசர அட்டையை நிரப்பு';

  @override
  String get emergEditCard => 'அட்டையைத் திருத்து';

  @override
  String get emergTitle => 'அவசர அட்டை';

  @override
  String get emergEditTooltip => 'அவசர அட்டையைத் திருத்து';

  @override
  String get emergHeader => 'அவசரம்';

  @override
  String get emergAge => 'வயது';

  @override
  String get emergSex => 'பாலினம்';

  @override
  String get emergBloodGroup => 'இரத்த வகை';

  @override
  String get emergConditions => 'உடல்நலப் பிரச்சினைகள்';

  @override
  String get emergCurrentMedicines => 'இப்போதைய மருந்துகள்';

  @override
  String get emergRecentlyPrescribed => 'சமீபத்தில் எழுதப்பட்ட மருந்துகள்';

  @override
  String emergRecentSource(int days) {
    return 'சேமித்த மருந்துச் சீட்டுகளிலிருந்து (கடைசி $days நாட்கள்)';
  }

  @override
  String get emergImplants => 'உடலில் பொருத்திய கருவிகள்';

  @override
  String emergContactN(int n) {
    return 'அவசரத் தொடர்பு $n';
  }

  @override
  String get emergContact => 'அவசரத் தொடர்பு';

  @override
  String get emergDoctor => 'டாக்டர்';

  @override
  String get emergNotes => 'குறிப்புகள்';

  @override
  String get emergEmpty => 'இன்னும் அவசரத் தகவல் எதுவும் உள்ளிடவில்லை.';

  @override
  String get emergAsWrittenUndated => 'தேதி இல்லாத ஆவணத்தில் எழுதியபடி';

  @override
  String emergAsWrittenOn(String date) {
    return '$date அன்று எழுதியபடி';
  }

  @override
  String emergAllergy(String text) {
    return 'ஒவ்வாமை: $text';
  }

  @override
  String get emergAllergies => 'ஒவ்வாமைகள் (அலர்ஜி)';

  @override
  String emergPhoneOf(String who, String phone) {
    return '$who — ஃபோன் எண்: $phone';
  }

  @override
  String get emergCall => 'அழை';

  @override
  String emergCallWho(String who, String phone) {
    return '$who அவர்களை அழை, $phone';
  }

  @override
  String get emergCurrentSource =>
      'MedRecords-இல் அமைத்த மருந்துத் திட்டங்களிலிருந்து';

  @override
  String emergRecentlyPrescribedSource(int days) {
    return 'சமீபத்தில் எழுதப்பட்ட மருந்துகள் (கடைசி $days நாட்கள்), சேமித்த மருந்துச் சீட்டுகளிலிருந்து';
  }

  @override
  String get emergFooter =>
      'MedRecords-இல் பயனர் உள்ளிட்டது. டாக்டர் சரிபார்க்கவில்லை.';

  @override
  String emergLastUpdated(String date) {
    return 'கடைசியாக மாற்றியது: $date';
  }

  @override
  String emergAsPrescribedOn(String date) {
    return '($date அன்று எழுதப்பட்டது)';
  }

  @override
  String get emergTextHeading => 'அவசரத் தகவல்';

  @override
  String get emergTextAllergies => 'ஒவ்வாமைகள் (அலர்ஜி)';

  @override
  String get emergTextCurrent =>
      'இப்போதைய மருந்துகள் (MedRecords-இல் அமைத்த மருந்துத் திட்டங்களிலிருந்து):';

  @override
  String get emergTextContacts => 'அவசரத் தொடர்புகள்:';

  @override
  String get emergOnlyWhenNeeded => 'தேவைப்படும்போது மட்டும்';

  @override
  String get emergStep1 => 'கீழே உள்ள “நகலெடு” பொத்தானைத் தட்டுங்கள்.';

  @override
  String get emergStep2 =>
      'ஃபோனின் Settings → Safety & emergency → Medical information-ஐத் திறங்கள் (சில ஃபோன்களில்: Settings → About phone → Emergency information; iPhone-இல் Health ஆப்பின் Medical ID).';

  @override
  String get emergStep3 =>
      'வேண்டிய இடத்தில் (உதாரணமாக Medical notes) ஒட்டி, சேமியுங்கள்.';

  @override
  String get emergActionFailed => 'அது நடக்கவில்லை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get emergSaved => 'அவசர அட்டை சேமிக்கப்பட்டது';

  @override
  String get emergClearTitle => 'அவசர அட்டையை அழிக்கவா?';

  @override
  String emergClearMessage(String name) {
    return '$name அவர்களுக்கு நீங்கள் உள்ளிட்ட எல்லாத் தகவலும் அழிக்கப்படும். பதிவுகளும் மருந்துகளும் மாறாது.';
  }

  @override
  String get emergClear => 'அழி';

  @override
  String emergEditTitle(String name) {
    return 'அவசர அட்டை — $name';
  }

  @override
  String get emergClearAll => 'எல்லாம் அழி';

  @override
  String get emergEditIntro =>
      'நீங்கள் இங்கே எழுதுவது மட்டுமே அட்டையில் தெரியும். ஒரு பகுதியை மறைக்க அதைக் காலியாக விடுங்கள்.';

  @override
  String emergBloodGroupTooltip(String group) {
    return 'இரத்த வகை $group';
  }

  @override
  String get emergNotSet => 'குறிக்கவில்லை';

  @override
  String get emergBloodNotSet => 'இரத்த வகை குறிக்கவில்லை';

  @override
  String get emergBloodUnknown => 'தெரியாது';

  @override
  String get emergHealth => 'உடல்நலம்';

  @override
  String get emergAllergiesHint => 'எ.கா. Penicillin';

  @override
  String get emergConditionsHint => 'எ.கா. சர்க்கரை நோய் (Type 2)';

  @override
  String get emergImplantsHint => 'எ.கா. பேஸ்மேக்கர்';

  @override
  String get emergPhone => 'ஃபோன் எண்';

  @override
  String get emergRelation => 'உறவு';

  @override
  String get emergDoctorName => 'டாக்டரின் பெயர்';

  @override
  String get emergDoctorPhone => 'டாக்டரின் ஃபோன் எண்';

  @override
  String get emergSaving => 'சேமிக்கிறது…';

  @override
  String get appTitle => 'மருத்துவப் பதிவுகள்';

  @override
  String get cancel => 'ரத்து செய்';

  @override
  String get ok => 'சரி';

  @override
  String get save => 'சேமி';

  @override
  String get delete => 'நீக்கு';

  @override
  String get edit => 'திருத்து';

  @override
  String get close => 'மூடு';

  @override
  String get done => 'முடிந்தது';

  @override
  String get add => 'சேர்';

  @override
  String get remove => 'அகற்று';

  @override
  String get change => 'மாற்று';

  @override
  String get back => 'பின்செல்';

  @override
  String get next => 'அடுத்து';

  @override
  String get skip => 'தவிர்';

  @override
  String get yes => 'ஆம்';

  @override
  String get no => 'இல்லை';

  @override
  String get notNow => 'இப்போது வேண்டாம்';

  @override
  String get tryAgain => 'மீண்டும் முயற்சி செய்';

  @override
  String get tryAgainLower => 'மீண்டும் முயற்சி செய்';

  @override
  String get relToday => 'இன்று';

  @override
  String get relYesterday => 'நேற்று';

  @override
  String get relTomorrow => 'நாளை';

  @override
  String relDaysAgo(int days) {
    return '$days நாட்களுக்கு முன்';
  }

  @override
  String relInDays(int days) {
    return 'இன்னும் $days நாட்களில்';
  }

  @override
  String clockAm(String time) {
    return 'முற்பகல் $time';
  }

  @override
  String clockPm(String time) {
    return 'பிற்பகல் $time';
  }

  @override
  String get searchRecordsHint => 'மருத்துவப் பதிவுகளில் தேடுங்கள்…';

  @override
  String get searchLabel => 'தேடு';

  @override
  String get clearSearch => 'தேடலை அழி';

  @override
  String get medicalDisclaimer =>
      'இது மருத்துவ ஆலோசனை அல்ல — உங்கள் டாக்டரிடம் கேளுங்கள்.';

  @override
  String get notSpecified => 'குறிப்பிடப்படவில்லை';

  @override
  String removeFilter(String label) {
    return 'வடிகட்டியை அகற்று: $label';
  }

  @override
  String get errorLabel => 'பிழை';

  @override
  String get loadingRecords => 'உங்கள் பதிவுகள் ஏற்றப்படுகின்றன';

  @override
  String get startupErrorTitle => 'பதிவுகளைத் திறக்க முடியவில்லை';

  @override
  String get startupMigrationFailed =>
      'உங்கள் பதிவுகளைப் புதிய பூட்டப்பட்ட (encrypted) வடிவத்திற்கு மாற்ற முடியவில்லை. அவை இருந்தபடியே பாதுகாப்பாக உள்ளன. போனில் போதுமான இடம் இருக்கிறதா என்று பார்த்து, மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get startupKeyStoreUnavailable =>
      'போனின் பாதுகாப்பான சாவி சேமிப்பைப் படிக்க முடியவில்லை. போனைத் திறந்து (unlock) மீண்டும் முயற்சி செய்யுங்கள்; போனை மறுதொடக்கம் செய்வதும் உதவும்.';

  @override
  String get startupKeyMissing =>
      'உங்கள் பதிவுகளைப் பாதுகாக்கும் சாவி இந்த போனில் இப்போது இல்லை, அதனால் அவற்றைத் திறக்க முடியாது. அவை நீக்கப்படவில்லை. உங்களிடம் பேக்கப் இருந்தால், ஆப்பை மீண்டும் நிறுவிய பிறகு அதை மீட்டெடுக்கலாம்.';

  @override
  String get startupOpenFailed =>
      'உங்கள் பதிவுகளைத் திறக்க முடியவில்லை. அவை நீக்கப்படவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get navToday => 'இன்று';

  @override
  String get navRecords => 'பதிவுகள்';

  @override
  String get navVisits => 'வருகைகள்';

  @override
  String get navVisitsTooltip => 'டாக்டர் சந்திப்புகள்';

  @override
  String get navMedicines => 'மருந்துகள்';

  @override
  String get navMore => 'மேலும்';

  @override
  String get moreTitle => 'மேலும்';

  @override
  String get moreTrends => 'மாற்றங்கள் (Trends)';

  @override
  String get moreMedicineHistory => 'மருந்து வரலாறு';

  @override
  String get moreEmergencyCard => 'அவசர அட்டை';

  @override
  String get moreShareWithDoctor => 'டாக்டரிடம் பகிர்';

  @override
  String get sumIntro =>
      'MedRecords-இல் சேமித்த பதிவுகளிலிருந்து தயாரிக்கப்பட்டது. மதிப்புகள் அசல் ரிப்போர்ட்டுகளிலிருந்து நகலெடுக்கப்பட்டவை; விவரங்களுக்கு அசல்களைப் பாருங்கள்.';

  @override
  String get sumDisclaimer =>
      'இது மருத்துவ ஆலோசனை அல்ல. முடிவுகளைப் பற்றி உங்கள் டாக்டரிடம் பேசுங்கள்.';

  @override
  String get sumDateNotWritten => 'தேதி எழுதப்படவில்லை';

  @override
  String sumGeneratedOn(String date) {
    return 'தயாரித்த நாள்: $date';
  }

  @override
  String sumWrittenUndated(String value) {
    return '$value (தேதி இல்லாத ஆவணத்தில் எழுதியபடி)';
  }

  @override
  String sumWrittenOn(String value, String date) {
    return '$value ($date அன்று எழுதியபடி)';
  }

  @override
  String sumPrescribedOn(String date) {
    return '$date அன்று எழுதப்பட்டது';
  }

  @override
  String sumPrescribedOnBy(String date, String doctor) {
    return '$date அன்று $doctor எழுதியது';
  }

  @override
  String sumCountTestResults(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n பரிசோதனை முடிவுகள்',
      one: '1 பரிசோதனை முடிவு',
    );
    return '$_temp0';
  }

  @override
  String sumCountMedicines(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n மருந்துகள்',
      one: '1 மருந்து',
    );
    return '$_temp0';
  }

  @override
  String sumCountDiagnoses(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n நோயறிதல்கள்',
      one: '1 நோயறிதல்',
    );
    return '$_temp0';
  }

  @override
  String sumCountDocuments(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n ஆவணங்கள்',
      one: '1 ஆவணம்',
    );
    return '$_temp0';
  }

  @override
  String sumCountRecords(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n பதிவுகள்',
      one: '1 பதிவு',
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
    return 'PDF-இல் இருப்பவை: எழுதியபடி நோயாளி விவரங்கள், $tests, கடைசி $days நாட்களில் எழுதப்பட்ட $medicines, ஆவணங்களில் எழுதிய $diagnoses, மற்றும் $documents பட்டியல். அசல் கோப்புகள் இணைக்கப்படாது.';
  }

  @override
  String get sumItemPatient => 'எழுதியபடி நோயாளி விவரங்கள்';

  @override
  String sumItemMedicines(String medicines, int days) {
    return 'கடைசி $days நாட்களில் எழுதப்பட்ட $medicines';
  }

  @override
  String sumItemRecords(String records) {
    return '$records — பட்டியல்';
  }

  @override
  String sumUndatedLab(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n ரிப்போர்ட்டுகளில் முடிவுகள் உள்ளன, ஆனால் தேதி இல்லை; எனவே அவற்றின் மதிப்புகள் இந்த அட்டவணையில் இல்லை. “சேர்க்கப்பட்ட ஆவணங்கள்” பகுதியைப் பாருங்கள்.',
      one: '1 ரிப்போர்ட்டில் முடிவுகள் உள்ளன, ஆனால் தேதி இல்லை; எனவே அதன் மதிப்புகள் இந்த அட்டவணையில் இல்லை. “சேர்க்கப்பட்ட ஆவணங்கள்” பகுதியைப் பாருங்கள்.',
    );
    return '$_temp0';
  }

  @override
  String sumUndatedRx(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n மருந்துச் சீட்டுகளில் தேதி இல்லை; அவை இங்கே காட்டப்படவில்லை.',
      one: '1 மருந்துச் சீட்டில் தேதி இல்லை; அது இங்கே காட்டப்படவில்லை.',
    );
    return '$_temp0';
  }

  @override
  String sumMissedLine(String name, int missed, int total) {
    return '$name: $total டோஸ்களில் $missed தவறியது';
  }

  @override
  String get sumMissedHeading => 'மருந்து வாரியாகத் தவறிய டோஸ்கள்';

  @override
  String get sumDoseSourceNote =>
      'ஆப்பின் மருந்து நினைவூட்டல்களில் குறித்த டோஸ்களிலிருந்து கணக்கிடப்பட்டது. நேரத்திலிருந்து 2 மணி நேரத்திற்குள் குறிக்காத டோஸ் தவறியதாகக் கணக்கிடப்படும்.';

  @override
  String get sumFlagHigh => 'அதிகம்';

  @override
  String get sumFlagLow => 'குறைவு';

  @override
  String get sumUnassignedRecords => 'ஒதுக்கப்படாத பதிவுகள்';

  @override
  String get sumAllRecords => 'எல்லாப் பதிவுகளும்';

  @override
  String sumTitle(String name) {
    return 'உடல்நலச் சுருக்கம் — $name';
  }

  @override
  String get sumHealthSummary => 'உடல்நலச் சுருக்கம்';

  @override
  String get sumWhoFor => 'இந்தச் சுருக்கம் யாருக்கு?';

  @override
  String get sumPreviewFirst =>
      'எதையும் பகிர்வதற்கு முன் ஒரு முன்னோட்டம் காட்டப்படும்.';

  @override
  String get sumPdfFailed =>
      'PDF உருவாக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get sumLoadError => 'உங்கள் பதிவுகளைக் காட்ட முடியவில்லை.';

  @override
  String sumNoRecordsFor(String name) {
    return '$name — பதிவுகள் இல்லை';
  }

  @override
  String sumNoRecordsMessage(String name) {
    return 'சுருக்கம் உருவாக்க, ஒரு பதிவைச் சேருங்கள் அல்லது இருக்கும் பதிவுகளை $name அவர்களுக்கு ஒதுக்குங்கள்.';
  }

  @override
  String get sumScreenTitle => 'டாக்டரிடம் பகிர்';

  @override
  String get sumSharePdf => 'PDF-ஐப் பகிர்';

  @override
  String get sumPreparingPdf => 'PDF தயாராகிறது…';

  @override
  String get sumPdfWillInclude => 'PDF-இல் இருப்பவை:';

  @override
  String get sumOriginalsNotAttached => 'அசல் கோப்புகள் இணைக்கப்படாது.';

  @override
  String get sumNothingUploaded =>
      'எதுவும் பதிவேற்றப்படாது. “PDF-ஐப் பகிர்” உங்கள் ஃபோனின் பகிர்வு மெனுவைத் திறக்கும்; யாருக்கு அனுப்புவது என்பதை நீங்களே தேர்ந்தெடுப்பீர்கள்.';

  @override
  String get sumSharingUnavailable =>
      'இந்தச் சாதனத்தில் பகிர முடியாது. சுருக்கத்தில் என்ன இருக்கும் என்பதை இந்த முன்னோட்டம் காட்டுகிறது.';

  @override
  String get sumPatient => 'நோயாளி';

  @override
  String get sumName => 'பெயர்';

  @override
  String get sumRelation => 'உறவு';

  @override
  String get sumAge => 'வயது';

  @override
  String get sumGender => 'பாலினம்';

  @override
  String get sumNotWritten => 'ஆவணங்களில் எழுதப்படவில்லை';

  @override
  String get sumRecordsDated => 'பதிவுகளின் தேதிகள்';

  @override
  String get sumNoDated => 'தேதியுள்ள ஆவணங்கள் இல்லை';

  @override
  String get sumRecentTests => 'சமீபத்திய பரிசோதனை முடிவுகள்';

  @override
  String get sumNoTests =>
      'தேதியுள்ள ரிப்போர்ட்டுகளில் பரிசோதனை முடிவுகள் இல்லை.';

  @override
  String get sumFlagNote =>
      'குறி: மதிப்பும் அச்சிட்ட வரம்பும் எண்களாக இருந்தால் மட்டுமே அதிகம் / குறைவு காட்டப்படும். வரம்புகள் கடைசி ரிப்போர்ட்டிலிருந்து எடுக்கப்பட்டவை; லேப்புக்கு லேப் மாறலாம்.';

  @override
  String get sumMedicinesRecent => 'சமீபத்தில் எழுதப்பட்ட மருந்துகள்';

  @override
  String sumMedicinesNote(int days) {
    return 'கடைசி $days நாட்களின் மருந்துச் சீட்டுகளிலிருந்து. இவை இன்னும் எடுக்கப்படுகின்றனவா என்பதை இது காட்டாது.';
  }

  @override
  String sumNoMedicines(int days) {
    return 'கடைசி $days நாட்களின் மருந்துச் சீட்டுகளில் மருந்துகள் இல்லை.';
  }

  @override
  String get sumDiagnoses => 'ஆவணங்களில் எழுதிய நோயறிதல்கள்';

  @override
  String get sumNoDiagnoses =>
      'சேமித்த ஆவணங்களில் நோயறிதல் எதுவும் எழுதப்படவில்லை.';

  @override
  String get sumDocumentsIncluded => 'சேர்க்கப்பட்ட ஆவணங்கள்';

  @override
  String sumRange(String range) {
    return 'வரம்பு: $range';
  }

  @override
  String sumPrevious(String values) {
    return 'முந்தையவை: $values';
  }

  @override
  String get sumColTest => 'பரிசோதனை';

  @override
  String get sumColLatest => 'கடைசி மதிப்பு';

  @override
  String get sumColRange => 'வரம்பு';

  @override
  String get sumColFlag => 'குறி';

  @override
  String get sumColPrevious => 'முந்தைய மதிப்புகள்';

  @override
  String get sumColDate => 'தேதி';

  @override
  String get sumColType => 'வகை';

  @override
  String get sumColTitle => 'தலைப்பு';

  @override
  String get sumColHospital => 'மருத்துவமனை / லேப்';

  @override
  String sumFontNote(String placeholder) {
    return 'சில எழுத்துகளை (உதாரணமாக எமோஜி அல்லது சில மொழி எழுத்துகள்) இந்த PDF-இல் காட்ட முடியாது; அவை \"$placeholder\" ஆகத் தெரியும். அசல் ஆவணங்களை அல்லது ஆப்பைப் பாருங்கள்.';
  }

  @override
  String sumPage(int page, int pages) {
    return 'பக்கம் $page/$pages';
  }

  @override
  String onboardingWelcomeTitle(String appName) {
    return '$appName-க்கு வரவேற்கிறோம்';
  }

  @override
  String get onboardingWelcomeBody =>
      'உங்கள் குடும்பத்தின் எல்லா மருத்துவப் பதிவுகளையும் ஒரே இடத்தில் வையுங்கள்: ரிப்போர்ட்கள், மருந்துச் சீட்டுகள், பில்கள், ஸ்கேன்கள் — நபர் வாரியாகவும் தேதி வாரியாகவும்.';

  @override
  String get onboardingPrivateTitle => 'முழுக்க உங்களுக்கு மட்டும்';

  @override
  String get onboardingPrivateBodyCloud =>
      'உங்கள் பதிவுகள் இந்த போனில் மட்டுமே, பூட்டப்பட்டு (encrypted) சேமிக்கப்படும். கணக்கு (account) எதுவும் இல்லை. ஆவணங்கள் போனிலேயே படிக்கப்படும். ஒரு ஆவணத்திற்கு “கிளவுட் AI மூலம் படி” என்பதை நீங்கள் தேர்ந்தெடுத்தால் மட்டுமே அது படிப்பதற்காக வெளியே அனுப்பப்படும்.';

  @override
  String get onboardingPrivateBodyLocal =>
      'உங்கள் பதிவுகள் இந்த போனில் மட்டுமே, பூட்டப்பட்டு (encrypted) சேமிக்கப்படும். கணக்கு (account) எதுவும் இல்லை, எதுவும் அனுப்பப்படுவதில்லை. ஆவணங்கள் போனிலேயே படிக்கப்படும்.';

  @override
  String get onboardingAdviceTitle => 'இது மருத்துவ ஆலோசனை அல்ல';

  @override
  String onboardingAdviceBody(String appName) {
    return 'உங்கள் ஆவணங்களில் உள்ளதை $appName சேமித்து ஒழுங்குபடுத்துகிறது. இது நோயைக் கண்டறிவதோ மருத்துவ ஆலோசனை தருவதோ இல்லை. எப்போதும் உங்கள் டாக்டரிடம் கேளுங்கள்.';
  }

  @override
  String get onboardingSetupTitle => 'இது யாருக்காக?';

  @override
  String get onboardingSetupBody =>
      'தொடங்க உங்களைச் சேர்த்துக்கொள்ளுங்கள். குடும்ப உறுப்பினர்களைப் பிறகு சேர்க்கலாம்.';

  @override
  String get onboardingSetupDoneBody =>
      'குடும்ப உறுப்பினர்களை எப்போது வேண்டுமானாலும் சேர்க்கலாம்.';

  @override
  String get onboardingDefaultMeName => 'நான்';

  @override
  String get onboardingAddMeFailed =>
      'உங்களைச் சேர்க்க முடியவில்லை. இதைப் பிறகு செய்யலாம்.';

  @override
  String onboardingPageOf(int page, int count) {
    return 'பக்கம் $page / $count';
  }

  @override
  String onboardingStepOf(int step, int count) {
    return 'படி $step / $count';
  }

  @override
  String get onboardingGetStarted => 'தொடங்குவோம்';

  @override
  String onboardingAdded(String name) {
    return '$name சேர்க்கப்பட்டார்';
  }

  @override
  String get onboardingNameLabel => 'உங்கள் பெயர் (விருப்பத்திற்கு)';

  @override
  String get onboardingNameHint => 'எ.கா. பிரியா';

  @override
  String get onboardingAdding => 'சேர்க்கிறது…';

  @override
  String get onboardingAddMe => 'என்னைச் சேர்';

  @override
  String get onboardingLockOn => 'ஆப் பூட்டு இயக்கத்தில் உள்ளது';

  @override
  String get onboardingLockBody =>
      'விருப்பத்திற்கு: ஒவ்வொரு முறை ஆப்பைத் திறக்கும்போதும் உங்கள் கைரேகை, முகம் அல்லது போன் PIN கேட்கும்.';

  @override
  String get onboardingLockTurnOn => 'ஆப் பூட்டை இயக்கு';

  @override
  String get settingsTitle => 'அமைப்புகள்';

  @override
  String get settingsLanguageHeader => 'மொழி';

  @override
  String get languageRowTitle => 'Language / மொழி';

  @override
  String get settingsPrivacyHeader => 'தனியுரிமை';

  @override
  String get settingsRemindersHeader => 'நினைவூட்டல்கள்';

  @override
  String get settingsSecurityHeader => 'பாதுகாப்பு';

  @override
  String get settingsCloudHeader => 'AI மூலம் ஆவணங்களைப் படித்தல்';

  @override
  String get settingsAboutHeader => 'ஆப் பற்றி & தனியுரிமை';

  @override
  String get privacyCardTitle => 'உங்கள் பதிவுகள் இந்த போனிலேயே இருக்கும்.';

  @override
  String get privacyPointEncrypted =>
      'பதிவுகளும் ஆவணக் கோப்புகளும் இந்த ஆப்பின் தனிப்பட்ட இடத்தில் வைக்கப்பட்டு, இந்த போனில் பூட்டப்பட்டு (encrypted) இருக்கும். அவற்றின் சாவிகள் போனின் பாதுகாப்பான சாவி சேமிப்பில் இருக்கும்.';

  @override
  String get privacyPointNoBackups =>
      'இவை போன் பேக்கப்பிலோ கிளவுட் பேக்கப்பிலோ சேர்க்கப்படாது. கணக்கு (account) எதுவும் இல்லை.';

  @override
  String get privacyPointUploadCloud =>
      'ஒரு ஆவணத்திற்கு “கிளவுட் AI மூலம் படி” என்பதைத் தட்டி நீங்கள் ஒப்புக்கொண்டால் மட்டுமே எதுவும் அனுப்பப்படும். அப்போதும் அந்த ஆவணத்தின் எழுத்து மட்டும் (எழுத்தைப் படிக்க முடியாவிட்டால் அதன் புகைப்படம்) இந்த ஆப்பின் கிளவுட் AI சேவைக்கு அனுப்பப்படும். ஆப் அதைச் சேமிப்பதில்லை.';

  @override
  String get privacyPointUploadNone =>
      'எதுவும் அனுப்பப்படுவதில்லை: ஆவணங்களைப் படிப்பதும் ஒழுங்குபடுத்துவதும் இந்த போனில் மட்டுமே நடக்கும்.';

  @override
  String get privacyPointBackupPassword =>
      'நீங்கள் எடுக்கும் பேக்கப்கள் உங்கள் கடவுச்சொல்லால் பூட்டப்படும். கடவுச்சொல் தெரிந்த எவரும் அவற்றைத் திறக்கலாம்.';

  @override
  String get privacyPointRooted =>
      'Root செய்யப்பட்ட, jailbreak செய்யப்பட்ட அல்லது பாதுகாப்பு உடைக்கப்பட்ட போனில் பூட்டு (encryption) பதிவுகளைக் காக்க முடியாது.';

  @override
  String get privacyTechnical =>
      'தொழில்நுட்ப விவரம்: டேட்டாபேஸ் SQLCipher மூலமும், ஒவ்வொரு ஆவணக் கோப்பும் AES-256 மூலமும் பூட்டப்படுகின்றன; சாவிகள் Android Keystore / iOS Keychain மூலம் பாதுகாக்கப்படுகின்றன.';

  @override
  String get cloudAiHeader => 'கிளவுட் AI';

  @override
  String get cloudAiTitle => 'கிளவுட் AI மூலம் படி (விருப்பத்திற்கு)';

  @override
  String get cloudAiWhat =>
      'ஆப்பின் சொந்த படிப்பு சில விவரங்களை விட்டுவிட்டால் அல்லது புகைப்படம் தெளிவாக இல்லாவிட்டால், அந்த ஒரு ஆவணத்தைப் படித்து விவரங்களைப் பரிந்துரைக்க கிளவுட் AI-யிடம் கேட்கலாம். சேமிப்பதற்கு முன் எல்லாவற்றையும் நீங்களே சரிபார்த்து உறுதிசெய்வீர்கள்.';

  @override
  String get cloudAiWhen =>
      'ஒரு ஆவணத்தில் “கிளவுட் AI மூலம் படி” (அல்லது “கையெழுத்தை கிளவுட் AI மூலம் படி”) என்பதைத் தட்டினால் மட்டுமே இது பயன்படும். தானாக எதுவும் அனுப்பப்படாது.';

  @override
  String get cloudAiSent =>
      'அனுப்பப்படுவது: இந்த போனில் ஆவணத்திலிருந்து படித்த எழுத்து மட்டும்; அந்த எழுத்து பயன்படாவிட்டால் அல்லது ஆவணம் கையெழுத்து / ஸ்கேன் போலத் தெரிந்தால், அதன் புகைப்படம் அல்லது பக்கங்களின் படங்கள் (6 வரை). இது இந்த ஆப்பின் கிளவுட் AI சேவைக்குச் சென்று, ஆப் உரிமையாளர் தேர்ந்தெடுத்த AI நிறுவனத்திற்கு அனுப்பப்படும். ஆப் அதைச் சேமிப்பதில்லை.';

  @override
  String get cloudAiAskTitle => 'கையெழுத்தை அனுப்பும் முன் கேள்';

  @override
  String get cloudAiAskSubtitle =>
      'பக்கப் படங்கள் இந்த போனை விட்டுச் செல்லும் முன், என்ன அனுப்பப்படும், யாருக்கு என்று காட்டு (பரிந்துரைக்கப்படுகிறது).';
}

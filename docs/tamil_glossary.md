# Tamil glossary (தமிழ் சொற்பட்டியல்)

**Status: machine-drafted, then reviewed once for consistency (October 2026,
see `docs/tamil_review_notes.md`). A native Tamil speaker should still review
the strings in `l10n_parts/*_ta.arb` before release.**

`test/l10n/tamil_glossary_consistency_test.dart` checks the key terms below,
rejects the variants listed under "Do not use", and fails when the same
English text gets two different Tamil texts without a stated reason.

## Audience and tone

Tamil Nadu families: adult children (30–45) and their parents (60+). Use
simple, everyday written Tamil, the way a careful clinic notice or a bank SMS
is written. Avoid archaic or heavily Sanskritised words. Use an English
loanword only where Tamil speakers really say it in a health setting
(டாக்டர், ரிப்போர்ட், லேப், ஸ்கேன், டோஸ், பில், போன், ஆப், பேக்கப்).

## Style conventions

| Where | Convention | Example |
|---|---|---|
| Buttons, menu items, tab labels | Short verb stem (singular imperative), no politeness suffix | சேமி, நீக்கு, திருத்து, பகிர், நினைவூட்டல் அமை |
| Sentences, instructions, hints | Polite plural imperative "-ங்கள்" (never "-கவும்") | தட்டுங்கள், சேருங்கள், திறங்கள், மீண்டும் முயற்சி செய்யுங்கள் |
| Questions in dialogs | Verb + "-வா?" | இந்தப் பதிவை நீக்கவா? |
| Status labels | Past passive participle-nouns | எடுக்கப்பட்டது, தவிர்க்கப்பட்டது, தவறியது, சேமிக்கப்பட்டது |
| "Unable to …" errors | "… முடியவில்லை." then "மீண்டும் முயற்சி செய்யுங்கள்." | சேமிக்க முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள். |
| "Unable to load …" | "… காட்ட முடியவில்லை." | உங்கள் பதிவுகளைக் காட்ட முடியவில்லை. |
| On / Off descriptions of a switch | "இயக்கப்பட்டது: …" / "அணைக்கப்பட்டது: …" | |
| Case ending after a placeholder | Hyphen + full suffix | {name}-க்கு, {name}-ஐ, {total}-இல், {page}-இலும், {app}-இன் |
| People in sentences | "{name} அவர்களை / அவர்களுக்கு" where a suffix would join a Tamil name awkwardly | {name} அவர்களை நீக்கவா? |
| Times | "முற்பகல் 9:30" / "பிற்பகல் 4:30"; with "at" → "… மணிக்கு" | முற்பகல் 9:00 மணிக்கு எடுக்க வேண்டும் |
| Last N days | கடந்த N நாட்கள் (not கடைசி) | கடந்த 30 நாட்களில் |
| Counts | ICU plural with `=1{}` where Tamil needs a different noun form, always `other{}` | 1 முடிவு / 5 முடிவுகள் |
| Quoted button names | Quote the exact Tamil button text in “…” | “கிளவுட் AI மூலம் படி” என்பதைத் தட்டுங்கள் |
| Optional fields | "(விருப்பப்பட்டால்)" | உங்கள் பெயர் (விருப்பப்பட்டால்) |
| Examples | "எ.கா." in short hints, "உதாரணமாக" inside sentences | |

Not translated: anything read from documents (medicine and test names, values,
units, doctor and hospital names, extracted text), text the user typed, the
medicine-name list, prescription abbreviations ("BD", "1-0-1"), "SOS". The app
name "MedRecords" / "Medical Records" stays in English. Technical names stay in
English: SQLCipher, AES-256, Android Keystore, iOS Keychain, PIN, AI, PDF, OCR,
UHID / MR, root / jailbreak, ML Kit. Menu names of the phone's own Settings app
stay in English ("Settings → Safety & emergency …"), because that is what most
phones show; the phone's settings are "போனின் Settings". The app's own
settings screen is "அமைப்புகள்".

## Key terms

| English | Tamil (chosen) | Variants removed | Notes |
|---|---|---|---|
| Medical records | மருத்துவப் பதிவுகள் | | app title |
| Record | பதிவு, pl. பதிவுகள் | | tab "பதிவுகள்" |
| Document | ஆவணம் | | |
| Report | ரிப்போர்ட், pl. ரிப்போர்ட்டுகள் | ரிப்போர்ட்கள் | |
| Lab report | லேப் ரிப்போர்ட், pl. லேப் ரிப்போர்ட்டுகள் | (ஆய்வக அறிக்கை) | Records category "Lab reports" |
| Lab | லேப் | ஆய்வகம் | "லேபுக்கு லேப் மாறலாம்" |
| Prescription | மருந்துச் சீட்டு | | |
| Bill / Invoice | பில் | | |
| Scan / Imaging | ஸ்கேன் | | |
| Discharge summary | டிஸ்சார்ஜ் சுருக்கம் | | |
| Clinical summary (discharge) | மருத்துவச் சுருக்கம் | | admission date = மருத்துவமனையில் சேர்ந்த தேதி; discharge date = டிஸ்சார்ஜ் தேதி |
| Doctor | டாக்டர் | மருத்துவர் | |
| Hospital / clinic | மருத்துவமனை / கிளினிக் | | |
| Patient | நோயாளி | | |
| Visit Schedule (screen, More item) | வருகை அட்டவணை | டாக்டர் சந்திப்புகள் (as this screen's name) | planned doctor visits; see "Visit Schedule vs hospital visit" below |
| Scheduled visit (one item) | அமைத்த வருகை | சந்திப்பு (for an item of the Visit Schedule) | "Edit scheduled visit" = அமைத்த வருகையைத் திருத்து |
| Schedule a visit | வருகையை அமை | வருகையை ஏற்பாடு செய், வருகையைத் திட்டமிடு, சந்திப்பை அமை | "Visit scheduled" = வருகை அமைக்கப்பட்டது; "Schedule anyway" = இருந்தாலும் அமை |
| Hospital visit (records of one trip) | மருத்துவமனை வருகை; inside it: வருகை | | "Add to a visit…" = வருகையில் சேர்…; never அட்டவணை |
| Appointment | சந்திப்பு (general reminder category); in notifications and as a document type: டாக்டர் சந்திப்பு | | appointment slips are filed under Records' "Other records" (no Appointments category) |
| Health (tab and screen) | உடல்நலம் | மாற்றங்கள் (as the screen title) | the tab, its screen title and every link that opens it (Records menu) |
| Visit / next visit | வருகை / அடுத்த வருகை | அடுத்த டாக்டர் வருகை | "டாக்டர் வருகை" reads as "the doctor came" |
| Follow-up (visit) | மறு வருகை | | follow-up date = மறு வருகைத் தேதி |
| Doctor visit (document type) | டாக்டர் வருகை | | kept; see review notes |
| Upcoming / Past (list headers) | வரவிருப்பவை / முடிந்தவை | | "upcoming appointments" = வரவிருக்கும் சந்திப்புகள் |
| Reminder | நினைவூட்டல், pl. நினைவூட்டல்கள் | | |
| Set up reminders / Set reminders | நினைவூட்டல் அமை | நினைவூட்டல்கள் அமை | |
| Set (time) / Not set | அமை / அமைக்கவில்லை | நேரம் குறி, குறிக்கவில்லை | emergency details: குறிப்பிடவில்லை |
| Notification | அறிவிப்பு | | |
| Full-screen alerts | முழுத் திரை எச்சரிக்கைகள் | முழுத் திரை அலர்ட் | |
| Medicine | மருந்து, pl. மருந்துகள் | | |
| Dose | டோஸ் (no -கள் after a number: "3 டோஸ்") | டோஸ்கள் after numbers | |
| Dose amount / strength / dosage | மருந்து அளவு | | |
| Taken (button / status) | எடுத்தேன் / எடுக்கப்பட்டது | | |
| Skip / Skipped | தவிர் / தவிர்க்கப்பட்டது | | |
| Missed | தவறியது; missed doses = தவறிய டோஸ் | | plural verb: "3 டோஸ் தவறின" |
| Due at / Due now / Overdue since | {time} மணிக்கு எடுக்க வேண்டும் / இப்போது எடுக்க வேண்டும் / {time} முதல் தாமதம் | {time}-க்கு | |
| Once a day / N times a day | தினமும் ஒரு முறை / தினமும் N முறை | நாளுக்கு ஒரு முறை | |
| Once a week / Every other day | வாரம் ஒரு முறை / ஒரு நாள் விட்டு ஒரு நாள் | | |
| Only when needed (SOS) | தேவைப்படும்போது மட்டும் (SOS) | | |
| Before / after / with food | சாப்பாட்டுக்கு முன் / சாப்பாட்டுக்குப் பின் / சாப்பாட்டுடன் | | |
| On an empty stomach / at bedtime | வெறும் வயிற்றில் / தூங்கும் முன் | | |
| Morning / Afternoon / Evening / Night | காலை / மதியம் / மாலை / இரவு | | phrases: காலையில் / மதியம் / மாலையில் / இரவில் |
| Course finished | மருந்து முடிந்தது ("Course finished?" = மருந்து முடிந்ததா?) | மருந்து காலம் முடிந்தது | |
| Pause / Resume reminders | நினைவூட்டல்களை நிறுத்திவை / மீண்டும் தொடங்கு | | |
| Dose history | டோஸ் வரலாறு | | |
| Instructions | அறிவுரைகள் | குறிப்புகள் (for instructions) | "Notes" stays குறிப்புகள் |
| As prescribed (by Dr X on date) | (date அன்று) (Dr X) எழுதியபடி | எழுதப்பட்டது, எழுதியது | |
| Test (lab) / Test result | பரிசோதனை / பரிசோதனை முடிவு | | |
| Blood chemistry (Health test group) | இரத்த வேதியியல் | | tests shared by kidney and liver reports (albumin, total protein, globulin, A/G ratio) when the report names no panel |
| Repeat test | மீண்டும் பரிசோதனை | | |
| Result / Unit / Method / Specimen | முடிவு / அலகு / முறை / மாதிரி | | |
| Reference range / range on report | வரம்பு; ரிப்போர்ட்டில் உள்ள வரம்பு | சாதாரண அளவு, ரேஞ்ச், ரிப்போர்ட்டில் உள்ள அளவு | the app must not say what is "normal" |
| Within range / High / Low | வரம்புக்குள் உள்ளது / அதிகம் / குறைவு | | |
| Diagnosis | நோயறிதல், pl. நோயறிதல்கள் | நோய் கண்டறிதல் | |
| Sample (collection) date | மாதிரி எடுத்த தேதி | | |
| Changes over time (charts) | காலப்போக்கில் மாற்றங்கள் | மாற்றங்கள் (Trends) as a screen name | the screen is "Health" (உடல்நலம்) |
| Family member | குடும்ப உறுப்பினர் | | |
| Me / Mother / Father | நான் / அம்மா / அப்பா | | stored as typed; "Me" and "நான்" both mark the user |
| Grandmother / Grandfather | பாட்டி / தாத்தா | | |
| Spouse / Son / Daughter / Brother / Sister | கணவன் / மனைவி, மகன், மகள், சகோதரன், சகோதரி | | |
| Unassigned | ஒதுக்கப்படாதவை (chip); யாருக்கும் ஒதுக்கப்படவில்லை (status) | | |
| Everyone / All (people) | அனைவரும் | | record types: எல்லாம் |
| Viewing: {name} (person switcher) | பார்ப்பது: {name} | | |
| For: {name} (whose new record) | யாருக்கு: {name} | | "Who is this for?" = இது யாருக்கு? |
| Assign (records to a person) | ஒதுக்கு | | "not assigned" = ஒதுக்கப்படவில்லை |
| Emergency card | அவசர அட்டை | | |
| Emergency contact / information | அவசரத் தொடர்பு / அவசரத் தகவல் | | |
| Blood group / Allergy | இரத்த வகை / ஒவ்வாமை (அலர்ஜி) | | |
| Conditions / Implants | உடல்நலப் பிரச்சினைகள் / உடலில் பொருத்திய கருவிகள் | | |
| Health summary | உடல்நலச் சுருக்கம் | | doctor-summary PDF title |
| Share with doctor | டாக்டரிடம் பகிர் | | |
| Settings (this app) | அமைப்புகள் | | phone's settings: போனின் Settings |
| Backup / Restore | பேக்கப் / மீட்டெடு | | "Backup & restore" = பேக்கப் & மீட்டெடுப்பு |
| Restore replaces all records | … எல்லாப் பதிவுகளுக்கும் பதிலாகப் பேக்கப்பில் உள்ளவை வைக்கப்படும் | எல்லாப் பதிவுகளும் மாற்றப்படும் | "மாற்று" alone reads as "change" |
| Password | கடவுச்சொல் | | |
| App lock / Screen lock / Unlock | ஆப் பூட்டு / திரைப் பூட்டு / திற | | lock screen (where notifications show) = பூட்டுத் திரை |
| Fingerprint / face / pattern | கைரேகை / முகம் / பேட்டர்ன் | pattern | |
| Encrypted | பூட்டப்பட்ட (encrypted) | | |
| Database | டேட்டாபேஸ் | தரவுத்தளம் | |
| Phone / device | போன் | ஃபோன், சாதனம் | |
| Photo / image / picture | புகைப்படம் / படம் | போட்டோ | |
| File | கோப்பு | | |
| Upload / send | (வெளியே) அனுப்பு | பதிவேற்று | "Nothing is uploaded" = எதுவும் வெளியே அனுப்பப்படாது |
| Enter / type (a value) | எழுது | உள்ளிடு, தட்டச்சு செய் | "may have been typed in" = டைப் செய்து சேர்க்கப்பட்டிருக்கலாம் (not "கையால் எழுதி", which means handwritten) |
| Button | பட்டன் | பொத்தான் | |
| Tap | தட்டு / தட்டுங்கள் | தட்டவும் | |
| Choose / select | தேர்ந்தெடு | தேர்வு செய் | |
| Optional | (விருப்பப்பட்டால்) | (விருப்பம்), (விருப்பத்திற்கு) | adjective in privacy text: விருப்பமான |
| Not medical advice | இது மருத்துவ ஆலோசனை அல்ல | மருத்துவ ஆலோசனை அல்ல (title) | |
| Check with your doctor | உங்கள் டாக்டரிடம் கேளுங்கள் / கேட்டு உறுதிசெய்யுங்கள் | | |
| Check (verify) / Check this (chip) / Confirm | சரிபார் / சரிபாருங்கள் / உறுதிசெய் | | |
| Compare with the original | அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள் | அசல் ஆவணத்துடன் இதைச் சரிபாருங்கள் | |
| Suggested (date) | பரிந்துரைக்கப்பட்ட (தேதி) | பரிந்துரைத் தேதி | |
| Cloud AI / Read with cloud AI | கிளவுட் AI / கிளவுட் AI மூலம் படி | | cloud reading (privacy text) = கிளவுட் வாசிப்பு |
| Built-in rules / reading | ஆப்பின் சொந்த முறை | | |
| Handwriting | கையெழுத்து | | |
| Save / Delete / Edit / Cancel | சேமி / நீக்கு / திருத்து / ரத்து செய் | | |
| Remove (a time, filter, end date) | அகற்று | | removing a person or reminder: நீக்கு |
| Share / Copy / Clear / Clear all | பகிர் / நகலெடு / அழி / எல்லாம் அழி | எல்லாவற்றையும் அழி (too wide at 1.6x) | |
| Undo | செயல்தவிர் | | Android's own Tamil word; see review notes |
| Discard / Keep editing | விட்டுவிடு / தொடர்ந்து திருத்து | | |
| Try again (button / sentence) | மீண்டும் முயற்சி செய் / மீண்டும் முயற்சி செய்யுங்கள் | மீண்டும் முயற்சிக்கவும் | |
| Today / Tomorrow / Yesterday | இன்று / நாளை / நேற்று | | |
| In N days / N days ago / in N months | இன்னும் N நாட்களில் / N நாட்களுக்கு முன் / N மாதம் கழித்து | N மாதங்களில் | |
| Week of {date} | {date} தொடங்கும் வாரம் | {date} முதல் ஒரு வாரம், {date} வாரம் | |
| Weekday / month names | from intl (`ta` locale) | | e.g. "வெள்ளி, 2 அக்டோபர் 2026" |
| Privacy policy | தனியுரிமைக் கொள்கை | | docs/privacy_policy.md stays English |
| Open-source licences | ஓப்பன்-சோர்ஸ் உரிமங்கள் | | |

## Visit Schedule vs hospital visit

Both use வருகை ("visit"), so the second word always says which one is meant:

- **Visit Schedule** (வருகை அட்டவணை) lists doctor visits the user plans,
  each an அமைத்த வருகை ("the visit you set"), made with வருகையை அமை.
  Today's heading is அடுத்த வருகை / இன்றைய வருகை.
- **Hospital visit** (மருத்துவமனை வருகை) groups the records of one past trip
  to a hospital, in Records: "இந்த வருகையில் உள்ள பதிவுகள்", "வருகையில் சேர்…".
  It never uses அட்டவணை or அமைத்த.
- Records has no "Appointments" category: appointment slips and letters
  (சந்திப்புச் சீட்டு) are in "Other records" (மற்ற பதிவுகள்); scheduled visits
  are not records and are not listed in Records or the Timeline.
- Records category "Lab reports" = லேப் ரிப்போர்ட்டுகள் (plural of the
  document type லேப் ரிப்போர்ட்); the Health tab's "Test results" is unchanged.

## Sentences built from parts

Medicine schedules use Tamil word order: the time of day comes before the
amount ("காலையில் 1 மாத்திரை, இரவில் 1"), and "for N days" is
"N நாட்களுக்கு". A stored default title that only repeats the English type
name ("Lab Report") is shown as the Tamil type name; typed or extracted titles
are shown as written.

Notification wording: "நாளை முற்பகல் 10:30 மணிக்கு டாக்டர் சந்திப்பு உள்ளது."
Hidden-name notifications: "மருந்து எடுக்கும் நேரம். எந்த மருந்து என்று பார்க்க
ஆப்பைத் திறங்கள்."

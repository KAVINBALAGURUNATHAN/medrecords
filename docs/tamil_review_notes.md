# Tamil review notes (October 2026)

One consistency and naturalness pass over all Tamil UI text
(`l10n_parts/*_ta.arb`). The Tamil was first drafted by several agents working
on different areas, so the same English term often had two or three Tamil
versions. This pass was done by an AI reviewer, not a native speaker; the last
section lists what a native speaker should still check.

The chosen terms and style rules are in `docs/tamil_glossary.md`.
`test/l10n/tamil_glossary_consistency_test.dart` keeps them from drifting.

## Conventions chosen

- **Buttons, menu items, tabs:** short verb stem (சேமி, நீக்கு, பகிர், நினைவூட்டல் அமை).
- **Sentences and instructions:** polite "-ங்கள்" form everywhere (தட்டுங்கள்,
  சேருங்கள், திறங்கள், மீண்டும் முயற்சி செய்யுங்கள்). The impersonal "-கவும்" form
  (முயற்சிக்கவும், தட்டவும், திறக்கவும், சேர்க்கவும், தேர்ந்தெடுக்கவும்) was used in
  about 30 strings and is now gone.
- **Status words:** எடுக்கப்பட்டது / தவிர்க்கப்பட்டது / தவறியது, used the same way in
  the Today screen, dose history, trends and the summary PDF.
- **Placeholders with case endings:** hyphen + full suffix ({page}-இலும், not {page}-லும்).

## Strings changed per area

| Area (file) | Strings changed |
|---|---|
| appointments, people, emergency card (`appointments_ta.arb`) | 35 |
| documents, timeline, search, share (`documents_ta.arb`) | 22 |
| home (`home_ta.arb`) | 1 |
| medicines and reminders (`medicines_ta.arb`) | 24 |
| summary PDF, privacy policy, backup, security (`misc_ta.arb`) | 59 |
| onboarding (`onboarding_ta.arb`) | 5 |
| review and cloud consent (`review_ta.arb`) | 10 |
| settings (`settings_ta.arb`) | 4 |
| today (`today_ta.arb`) | 8 |
| trends (`trends_ta.arb`) | 5 |
| **Total** | **173 of 1,292** |

Many of these are the mechanical fixes below (போன், the polite form); the
rest are listed under notable changes.

## Term variants found and the choice made

| English | Variants found | Chosen |
|---|---|---|
| phone | போன் (89), ஃபோன் (42) | போன் |
| device | சாதனம், போன் | போன் |
| try again (sentence) | மீண்டும் முயற்சி செய்யுங்கள், மீண்டும் முயற்சிக்கவும் | மீண்டும் முயற்சி செய்யுங்கள் |
| schedule appointment | சந்திப்பை ஏற்பாடு செய், சந்திப்பைத் திட்டமிடு, டாக்டர் சந்திப்பை அமை | சந்திப்பை அமை |
| reference range / range on report | சாதாரண அளவு, ரேஞ்ச், ரிப்போர்ட்டில் உள்ள அளவு, வரம்பு | வரம்பு / ரிப்போர்ட்டில் உள்ள வரம்பு |
| diagnosis | நோய் கண்டறிதல், நோயறிதல் | நோயறிதல் |
| once a day / N times a day | நாளுக்கு ஒரு முறை, தினமும் ஒரு முறை | தினமும் … முறை |
| last N days | கடந்த N நாட்கள், கடைசி N நாட்கள் | கடந்த N நாட்கள் |
| as prescribed on … | எழுதியபடி, எழுதப்பட்டது, எழுதியது | எழுதியபடி |
| not set | அமைக்கப்படவில்லை, குறிக்கவில்லை, குறிக்கப்படவில்லை | அமைக்கவில்லை (emergency fields: குறிப்பிடவில்லை) |
| set time | நேரம் அமை, நேரம் குறி | நேரம் அமை |
| enter (a value) | உள்ளிடு, எழுது, தட்டச்சு செய் | எழுது |
| upload | பதிவேற்று, அனுப்பு | (வெளியே) அனுப்பு |
| optional | (விருப்பம்), (விருப்பத்திற்கு), (விருப்பப்பட்டால்) | (விருப்பப்பட்டால்) |
| photo | புகைப்படம், போட்டோ | புகைப்படம் |
| button | பட்டன், பொத்தான் | பட்டன் |
| database | டேட்டாபேஸ், தரவுத்தளம் | டேட்டாபேஸ் |
| app's private storage | தனிப்பட்ட இடம், தனிப்பட்ட சேமிப்பு, தனிப்பட்ட சேமிப்பகம் | தனிப்பட்ட சேமிப்பு |
| full-screen alerts | முழுத் திரை எச்சரிக்கைகள், முழுத் திரை அலர்ட் | முழுத் திரை எச்சரிக்கைகள் |
| for {name} | {name}-க்கு, நபர்: {name}, {name} — … | {name}-க்கு |
| unable to load | காட்ட முடியவில்லை, திறக்க முடியவில்லை | காட்ட முடியவில்லை |
| add record | பதிவைச் சேர், பதிவு சேர் | பதிவைச் சேர் |
| clear all | எல்லாம் அழி, எல்லாவற்றையும் அழி | எல்லாம் அழி (the longer form overflowed the emergency-card app bar at 1.6x) |
| week of {date} | {date} வாரம், {date} முதல் ஒரு வாரம் | {date} தொடங்கும் வாரம் |
| next (doctor) visit | அடுத்த வருகை, அடுத்த டாக்டர் வருகை | அடுத்த வருகை |
| not medical advice (title) | இது மருத்துவ ஆலோசனை அல்ல, மருத்துவ ஆலோசனை அல்ல | இது மருத்துவ ஆலோசனை அல்ல |
| who is this for? | இது யாருக்கு?, இது யாருக்காக? | இது யாருக்கு? |

Kept as they were (already consistent): record பதிவு, report ரிப்போர்ட், lab
report லேப் ரிப்போர்ட், prescription மருந்துச் சீட்டு, reminder நினைவூட்டல், dose
டோஸ், taken/skipped/missed, follow-up மறு வருகை, family member குடும்ப உறுப்பினர்,
emergency card அவசர அட்டை, settings அமைப்புகள், backup பேக்கப், restore மீட்டெடு,
delete நீக்கு, edit திருத்து, save சேமி, cancel ரத்து செய், share பகிர்,
upcoming/past வரவிருப்பவை/முடிந்தவை, morning/afternoon/evening/night
காலை/மதியம்/மாலை/இரவு, and the five tab labels.

## Top notable fixes (before → after, why)

1. **Restore warning** (`bkRestoreIntro`, `bkReplaceWarning`, `bkReplaceTitle`):
   "எல்லாப் பதிவுகளும் மாற்றப்படும்" / "எல்லாப் பதிவுகளையும் மாற்றவா?" →
   "… எல்லாப் பதிவுகளுக்கும் பதிலாகப் பேக்கப்பில் உள்ளவை வைக்கப்படும்" /
   "எல்லாப் பதிவுகளுக்கும் பதிலாகப் பேக்கப்பை வைக்கவா?". "மாற்று" alone reads as
   "change/modify", which hides that current records are thrown away.
2. **Reference range** (`trendsShadedRange`, `trendsLatestRange`, `trendsFootnote`,
   `rvReasonOddRange`, `lab*Range*`, `labSem*`): "சாதாரண அளவு" ("normal level") →
   "வரம்பு" / "ரிப்போர்ட்டில் உள்ள வரம்பு". The English deliberately says "range on
   report"; "normal" is a medical judgement the app should not make. Also
   removes the third variant "ரேஞ்ச்".
3. **Privacy policy, cloud reading** (`ppReadingCloud`): the Tamil quoted the
   English button "Read with cloud AI", which Tamil users never see → the Tamil
   button text “கிளவுட் AI மூலம் படி”. Also "does not log its content" now says
   "பதிவு (log) செய்வதுமில்லை" so "பதிவு" (also our word for "record") is not misread.
4. **Settings, cloud AI** (`cloudAiWhen`): quoted the handwriting button as
   “கையெழுத்தை கிளவுட் AI மூலம் படி”, but the real button is “கிளவுட் AI மூலம்
   கையெழுத்தைப் படி” → now quotes the real button.
5. **Permission reason** (`permNetworkReason`): "ஆப் தானாக இதைப் பயன்படுத்துவதில்லை"
   ("the app does not use it automatically") → "ஆப் இதைப் பயன்படுத்துவதில்லை"
   ("the app itself does not use it"). The old text implied the app uses it
   manually.
6. **"Also written on page N with a different dose"** (`rvAlsoOnPageDifferentDose`):
   "பக்கம் {page}-ல் வேறு டோஸுடன் எழுதப்பட்டுள்ளது" dropped "also", so it read as if
   the value were only on that page → "பக்கம் {page}-இலும் …".
7. **Schedule appointment**: three different button texts for one action
   (ஏற்பாடு செய் / திட்டமிடு / டாக்டர் சந்திப்பை அமை) and a hint that quoted one of
   them → one text, "சந்திப்பை அமை", quoted correctly in `apptEmptyMessage`.
8. **Once a day**: the medicines tab said "நாளுக்கு 2 முறை" while the prescription
   card said "தினமும் 2 முறை" for the same plan → "தினமும் … முறை" everywhere.
9. **Next doctor visit** (`rvNextVisitLabel`, `rvNextVisitHelp`, `rvVisitTimeHelp`,
   `medTillNextVisit`, `todayAddAppointmentText`): "டாக்டர் வருகை" reads as "the
   doctor's arrival" → "அடுத்த வருகை" / "அடுத்த டாக்டர் சந்திப்பு".
10. **Suggested follow-up date basis** (`docSuggestionBasis`): "{date} முதல் {interval}
    கணக்கிட்டு" ended the sentence on a dangling participle ("having calculated")
    → "{date}-இலிருந்து {interval} கணக்கிடப்பட்டது". `apptSuggestionNote` now says
    "உங்கள் டாக்டரிடம் கேட்டு உறுதிசெய்யுங்கள்" ("confirm with your doctor") instead of
    "உங்கள் டாக்டரிடம் சரிபாருங்கள்" ("verify at your doctor").
11. **"In 3 months" chips** (`medInMonths`): "3 மாதங்களில்" can mean "within 3 months"
    → "3 மாதம் கழித்து" ("after 3 months"), which is what the reminder does.
12. **Course finished** (`medCourseFinished*`): "மருந்து காலம் முடிந்ததா?" (a calque
    of "course period") → "மருந்து முடிந்ததா?", how people say it.
13. **Upload wording** (`emergShareIntro`, `bkBackupIntro`, `sumNothingUploaded`,
    `permInternetReason`): "பதிவேற்று" is formal and unfamiliar to many older users
    → "(வெளியே) அனுப்பு", matching the onboarding and consent screens.
14. **Dose screen-reader labels** (`todayMarkTaken`, `todayMarkSkipped`,
    `todayUndoDose`): "{time} {name} எடுத்ததாகக் குறி" ran time and name together →
    "{time} மணிக்கான {name}: எடுத்ததாகக் குறி". `medTakenAt` / `medDueAt` now use
    "{time} மணிக்கு", matching the notifications and appointments.
15. **Trends chart label** (`trendsChartSemantics`): had only an `other{}` form,
    so one result was read as "1 முடிவுகள்" → added `=1{… 1 முடிவு …}`.

Smaller fixes: "As prescribed on {date}" was "எழுதப்பட்டது" in the PDF and
emergency card but "எழுதியபடி" elsewhere; "last {days} days" used both கடந்த and
கடைசி; "{date} பேக்கப்பில்" became "{date} அன்று எடுத்த பேக்கப்பில்"; "Week of" used
two forms; "Who is this for?" had two forms; `rvNotInDocumentText` "தட்டச்சு
செய்யப்பட்டிருக்கலாம்" → "டைப் செய்து சேர்க்கப்பட்டிருக்கலாம்"; the trends menu item
lost its stray "(Trends)"; "பதிவேற்றாது", "உள்ளிடுங்கள்", "தரவுத்தளம்", "சாதனத்தில்"
replaced by everyday words; the polite form applied to every sentence.

Meaning checks done with no change needed: "not medical advice" (onboarding,
privacy policy, summary, reminders), cloud-reading consent (what is sent, to
whom, not stored, only this document, Cancel hint), record deletion
("இதைத் திரும்பப் பெற முடியாது" — cannot be undone; original file elsewhere not
affected), date warnings, backup password warning, rooted-phone warning.

## Still needs a native speaker

I am not a native speaker, and these are judgement calls:

1. **செயல்தவிர் (Undo).** It is the word Android and Microsoft use in Tamil, but
   older users may not know it. "திரும்பப் பெறு" or "மாற்றத்தை நீக்கு" may be
   clearer. Used in the Today screen snackbar and reminders sheet.
2. **டாக்டர் வருகை (document type "Doctor Visit").** Kept, but it can read as "the
   doctor came". Alternatives: "டாக்டர் ஆலோசனை" (clashes with "medical advice" =
   மருத்துவ ஆலோசனை), "OP சீட்டு", "டாக்டரைப் பார்த்த குறிப்பு".
3. **முறை vs வேளை.** "தினமும் 3 முறை" is clear; many families say "மூன்று வேளை" for
   medicines. Worth checking which reads more naturally to parents.
4. **வரம்பு for reference range.** Chosen to avoid saying "normal". Some readers
   may expect "நார்மல் அளவு" because that is what labs and doctors say.
5. **நோயறிதல் (Diagnosis).** A correct modern word, but some older readers may
   find "கண்டறிந்த நோய்" or "நோய் விவரம்" easier.
6. **போன் vs ஃபோன்.** Both spellings are common. போன் was chosen because most
   strings already used it.
7. **Plural agreement with doses.** Counts use "3 டோஸ் தவறின" (plural verb) in
   sentences but "3 தவறியது" style in short counters
   (`medCountMissed`, `medDoseChartSummary`). Check that the short counters read
   naturally.
8. **"{name} அவர்களை / அவர்களுக்கு"** is used for people in a few dialogs
   (remove person, call, emergency card, summary). It is respectful, but may feel
   formal when the name is "அம்மா" or a child's name.
9. **கணவன் / மனைவி** for "Spouse" — check whether "கணவர் / மனைவி" (respectful
   form) is preferred.
10. **"எல்லாம் அழி" (Clear all).** Chosen for width; "எல்லாவற்றையும் அழி" is the
    grammatically fuller form.
11. **Privacy and permission texts** (`pp*`, `perm*`): long sentences translated
    closely for accuracy. A native speaker should check they read smoothly, and a
    lawyer may want the English policy to remain the binding version.
12. **Transliterations:** பேட்டர்ன், டைப், லைப்ரரி, டேட்டாபேஸ், கிளவுட், சர்வர் —
    check spelling preferences.

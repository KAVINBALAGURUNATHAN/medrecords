# MedRecords design system

Calm white and blue, built for two readers at once: adult children (30–45)
managing a family's records, and parents aged 60+ reading their own doses.
English and Tamil. Polish comes from restraint: one font, one blue, soft
surfaces, quick motion, and nothing that moves without a reason.

All tokens live in `lib/core/theme/` and are imported through
`core/theme/app_theme.dart` (which re-exports icons, motion and surfaces).
Screens never hard-code colours, radii, durations or `Icons.*`.

## Hard rules (tested)

| Rule | Where it is checked |
|---|---|
| Body text ≥ 16sp, line height ~1.45; nothing below 12sp | `test/core/theme/readability_test.dart` |
| Values dominate labels (field value 18sp w600 navy vs label 14sp) | readability test |
| Text contrast ≥ 4.5:1 on card, background and tints | readability test (WCAG) |
| Touch targets ≥ 48dp; main buttons 56dp | readability test, Today tests |
| 1.6x text at 360dp, English and Tamil, no overflow | `test/l10n/design_layout_tamil_test.dart` and screen tests |
| Colour is never the only signal (words + icon shape) | Today / Missed doses tests |
| Motion ≤ 300ms; reduced motion = fades only | `test/core/widgets/motion_test.dart` |

## Typography

**Plus Jakarta Sans** (SIL OFL 1.1, static Regular / Medium / SemiBold /
Bold in `assets/fonts`, licence registered with `LicenseRegistry`). Open
shapes, tall x-height, clear digits. Tamil falls back to bundled **Noto Sans
Tamil**. All theme text styles use **tabular figures** so times and counts
line up (`appNumberFeatures`).

| Style | Size / line height | Weight | Use |
|---|---|---|---|
| headlineSmall | 26 / 1.23, tracking −0.2 | 700 | Person name on emergency card |
| titleLarge | 22 / 1.27 | 700 | Dose time, big dates |
| App bar title | 21 / 1.27 | 700 | Screen titles |
| sectionTitle | 20 / 1.25 | 700 | "Medicines today", "This week" |
| titleMedium | 18 / 1.3 | 600 | Card titles, list rows |
| fieldValue | 18 / 1.35 | 600 navy | The value on detail screens |
| bodyLarge | 17 / 1.45 | 400 | Prominent body text |
| bodyMedium | 16 / 1.45 | 400 | Default body |
| bodySmall / fieldLabel | 14 | 400 / 500 | Secondary text, labels |
| labelLarge | 16 / 1.3 | 600 | Buttons |

Letter spacing is 0 everywhere except headlines ≥ 24sp (−0.2 to −0.4).
No italics.

## Colour

| Token | Hex | Use |
|---|---|---|
| `background` | #F5F7FB | Screen background (faint cool tint) |
| `card` | #FFFFFF | Cards, sheets, bottom bar |
| `primary` | #1565C0 | The one blue: buttons, links, selection |
| `navy` | #12304A | Headings and values |
| `text` / `textSecondary` | #263746 / #52657A | Body / labels (≥ 5:1) |
| `lightBlue` | #EAF2FC | Soft tint: tonal buttons, icon wells, selected pill |
| `hairline` | #EBEFF3 | Row separators (~6% navy) |
| `border` | #DDE5EE | Input outlines only |
| `success` / `successSoft` | #1E7A4C / #E6F4EC | Taken, all good |
| `coral` / `coralSoft` | #BF4136 / #FCEDEA | Missed, errors, allergies |
| `amber` / `amberSoft` | #855600 / #FFF4DB | "Check this" |
| `errorStrong` | #C23B3B | White text on red (Delete, Emergency header) |

## Surfaces, radius, spacing

- **Cards**: white on the tinted background, no grey outline, two very soft
  navy shadows (`AppShadows.card`: 0 1 2 @ 4% + 0 8 24 @ 6%). Implemented as
  the Card theme shape (`SoftShadowBorder`), so every `Card` gets it.
- **Radius** (`AppRadius`): cards 20, sheets & dialogs 28, inputs/small
  boxes 14, buttons and chips are pills.
- **Icon wells** (`IconWell`): 40dp soft-tinted rounded square behind a
  card's leading icon (records, Visit Schedule, More list). The icon in a
  well is drawn at weight 500 (`IconWell.weight`).
- **Spacing**: 8-pt scale (`AppSpacing` 4/8/12/16/24/32); screen gutters 20;
  sections 28 apart.
- **Form fields**: the label sits on its own line above the white box
  (`LabelAbove`: primary, 14sp w600, 6dp gap), never as a floating label
  cut into the border; no `labelText` on inputs. A status chip goes 6dp
  under its own box, with 8dp extra below it, so it never reads as part of
  the next field.
- **Grouped lists** (More): one card, rows split by hairlines indented past
  the icon well.

## Buttons

| Kind | Widget | Look |
|---|---|---|
| Primary | `FilledButton` / `PrimaryButton` | Blue pill, 56dp, white text |
| Secondary | `OutlinedButton` / `SecondaryButton` | Tonal pill: soft blue fill, blue text, no outline |
| Tertiary | `TextButton` | Blue text, 48dp target |
| Destructive | `PrimaryButton(destructive: true)` | `errorStrong` pill |

`PrimaryButton` / `SecondaryButton` and tappable cards are wrapped in
`PressScale`.

## Icons

**Material Symbols Rounded** (variable font: wght, FILL axes), regular
weight (400), outlined, via the one
`AppIcons` class (`lib/core/theme/app_icons.dart`). Never use `Icons.*` or
`Symbols.*` directly. Selected / finished states draw the same icon filled
(`Icon(AppIcons.today, fill: 1)`): selected tab, Taken / Missed / Skipped
status, finished days in the week strip.

## Bottom navigation

Tabs: Today, Records, Reminders, Health, More. The Health screen (also titled
"Health"; opened from the Records menu too) has two sub-tabs: Test results
and Medicines taken. The Visit Schedule is a
pushed screen, opened from "View all" next to Today's "Next visit" heading
and from More.

## Records: views, hospital view and filters

- The Records tab has two views, "By category" (default) and "Timeline",
  switched with one two-segment control (no third segment: Tamil at 1.6x
  would not fit). Search opens from both.
- By category, for one person: the five category tiles, then one more tile
  "All records by hospital" (every category at once). A tile's count line
  ("3 records") is navy semibold after a small blue dot; "No records" stays
  `textSecondary` and the empty tile's icon well is greyed (`hairline` well,
  `textSecondary` icon) but still opens its empty state.
- Lists under the "Add record" button end `AppSpacing.fabClearance` plus
  the bottom safe area above the screen bottom, so the last card scrolls
  fully clear of it.
- The "Viewing: <person> ▾" pill sits on its own row under the title,
  aligned to the end (right), on Today, Records, Reminders and Health; one
  line, cut with "…" (full name in its tooltip and screen-reader label).
  Not in the app-bar actions: Records already has two icons there and Tamil
  at 1.6x on 360dp would not fit. Category or All →
  Hospital → Date → Records; a hospital with one date skips the dates list
  and a single record opens straight away. In the all-categories view the
  cards also name their category. "Hospital not known" is its own bucket,
  last, with an amber help icon; differently named hospitals are never
  merged here (merging is only in Hospitals & clinics settings).
- Timeline and Search use the same order: event date (the date the record is filed under),
  newest first, month headings, and a "Date not known" section last.
  Several records on the same date are all listed with their details.
- Filters: one bottom sheet (Type, Category, Hospital or clinic, Date) with
  "Viewing: <person>" read-only at the top; the person is changed only with
  the app-wide pill, and Reset / Clear all keep it. Hospital choices are
  only that person's hospitals, plus "Hospital not known"; Date includes
  "Date not known". All choices are AND-ed (in SQL for the drill-down
  screens). The filter button shows a dot while filters are on, and the
  chosen filters show as removable chips with the record count and
  "Clear all".
- The drill-down screens (category, hospital, date) have the same filter
  button; the section the screen already fixes (its category / hospital)
  is hidden in the sheet and not shown as a chip.
- Timeline and the drill-down screens share one filter, kept for the app
  session (not saved): it survives switching views and changing person.
  When nothing matches, "No matching records" offers "Clear filters".
  Search starts from it but changes only its own copy.
- "Checked by you" shows only on records with details the user checked; a
  file saved without details does not get it.

## Visit Schedule vs hospital visits

Two different things, worded so they are never confused:

| | Visit Schedule | Hospital visit |
|---|---|---|
| What | A doctor visit the user plans (date, time, doctor, hospital, reminder); the `appointments` table | The records from one trip to one hospital, grouped in Records (`hospital_visits`) |
| Words (EN) | "Visit Schedule" (screen, More item), "Scheduled visit" (one item), "Schedule a visit" (create), "Next visit" (Today) | "Hospital visit", "Records in this visit", "Add to a visit…", "New visit" |
| Words (TA) | வருகை அட்டவணை, அமைத்த வருகை, வருகையை அமை, அடுத்த வருகை | மருத்துவமனை வருகை, இந்த வருகையில் உள்ள பதிவுகள், வருகையில் சேர்… |

- Records holds documents only. There is no "Appointments" category:
  appointment slips/letters are under "Other records", and scheduled visits
  appear nowhere in Records browse, its counts or the Timeline (they live in
  Visit Schedule and Today). A scheduled visit linked to a hospital visit
  still shows in that visit under "From your Visit Schedule".
- Create action: one per state. Empty Visit Schedule: the empty state's
  "Schedule a visit" button and no FAB. With visits: the list and one
  "Schedule a visit" FAB.
- Saving a new visit that looks like one already scheduled (same person,
  same day, same hospital, or doctor when no hospital is known, times within
  60 minutes or a time missing) asks "This visit may already be scheduled"
  with "Open existing" / "Schedule anyway". Scheduling from a record that
  already has a visit offers to open that one. Nothing is merged or deleted.
- A visit made from a record keeps only a link to it ("Linked record",
  opens the record); documents are never copied.

`AppNavigationBar`: white bar on a hairline; the selected tab has a soft blue
pill behind a filled icon and a bold label. Labels never break mid-word: a
long Tamil word is scaled down slightly to fit its tab, and the bar honours
text scaling up to 1.3x (the screens above scale fully). Tab switches are
instant; only the pill eases in (150ms).

## Motion

Tokens in `AppMotion` (`lib/core/theme/app_motion.dart`); widgets in
`lib/core/widgets/motion.dart`.

| Token | Value |
|---|---|
| `enter` (enter, press) | `Cubic(0.23, 1, 0.32, 1)` strong ease-out |
| `exit` | `Cubic(0.4, 0, 0.2, 1)` |
| `sheet` | `Cubic(0.32, 0.72, 0, 1)` |
| `press` / `small` / `page` | 120 / 200 / 250 ms |
| `pageIn` / `pageOut` | 220 / 180 ms |
| `tab` | 150 ms |
| `rise` | 8 px |

| Interaction | Behaviour |
|---|---|
| Page push | Fade + 8px rise, 220ms in / 180ms out (all platforms) |
| Tab switch | Instant (pill 150ms) |
| Lists (Today, Records, Visit Schedule) | One-time staggered fade-up: 8px, 200ms, 40ms apart, first 8 items; never on rebuild or scroll; items stay tappable |
| Press | `PressScale`: 0.97, 120ms; released as soon as the finger scrolls |
| Taken / Skip / Undo | `StatusSwitcher`: fade + 4px slide, 180ms; Taken check pops 0.9 → 1.0 (`CheckPop`), no overshoot |
| Bottom sheets | `AppMotion.sheetStyle` (sheet curve, 250ms in / 200ms out) |
| Dialogs | `showAppDialog`: scale 0.96 → 1 + fade, 200ms |
| Missed-doses chart | Bars grow once in 280ms (was 520ms) |
| Reduced motion | `MediaQuery.disableAnimations`: no movement or scaling, short fades only |

## Do / don't

Do:
- Use `Card` (it brings the soft shadow) or `AppShadows.card` on a white box.
- Pair every status colour with a word and an icon shape.
- Put long actions under content with `Wrap`, not side by side in a `Row`.
- Keep animations under 300ms and only on things the user just did or is
  seeing for the first time.

Don't:
- Add grey 1px outlines around white cards.
- Use `Icons.*`, raw `Color(0x…)` or raw `Duration(milliseconds: …)` for UI.
- Animate on scroll, on every rebuild, or for decoration.
- Shrink body text below 16sp to make something fit; let it wrap instead.

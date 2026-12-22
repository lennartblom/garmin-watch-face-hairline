# Changelog

Since 2026.12.17 there is one version number: manifest, git tag and store, the same for Hairline and Hairline White. Older entries carry their former manifest version in brackets.

## 2026.12.17

**Hairline White: the same face on a white background, as a second app.**

- All looks, data fields and settings of Hairline, on white. The accent colours are darkened where they would be hard to read on white.
- The AMOLED always-on face stays black, against burn-in.
- Hairline itself looks the same as before.

## 2026.12.16 (1.11.1)

**Fix: the face crashed on the Venu 3 / 3S and the Forerunner 645 Music.**

- These watches do not report a recovery time, and the face crashed on its first frame trying to read it. Recovery time is the default left data field, so the face never showed. It now shows `--h` there instead.
- The heart rate field no longer assumes the watch always has activity data.
- No other changes.

## 2026.12.15 (1.11.0)

**More watches: epix, MARQ, D2, Descent, Approach, Venu, vívoactive and fēnix E.**

- Twenty-two more models, all AMOLED on screen sizes the face already supports (390 / 416 / 454 px), with the week styles.
- Settings in the Connect IQ phone app, like the fēnix 7: epix (Gen 2), epix Pro (Gen 2) 42 / 47 / 51mm, MARQ (Gen 2) and MARQ Aviator (Gen 2), D2 Mach 1, Descent Mk3 43 / 51mm, Approach S70 42 / 47mm, Venu 3 and Venu 3S.
- Set up on the watch in the built-in watch face editor, like the fēnix 8 / 9: fēnix E, MARQ (Gen 3), D2 Mach 2 and Mach 2 Pro, Approach S72 43 / 47mm, Venu 4 41 / 45mm and vívoactive 6.
- The fēnix E shows the FĒNIX wordmark; the others do not.
- The Venu 3 / 3S have Garmin's Roboto but not the condensed cut the face uses elsewhere, so there the text is set in Roboto.
- fēnix 6 and the Forerunner 245 / 645 / 745 / 945: two more Classic looks in the Connect IQ app, *Classic · Soft Hands* (grey hands behind the data) and *Classic · Orbit Solid* (dots for hours and minutes outside the numerals), contributed by Qbert222 (#11).
- No changes on the other watches.

## 2026.12.13 (1.10.1)

**Larger value under the battery.**

- The value of data field 3 under the battery (battery days, solar, temperature, sunrise, sunset, notifications) is now drawn in the size of the left and right values instead of the size of the small digital time. On the fēnix 6 it already was.
- No other changes.

## 2026.12.12 (1.10.0)

**More Forerunners: 390 and 360 px screens.**

- Seven more Forerunner models, again without the FĒNIX wordmark. The dial numerals now also come in sizes for 390 and 360 px screens; everything else on the face already scaled with the screen.
- Forerunner 170, 170 Music, 70 and 570 42mm (AMOLED, 390 px): set up on the watch in the built-in watch face editor.
- Forerunner 165 and 165 Music (AMOLED, 390 px) and 265S (AMOLED, 360 px): settings in the Connect IQ phone app with the same options as the fēnix 7.
- No changes on the other watches.

## 2026.12.11 (1.9.0)

**Forerunner support.**

- Hairline now runs on thirteen Forerunner models, on the screen sizes it already supports. The Forerunners show the face without the FĒNIX wordmark, like the Enduro.
- Forerunner 570 47mm and 970 (AMOLED, 454 px): set up on the watch in the built-in watch face editor, like the fēnix 8 / 9.
- Forerunner 255, 255 Music and 955 (MIP, 260 px), 265 (AMOLED, 416 px) and 965 (AMOLED, 454 px): settings in the Connect IQ phone app with the same options as the fēnix 7, including the week styles.
- Forerunner 245, 245 Music, 645 Music, 745, 945 and 945 LTE (MIP, 240 px): settings in the Connect IQ phone app with the same options as the fēnix 6.
- On the Forerunners the logo options in *Logo, time and arcs* have no effect, since there is no wordmark.
- No changes on the fēnix and Enduro.

## 2026.12.10 (1.8.1)

**Same face as 1.8.0, new store and README images.**

- No changes on the watch. This version brings the store package in line with the code, the store listing and the images in git.

## 2026.12.9 (1.8.0)

**Battery arc, battery in percent, coloured arcs.**

- Battery arc: set data field 3 to the battery and the battery symbol under the 12 becomes an arc over it, drawn like the two field gauges. The band is white and turns to the accent colour at 20 % and below; the days left sit where the symbol was. Every other choice for data field 3 keeps the battery symbol.
- The battery is now also a choice for the left and right data fields: a small battery icon, the percentage and its own arc. The watch face editor has only one battery type, so the position decides: days at the top, percent on the left or right.
- Coloured arcs: the data colour list keeps its four entries (logo and time, logo only, time only, neither) and adds the same four with the progress bands of all arcs in the accent colour. They show as orange dots in the editor. On the fēnix 6 / 7 the list is called *Logo, time and arcs* in the Connect IQ app.
- Existing setups keep their look: white bands, and the battery symbol unless data field 3 was set to the battery.

## 2026.12.8 (1.7.0)

**Week styles, and the date in your language.**

- Four new styles, one per dial, with hairline hands: Railway · Week, Quartet · Week, Batons · Week and Classic · Week. The week runs as initials on an arc around the 6, between the numerals and the ticks: Monday under the 7, Sunday under the 5, today in the accent colour. The date above then shows only `DEC 13`.
- To make room, Railway moves its hour marks at 5, 6 and 7 into the track and Quartet shortens its batons at 5 and 7. This applies to the week styles only, the other twelve looks are unchanged.
- Pick them as the style in the watch face editor (fēnix 8 / 9, Enduro 3 / 4) or in the Connect IQ app (fēnix 7). The fēnix 6 cannot turn text, so it does not offer them.
- The date follows the order of the watch's language: `Dec 13 2026` in English, `13. Dez 2026` in German, `13 déc. 2026` in all others, instead of `2026 Dec 13`. This also applies to the AMOLED always-on face.
- In languages other than English and German, the watch now supplies the weekday name (for example French `Dim`), instead of English.
- Where the face's fonts cannot draw the watch's language (Russian on the fēnix 6; Chinese, Japanese, Korean, Hebrew, Arabic and Thai on all watches), weekday and month are shown in English. Before, the month showed as boxes.
- Existing setups keep their look: styles 1 to 12 keep their numbers.

## 2026.12.7 (1.6.0)

**Settings for the fēnix 6 and fēnix 7.**

- The fēnix 6 and 7 have no on-device watch face editor. Their options are now in the Connect IQ phone app under *My Device → Hairline → Settings*: style (all twelve looks), data fields 1, 2 and 3, accent colour, and logo and time.
- The fēnix 7 gets the same data fields as the fēnix 8 / 9. The fēnix 6 has no complications, so it leaves out Body Battery, stress, sunrise, sunset, solar input and temperature.
- Without changes the face stays as in 1.5.0: Classic dial with hairline hands, recovery time on the left and steps on the right.
- Heart rate on the fēnix 6 falls back to the latest value of the wrist heart rate history, so it no longer shows `--` outside an activity.
- The fēnix 8 / 9 and Enduro 3 / 4 keep using the on-device editor. Nothing changes there.

## 2026.12.6 (1.5.0)

**fēnix 6 and fēnix 7.**

- New devices: fēnix 6, 6S, 6 Pro, 6S Pro and 6X Pro (incl. Sapphire), and fēnix 7, 7S, 7X, 7 Pro, 7S Pro and 7X Pro.
- These watches have no watch face editor, so they show the original Classic dial with hairline hands, recovery time on the left and steps on the right.
- The fēnix 6 runs Connect IQ 3.4. The face now runs there from the same code as on the fēnix 8 / 9, so the fēnix 6 gets future changes too.
- Thanks to [@Qbert222](https://github.com/Qbert222) for the fēnix 6 port in [#10](https://github.com/lennartblom/garmin-watch-face-hairline/pull/10), tested on a fēnix 6 Sapphire. It showed exactly what stood in the way.

## 2026.12.5 (1.4.0)

**Twelve new looks.**

- Four dials (railway, quartet, batons, classic) combined with three hand styles (dauphine, hairline, floating), picked as the style in the watch face editor. Default: Railway · Hairline.
- Classic is the original Hairline dial: minute ticks at the rim and all twelve numerals.
- Finer numerals in Jost Light, sized per screen (260 to 466 px), and thinner markers. On MIP the 1 px lines are light grey, because dark grey breaks up into dots on the reflective screen.
- Cleaner goal arcs: the progress is a band of even width with square ends that stops exactly at the limit marks, instead of round caps that kinked and ran past the goal mark.
- New data field 3 under the battery: battery days, solar input, temperature, sunrise, sunset or notifications (empty by default). It replaces the battery-days styles.
- The editor's data colour list switches the fēnix wordmark and the digital time on or off.
- The digital time shows `HH:MM` only. The per-second low-power update and the seconds styles are gone, which saves battery.
- Existing setups switch to the new looks: the old style numbers now map to the new styles.

## 2026.12.4 (1.3.0)

**AMOLED support for the fēnix 8 and fēnix 9.**

- New devices: fēnix 8 43mm, fēnix 8 47mm / 51mm (incl. tactix 8 and quatix 8), fēnix 8 Pro 47mm / 51mm / MicroLED, fēnix 9 43mm, fēnix 9 47mm / 51mm, fēnix 9 Pro 43mm / 47mm / 51mm.
- The layout scales to 416, 454 and 466 px screens. MIP watches render exactly as before.
- Always-on mode on AMOLED: a reduced face with hour marks, outlined hands, date and HH:MM. It lights only about 2–3 % of the pixels and drifts a few pixels every minute to protect against burn-in.
- AMOLED allows no per-second updates in always-on, so the ticking seconds run only while the display is awake.
- Tap areas and the field preview in the watch face editor scale with the screen.

## 2026.12.3 (1.2.0)

- New device: Enduro 4 (without the fēnix wordmark).

## 2026.12.2 (1.1.0)

- New devices: fēnix 8 Solar 51mm (incl. tactix 8 Solar 51mm), fēnix 9 Pro Solar 47mm and 51mm, Enduro 3.
- Text scales with the larger 280 px screen of the 51mm models.
- The store build shows the fēnix wordmark under the battery; the Enduro leaves it out.

## 2026.12.1 (1.0.0)

First store release, for the fēnix 8 Solar 47mm.

- Analog face with slim round-capped hands and numerals, made for the MIP display.
- Two data fields next to the 9 and the 3: recovery time, steps, heart rate, Body Battery, stress, calories, floors, intensity minutes, sunrise, sunset, notifications or empty. Fields with a goal get a fine progress arc.
- Weekday, date and a small digital time below the centre. The seconds keep ticking in low power (handy as a shot timer), or show minutes only, or switch the time off.
- Optional battery days under the battery icon.
- Six accent colours: orange, red, amber, green, blue and violet.
- Everything is set in the watch's own watch face editor; no phone app needed.
- Touch and hold a field, the battery or the date to open the matching Garmin view.

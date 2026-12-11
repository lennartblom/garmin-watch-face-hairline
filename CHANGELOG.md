# Changelog

Store versions and their git tags.

## Unreleased

- New Classic dial, the original Hairline dial with minute ticks at the rim and all twelve numerals, as styles 10–12 (Classic · Dauphine / Hairline / Floating).
- Railway on MIP: the track and its minute ticks are light grey, because dark grey 1 px lines break up into dots on the reflective screen. The hour ticks now sit inside the track instead of crossing it.

## 1.4.0 (`2026.12.5`)

**Nine new looks.**

- Three dials (railway, quartet, batons) combined with three hand styles (dauphine, hairline, floating), picked as the style in the watch face editor. Default: Railway · Hairline.
- Finer numerals in Jost Light, sized per screen (260 to 466 px), and thinner markers.
- New data field 3 under the battery: battery days, solar input, temperature, sunrise, sunset or notifications (empty by default). It replaces the battery-days styles.
- The editor's data colour list switches the fēnix wordmark and the digital time on or off.
- The digital time shows `HH:MM` only. The per-second low-power update and the seconds styles are gone, which saves battery.
- Existing setups switch to the new looks: the old style numbers now map to the new styles.

## 1.3.0 (`2026.12.4`)

**AMOLED support for the fēnix 8 and fēnix 9.**

- New devices: fēnix 8 43mm, fēnix 8 47mm / 51mm (incl. tactix 8 and quatix 8), fēnix 8 Pro 47mm / 51mm / MicroLED, fēnix 9 43mm, fēnix 9 47mm / 51mm, fēnix 9 Pro 43mm / 47mm / 51mm.
- The layout scales to 416, 454 and 466 px screens. MIP watches render exactly as before.
- Always-on mode on AMOLED: a reduced face with hour marks, outlined hands, date and HH:MM. It lights only about 2–3 % of the pixels and drifts a few pixels every minute to protect against burn-in.
- AMOLED allows no per-second updates in always-on, so the ticking seconds run only while the display is awake.
- Tap areas and the field preview in the watch face editor scale with the screen.

## 1.2.0 (`2026.12.3`)

- New device: Enduro 4 (without the fēnix wordmark).

## 1.1.0 (`2026.12.2`)

- New devices: fēnix 8 Solar 51mm (incl. tactix 8 Solar 51mm), fēnix 9 Pro Solar 47mm and 51mm, Enduro 3.
- Text scales with the larger 280 px screen of the 51mm models.
- The store build shows the fēnix wordmark under the battery; the Enduro leaves it out.

## 1.0.0 (`2026.12.1`)

First store release, for the fēnix 8 Solar 47mm.

- Analog face with slim round-capped hands and numerals, made for the MIP display.
- Two data fields next to the 9 and the 3: recovery time, steps, heart rate, Body Battery, stress, calories, floors, intensity minutes, sunrise, sunset, notifications or empty. Fields with a goal get a fine progress arc.
- Weekday, date and a small digital time below the centre. The seconds keep ticking in low power (handy as a shot timer), or show minutes only, or switch the time off.
- Optional battery days under the battery icon.
- Six accent colours: orange, red, amber, green, blue and violet.
- Everything is set in the watch's own watch face editor; no phone app needed.
- Touch and hold a field, the battery or the date to open the matching Garmin view.

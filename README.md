<p align="center">
  <img src="docs/hero.png" alt="Hairline, an analog watch face on black" width="100%">
</p>
<p align="center">
  <img src="docs/store/white/hero-1440x720.png" alt="Hairline White, the same watch face on white" width="100%">
</p>

<h1 align="center">Hairline &amp; Hairline White</h1>

<p align="center">
  <b>An analog watch face in two versions, on black and on white</b>, for the Garmin fēnix, Enduro, Forerunner, epix, MARQ, D2, Descent, Approach, Venu and vívoactive, MIP and AMOLED.<br>
  Sixteen looks, hairline arcs, grey details and a single accent colour.
</p>

<p align="center">
  <a href="https://apps.garmin.com/apps/fe07a3a0-6a51-4399-9967-4356b7ca61a6"><img src="https://img.shields.io/badge/Connect_IQ_Store-Get_Hairline-007CC3?style=for-the-badge&logo=garmin&logoColor=white" alt="Get Hairline in the Garmin Connect IQ Store"></a>
  <a href="https://apps.garmin.com/apps/4208ee95-f108-4350-a45b-a63a898ffe04"><img src="https://img.shields.io/badge/Connect_IQ_Store-Get_Hairline_White-F2F2F2?style=for-the-badge&logo=garmin&logoColor=white" alt="Get Hairline White in the Garmin Connect IQ Store"></a>
</p>

## Two versions

| | Hairline | Hairline White |
| --- | --- | --- |
| **Background** | Black | White |
| **Hands and numerals** | White and grey | Black and grey |
| **Accent colours** | As chosen | The same choices, most of them darkened to stay readable on white |
| **AMOLED always-on** | Black | Black as well, against burn-in |

Looks, data fields, settings and supported watches are the same, and both share one version number. They are two separate apps because the on-device editor has no option for the background colour. You can install both and switch between them like any other watch face. The pictures below show Hairline; everything described applies to both.

---

## What's on the dial

<p align="center"><img src="docs/displays.png" width="100%" alt="The face on a MIP display, on AMOLED and in AMOLED always-on mode"></p>

| Element | Details |
| --- | --- |
| **Dial and hands** | Sixteen looks, see below. The seconds hand, in the accent colour, appears only while the watch is awake. |
| **Data fields** (left and right) | Recovery time (`18h`) and steps (`7428`, `12.6k`) by default; other values can be chosen in the editor. Each field has an icon, and fields with a range get a hairline arc whose end mark lights up in the accent colour once the goal is reached. The battery shows its percentage here. |
| **Battery** | A minimal four-cell pill with no percentage. The cells take the accent colour at 20 % or less. A small readout underneath is optional: solar input, temperature, sunrise, sunset or notifications. With the battery as data field 3, the pill becomes an **arc over the 12** like the field gauges, with the days left underneath. |
| **Date** | The weekday written out, then the date in the order of the watch's language: `Dec 13 2026`, `13. Dez 2026`, `13 déc. 2026`. English and German weekdays are spelled out in full, other languages use the watch's own name. Where the face's fonts cannot draw the language (Russian on the fēnix 6; Chinese, Japanese, Korean, Hebrew, Arabic, Thai), weekday and month are in English. |
| **Week** (week styles) | The initials of the week on an arc around the 6, Monday under the 7, Sunday under the 5, today in the accent colour. The date then shows only `DEC 13`. |
| **Digital time** | A small `HH:MM` line under the date. It can be hidden, as can the fēnix wordmark. |

## Looks

Four dials combined with three hand styles, picked as the *style* in the watch face editor. The default is Railway · Hairline.

Each dial also comes as a **week style** with hairline hands (Railway · Week, Quartet · Week, Batons · Week, Classic · Week): the week runs around the 6 between the numerals and the ticks. To make room, Railway moves its hour marks at 5, 6 and 7 into the track and Quartet shortens its batons at 5 and 7.

| Dial | |
| --- | --- |
| **Railway** | A fine railway track at the rim, small light numerals |
| **Quartet** | Only 12, 3, 6 and 9, slim batons in between |
| **Batons** | No numerals, a double accent baton at 12 |
| **Classic** | The original Hairline dial: minute ticks at the rim and all twelve numerals |

| Hands | |
| --- | --- |
| **Dauphine** | Faceted, two-tone |
| **Hairline** | Slim round-capped hands, seconds hand with a small ring |
| **Floating** | Batons that start away from the hub, seconds hand with a dot |

<p align="center"><img src="docs/looks.png" width="90%" alt="The sixteen looks: four dials by three hand styles and the week"></p>

## Accent colours

<table>
  <tr>
    <td align="center"><img src="docs/gallery/orange.png" width="130" alt="Orange"><br><sub>Orange · Railway · Hairline</sub></td>
    <td align="center"><img src="docs/gallery/red.png" width="130" alt="Red"><br><sub>Red · Quartet · Dauphine</sub></td>
    <td align="center"><img src="docs/gallery/amber.png" width="130" alt="Amber"><br><sub>Amber · Classic · Week</sub></td>
    <td align="center"><img src="docs/gallery/green.png" width="130" alt="Green"><br><sub>Green · Batons · Floating</sub></td>
    <td align="center"><img src="docs/gallery/blue.png" width="130" alt="Blue"><br><sub>Blue · Railway · Dauphine, coloured arcs</sub></td>
    <td align="center"><img src="docs/gallery/violet.png" width="130" alt="Violet"><br><sub>Violet · Quartet · Floating, coloured arcs</sub></td>
  </tr>
</table>

## Customise on the watch

The face supports the **native on-device watch face editor** of the fēnix 8 / 9 / E, Enduro 4, Forerunner 70 / 170 / 570 / 970, MARQ (Gen 3), D2 Mach 2, Approach S72, Venu 4 and vívoactive 6 (Connect IQ API 5.1+). You don't need the Connect IQ phone app for this. To open it, long-press the watch face, choose *Watch Face*, pick Hairline and choose *Customise*. You can save up to four configurations as separate faces.

| Option | Choices |
| --- | --- |
| **Style** | The sixteen looks: Railway, Quartet, Batons or Classic, each with Dauphine, Hairline or Floating hands, or as a week style with hairline hands |
| **Data fields 1 and 2** (left and right) | Recovery time · Steps · Heart rate · Body Battery · Battery (percent with its arc) · Stress · Calories · Floors climbed · Intensity minutes · Sunrise · Sunset · Notifications · *empty* (the unnamed last entry) |
| **Data field 3** (under the battery) | *empty* (default) · Battery (battery arc over the 12 with the days left) · Solar input · Temperature · Sunrise · Sunset · Notifications |
| **Accent colour** | Orange (default) · Red · Amber · Green · Blue · Violet |
| **Data colour** | Logo + time (default) · Logo only · Time only · No logo, no time, and the same four with *coloured arcs* |

The editor has no option type for showing or hiding elements, so the *data colour* list works as that switch: each entry is a slightly different grey that the face reads as a code. The four orange entries do the same and also draw the progress bands of all arcs in the accent colour instead of white.

The accent colour tints the seconds hand, the hub, the quarter ticks, the goal marks, the low battery and, with coloured arcs, the progress bands. Fields with a natural range draw a hairline arc: steps and floors (daily goal), intensity minutes (weekly goal), Body Battery and stress (0–100), and recovery (96 h). Defaults are Railway · Hairline, recovery on the left, steps on the right, nothing under the battery, logo and time shown, and orange.

### fēnix 6 and 7: settings in the Connect IQ app

The fēnix 6 and 7 have no on-device editor. There the same options are in the **Connect IQ phone app** (*My Device → Hairline → Settings*). Without changes they show the original **Classic** dial with hairline hands.

On the fēnix 6, and on the Forerunner 245 / 645 / 745 / 945 that share its settings, the **Style** list has two more Classic looks, contributed by Qbert222:

- **Classic · Soft Hands**: continuous grey hour and minute hands behind the data, with the accent seconds hand drawn above it while awake.
- **Classic · Orbit Solid**: a larger solid accent dot for hours and a white dot for minutes travel outside the numerals, leaving the data unobstructed. An accent rim tick shows seconds while awake.

The newer watches keep the looks that the on-device editor offers too.

The fēnix 7 offers the full list above; the data colour is called *Logo, time and arcs* there. The fēnix 6 (Connect IQ 3.4) has no complications, so it leaves out Body Battery, stress, sunrise and sunset, solar input and temperature. It cannot turn text either, so it does not offer the week styles.

## Touch shortcuts

Like Garmin's own faces, the elements are tappable (fēnix 8 with touch enabled, Connect IQ 4.2+). Each tap opens the matching native view:

| Tap on | Opens |
| --- | --- |
| Left / right data field | whatever the field shows (steps, Body Battery, …) |
| Battery / wordmark | battery |
| Date | calendar |
| Digital time | sunrise / sunset |

The tap areas are invisible and sit on top of the existing elements. If the firmware has no native view for an area, the tap does nothing. Depending on the firmware, a tap or a touch-and-hold may be needed. This uses `Complications.exitTo`, which needs the `ComplicationSubscriber` permission.

## Low power

| | MIP | AMOLED |
| --- | --- | --- |
| **Awake** (about 10 s after a wrist turn or button press) | full face, seconds hand | full face, seconds hand |
| **Low power** | full face, redrawn once a minute, no seconds hand | always-on face: hour marks, outlined hands, date and time, about 2–3 % lit pixels, drifting a few pixels every minute against burn-in |

## Build

Requires the [Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/) (tested with 9.3) and a developer key.

```bash
# debug build + simulator
monkeyc -d fenix8solar47mm -f monkey.jungle -o bin/face.prg -y developer_key.der
connectiq &
monkeydo bin/face.prg fenix8solar47mm
```

```bash
# release, both apps: .prg (sideload, fenix 8 Solar 47mm) + .iq (store, all devices)
#   bin/Hairline.*              Hairline
#   bin/white/Hairline-White.*  Hairline White
tools/build.sh
```

Both use `-O 1`, because the default optimiser crashes the compiler on this project.

### Two apps, one source

Hairline White is the same face on a white background, a separate app in the store with its own app id. The watch face editor has no option for the background, hence the second app. Everything is shared except the theme:

```
themes/black/   Hairline: Theme.mc (colours), app name, launcher icon
themes/white/   Hairline White: the same three
```

To change the look of Hairline White, edit `themes/white/Theme.mc`. Devices, version and everything else are edited once, in `manifest.xml` and `monkey.jungle`: `tools/build.sh` generates `manifest-white.xml` and `white.jungle` from them (not in git). For a build by hand, run `tools/build.sh prepare` once and use `-f white.jungle`. The AMOLED always-on face stays black in both apps, against burn-in.

### Install on the watch

Connect the watch over USB and copy `bin/Hairline.prg` to `GARMIN/Apps` (on macOS, for example with [OpenMTP](https://openmtp.ganeshrvel.com/)). After you unplug, the watch installs the file and removes it from that folder, so it disappearing is expected. The face then shows up in the watch face list.

## Project layout

```
source/FaceView.mc      all drawing: dial, gauges, icons, date, hands
source/FaceDelegate.mc  tap areas that open native views + watch face editor hooks
themes/                 colours, name and icon of Hairline and Hairline White
resources/configs/      options of the native watch face editor
resources-appsettings*/ the same options as Connect IQ app settings (fenix 6 / 7, Forerunner, via monkey.jungle)
source/FaceApp.mc       app entry point
resources/fonts/        bundled bitmap fonts (dial numerals, fallbacks for devices without vector fonts)
resources-round-*/      dial numerals per screen size (280, 416, 454, 466 px)
tools/make_font.py      generates BMFont files from a TTF
docs/                   README images
docs/store/             Connect IQ Store assets (cover 500×500, hero 1440×720, screenshots, all < 150 KB) + listing texts
docs/gallery/           README gallery
tools/build.sh          builds the sideload .prg and the store .iq of both apps
```

The Railway and Quartet numerals are Jost Light, rendered per screen size. For the Classic numerals and the text the face uses Garmin's built-in vector fonts (Bionic and Roboto Condensed). The bundled bitmap fonts are Barlow Condensed, Jost and Rajdhani, all under the SIL Open Font License. Their licence files are included.

## Notes

- MIP: fēnix 8 Solar and fēnix 9 Pro Solar, 47 mm (260 px) and 51 mm (280 px), plus the Enduro 3 and 4 (280 px, without the fēnix wordmark via `monkey.jungle`). All colours stay inside the 64-colour MIP palette. One-pixel lines are light grey on MIP, because dark grey breaks up into dots on the reflective screen.
- MIP without the editor: fēnix 6 and 7 incl. S, X and Pro (240, 260 and 280 px), Classic dial only. The fēnix 6 runs Connect IQ 3.4: it has no `Complications` module and allows at most 9 parameters per method, so the face uses its own complication type numbers. fēnix 6 support started with [#10](https://github.com/lennartblom/garmin-watchface/pull/10) by @Qbert222.
- AMOLED: fēnix 8 / 9 incl. Pro, tactix and quatix, 43 to 51 mm (416–466 px). The layout is designed in 260 px "design pixels" and scaled up with `px()`; on MIP the factor is exactly 1.
- Forerunner, without the wordmark: 570 42mm / 47mm, 970, 170 / 170 Music and 70 (390 / 454 px) use the editor; 255 / 255 Music / 955 (260 px), 165 / 165 Music (390 px), 265S (360 px), 265 (416 px) and 965 (454 px) get the fēnix 7 settings; 245 / 245 Music / 645 Music / 745 / 945 / 945 LTE (240 px) get the fēnix 6 settings. The 255S (218 px) is not included, the face has no numerals for that size.
- More AMOLED watches on the same sizes (390 / 416 / 454 px): fēnix E (with the wordmark), MARQ (Gen 3), D2 Mach 2 / 2 Pro, Approach S72, Venu 4 and vívoactive 6 use the editor; epix (Gen 2), epix Pro (Gen 2), MARQ (Gen 2), D2 Mach 1, Descent Mk3, Approach S70, Venu 3 and Venu 3S get the fēnix 7 settings. The Venu 3 / 3S have Roboto but not Roboto Condensed, so their text is set in Roboto.
- Dial numerals for a new screen size: `python tools/make_font.py Jost[wght].ttf <size> 0123456789 resources-round-NxN/fonts/dial_light Light`, with sizes 23 and 16 scaled by N / 260 (390 px: 35 and 24).
- *fēnix* is a trademark of Garmin.

## License

Code and images: [MIT](LICENSE). The bundled fonts keep their own licence, the SIL Open Font License 1.1 (see `resources/fonts/OFL-*.txt`).

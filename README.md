<p align="center">
  <img src="docs/hero.png" alt="Hairline, an analog watch face" width="100%">
</p>

<h1 align="center">Hairline</h1>

<p align="center">
  <b>An analog watch face</b> for the Garmin fēnix 8 / 9 and Enduro 3 / 4, MIP and AMOLED.<br>
  Twelve looks, hairline arcs, grey details and a single accent colour.
</p>

---

## What's on the dial

<p align="center"><img src="docs/displays.png" width="100%" alt="The face on a MIP display, on AMOLED and in AMOLED always-on mode"></p>

| Element | Details |
| --- | --- |
| **Dial and hands** | Twelve looks, see below. The seconds hand, in the accent colour, appears only while the watch is awake. |
| **Data fields** (left and right) | Recovery time (`18h`) and steps (`7428`, `12.6k`) by default; other values can be chosen in the editor. Each field has an icon, and fields with a range get a hairline arc whose end mark lights up in the accent colour once the goal is reached. |
| **Battery** | A minimal four-cell pill with no percentage. The cells take the accent colour at 20 % or less. A small readout underneath is optional: battery days, solar input, temperature, sunrise, sunset or notifications. |
| **Date** | The weekday written out in full (English or German), then `2026 Dec 11`. |
| **Digital time** | A small `HH:MM` line under the date. It can be hidden, as can the fēnix wordmark. |

## Looks

Four dials combined with three hand styles, picked as the *style* in the watch face editor. The default is Railway · Hairline.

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

<p align="center"><img src="docs/looks.png" width="90%" alt="The twelve looks: four dials by three hand styles"></p>

## Accent colours

<table>
  <tr>
    <td align="center"><img src="docs/gallery/orange.png" width="130" alt="Orange"><br><sub>Orange · Railway · Hairline</sub></td>
    <td align="center"><img src="docs/gallery/red.png" width="130" alt="Red"><br><sub>Red · Quartet · Dauphine</sub></td>
    <td align="center"><img src="docs/gallery/amber.png" width="130" alt="Amber"><br><sub>Amber · Classic · Hairline</sub></td>
    <td align="center"><img src="docs/gallery/green.png" width="130" alt="Green"><br><sub>Green · Batons · Floating</sub></td>
    <td align="center"><img src="docs/gallery/blue.png" width="130" alt="Blue"><br><sub>Blue · Railway · Dauphine</sub></td>
    <td align="center"><img src="docs/gallery/violet.png" width="130" alt="Violet"><br><sub>Violet · Quartet · Floating</sub></td>
  </tr>
</table>

## Customise on the watch

The face supports the **native on-device watch face editor** of the fēnix 8 / 9 and Enduro 4 (Connect IQ API 5.1+). You don't need the Connect IQ phone app for this. To open it, long-press the watch face, choose *Watch Face*, pick Hairline and choose *Customise*. You can save up to four configurations as separate faces.

| Option | Choices |
| --- | --- |
| **Style** | The twelve looks: Railway, Quartet, Batons or Classic, each with Dauphine, Hairline or Floating hands |
| **Data fields 1 and 2** (left and right) | Recovery time · Steps · Heart rate · Body Battery · Stress · Calories · Floors climbed · Intensity minutes · Sunrise · Sunset · Notifications · *empty* (the unnamed last entry) |
| **Data field 3** (under the battery) | *empty* (default) · Battery (shows battery days) · Solar input · Temperature · Sunrise · Sunset · Notifications |
| **Accent colour** | Orange (default) · Red · Amber · Green · Blue · Violet |
| **Data colour** | Logo + time (default) · Logo only · Time only · No logo, no time |

The editor has no option type for showing or hiding elements, so the *data colour* list works as that switch: each entry is a slightly different grey that the face reads as a code.

The accent colour tints the seconds hand, the hub, the quarter ticks, the goal marks and the low-battery cells. Fields with a natural range draw a hairline arc: steps and floors (daily goal), intensity minutes (weekly goal), Body Battery and stress (0–100), and recovery (96 h). Defaults are Railway · Hairline, recovery on the left, steps on the right, nothing under the battery, logo and time shown, and orange.

On devices without the editor, such as the fēnix 7, the face simply shows these defaults.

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

## fēnix 6 Pro / Sapphire

The `fenix6pro` target uses a reduced 260 px face with bundled bitmap fonts, recovery time and steps, and no native editor or touch shortcuts. While the watch sleeps, the face does not request per-second updates. Other fēnix 6 variants are not included.

## Build

Requires the [Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/) (tested with 9.3) and a developer key.

```bash
# debug build + simulator
monkeyc -d fenix8solar47mm -f monkey.jungle -o bin/face.prg -y developer_key.der
connectiq &
monkeydo bin/face.prg fenix8solar47mm
```

```bash
# release: bin/Hairline.prg (sideload, fenix 8 Solar 47mm) + bin/Hairline.iq (store, all devices)
tools/build.sh
```

Both use `-O 1`, because the default optimiser crashes the compiler on this project.

### Install on the watch

Connect the watch over USB and copy `bin/Hairline.prg` to `GARMIN/Apps` (on macOS, for example with [OpenMTP](https://openmtp.ganeshrvel.com/)). After you unplug, the watch installs the file and removes it from that folder, so it disappearing is expected. The face then shows up in the watch face list.

## Project layout

```
source/FaceView.mc      all drawing: dial, gauges, icons, date, hands
source/FaceDelegate.mc  tap areas that open native views + watch face editor hooks
resources/configs/      options of the native watch face editor
source/FaceApp.mc       app entry point
resources/fonts/        bundled bitmap fonts (dial numerals, fallbacks for devices without vector fonts)
resources-round-*/      dial numerals per screen size (280, 416, 454, 466 px)
tools/make_font.py      generates BMFont files from a TTF
docs/                   README images
docs/store/             Connect IQ Store assets (cover 500×500, hero 1440×720, screenshots, all < 150 KB) + listing texts
docs/gallery/           README gallery
tools/build.sh          builds the sideload .prg and the store .iq
```

The Railway and Quartet numerals are Jost Light, rendered per screen size. For the Classic numerals and the text the face uses Garmin's built-in vector fonts (Bionic and Roboto Condensed). The bundled bitmap fonts are Barlow Condensed, Jost and Rajdhani, all under the SIL Open Font License. Their licence files are included.

## Notes

- MIP: fēnix 8 Solar and fēnix 9 Pro Solar, 47 mm (260 px) and 51 mm (280 px), plus the Enduro 3 and 4 (280 px, without the fēnix wordmark via `monkey.jungle`). All colours stay inside the 64-colour MIP palette. One-pixel lines are light grey on MIP, because dark grey breaks up into dots on the reflective screen.
- AMOLED: fēnix 8 / 9 incl. Pro, tactix and quatix, 43 to 51 mm (416–466 px). The layout is designed in 260 px "design pixels" and scaled up with `px()`; on MIP the factor is exactly 1.
- *fēnix* is a trademark of Garmin.

## License

Code and images: [MIT](LICENSE). The bundled fonts keep their own licence, the SIL Open Font License 1.1 (see `resources/fonts/OFL-*.txt`).

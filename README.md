<p align="center">
  <img src="docs/hero.png" alt="Hairline, an analog watch face" width="100%">
</p>

<h1 align="center">Hairline</h1>

<p align="center">
  <b>An analog watch face</b> for Garmin MIP watches.<br>
  Thin hands, hairline arcs, grey details and a single accent colour.
</p>

---

## What's on the dial

<table>
  <tr>
    <td width="50%" align="center"><img src="docs/face-active.png" width="320" alt="Active"><br><sub><b>Active</b>: after a wrist turn or a button press</sub></td>
    <td width="50%" align="center"><img src="docs/face-lowpower.png" width="320" alt="Low power"><br><sub><b>Low power</b>: step goal reached, battery low</sub></td>
  </tr>
</table>

| Element | Details |
| --- | --- |
| **Hands** | Round-capped stick hands with a thin black halo. The seconds hand, in the accent colour, appears only while the watch is awake. |
| **Data fields** (left and right) | Recovery time (`18h`) and steps (`7428`, `12.6k`) by default; other values can be chosen in the editor. Each field has an icon, and fields with a range get a hairline arc whose end mark lights up in the accent colour once the goal is reached. |
| **Battery** | A minimal four-cell pill with no percentage. The cells take the accent colour at 20 % or less. Battery days can optionally be shown underneath. |
| **Date** | The weekday written out in full (English or German), then `2026 Dec 7`. |
| **Digital time** | A small `HH:MM:SS` line that ticks every second, **even in low power**, which makes it handy as a shot timer at the espresso machine. It can also show minutes only or be switched off (see below). |

## Accent colours

<table>
  <tr>
    <td align="center"><img src="docs/gallery/orange.png" width="150" alt="Orange"><br><sub>Orange · recovery + steps</sub></td>
    <td align="center"><img src="docs/gallery/blue.png" width="150" alt="Blue"><br><sub>Blue · Body Battery, battery days</sub></td>
    <td align="center"><img src="docs/gallery/violet.png" width="150" alt="Violet"><br><sub>Violet · heart rate + intensity</sub></td>
    <td align="center"><img src="docs/gallery/green.png" width="150" alt="Green"><br><sub>Green · sunrise + calories</sub></td>
    <td align="center"><img src="docs/gallery/red.png" width="150" alt="Red"><br><sub>Red · stress + floors</sub></td>
  </tr>
</table>

## Customise on the watch

The face supports the **native on-device watch face editor** of the fēnix 8 (Connect IQ API 5.1+). You don't need the Connect IQ phone app for this. To open it, long-press the watch face, choose *Watch Face*, pick Hairline and choose *Customise*. You can save up to four configurations as separate faces.

| Option | Choices |
| --- | --- |
| **Data fields** (left and right) | Recovery time · Steps · Heart rate · Body Battery · Stress · Calories · Floors climbed · Intensity minutes · Sunrise · Sunset · Notifications · *empty* (the unnamed last entry) |
| **Style** | Digital time with seconds / without seconds / off, each with or without **battery days** centred under the battery icon |
| **Accent colour** | Orange (default) · Red · Amber · Green · Blue · Violet |

The accent colour tints the seconds hand, the hub, the quarter ticks, the goal marks and the low-battery cells. Fields with a natural range draw a hairline arc: steps and floors (daily goal), intensity minutes (weekly goal), Body Battery and stress (0–100), and recovery (96 h). Defaults are recovery on the left, steps on the right, seconds on and orange.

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

## How the seconds work

| State | Full redraw | Seconds hand | Digital seconds |
| --- | --- | --- | --- |
| Awake (about 10 s after a wrist turn or button press) | every second | ✅ | ✅ |
| Low power | once a minute | – | ✅ via `onPartialUpdate` (style "with seconds" only) |

In low power the face redraws only the small clipped box around the digital time each second. If a hand happens to pass through that box, its part inside the box is drawn again. Each of these updates takes about 10 ms in the simulator, well within Garmin's partial-update budget.

**Battery:** the per-second updates cost a little extra. If you don't need the seconds, choose a style without seconds in the editor and these updates stop completely.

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
resources/fonts/        bundled bitmap fonts (fallback for devices without vector fonts)
tools/make_font.py      generates BMFont files from a TTF
docs/                   README images
docs/store/             Connect IQ Store assets (cover 500×500, hero 1440×720, screenshots, all < 150 KB) + listing texts
docs/gallery/           README gallery
tools/build.sh          builds the sideload .prg and the store .iq
```

On the fenix 8 the face uses Garmin's built-in vector fonts (Bionic for the numerals, Roboto Condensed for text). The bundled bitmap fonts are Barlow Condensed, Jost and Rajdhani, all under the SIL Open Font License. Their licence files are included.

## Notes

- Targets MIP screens: fenix 8 Solar and fenix 9 Pro Solar, 47 mm (260 px) and 51 mm (280 px), plus the Enduro 3 and 4 (280 px, without the fēnix wordmark via `monkey.jungle`). All colours stay inside the 64-colour MIP palette.
- AMOLED (fenix 8 / 9, 416–466 px): the layout is designed in 260 px "design pixels" and scaled up with `px()`; on MIP the factor is exactly 1, so MIP renders unchanged. In always-on the face switches to a reduced version (hour marks, outlined hands, date, HH:MM, about 2–3 % lit pixels) that drifts a few pixels every minute against burn-in. AMOLED has no per-second updates in always-on, so the ticking seconds only run while the display is awake.
- *fēnix* is a trademark of Garmin.

## License

Code and images: [MIT](LICENSE). The bundled fonts keep their own licence, the SIL Open Font License 1.1 (see `resources/fonts/OFL-*.txt`).

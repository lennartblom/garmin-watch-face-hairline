# Connect IQ Store listing: Hairline

Copy-paste texts for the store submission form.

| Field | Value |
| --- | --- |
| App name | Hairline |
| App type | Watch face |
| Version | 1.4.0 |
| Package | `bin/Hairline.iq` (built with `tools/build.sh`) |
| Price | Free |
| Category | Watch face |
| Devices | fēnix 8 / 9 (MIP and AMOLED), Enduro 3 / 4 — see `manifest.xml` |
| Images | `cover-500x500.png`, `hero-1440x720.png`, `screen-1…6-*.png` (all in this folder) |

## English

**Short description**

A quiet analog watch face with twelve looks, hairline arcs, three configurable data fields and six accent colours.

**Description**

Hairline is a calm, dark analog watch face for MIP and AMOLED watches.

• Twelve looks: four dials (railway, quartet, batons, classic) with three hand styles (dauphine, hairline, floating)
• Three data fields of your choice: recovery time, steps, heart rate, Body Battery, stress, calories, floors climbed, intensity minutes, sunrise, sunset, notifications, or empty
• Hairline arcs show progress toward your goals
• Weekday written out in full, date and a small digital time
• Optional readout under the battery: battery days, solar input, temperature, sunrise, sunset or notifications
• Show or hide the fēnix wordmark and the digital time
• Six accent colours: orange, red, amber, green, blue and violet
• Tap a field to open the matching Garmin view

Customise everything on the watch with the built-in watch face editor: long-press the watch face, choose Watch Face, select Hairline and choose Customise. No phone app needed.

**What's new (1.4.0)**

• Twelve looks: railway, quartet, baton or classic dials with dauphine, hairline or floating hands, chosen as the style in the watch face editor
• Finer, lighter numerals and thinner markers
• Cleaner goal arcs that stop exactly at the goal mark
• New data field under the battery: battery days, solar input, temperature, sunrise, sunset or notifications
• Show or hide the wordmark and the digital time (editor: data colour)
• The digital time now shows hours and minutes only, which saves battery

## Deutsch

**Kurzbeschreibung**

Ein ruhiges Analog-Zifferblatt mit zwölf Looks, feinen Bögen, drei frei wählbaren Datenfeldern und sechs Akzentfarben.

**Beschreibung**

Hairline ist ein ruhiges, dunkles Analog-Zifferblatt für MIP- und AMOLED-Uhren.

• Zwölf Looks: vier Zifferblätter (Railway, Quartett, Stäbe, Klassisch) mit drei Zeigerformen (Dauphine, Hairline, Schwebend)
• Drei Datenfelder nach Wahl: Erholungszeit, Schritte, Herzfrequenz, Body Battery, Stress, Kalorien, Stockwerke, Intensitätsminuten, Sonnenaufgang, Sonnenuntergang, Benachrichtigungen oder leer
• Feine Bögen zeigen den Fortschritt zu deinen Zielen
• Wochentag ausgeschrieben, Datum und eine kleine Digitalzeit
• Optionale Anzeige unter dem Akku: Akku-Tage, Solar, Temperatur, Sonnenaufgang, Sonnenuntergang oder Benachrichtigungen
• fēnix-Schriftzug und Digitalzeit lassen sich ein- und ausblenden
• Sechs Akzentfarben: Orange, Rot, Bernstein, Grün, Blau und Violett
• Ein Feld antippen öffnet die passende Garmin-Ansicht

Alles lässt sich direkt auf der Uhr anpassen: Zifferblatt gedrückt halten, Watchface wählen, Hairline auswählen und Anpassen. Keine Handy-App nötig.

**Neu in 1.4.0**

• Zwölf Looks: Railway-, Quartett-, Stäbe- oder klassisches Zifferblatt mit Dauphine-, Hairline- oder schwebenden Zeigern, wählbar als Stil im Watchface-Editor
• Feinere, leichtere Ziffern und schlankere Indizes
• Sauberere Zielbögen, die genau an der Zielmarke enden
• Neues Datenfeld unter dem Akku: Akku-Tage, Solar, Temperatur, Sonnenaufgang, Sonnenuntergang oder Benachrichtigungen
• Schriftzug und Digitalzeit ein- und ausblendbar (Editor: Datenfarbe)
• Die Digitalzeit zeigt jetzt nur Stunden und Minuten, das spart Akku

## Notes for the review

- Fonts: Garmin system vector fonts on device; bundled fallbacks Barlow Condensed, Jost and Rajdhani are under the SIL Open Font License (licence files in `resources/fonts/`).
- Permission `ComplicationSubscriber` is used to read the selected data fields and to open the matching native view on tap.

import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// Minimal dark analog face. Designed for 260/280 px MIP screens (fenix 8 Solar,
// fenix 9 Pro Solar, Enduro); colours stay inside the MIP 64-colour palette.
// On AMOLED (fenix 8 / 9) every pixel size scales with the screen and the
// always-on mode draws a reduced face with burn-in protection.
class FaceView extends WatchUi.WatchFace {

    const DEFAULT_ACCENT = 0xFF5500;

    // Field slots, also the complication ids in resources/configs/watchface.xml
    const SLOT_LEFT = 1;
    const SLOT_RIGHT = 2;
    const SLOT_TOP = 3;

    // Letter-spaced FĒNIX wordmark under the battery; monkey.jungle switches
    // it off on watches that aren't a fenix (Enduro).
    (:brand) const SHOW_BRAND = true;
    (:nobrand) const SHOW_BRAND = false;

    // Text: 0 = bundled bitmap fonts only, 1 = Garmin's Roboto Condensed
    // vector font where available. Dial numerals are always Jost Light.
    const TYPO = 1;

    // Looks (editor styles 1-9): dial 1 = batons, 2 = quartet, 3 = railway;
    // hands 1 = hairline, 4 = floating batons, 5 = dauphine.
    const DIAL_BATONS = 1;
    const DIAL_QUARTET = 2;
    const DIAL_RAILWAY = 3;
    const DIAL_CLASSIC = 4;
    const HANDS_HAIRLINE = 1;
    const HANDS_FLOATING = 4;
    const HANDS_DAUPHINE = 5;
    const DEFAULT_STYLE = 2;
    // Styles 13 to 16: each dial with the hairline hands and the week on an
    // arc around the 6 (not on the fenix 6, which cannot turn text).
    const WEEK_STYLES = 13;
    // Extra Classic styles in the existing phone Style selector.
    const STYLE_SOFT_HANDS = 17;
    const STYLE_ORBIT_SOLID = 18;
    // Battery arc over the 12 (radius as a fraction of the screen radius),
    // shown when data field 3 is set to the battery.
    const BATTERY_ARC_R = 0.58;
    // Week arc: degrees between two letters (10, so Monday sits under the
    // 7, Thursday under the 6 and Sunday under the 5) and the letter size
    // in design pixels.
    const WEEK_STEP = 10;
    const WEEK_SIZE = 11;

    // Complication types as plain numbers (same values as
    // Complications.COMPLICATION_TYPE_*): the fenix 6 has no Complications
    // module, and touching it there crashes the face.
    const CT_INVALID = 0;
    const CT_BATTERY = 1;
    const CT_STEPS = 2;
    const CT_CALORIES = 3;
    const CT_FLOORS_CLIMBED = 4;
    const CT_INTENSITY_MINUTES = 5;
    const CT_SUNRISE = 13;
    const CT_SUNSET = 14;
    const CT_NOTIFICATION_COUNT = 17;
    const CT_HEART_RATE = 18;
    const CT_RECOVERY_TIME = 21;
    const CT_STRESS = 22;
    const CT_BODY_BATTERY = 23;
    const CT_SOLAR_INPUT = 37;
    const CT_CURRENT_TEMPERATURE = 38;
    // The editor's "data colour" list doubles as a switch for the wordmark
    // and the small digital time; each entry is a distinct grey. The same
    // four again in orange tints also draw the progress bands of the arcs
    // in the accent colour.
    const SHOW_BOTH = 0xAAAAAA;
    const SHOW_LOGO = 0x999999;
    const SHOW_TIME = 0x888888;
    const SHOW_NONE = 0x555555;
    const SHOW_ARCS = 0xFF5500; // + 0 both, 1 logo, 2 time, 3 none

    // Stat numbers: 0 = Rajdhani (technical), 1 = Jost (like the wordmark).
    const STAT_FONT = 1;
    // Extra pixels between characters of the stat numbers.
    const STAT_TRACK = 2;

    private var _sleeping as Boolean = false;
    // AMOLED: pixel sizes scale with the screen (MIP: always 1.0, so the MIP
    // layout stays exactly as designed) and always-on needs burn-in care.
    private var _k as Float = 1.0;
    private var _burnIn as Boolean = false;

    // Colours of this frame, from themes/*/Theme.mc (see setPalette).
    private var BG as Number = Theme.BG;
    private var FG as Number = Theme.FG;
    private var DIM as Number = Theme.DIM;
    private var TRACK as Number = Theme.TRACK;
    private var _accent as Number = DEFAULT_ACCENT;

    // Configuration from the native watch face editor (defaults elsewhere).
    private var _accentChoice as Number = DEFAULT_ACCENT;
    private var _dial as Number = DIAL_RAILWAY;
    private var _hands as Number = HANDS_HAIRLINE;
    private var _softHands as Boolean = false;
    private var _orbitSolid as Boolean = false;
    // Week style chosen, and whether this frame draws it (the watch can).
    private var _weekStyle as Boolean = false;
    private var _weekOn as Boolean = false;
    // Week cache: day of month it was built for, initials, today's index.
    private var _weekDay as Number = -1;
    private var _weekLetters as Array<String> = [];
    private var _weekToday as Number = 0;
    private var _week as VectorFont?;
    private var _showLogo as Boolean = true;
    private var _showTime as Boolean = true;
    private var _arcsAccent as Boolean = false;
    // Complication type per slot, or null for an empty slot.
    private var _left as Number? = CT_RECOVERY_TIME as Number;
    private var _right as Number? = CT_STEPS as Number;
    // Small readout under the battery (battery days, solar, temperature, ...).
    private var _top as Number? = null;
    // Slot the editor is currently animating; the face leaves it out.
    private var _editingSlot as Number? = null;
    private var _data as FontType?;
    private var _date as FontType?;
    // Whether _date is Garmin's vector Roboto (else the bundled Jost bitmap).
    private var _dateVector as Boolean = false;
    private var _stat as FontType?;
    private var _dialLight as FontType?;
    private var _dialSmall as FontType?;
    private var _dialClassic as FontType?;
    private var _time as FontType?;

    function initialize() {
        WatchFace.initialize();
    }

    // Read the active configuration of the native editor, if this device has
    // one, else the settings from the Connect IQ phone app (fenix 6 / 7).
    function loadConfig() as Void {
        if (!(Application has :WatchFaceConfig)) {
            loadProperties();
            return;
        }
        applyConfig(Application.WatchFaceConfig.getSettings(null));
    }

    // Phone app settings carry the same codes as the editor (properties.xml).
    // Default without settings: Classic · Hairline.
    function loadProperties() as Void {
        applyStyle(prop("Style", 11));
        applyShow(prop("Show", SHOW_BOTH));
        _accentChoice = prop("Accent", DEFAULT_ACCENT);
        _left = fieldProp("LeftField", CT_RECOVERY_TIME);
        _right = fieldProp("RightField", CT_STEPS);
        _top = fieldProp("TopField", CT_INVALID);
        WatchUi.requestUpdate();
    }

    private function prop(key as String, fallback as Number) as Number {
        try {
            var v = Application.Properties.getValue(key);
            if (v instanceof Number) {
                return v;
            }
        } catch (e) {
        }
        return fallback;
    }

    private function fieldProp(key as String, fallback as Number) as Number? {
        var type = prop(key, fallback);
        return type == CT_INVALID ? null : type;
    }

    private function applyStyle(style as Number?) as Void {
        _softHands = style == STYLE_SOFT_HANDS;
        _orbitSolid = style == STYLE_ORBIT_SOLID;
        if (_softHands || _orbitSolid) {
            _dial = DIAL_CLASSIC;
            _hands = HANDS_HAIRLINE;
            _weekStyle = false;
            return;
        }
        if (style == null || style < 1 || style > WEEK_STYLES + 3) {
            style = DEFAULT_STYLE;
        }
        _weekStyle = style >= WEEK_STYLES;
        if (_weekStyle) {
            _dial = [DIAL_RAILWAY, DIAL_QUARTET, DIAL_BATONS, DIAL_CLASSIC][style - WEEK_STYLES];
            _hands = HANDS_HAIRLINE;
            return;
        }
        _dial = [DIAL_RAILWAY, DIAL_QUARTET, DIAL_BATONS, DIAL_CLASSIC][(style - 1) / 3];
        _hands = [HANDS_DAUPHINE, HANDS_HAIRLINE, HANDS_FLOATING][(style - 1) % 3];
    }

    private function applyShow(code as Number) as Void {
        _arcsAccent = code >= SHOW_ARCS && code <= SHOW_ARCS + 3;
        if (_arcsAccent) {
            code = [SHOW_BOTH, SHOW_LOGO, SHOW_TIME, SHOW_NONE][code - SHOW_ARCS];
        }
        _showLogo = code == SHOW_BOTH || code == SHOW_LOGO;
        _showTime = code == SHOW_BOTH || code == SHOW_TIME;
    }

    function applyConfig(cfg as Application.WatchFaceConfig.Settings?) as Void {
        if (cfg == null) {
            return;
        }
        applyStyle(cfg.styleId);

        var show = cfg.complicationColor;
        applyShow((show != null && show.color != null) ? show.color as Number : SHOW_BOTH);

        var accent = cfg.accentColor;
        _accentChoice = (accent != null && accent.color != null) ? accent.color as Number : DEFAULT_ACCENT;

        var list = cfg.complicationSettings;
        if (list != null) {
            for (var i = 0; i < list.size(); i++) {
                var ref = list[i];
                var id = ref.complicationId;
                var type = id == null ? null : id.getType() as Number;
                if (type == CT_INVALID) {
                    type = null;
                }
                if (ref.uniqueIdentifier == SLOT_LEFT) {
                    _left = type;
                } else if (ref.uniqueIdentifier == SLOT_RIGHT) {
                    _right = type;
                } else if (ref.uniqueIdentifier == SLOT_TOP) {
                    _top = type;
                }
            }
        }
        WatchUi.requestUpdate();
    }

    function setEditingSlot(slot as Number?) as Void {
        _editingSlot = slot;
        WatchUi.requestUpdate();
    }

    function slotType(slot as Number) as Number? {
        return slot == SLOT_LEFT ? _left : (slot == SLOT_RIGHT ? _right : _top);
    }

    // Design pixels (tuned on 260 px MIP) to screen pixels.
    function px(n as Numeric) as Number {
        return Math.round(n * _k).toNumber();
    }

    function onLayout(dc as Dc) as Void {
        loadConfig();
        var ds = System.getDeviceSettings();
        _burnIn = (ds has :requiresBurnInProtection) && ds.requiresBurnInProtection;
        if (_burnIn) {
            var sr = (dc.getWidth() < dc.getHeight() ? dc.getWidth() : dc.getHeight()) / 2.0;
            _k = sr / 130.0;
        }
        _data = WatchUi.loadResource(Rez.Fonts.Data) as FontResource;
        _date = WatchUi.loadResource(Rez.Fonts.Date) as FontResource;
        _stat = WatchUi.loadResource(Rez.Fonts.Stat) as FontResource;
        _dialLight = WatchUi.loadResource(Rez.Fonts.DialLight) as FontResource;
        _dialSmall = WatchUi.loadResource(Rez.Fonts.DialSmall) as FontResource;
        _dialClassic = _dialLight;

        // Garmin's own scalable system fonts, rasterised by the watch itself,
        // like its built-in faces. Roboto where the watch has no condensed cut
        // (Venu 3 / 3S); else the bitmap fonts above.
        if (TYPO > 0 && (Graphics has :getVectorFont)) {
            // Sizes are tuned for 260 px and grow with the screen (280 px: +8 %).
            var r = (dc.getWidth() < dc.getHeight() ? dc.getWidth() : dc.getHeight()) / 2.0;
            var k = r / 130.0;
            var txt = Graphics.getVectorFont({ :face => ["RobotoCondensedRegular", "RobotoRegular"], :size => (17 * k).toNumber() });
            var sm = Graphics.getVectorFont({ :face => ["RobotoCondensedRegular", "RobotoRegular"], :size => (15 * k).toNumber() });
            // The classic dial keeps the original Bionic numerals.
            var classic = Graphics.getVectorFont({
                :face => ["BionicSemiBold", "RobotoCondensedRegular"], :size => (24 * k).toNumber() });
            if (classic != null) { _dialClassic = classic; }
            if (txt != null) { _date = txt; _dateVector = true; }
            if (sm != null) { _data = sm; }
            _time = Graphics.getVectorFont({ :face => ["RobotoCondensedRegular", "RobotoRegular"], :size => (12 * k).toNumber() });
            _week = Graphics.getVectorFont({ :face => ["RobotoCondensedRegular", "RobotoRegular"], :size => (WEEK_SIZE * k).toNumber() });
        }
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var cy = h / 2;
        var r = (w < h ? w : h) / 2;

        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        var alwaysOn = _sleeping && _burnIn;
        setPalette(alwaysOn);
        dc.setColor(BG, BG);
        dc.clear();

        if (alwaysOn) {
            drawAlwaysOn(dc, cx, cy, r);
            return;
        }

        _weekOn = _weekStyle && _week != null && (dc has :drawAngledText);
        var softSeconds = 0.0;
        if (_softHands) {
            softSeconds = drawSoftHands(dc, cx, cy, r);
        }
        drawDial(dc, cx, cy, r);

        // Two data fields hugging the 9 and the 3: icon, value and a short
        // hairline arc where the value has a natural range.
        if (_editingSlot != SLOT_LEFT) {
            drawField(dc, SLOT_LEFT, _left);
        }
        if (_editingSlot != SLOT_RIGHT) {
            drawField(dc, SLOT_RIGHT, _right);
        }

        // Battery under the 12; with a readout under it the stack battery /
        // readout / wordmark spreads out a little to stay on the centre line.
        // With data field 3 set to the battery, the battery becomes an arc
        // over the 12 and its value takes the place of the battery symbol.
        var by = cy - (r * 0.40).toNumber();
        var top = _top != null && _top != CT_BATTERY;
        if (_top == CT_BATTERY) {
            drawBatteryArc(dc, cx, cy, r);
            if (_editingSlot != SLOT_TOP) {
                drawTop(dc);
            }
        } else if (top) {
            drawBattery(dc, cx, by - px(7));
            if (_editingSlot != SLOT_TOP) {
                drawTop(dc);
            }
        } else {
            drawBattery(dc, cx, by);
        }
        if (SHOW_BRAND && _showLogo) {
            drawBrand(dc, cx, by + px(top ? 24 : 21));
        }
        drawDate(dc, cx, cy + (r * 0.33).toNumber());
        if (_weekOn) {
            drawWeek(dc, cx, cy, r);
        }
        if (_orbitSolid) {
            drawOrbitSolid(dc, cx, cy, r);
        } else if (_softHands) {
            drawHairlineSecondsAndHub(dc, cx, cy, r, softSeconds);
        } else {
            drawHands(dc, cx, cy, r);
        }
    }

    // The theme's colours, or always the black ones on the AMOLED always-on
    // face: a white one would light the whole screen.
    private function setPalette(alwaysOn as Boolean) as Void {
        BG = alwaysOn ? 0x000000 : Theme.BG;
        FG = alwaysOn ? 0xFFFFFF : Theme.FG;
        DIM = alwaysOn ? 0xAAAAAA : Theme.DIM;
        TRACK = alwaysOn ? 0x555555 : Theme.TRACK;
        _accent = alwaysOn ? _accentChoice : Theme.accent(_accentChoice);
    }

    function onEnterSleep() as Void {
        _sleeping = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _sleeping = false;
        WatchUi.requestUpdate();
    }

    // ---- AMOLED always-on --------------------------------------------------

    // Reduced face for AMOLED always-on: hour marks, outlined hands, date and
    // HH:MM only, far below the 10 % lit-pixel limit. Everything drifts a few
    // pixels each minute so no pixel stays lit for long (burn-in protection).
    private function drawAlwaysOn(dc as Dc, cx as Number, cy as Number, r as Number) as Void {
        var t = System.getClockTime();
        var drift = [0, 2, 4, 2, 0, -2, -4, -2];
        cx += px(drift[t.min % 8]);
        cy += px(drift[(t.min + 2) % 8]);
        r -= px(4);

        for (var i = 0; i < 12; i++) {
            var a = i * Math.PI / 6.0;
            var quarter = (i % 3 == 0);
            var len = quarter ? r * 0.08 : r * 0.05;
            dc.setPenWidth(px(2));
            dc.setColor(quarter ? _accent : DIM, Graphics.COLOR_TRANSPARENT);
            var s = Math.sin(a);
            var c = Math.cos(a);
            var outer = r - px(2);
            var inner = outer - len;
            dc.drawLine(cx + s * inner, cy - c * inner, cx + s * outer, cy - c * outer);
        }

        // date and time, dimmed
        var y = cy + (r * 0.33).toNumber();
        var now = Time.now();
        var info = Gregorian.info(now, Time.FORMAT_MEDIUM);
        dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, y + px(8), _date,
            dayMonth(monthName(now), info.day as Number) + " " + info.year.format("%d"),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        if (_showTime) {
            drawSpaced(dc, cx, y + px(23), _time != null ? _time : _data, hhmm(t.hour, t.min), px(1));
        }

        // outlined hands: a white edge around a black core
        var minA = t.min / 60.0 * 2 * Math.PI;
        var hourA = ((t.hour % 12) + t.min / 60.0) / 12.0 * 2 * Math.PI;
        outlineHand(dc, cx, cy, hourA, r * 0.50, px(6));
        outlineHand(dc, cx, cy, minA, r * 0.80, px(4));

        dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, px(5));
        dc.setColor(BG, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, px(3));
    }

    private function outlineHand(dc as Dc, cx as Number, cy as Number, a as Float, len as Float, width as Number) as Void {
        var x2 = cx + Math.sin(a) * len;
        var y2 = cy - Math.cos(a) * len;
        var edge = px(1) > 1 ? px(1) : 1;
        capsule(dc, cx.toFloat(), cy.toFloat(), x2, y2, width + px(3), BG);
        capsule(dc, cx.toFloat(), cy.toFloat(), x2, y2, width, FG);
        capsule(dc, cx.toFloat(), cy.toFloat(), x2, y2, width - 2 * edge, BG);
    }

    // ---- dial -------------------------------------------------------------

    private function drawDial(dc as Dc, cx as Number, cy as Number, r as Number) as Void {
        if (_dial == DIAL_BATONS) {
            dialBatons(dc, cx, cy, r);
        } else if (_dial == DIAL_QUARTET) {
            dialQuartet(dc, cx, cy, r);
        } else if (_dial == DIAL_CLASSIC) {
            dialClassic(dc, cx, cy, r);
        } else {
            dialRailway(dc, cx, cy, r);
        }
    }

    // The original Hairline dial: fine minute ticks at the rim, white hour
    // ticks, accent quarters and all twelve numerals.
    private function dialClassic(dc as Dc, cx as Number, cy as Number, r as Number) as Void {
        var outer = r - px(2);
        for (var i = 0; i < 60; i++) {
            var major = (i % 5 == 0);
            var quarter = (i % 15 == 0);
            var len = quarter ? r * 0.09 : (major ? r * 0.07 : r * 0.035);
            radial(dc, cx, cy, i, 60, outer - len, outer, px(quarter ? 3 : 2),
                quarter ? _accent : (major ? FG : TRACK));
        }
        for (var h = 0; h < 12; h++) {
            numeral(dc, cx, cy, h == 0 ? 12 : h, r * 0.73, _dialClassic, FG);
        }
    }

    // 1 px lines: on the reflective MIP screen dark grey breaks up into dots,
    // so hairlines are light grey there; AMOLED keeps the darker grey.
    private function hairColor() as Number {
        return _burnIn ? TRACK : DIM;
    }

    // Radial line at a clock position (i of n), from radius r0 out to r1.
    private function radial(dc as Dc, cx as Number, cy as Number, i as Numeric, n as Number,
                            r0 as Numeric, r1 as Numeric, pen as Number, color as Number) as Void {
        var a = i * 2 * Math.PI / n;
        var s = Math.sin(a);
        var c = Math.cos(a);
        dc.setPenWidth(pen);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(cx + s * r0, cy - c * r0, cx + s * r1, cy - c * r1);
    }

    // Same, shifted sideways by `off` pixels (for double batons). The caller
    // sets the colour: Connect IQ 3.x allows at most 9 parameters.
    private function radialOff(dc as Dc, cx as Number, cy as Number, i as Numeric, n as Number,
                               r0 as Numeric, r1 as Numeric, off as Numeric, pen as Number) as Void {
        var a = i * 2 * Math.PI / n;
        var s = Math.sin(a);
        var c = Math.cos(a);
        var ox = c * off;
        var oy = s * off;
        dc.setPenWidth(pen);
        dc.drawLine(cx + s * r0 + ox, cy - c * r0 + oy, cx + s * r1 + ox, cy - c * r1 + oy);
    }

    private function numeral(dc as Dc, cx as Number, cy as Number, n as Number, d as Float,
                             font as FontType?, color as Number) as Void {
        var a = n * Math.PI / 6.0;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx + Math.sin(a) * d, cy - Math.cos(a) * d, font, n.toString(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function minuteTicks(dc as Dc, cx as Number, cy as Number, outer as Numeric, len as Numeric) as Void {
        for (var i = 0; i < 60; i++) {
            if (i % 5 != 0) {
                radial(dc, cx, cy, i, 60, outer - len, outer, px(1), hairColor());
            }
        }
    }

    // 1: no numerals, slim hour batons, a double baton at 12 in the accent.
    private function dialBatons(dc as Dc, cx as Number, cy as Number, r as Number) as Void {
        var outer = r - px(3);
        minuteTicks(dc, cx, cy, outer, r * 0.03);
        for (var h = 0; h < 12; h++) {
            if (h == 0) {
                dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
                radialOff(dc, cx, cy, 0, 12, outer - r * 0.13, outer, px(3), px(2));
                radialOff(dc, cx, cy, 0, 12, outer - r * 0.13, outer, -px(3), px(2));
            } else {
                radial(dc, cx, cy, h, 12, outer - (h % 3 == 0 ? r * 0.13 : r * 0.10), outer, px(2), FG);
            }
        }
    }

    // 2: light numerals at 12 / 3 / 6 / 9 only, slim batons in between.
    private function dialQuartet(dc as Dc, cx as Number, cy as Number, r as Number) as Void {
        var outer = r - px(3);
        minuteTicks(dc, cx, cy, outer, r * 0.03);
        for (var h = 0; h < 12; h++) {
            if (h % 3 == 0) {
                radial(dc, cx, cy, h, 12, outer - r * 0.05, outer, px(2), _accent);
                numeral(dc, cx, cy, h == 0 ? 12 : h, r * 0.76, _dialLight, FG);
            } else {
                // With the week the batons at 5 and 7 stop short like the
                // 6, leaving its first and last letter room (see drawWeek).
                var len = (_weekOn && (h == 5 || h == 7)) ? r * 0.05 : r * 0.09;
                radial(dc, cx, cy, h, 12, outer - len, outer, px(2), FG);
            }
        }
    }

    // 3: fine railway track with small light numerals inside.
    private function dialRailway(dc as Dc, cx as Number, cy as Number, r as Number) as Void {
        var outer = r - px(4);
        var inner = outer - r * 0.05;
        var hair = hairColor();
        dc.setPenWidth(px(1));
        dc.setColor(hair, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(cx, cy, outer);
        dc.drawCircle(cx, cy, inner);
        for (var i = 0; i < 60; i++) {
            if (i % 5 != 0) {
                radial(dc, cx, cy, i, 60, inner, outer, px(1), hair);
            }
        }
        // Hour ticks sit inside the track instead of crossing it. With the
        // week, those at 5, 6 and 7 step into the track, into the gap the
        // minute lines leave at every hour, and leave the ring inside to
        // its letters (see drawWeek).
        for (var h = 0; h < 12; h++) {
            var color = h % 3 == 0 ? _accent : FG;
            if (_weekOn && h >= 5 && h <= 7) {
                radial(dc, cx, cy, h, 12, inner + px(1), outer - px(1), px(2), color);
            } else {
                radial(dc, cx, cy, h, 12, inner - r * 0.07, inner - px(2), px(2), color);
            }
            numeral(dc, cx, cy, h == 0 ? 12 : h, r * 0.74, _dialSmall, DIM);
        }
    }

    // Hairline light-grey track with a white progress band. The band is a
    // filled polygon with square ends, so it keeps an even width and stops
    // exactly at the limit marks (a thick drawArc ends on whole degrees and
    // its round caps ran past the goal mark).
    // startClock/span are clock degrees (0 = 12 o'clock, clockwise).
    private function drawGauge(dc as Dc, cx as Number, cy as Number, rad as Float,
                               startClock as Number, span as Number, frac as Float, color as Number) as Void {
        var ri = rad.toNumber();
        var startG = norm(90 - startClock);

        // On the reflective MIP screen dark grey all but disappears, so the
        // track is light grey and the progress white.
        dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(px(1));
        dc.drawArc(cx, cy, ri, Graphics.ARC_CLOCKWISE, startG, norm(90 - startClock - span));

        // Fine limit marks across both ends; the goal end turns orange once reached.
        var m = px(3);
        limitTick(dc, cx, cy, startClock, rad - m, rad + m, DIM);
        limitTick(dc, cx, cy, startClock + span, rad - m, rad + m, frac >= 1.0 ? _accent : DIM);

        if (frac > 1.0) {
            frac = 1.0;
        }
        if (frac * span < 1.0) {
            return;
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        band(dc, cx, cy, rad, startClock, startClock + span * frac, 3 * _k);
    }

    // Ring segment between two clock angles (degrees), width w, square ends.
    private function band(dc as Dc, cx as Number, cy as Number, rad as Float,
                          from as Numeric, to as Numeric, w as Float) as Void {
        var steps = ((to - from).abs() / 2.5).toNumber() + 1;
        var ro = rad + w / 2.0;
        var ri = rad - w / 2.0;
        var pts = [];
        for (var i = 0; i <= steps; i++) {
            var a = Math.toRadians(from + (to - from) * i / steps.toFloat());
            pts.add([cx + Math.sin(a) * ro, cy - Math.cos(a) * ro]);
        }
        for (var i = steps; i >= 0; i--) {
            var a = Math.toRadians(from + (to - from) * i / steps.toFloat());
            pts.add([cx + Math.sin(a) * ri, cy - Math.cos(a) * ri]);
        }
        dc.fillPolygon(pts);
    }

    private function limitTick(dc as Dc, cx as Number, cy as Number, clockDeg as Numeric,
                               r0 as Float, r1 as Float, color as Number) as Void {
        var a = Math.toRadians(clockDeg);
        var s = Math.sin(a);
        var c = Math.cos(a);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(px(1));
        dc.drawLine(cx + s * r0, cy - c * r0, cx + s * r1, cy - c * r1);
    }


    // ---- data -------------------------------------------------------------

    // ---- configurable fields ---------------------------------------------

    // Centre of a field (the top slot: the readout under the battery).
    function fieldCenter(slot as Number) as [Number, Number] {
        var s = System.getDeviceSettings();
        var r = (s.screenWidth < s.screenHeight ? s.screenWidth : s.screenHeight) / 2;
        var off = (r * 0.40).toNumber();
        if (slot == SLOT_TOP) {
            // the battery value replaces the battery symbol when it is an arc
            return [s.screenWidth / 2, s.screenHeight / 2 - off + (_top == CT_BATTERY ? 0 : px(5))];
        }
        return [s.screenWidth / 2 + (slot == SLOT_LEFT ? -off : off), s.screenHeight / 2];
    }

    // Half width / half height of a slot's tap and editor area.
    function slotHalf(slot as Number) as [Number, Number] {
        return slot == SLOT_TOP ? [px(30), px(10)] : [px(30), px(34)];
    }

    // Draws one slot on its own (used by the editor animation).
    function drawSlot(dc as Dc, slot as Number) as Void {
        if (slot == SLOT_TOP) {
            drawTop(dc);
        } else {
            drawField(dc, slot, slotType(slot));
        }
    }

    // Readout under the battery, in the size of the side fields' values.
    function drawTop(dc as Dc) as Void {
        var text = topText();
        if (text == null) {
            return;
        }
        var c = fieldCenter(SLOT_TOP);
        drawSpaced(dc, c[0], c[1], _data, text, px(1));
    }

    private function topText() as String? {
        if (_top == null) {
            return null;
        }
        switch (_top) {
            case CT_BATTERY: {
                var stats = System.getSystemStats();
                if ((stats has :batteryInDays) && stats.batteryInDays != null) {
                    return stats.batteryInDays.toNumber().toString() + "d";
                }
                return stats.battery.toNumber().toString() + "%";
            }
            case CT_SOLAR_INPUT: {
                var v = complicationValue(_top as Number);
                return v == null ? "--" : v.toString() + "%";
            }
            case CT_CURRENT_TEMPERATURE: {
                var v = complicationValue(_top as Number);
                return v == null ? "--" : v.toString() + "°";
            }
        }
        return fieldData(_top as Number)[0] as String;
    }

    function drawField(dc as Dc, slot as Number, type as Number?) as Void {
        if (type == null) {
            return;
        }
        var w = dc.getWidth();
        var h = dc.getHeight();
        var r = (w < h ? w : h) / 2;
        var c = fieldCenter(slot);
        var data = fieldData(type);
        var frac = data[1];
        if (frac != null) {
            // right arc hugs the 3 (70 -> 110), left arc the 9 (250 -> 290);
            // a battery at 20 % and below in the accent colour
            var low = type == CT_BATTERY && (frac as Float) <= 0.2;
            drawGauge(dc, w / 2, h / 2, r * 0.61, slot == SLOT_LEFT ? 250 : 70, 40, frac as Float,
                      (_arcsAccent || low) ? _accent : FG);
        }
        drawIcon(dc, type, c[0], c[1] - px(9));
        drawStat(dc, c[0], c[1] + px(7), data[0] as String);
    }

    // [text, arc fraction or null]
    private function fieldData(type as Number) as [String, Float?] {
        var info = ActivityMonitor.getInfo();
        switch (type) {
            case CT_STEPS:
                return [formatSteps(info.steps), ratio(info.steps, info.stepGoal)];
            case CT_RECOVERY_TIME: {
                // Not on every watch (Venu 3 / 3S, Forerunner 645 Music):
                // reading it there crashes the face.
                var rec = (info has :timeToRecovery) ? info.timeToRecovery : null;
                if (rec == null) {
                    return ["--h", 0.0];
                }
                return [rec.toString() + "h", rec > 96 ? 1.0 : rec / 96.0];
            }
            case CT_HEART_RATE: {
                var act = Activity.getActivityInfo();
                var hr = act == null ? null : act.currentHeartRate;
                if (hr == null) {
                    hr = complicationValue(type);
                }
                if (hr == null) {
                    hr = lastHeartRate();
                }
                return [hr == null ? "--" : hr.toString(), null];
            }
            case CT_BODY_BATTERY:
            case CT_STRESS: {
                var v = complicationValue(type);
                return [v == null ? "--" : v.toString(), v == null ? 0.0 : ratio(v, 100)];
            }
            case CT_CALORIES:
                return [formatSteps(info.calories), null];
            case CT_FLOORS_CLIMBED: {
                var fl = (info has :floorsClimbed) ? info.floorsClimbed : null;
                var goal = (info has :floorsClimbedGoal) ? info.floorsClimbedGoal : null;
                return [fl == null ? "--" : fl.toString(), ratio(fl, goal)];
            }
            case CT_INTENSITY_MINUTES: {
                var wk = (info has :activeMinutesWeek) ? info.activeMinutesWeek : null;
                var mins = wk == null ? null : wk.total;
                var goal = (info has :activeMinutesWeekGoal) ? info.activeMinutesWeekGoal : null;
                return [mins == null ? "--" : mins.toString(), ratio(mins, goal)];
            }
            case CT_SUNRISE:
            case CT_SUNSET: {
                var secs = complicationValue(type);
                return [secs == null ? "--:--" : hhmm(secs / 3600, (secs % 3600) / 60), null];
            }
            case CT_NOTIFICATION_COUNT:
                return [System.getDeviceSettings().notificationCount.toString(), null];
            case CT_BATTERY: {
                // left or right: percent with its arc (at the top: days)
                var pct = System.getSystemStats().battery;
                return [pct.toNumber().toString() + "%", pct / 100.0];
            }
        }
        var v = complicationValue(type);
        return [v == null ? "--" : v.toString(), null];
    }

    // Latest sample of the wrist heart rate history. The fenix 6 has no
    // complications, and outside an activity getActivityInfo() is often empty.
    private function lastHeartRate() as Number? {
        if (!(ActivityMonitor has :getHeartRateHistory)) {
            return null;
        }
        var sample = ActivityMonitor.getHeartRateHistory(1, true).next();
        if (sample == null || sample.heartRate == null
                || sample.heartRate == ActivityMonitor.INVALID_HR_SAMPLE) {
            return null;
        }
        return sample.heartRate;
    }

    private function complicationValue(type as Number) as Number? {
        if (!(Toybox has :Complications)) {
            return null;
        }
        try {
            var v = Complications.getComplication(new Complications.Id(type as Complications.Type)).value;
            if (v instanceof Number) {
                return v;
            }
            if (v instanceof Float || v instanceof Double || v instanceof Long) {
                return v.toNumber();
            }
        } catch (e) {
        }
        return null;
    }

    // ---- icons ------------------------------------------------------------

    private function drawIcon(dc as Dc, type as Number, x as Number, y as Number) as Void {
        dc.setColor(FG, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(px(1));
        switch (type) {
            case CT_STEPS:
                drawFootprints(dc, x, y - px(1));
                break;
            case CT_RECOVERY_TIME:
                drawRecoveryIcon(dc, x, y);
                break;
            case CT_HEART_RATE:
                dc.fillCircle(x - px(3), y - px(2), px(3));
                dc.fillCircle(x + px(3), y - px(2), px(3));
                dc.fillPolygon([[x - px(6), y - px(1)], [x + px(6), y - px(1)], [x, y + px(5)]]);
                break;
            case CT_BODY_BATTERY:
                // upright battery with a lightning bolt
                dc.drawRoundedRectangle(x - px(4), y - px(5), px(9), px(12), px(2));
                dc.fillRectangle(x - px(1), y - px(7), px(3), px(2));
                dc.fillPolygon([[x + px(1), y - px(3)], [x - px(2), y + px(1)], [x, y + px(1)], [x - px(1), y + px(5)], [x + px(3), y], [x + px(1), y]]);
                break;
            case CT_STRESS:
                // small zig-zag wave
                dc.drawLine(x - px(7), y + px(1), x - px(4), y + px(1));
                dc.drawLine(x - px(4), y + px(1), x - px(2), y - px(4));
                dc.drawLine(x - px(2), y - px(4), x + px(1), y + px(5));
                dc.drawLine(x + px(1), y + px(5), x + px(3), y + px(1));
                dc.drawLine(x + px(3), y + px(1), x + px(7), y + px(1));
                break;
            case CT_CALORIES:
                // flame
                dc.fillPolygon([[x, y - px(7)], [x + px(4), y - px(2)], [x + px(5), y + px(2)], [x + px(3), y + px(5)], [x - px(3), y + px(5)],
                                [x - px(5), y + px(2)], [x - px(4), y - px(1)], [x - px(2), y + px(1)]]);
                break;
            case CT_BATTERY: {
                // battery on its side, filled to the charge
                dc.drawRoundedRectangle(x - px(7), y - px(4), px(13), px(9), px(2));
                dc.fillRectangle(x + px(6), y - px(2), px(2), px(5));
                var fill = (px(9) * System.getSystemStats().battery / 100.0 + 0.5).toNumber();
                if (fill > 0) {
                    dc.fillRectangle(x - px(5), y - px(2), fill, px(5));
                }
                break;
            }
            case CT_FLOORS_CLIMBED:
                // stairs
                dc.setPenWidth(px(2));
                dc.drawLine(x - px(6), y + px(5), x - px(6), y + px(1));
                dc.drawLine(x - px(6), y + px(1), x - px(2), y + px(1));
                dc.drawLine(x - px(2), y + px(1), x - px(2), y - px(3));
                dc.drawLine(x - px(2), y - px(3), x + px(2), y - px(3));
                dc.drawLine(x + px(2), y - px(3), x + px(2), y - px(7));
                dc.drawLine(x + px(2), y - px(7), x + px(6), y - px(7));
                break;
            case CT_INTENSITY_MINUTES:
                // lightning bolt
                dc.fillPolygon([[x + px(2), y - px(7)], [x - px(4), y + px(1)], [x, y + px(1)], [x - px(2), y + px(6)], [x + px(4), y - px(2)], [x, y - px(2)]]);
                break;
            case CT_SUNRISE:
            case CT_SUNSET: {
                // half sun on the horizon with a small chevron above
                dc.drawLine(x - px(7), y + px(4), x + px(8), y + px(4));
                dc.drawArc(x, y + px(4), px(4), Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
                var up = type == CT_SUNRISE;
                var ty = up ? y - px(6) : y - px(3);
                var dy = px(up ? 2 : -2);
                dc.drawLine(x - px(2), ty + dy, x, ty);
                dc.drawLine(x, ty, x + px(2), ty + dy);
                break;
            }
            case CT_NOTIFICATION_COUNT:
                // envelope
                dc.drawRectangle(x - px(6), y - px(4), px(13), px(9));
                dc.drawLine(x - px(6), y - px(4), x, y + px(1));
                dc.drawLine(x, y + px(1), x + px(6), y - px(4));
                break;
            default:
                dc.fillCircle(x, y, px(2));
        }
    }


    // Circular arrow around a small plus, like Garmin's recovery symbol.
    private function drawRecoveryIcon(dc as Dc, x as Number, y as Number) as Void {
        var rad = px(6);
        dc.setColor(FG, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(px(1));
        // open circle from 1 o'clock round to 11 o'clock (clockwise)
        dc.drawArc(x, y, rad, Graphics.ARC_CLOCKWISE, 60, 120);
        // arrowhead at the 11 o'clock end, pointing clockwise
        var a = Math.toRadians(-30);
        var ax = x + Math.sin(a) * rad;
        var ay = y - Math.cos(a) * rad;
        dc.fillPolygon([[ax + px(3), ay], [ax - px(1), ay - px(3)], [ax - px(1), ay + px(3)]]);
        // plus
        dc.drawLine(x - px(2), y, x + px(3), y);
        dc.drawLine(x, y - px(2), x, y + px(3));
    }

    private function drawFootprints(dc as Dc, x as Number, y as Number) as Void {
        dc.setColor(FG, Graphics.COLOR_TRANSPARENT);
        // two soles with separate heels, the right one a step ahead
        dc.fillEllipse(x - px(4), y + px(1), px(3), px(4));
        dc.fillEllipse(x - px(4), y + px(8), px(2), px(2));
        dc.fillEllipse(x + px(4), y - px(3), px(3), px(4));
        dc.fillEllipse(x + px(4), y + px(4), px(2), px(2));
    }

    // Letter-spaced "FĒNIX" in the small Jost, Seiko style. The macron over
    // the E is drawn by hand because the font only covers Latin-1.
    private function drawBrand(dc as Dc, x as Number, y as Number) as Void {
        var letters = ["F", "E", "N", "I", "X"];
        var track = px(3);
        var widths = new [letters.size()];
        var total = 0;
        for (var i = 0; i < letters.size(); i++) {
            widths[i] = dc.getTextWidthInPixels(letters[i], _data);
            total += widths[i];
        }
        total += track * (letters.size() - 1);

        dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
        var left = x - total / 2;
        var capTop = y - (dc.getFontHeight(_data) * 0.3).toNumber();
        for (var i = 0; i < letters.size(); i++) {
            dc.drawText(left, y, _data, letters[i], Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            if (i == 1) {
                dc.setPenWidth(px(1));
                dc.drawLine(left, capTop - px(3), left + widths[i], capTop - px(3));
            }
            left += widths[i] + track;
        }
    }

    // Slim horizontal pill with a small nub and four cells inside;
    // the cells turn to the accent colour when the battery runs low.
    // Battery arc: hairline track over the 12 (335 to 25 clock degrees) with
    // the charge as a band like the field gauges; in the accent colour at
    // 20 % and below, as the battery symbol does, or always with coloured arcs.
    private function drawBatteryArc(dc as Dc, cx as Number, cy as Number, r as Number) as Void {
        var pct = System.getSystemStats().battery;
        drawGauge(dc, cx, cy, r * BATTERY_ARC_R, 335, 50, pct / 100.0, (_arcsAccent || pct <= 20) ? _accent : FG);
    }

    private function drawBattery(dc as Dc, x as Number, y as Number) as Void {
        var pct = System.getSystemStats().battery;
        var bw = px(23);
        var bh = px(9);
        var top = y - bh / 2;

        var left = x - (bw + px(3)) / 2;

        dc.setColor(TRACK, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(px(1));
        dc.drawRoundedRectangle(left, top, bw, bh, px(3));
        dc.fillRoundedRectangle(left + bw + px(1), y - px(2), px(2), px(4), px(1));

        // four 4 px cells with 1 px gaps: roughly 25 / 50 / 75 / 100 %
        var cells = Math.ceil(pct / 25.0).toNumber();
        if (cells > 4) {
            cells = 4;
        }
        dc.setColor(pct <= 20 ? _accent : DIM, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < cells; i++) {
            dc.fillRectangle(left + px(2) + i * px(5), top + px(2), px(4), bh - px(4));
        }
    }

    // Weekday written out, then the date ("Dec 6 2026", "6. Dez 2026",
    // "6 déc. 2026", see dayMonth), then a small digital time. Seconds only
    // while awake: in low power the face redraws once a minute. With the
    // week around the 6 the weekday is there: only "DEC 6".
    private function drawDate(dc as Dc, x as Number, y as Number) as Void {
        var now = Time.now();
        var info = Gregorian.info(now, Time.FORMAT_MEDIUM);
        if (_weekOn) {
            dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
            // Some languages abbreviate with a full stop ("déc."): drop it.
            var month = monthName(now).toUpper();
            if (month.length() > 1 && month.substring(month.length() - 1, month.length()).equals(".")) {
                month = month.substring(0, month.length() - 1);
            }
            dc.drawText(x, y, _date, dayMonth(month, info.day as Number),
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            if (_showTime) {
                drawClock(dc, x, y + px(15));
            }
            return;
        }
        var day = weekdayName(now);
        dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y - px(9), _date, day,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(x, y + px(8), _date,
            dayMonth(monthName(now), info.day as Number) + " " + info.year.format("%d"),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        if (_showTime) {
            drawClock(dc, x, y + px(23));
        }
    }

    // Short month name in the watch's language, or in English where the
    // face's font cannot draw it (see drawable).
    private function monthName(now as Time.Moment) as String {
        var own = Gregorian.info(now, Time.FORMAT_MEDIUM).month as String;
        if (drawable(own, _dateVector)) {
            return own;
        }
        var m = Gregorian.info(now, Time.FORMAT_SHORT).month as Number;
        return ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][m - 1];
    }

    // Whether the face's text fonts can draw s: the bundled Jost bitmaps
    // (fenix 6) hold Latin-1 only, Garmin's vector Roboto also extended
    // Latin, Greek and Cyrillic. Chinese, Japanese, Korean, Hebrew, Arabic
    // or Thai would come out as boxes, so those fall back to English.
    private function drawable(s as String, vector as Boolean) as Boolean {
        var max = vector ? 0x052F : 0xFF;
        var cs = s.toCharArray();
        for (var i = 0; i < cs.size(); i++) {
            if (cs[i].toNumber() > max) {
                return false;
            }
        }
        return true;
    }

    // Day and month in the order the watch's language reads them: month
    // first in English, "6. Dez" in German, "6 déc." everywhere else.
    // Garmin does not tell apps the watch's date order, so the language
    // stands in for it.
    private function dayMonth(month as String, day as Number) as String {
        var lang = System.getDeviceSettings().systemLanguage;
        var d = day.format("%d");
        if (lang == System.LANGUAGE_ENG) {
            return month + " " + d;
        }
        if (lang == System.LANGUAGE_DEU) {
            return d + ". " + month;
        }
        return d + " " + month;
    }

    // Small digital time, hours and minutes.
    private function drawClock(dc as Dc, x as Number, y as Number) as Void {
        var t = System.getClockTime();
        drawSpaced(dc, x, y, _time != null ? _time : _data, hhmm(t.hour, t.min), px(1));
    }

    // Full weekday name. Garmin's long format still abbreviates on some
    // devices, so spell it out for German and English; every other language
    // takes the watch's own name, capitalised like ours.
    private function weekdayName(now as Time.Moment) as String {
        var lang = System.getDeviceSettings().systemLanguage;
        if (lang != System.LANGUAGE_ENG && lang != System.LANGUAGE_DEU) {
            var own = Gregorian.info(now, Time.FORMAT_LONG).day_of_week as String;
            if (drawable(own, _dateVector)) {
                return own.substring(0, 1).toUpper() + own.substring(1, own.length());
            }
        }
        var names = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
        if (lang == System.LANGUAGE_DEU) {
            names = ["Sonntag", "Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag"];
        }
        var dow = Gregorian.info(now, Time.FORMAT_SHORT).day_of_week as Number;
        return names[(dow - 1) % 7];
    }

    // Week styles: the week as initials ("M T W T F S S", localised by the
    // watch) on an arc around the 6; today in the accent colour, the other
    // days grey. Only drawn where the watch turns text (see _weekOn).
    private function drawWeek(dc as Dc, cx as Number, cy as Number, r as Number) as Void {
        var now = Time.now();
        var today = Gregorian.info(now, Time.FORMAT_SHORT);
        if (today.day != _weekDay) {
            _weekDay = today.day as Number;
            // Always Monday to Sunday, so the week fills 7 to 5 the same way.
            _weekToday = ((today.day_of_week as Number) - Gregorian.DAY_MONDAY + 7) % 7;
            _weekLetters = [];
            var own = "";
            for (var i = 0; i < 7; i++) {
                var m = now.add(new Time.Duration((i - _weekToday) * 86400));
                var name = Gregorian.info(m, Time.FORMAT_MEDIUM).day_of_week as String;
                _weekLetters.add(name.substring(0, 1).toUpper());
                own += _weekLetters[i];
            }
            // Scripts the font cannot draw (see drawable) get English
            // initials; a Chinese week would also start each day with 周.
            if (!drawable(own, true)) {
                _weekLetters = ["M", "T", "W", "T", "F", "S", "S"];
            }
        }
        // Seven letters between the numerals and the ticks, from under the 7
        // to under the 5 (Monday to Sunday, read left to right), each turned
        // with the ring like the ticks (top towards the centre).
        var font = _week as VectorFont;
        var d = weekRadius(r, capHalf(font));
        for (var i = 0; i < 7; i++) {
            var clock = weekClock(i);
            var a = Math.toRadians(clock);
            var x = cx + Math.sin(a) * d;
            var y = cy - Math.cos(a) * d;
            dc.setColor(i == _weekToday ? _accent : DIM, Graphics.COLOR_TRANSPARENT);
            // Lines fill whole pixels around their point (its centre is +0.5),
            // vector text centres on the point itself: shift by half a pixel
            // so the letters sit on the ticks' axis.
            dc.drawAngledText(x + 0.5, y + 0.5, font, _weekLetters[i],
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER, 180 - clock);
        }
    }

    // Clock angle (degrees, 0 = 12, clockwise) of letter i of the week; the
    // first letter sits left of the 6.
    private function weekClock(i as Number) as Number {
        return 180 + (3 - i) * WEEK_STEP;
    }

    // The week runs in the narrow ring between the numerals and the ticks,
    // centred in the gap at the 6: from the foot of the numeral 6 to where
    // the ink of the dial's mark at the 6 begins (a line reaches half its
    // pen width past its end). Batons has no numerals: there the letters
    // keep the same distance from the baton as elsewhere from the tick.
    private function weekRadius(r as Number, letterHalf as Float) as Float {
        var numR = 0.0;
        var numFont = null;
        var tick = 0.0;
        if (_dial == DIAL_QUARTET) {
            numR = r * 0.76;
            numFont = _dialLight;
            tick = r - px(3) - r * 0.05 - px(1);
        } else if (_dial == DIAL_RAILWAY) {
            numR = r * 0.74;
            numFont = _dialSmall;
            tick = r - px(4) - r * 0.05 - px(1);
        } else if (_dial == DIAL_BATONS) {
            return r - px(3) - r * 0.13 - px(1) - px(3) - letterHalf;
        } else {
            numR = r * 0.73;
            numFont = _dialClassic;
            tick = r - px(2) - r * 0.09 - px(3) / 2.0;
        }
        return (numR + capHalf(numFont) + tick) / 2.0;
    }

    // Half the cap height of a font, which is also how far a digit reaches
    // below a VCENTER point: text is centred on its line (ascent + descent)
    // and caps rise from the baseline about ascent - descent.
    private function capHalf(font as FontType?) as Float {
        return (Graphics.getFontAscent(font) - Graphics.getFontDescent(font)) / 2.0;
    }

    // ---- hands --------------------------------------------------------------

    // Paint the hour/minute hands before the dial and its data, with no masks.
    private function drawSoftHands(dc as Dc, cx as Number, cy as Number, r as Number) as Float {
        var t = System.getClockTime();
        var sec = _sleeping ? 0 : t.sec;
        var hourA = ((t.hour % 12) + t.min / 60.0) / 12.0 * 2 * Math.PI;
        var minA = (t.min + sec / 60.0) / 60.0 * 2 * Math.PI;
        haloSeg(dc, cx, cy, hourA, 0.0, r * 0.50, px(3), TRACK);
        haloSeg(dc, cx, cy, minA, 0.0, r * 0.82, px(2), TRACK);
        return t.sec / 60.0 * 2 * Math.PI;
    }

    // A shared lane between the numerals and ticks. At alignment a thin
    // border of the larger accent dot stays visible around the minute dot.
    private function drawOrbitSolid(dc as Dc, cx as Number, cy as Number, r as Number) as Void {
        var t = System.getClockTime();
        var radius = r * 0.85;
        var hp = pt(cx, cy, ((t.hour % 12) + t.min / 60.0) * Math.PI / 6.0, radius, 0.0);
        var mp = pt(cx, cy, t.min * Math.PI / 30.0, radius, 0.0);
        dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(hp[0], hp[1], px(5));
        dc.setColor(FG, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(mp[0], mp[1], px(3));
        // Preserve the cardinal accents. Seconds are a rim tick only while awake.
        if (!_sleeping && t.sec % 15 != 0) {
            radial(dc, cx, cy, t.sec, 60, r - px(4), r - px(2), px(2), _accent);
        }
    }

    private function drawHands(dc as Dc, cx as Number, cy as Number, r as Number) as Void {
        var t = System.getClockTime();
        // In low power the face redraws once a minute, so the minute hand
        // steps with it instead of sitting between two marks.
        var sec = _sleeping ? 0 : t.sec;
        var minA = (t.min + sec / 60.0) / 60.0 * 2 * Math.PI;
        var hourA = ((t.hour % 12) + t.min / 60.0) / 12.0 * 2 * Math.PI;
        drawHandStyle(dc, cx, cy, r, hourA, minA, t.sec / 60.0 * 2 * Math.PI);
    }

    // Capsule along angle a from radius r0 to r1 (negative r0 = tail).
    private function seg(dc as Dc, cx as Number, cy as Number, a as Float, r0 as Float, r1 as Float,
                         width as Number, color as Number) as Void {
        var s = Math.sin(a);
        var c = Math.cos(a);
        capsule(dc, cx + s * r0, cy - c * r0, cx + s * r1, cy - c * r1, width, color);
    }

    // Seg with a black halo so it stays clean over the dial.
    private function haloSeg(dc as Dc, cx as Number, cy as Number, a as Float, r0 as Float, r1 as Float,
                             width as Number, color as Number) as Void {
        seg(dc, cx, cy, a, r0, r1, width + px(3), BG);
        seg(dc, cx, cy, a, r0, r1, width, color);
    }

    private function hub(dc as Dc, cx as Number, cy as Number, outer as Number, inner as Number) as Void {
        dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, outer);
        dc.setColor(BG, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, inner);
    }

    // Point at radius d along angle a, shifted sideways by off.
    private function pt(cx as Number, cy as Number, a as Float, d as Float, off as Float) as [Float, Float] {
        var s = Math.sin(a);
        var c = Math.cos(a);
        return [cx + s * d + c * off, cy - c * d + s * off];
    }

    // Faceted dauphine: lit left half, dimmed right half, like light on a polished hand.
    private function dauphine(dc as Dc, cx as Number, cy as Number, a as Float, len as Float, hw as Float) as Void {
        var back = -hw * 1.2;
        var wide = len * 0.12;
        var h = px(2).toFloat();
        dc.setColor(BG, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([pt(cx, cy, a, back - h, 0.0), pt(cx, cy, a, wide, -hw - h),
                        pt(cx, cy, a, len + h, 0.0), pt(cx, cy, a, wide, hw + h)]);
        dc.setColor(FG, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([pt(cx, cy, a, back, 0.0), pt(cx, cy, a, wide, -hw), pt(cx, cy, a, len, 0.0)]);
        dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([pt(cx, cy, a, back, 0.0), pt(cx, cy, a, len, 0.0), pt(cx, cy, a, wide, hw)]);
    }

    private function drawHandStyle(dc as Dc, cx as Number, cy as Number, r as Number,
                                   hourA as Float, minA as Float, secA as Float) as Void {
        var showSec = !_sleeping;
        switch (_hands) {
            case 1: {
                // hairline: very slim hands, lollipop seconds
                haloSeg(dc, cx, cy, hourA, 0.0, r * 0.50, px(3), FG);
                haloSeg(dc, cx, cy, minA, 0.0, r * 0.82, px(2), FG);
                drawHairlineSecondsAndHub(dc, cx, cy, r, secA);
                break;
            }
            case 4: {
                // floating batons: hands start away from the centre, ring hub
                var gap = r * 0.09;
                haloSeg(dc, cx, cy, hourA, gap, r * 0.50, px(5), FG);
                haloSeg(dc, cx, cy, minA, gap, r * 0.80, px(3), FG);
                if (showSec) {
                    haloSeg(dc, cx, cy, secA, gap, r * 0.88, px(1), _accent);
                    var p = pt(cx, cy, secA, r * 0.80, 0.0);
                    dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
                    dc.fillCircle(p[0], p[1], px(3));
                }
                dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(px(2));
                dc.drawCircle(cx, cy, px(5));
                break;
            }
            default: {
                // dauphine: faceted tapered hands
                dauphine(dc, cx, cy, hourA, r * 0.50, px(6).toFloat());
                dauphine(dc, cx, cy, minA, r * 0.82, px(5).toFloat());
                if (showSec) {
                    haloSeg(dc, cx, cy, secA, -r * 0.18, r * 0.88, px(1), _accent);
                }
                hub(dc, cx, cy, px(4), px(1));
                break;
            }
        }
    }

    private function drawHairlineSecondsAndHub(dc as Dc, cx as Number, cy as Number, r as Number,
                                               secA as Float) as Void {
        if (!_sleeping) {
            haloSeg(dc, cx, cy, secA, -r * 0.18, r * 0.88, px(1), _accent);
            var p = pt(cx, cy, secA, r * 0.66, 0.0);
            dc.setColor(BG, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(p[0], p[1], px(5));
            dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(px(1));
            dc.drawCircle(p[0], p[1], px(4));
        }
        hub(dc, cx, cy, px(4), px(1));
    }

    private function capsule(dc as Dc, x1 as Float, y1 as Float, x2 as Float, y2 as Float,
                             width as Number, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(width);
        dc.drawLine(x1, y1, x2, y2);
        var rr = width / 2.0;
        dc.fillCircle(x1, y1, rr);
        dc.fillCircle(x2, y2, rr);
    }

    // ---- helpers ------------------------------------------------------------

    private function hhmm(hour as Number, min as Number) as String {
        if (!System.getDeviceSettings().is24Hour) {
            hour = hour % 12;
            if (hour == 0) {
                hour = 12;
            }
        }
        return hour.format("%02d") + ":" + min.format("%02d");
    }

    private function ratio(value as Number?, goal as Number?) as Float {
        if (value == null || goal == null || goal <= 0) {
            return 0.0;
        }
        var f = value.toFloat() / goal;
        return f > 1.0 ? 1.0 : f;
    }

    // Stat number, centred, drawn one character at a time with extra
    // tracking so it reads like the spaced FĒNIX wordmark.
    private function drawStat(dc as Dc, x as Number, y as Number, text as String) as Void {
        drawSpaced(dc, x, y, STAT_FONT == 0 ? _stat : _data, text, px(STAT_TRACK));
    }

    private function drawSpaced(dc as Dc, x as Number, y as Number, font as FontType?,
                                text as String, track as Number) as Void {
        var chars = text.toCharArray();
        var total = 0;
        for (var i = 0; i < chars.size(); i++) {
            total += dc.getTextWidthInPixels(chars[i].toString(), font);
        }
        total += track * (chars.size() - 1);
        var left = x - total / 2;
        dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < chars.size(); i++) {
            var c = chars[i].toString();
            dc.drawText(left, y, font, c, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            left += dc.getTextWidthInPixels(c, font) + track;
        }
    }

    // 7428 -> "7428", 10240 -> "10.2k", 123456 -> "123k"
    private function formatSteps(steps as Number?) as String {
        if (steps == null) {
            return "--";
        }
        if (steps < 10000) {
            return steps.toString();
        }
        if (steps < 100000) {
            return (steps / 1000.0).format("%.1f") + "k";
        }
        return (steps / 1000).toString() + "k";
    }

    private function norm(deg as Number) as Number {
        var d = deg % 360;
        return d < 0 ? d + 360 : d;
    }
}

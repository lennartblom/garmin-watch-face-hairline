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

    const BG = 0x000000;
    const FG = 0xFFFFFF;
    const DIM = 0xAAAAAA;
    const TRACK = 0x555555;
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
    // The editor's "data colour" list doubles as a switch for the wordmark
    // and the small digital time; each entry is a distinct grey.
    const SHOW_BOTH = 0xAAAAAA;
    const SHOW_LOGO = 0x999999;
    const SHOW_TIME = 0x888888;
    const SHOW_NONE = 0x555555;

    // Stat numbers: 0 = Rajdhani (technical), 1 = Jost (like the wordmark).
    const STAT_FONT = 1;
    // Extra pixels between characters of the stat numbers.
    const STAT_TRACK = 2;

    private var _sleeping as Boolean = false;
    // AMOLED: pixel sizes scale with the screen (MIP: always 1.0, so the MIP
    // layout stays exactly as designed) and always-on needs burn-in care.
    private var _k as Float = 1.0;
    private var _burnIn as Boolean = false;

    // Configuration from the native watch face editor (defaults elsewhere).
    private var _accent as Number = DEFAULT_ACCENT;
    private var _dial as Number = DIAL_RAILWAY;
    private var _hands as Number = HANDS_HAIRLINE;
    private var _showLogo as Boolean = true;
    private var _showTime as Boolean = true;
    // Complication type per slot, or null for an empty slot.
    private var _left as Number? = Complications.COMPLICATION_TYPE_RECOVERY_TIME as Number;
    private var _right as Number? = Complications.COMPLICATION_TYPE_STEPS as Number;
    // Small readout under the battery (battery days, solar, temperature, ...).
    private var _top as Number? = null;
    // Slot the editor is currently animating; the face leaves it out.
    private var _editingSlot as Number? = null;
    private var _data as FontType?;
    private var _date as FontType?;
    private var _stat as FontType?;
    private var _dialLight as FontType?;
    private var _dialSmall as FontType?;
    private var _dialClassic as FontType?;
    private var _time as FontType?;

    function initialize() {
        WatchFace.initialize();
    }

    // Read the active configuration of the native editor, if this device has one.
    function loadConfig() as Void {
        if (!(Application has :WatchFaceConfig)) {
            return;
        }
        applyConfig(Application.WatchFaceConfig.getSettings(null));
    }

    function applyConfig(cfg as Application.WatchFaceConfig.Settings?) as Void {
        if (cfg == null) {
            return;
        }
        var style = cfg.styleId;
        if (style == null || style < 1 || style > 12) {
            style = DEFAULT_STYLE;
        }
        _dial = [DIAL_RAILWAY, DIAL_QUARTET, DIAL_BATONS, DIAL_CLASSIC][(style - 1) / 3];
        _hands = [HANDS_DAUPHINE, HANDS_HAIRLINE, HANDS_FLOATING][(style - 1) % 3];

        var show = cfg.complicationColor;
        var code = (show != null && show.color != null) ? show.color as Number : SHOW_BOTH;
        _showLogo = code == SHOW_BOTH || code == SHOW_LOGO;
        _showTime = code == SHOW_BOTH || code == SHOW_TIME;

        var accent = cfg.accentColor;
        _accent = (accent != null && accent.color != null) ? accent.color as Number : DEFAULT_ACCENT;

        var list = cfg.complicationSettings;
        if (list != null) {
            for (var i = 0; i < list.size(); i++) {
                var ref = list[i];
                var id = ref.complicationId;
                var type = id == null ? null : id.getType() as Number;
                if (type == Complications.COMPLICATION_TYPE_INVALID) {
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
        // like its built-in faces. Falls back to the bitmap fonts above.
        if (TYPO > 0 && (Graphics has :getVectorFont)) {
            // Sizes are tuned for 260 px and grow with the screen (280 px: +8 %).
            var r = (dc.getWidth() < dc.getHeight() ? dc.getWidth() : dc.getHeight()) / 2.0;
            var k = r / 130.0;
            var txt = Graphics.getVectorFont({ :face => ["RobotoCondensedRegular"], :size => (17 * k).toNumber() });
            var sm = Graphics.getVectorFont({ :face => ["RobotoCondensedRegular"], :size => (15 * k).toNumber() });
            // The classic dial keeps the original Bionic numerals.
            var classic = Graphics.getVectorFont({
                :face => ["BionicSemiBold", "RobotoCondensedRegular"], :size => (24 * k).toNumber() });
            if (classic != null) { _dialClassic = classic; }
            if (txt != null) { _date = txt; }
            if (sm != null) { _data = sm; }
            _time = Graphics.getVectorFont({ :face => ["RobotoCondensedRegular"], :size => (12 * k).toNumber() });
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
        dc.setColor(BG, BG);
        dc.clear();

        if (_sleeping && _burnIn) {
            drawAlwaysOn(dc, cx, cy, r);
            return;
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
        var by = cy - (r * 0.40).toNumber();
        var top = _top != null;
        if (top) {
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
        drawHands(dc, cx, cy, r);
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
        var info = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, y + px(8), _date,
            info.year.format("%d") + " " + info.month.toString() + " " + info.day.format("%d"),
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

    // Same, shifted sideways by `off` pixels (for double batons).
    private function radialOff(dc as Dc, cx as Number, cy as Number, i as Numeric, n as Number,
                               r0 as Numeric, r1 as Numeric, off as Numeric, pen as Number, color as Number) as Void {
        var a = i * 2 * Math.PI / n;
        var s = Math.sin(a);
        var c = Math.cos(a);
        var ox = c * off;
        var oy = s * off;
        dc.setPenWidth(pen);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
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
                radialOff(dc, cx, cy, 0, 12, outer - r * 0.13, outer, px(3), px(2), _accent);
                radialOff(dc, cx, cy, 0, 12, outer - r * 0.13, outer, -px(3), px(2), _accent);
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
                radial(dc, cx, cy, h, 12, outer - r * 0.09, outer, px(2), FG);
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
        // Hour ticks sit inside the track instead of crossing it.
        for (var h = 0; h < 12; h++) {
            radial(dc, cx, cy, h, 12, inner - r * 0.07, inner - px(2), px(2), h % 3 == 0 ? _accent : FG);
            numeral(dc, cx, cy, h == 0 ? 12 : h, r * 0.74, _dialSmall, DIM);
        }
    }

    // Hairline light-grey track with a white progress band. The band is a
    // filled polygon with square ends, so it keeps an even width and stops
    // exactly at the limit marks (a thick drawArc ends on whole degrees and
    // its round caps ran past the goal mark).
    // startClock/span are clock degrees (0 = 12 o'clock, clockwise).
    private function drawGauge(dc as Dc, cx as Number, cy as Number, rad as Float,
                               startClock as Number, span as Number, frac as Float) as Void {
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
        dc.setColor(FG, Graphics.COLOR_TRANSPARENT);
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
            return [s.screenWidth / 2, s.screenHeight / 2 - off + px(5)];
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

    // Small readout under the battery.
    function drawTop(dc as Dc) as Void {
        var text = topText();
        if (text == null) {
            return;
        }
        var c = fieldCenter(SLOT_TOP);
        drawSpaced(dc, c[0], c[1], _time != null ? _time : _data, text, px(1));
    }

    private function topText() as String? {
        if (_top == null) {
            return null;
        }
        switch (_top) {
            case Complications.COMPLICATION_TYPE_BATTERY: {
                var stats = System.getSystemStats();
                if ((stats has :batteryInDays) && stats.batteryInDays != null) {
                    return stats.batteryInDays.toNumber().toString() + "d";
                }
                return stats.battery.toNumber().toString() + "%";
            }
            case Complications.COMPLICATION_TYPE_SOLAR_INPUT: {
                var v = complicationValue(_top as Number);
                return v == null ? "--" : v.toString() + "%";
            }
            case Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE: {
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
            // right arc hugs the 3 (70 -> 110), left arc the 9 (250 -> 290)
            drawGauge(dc, w / 2, h / 2, r * 0.61, slot == SLOT_LEFT ? 250 : 70, 40, frac as Float);
        }
        drawIcon(dc, type, c[0], c[1] - px(9));
        drawStat(dc, c[0], c[1] + px(7), data[0] as String);
    }

    // [text, arc fraction or null]
    private function fieldData(type as Number) as [String, Float?] {
        var info = ActivityMonitor.getInfo();
        switch (type) {
            case Complications.COMPLICATION_TYPE_STEPS:
                return [formatSteps(info.steps), ratio(info.steps, info.stepGoal)];
            case Complications.COMPLICATION_TYPE_RECOVERY_TIME: {
                var rec = info.timeToRecovery;
                if (rec == null) {
                    return ["--h", 0.0];
                }
                return [rec.toString() + "h", rec > 96 ? 1.0 : rec / 96.0];
            }
            case Complications.COMPLICATION_TYPE_HEART_RATE: {
                var hr = Activity.getActivityInfo().currentHeartRate;
                if (hr == null) {
                    hr = complicationValue(type);
                }
                return [hr == null ? "--" : hr.toString(), null];
            }
            case Complications.COMPLICATION_TYPE_BODY_BATTERY:
            case Complications.COMPLICATION_TYPE_STRESS: {
                var v = complicationValue(type);
                return [v == null ? "--" : v.toString(), v == null ? 0.0 : ratio(v, 100)];
            }
            case Complications.COMPLICATION_TYPE_CALORIES:
                return [formatSteps(info.calories), null];
            case Complications.COMPLICATION_TYPE_FLOORS_CLIMBED: {
                var fl = (info has :floorsClimbed) ? info.floorsClimbed : null;
                var goal = (info has :floorsClimbedGoal) ? info.floorsClimbedGoal : null;
                return [fl == null ? "--" : fl.toString(), ratio(fl, goal)];
            }
            case Complications.COMPLICATION_TYPE_INTENSITY_MINUTES: {
                var wk = (info has :activeMinutesWeek) ? info.activeMinutesWeek : null;
                var mins = wk == null ? null : wk.total;
                var goal = (info has :activeMinutesWeekGoal) ? info.activeMinutesWeekGoal : null;
                return [mins == null ? "--" : mins.toString(), ratio(mins, goal)];
            }
            case Complications.COMPLICATION_TYPE_SUNRISE:
            case Complications.COMPLICATION_TYPE_SUNSET: {
                var secs = complicationValue(type);
                return [secs == null ? "--:--" : hhmm(secs / 3600, (secs % 3600) / 60), null];
            }
            case Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT:
                return [System.getDeviceSettings().notificationCount.toString(), null];
        }
        var v = complicationValue(type);
        return [v == null ? "--" : v.toString(), null];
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
            case Complications.COMPLICATION_TYPE_STEPS:
                drawFootprints(dc, x, y - px(1));
                break;
            case Complications.COMPLICATION_TYPE_RECOVERY_TIME:
                drawRecoveryIcon(dc, x, y);
                break;
            case Complications.COMPLICATION_TYPE_HEART_RATE:
                dc.fillCircle(x - px(3), y - px(2), px(3));
                dc.fillCircle(x + px(3), y - px(2), px(3));
                dc.fillPolygon([[x - px(6), y - px(1)], [x + px(6), y - px(1)], [x, y + px(5)]]);
                break;
            case Complications.COMPLICATION_TYPE_BODY_BATTERY:
                // upright battery with a lightning bolt
                dc.drawRoundedRectangle(x - px(4), y - px(5), px(9), px(12), px(2));
                dc.fillRectangle(x - px(1), y - px(7), px(3), px(2));
                dc.fillPolygon([[x + px(1), y - px(3)], [x - px(2), y + px(1)], [x, y + px(1)], [x - px(1), y + px(5)], [x + px(3), y], [x + px(1), y]]);
                break;
            case Complications.COMPLICATION_TYPE_STRESS:
                // small zig-zag wave
                dc.drawLine(x - px(7), y + px(1), x - px(4), y + px(1));
                dc.drawLine(x - px(4), y + px(1), x - px(2), y - px(4));
                dc.drawLine(x - px(2), y - px(4), x + px(1), y + px(5));
                dc.drawLine(x + px(1), y + px(5), x + px(3), y + px(1));
                dc.drawLine(x + px(3), y + px(1), x + px(7), y + px(1));
                break;
            case Complications.COMPLICATION_TYPE_CALORIES:
                // flame
                dc.fillPolygon([[x, y - px(7)], [x + px(4), y - px(2)], [x + px(5), y + px(2)], [x + px(3), y + px(5)], [x - px(3), y + px(5)],
                                [x - px(5), y + px(2)], [x - px(4), y - px(1)], [x - px(2), y + px(1)]]);
                break;
            case Complications.COMPLICATION_TYPE_FLOORS_CLIMBED:
                // stairs
                dc.setPenWidth(px(2));
                dc.drawLine(x - px(6), y + px(5), x - px(6), y + px(1));
                dc.drawLine(x - px(6), y + px(1), x - px(2), y + px(1));
                dc.drawLine(x - px(2), y + px(1), x - px(2), y - px(3));
                dc.drawLine(x - px(2), y - px(3), x + px(2), y - px(3));
                dc.drawLine(x + px(2), y - px(3), x + px(2), y - px(7));
                dc.drawLine(x + px(2), y - px(7), x + px(6), y - px(7));
                break;
            case Complications.COMPLICATION_TYPE_INTENSITY_MINUTES:
                // lightning bolt
                dc.fillPolygon([[x + px(2), y - px(7)], [x - px(4), y + px(1)], [x, y + px(1)], [x - px(2), y + px(6)], [x + px(4), y - px(2)], [x, y - px(2)]]);
                break;
            case Complications.COMPLICATION_TYPE_SUNRISE:
            case Complications.COMPLICATION_TYPE_SUNSET: {
                // half sun on the horizon with a small chevron above
                dc.drawLine(x - px(7), y + px(4), x + px(8), y + px(4));
                dc.drawArc(x, y + px(4), px(4), Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
                var up = type == Complications.COMPLICATION_TYPE_SUNRISE;
                var ty = up ? y - px(6) : y - px(3);
                var dy = px(up ? 2 : -2);
                dc.drawLine(x - px(2), ty + dy, x, ty);
                dc.drawLine(x, ty, x + px(2), ty + dy);
                break;
            }
            case Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT:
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

    // Weekday written out, then "2026 Dec 6", then a small digital time.
    // Seconds only while awake: in low power the face redraws once a minute.
    private function drawDate(dc as Dc, x as Number, y as Number) as Void {
        var now = Time.now();
        var info = Gregorian.info(now, Time.FORMAT_MEDIUM);
        var day = weekdayName(Gregorian.info(now, Time.FORMAT_SHORT).day_of_week as Number);
        dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y - px(9), _date, day,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(x, y + px(8), _date,
            info.year.format("%d") + " " + info.month.toString() + " " + info.day.format("%d"),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        if (_showTime) {
            drawClock(dc, x, y + px(23));
        }
    }

    // Small digital time, hours and minutes.
    private function drawClock(dc as Dc, x as Number, y as Number) as Void {
        var t = System.getClockTime();
        drawSpaced(dc, x, y, _time != null ? _time : _data, hhmm(t.hour, t.min), px(1));
    }

    // Full weekday name. Garmin's long format still abbreviates on some
    // devices, so spell it out for German and English (1 = Sunday).
    private function weekdayName(dow as Number) as String {
        var names = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
        if (System.getDeviceSettings().systemLanguage == System.LANGUAGE_DEU) {
            names = ["Sonntag", "Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag"];
        }
        return names[(dow - 1) % 7];
    }

    // ---- hands --------------------------------------------------------------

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
                if (showSec) {
                    haloSeg(dc, cx, cy, secA, -r * 0.18, r * 0.88, px(1), _accent);
                    var p = pt(cx, cy, secA, r * 0.66, 0.0);
                    dc.setColor(BG, Graphics.COLOR_TRANSPARENT);
                    dc.fillCircle(p[0], p[1], px(5));
                    dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
                    dc.setPenWidth(px(1));
                    dc.drawCircle(p[0], p[1], px(4));
                }
                hub(dc, cx, cy, px(4), px(1));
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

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

    // Digital time modes (picked via the style in the watch face editor)
    const CLOCK_SECONDS = 0;
    const CLOCK_MINUTES = 1;
    const CLOCK_OFF = 2;

    // Field slots, also the complication ids in resources/configs/watchface.xml
    const SLOT_LEFT = 1;
    const SLOT_RIGHT = 2;

    // Letter-spaced FĒNIX wordmark under the battery; monkey.jungle switches
    // it off on watches that aren't a fenix (Enduro).
    (:brand) const SHOW_BRAND = true;
    (:nobrand) const SHOW_BRAND = false;

    // Typography: 0 = bundled bitmap fonts (Barlow / Jost),
    // 1 = Garmin system font Roboto Condensed, 2 = Bionic numerals + Roboto Condensed.
    const TYPO = 2;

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
    private var _clockMode as Number = CLOCK_SECONDS;
    private var _batteryDays as Boolean = false;
    // Complication type per slot, or null for an empty slot.
    private var _left as Number? = Complications.COMPLICATION_TYPE_RECOVERY_TIME as Number;
    private var _right as Number? = Complications.COMPLICATION_TYPE_STEPS as Number;
    // Slot the editor is currently animating; the face leaves it out.
    private var _editingSlot as Number? = null;
    private var _numerals as FontType?;
    private var _data as FontType?;
    private var _date as FontType?;
    private var _stat as FontType?;
    private var _time as FontType?;
    // Where the small digital time sits, so onPartialUpdate can redraw it.
    private var _timeX as Number = 0;
    private var _timeY as Number = 0;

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
        if (style == null || style < 1 || style > 6) {
            style = 1;
        }
        _clockMode = (style - 1) / 2;
        _batteryDays = (style - 1) % 2 == 1;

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
        return slot == SLOT_LEFT ? _left : _right;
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
        _numerals = WatchUi.loadResource(Rez.Fonts.Numerals) as FontResource;
        _data = WatchUi.loadResource(Rez.Fonts.Data) as FontResource;
        _date = WatchUi.loadResource(Rez.Fonts.Date) as FontResource;
        _stat = WatchUi.loadResource(Rez.Fonts.Stat) as FontResource;

        // Garmin's own scalable system fonts, rasterised by the watch itself,
        // like its built-in faces. Falls back to the bitmap fonts above.
        if (TYPO > 0 && (Graphics has :getVectorFont)) {
            // Sizes are tuned for 260 px and grow with the screen (280 px: +8 %).
            var r = (dc.getWidth() < dc.getHeight() ? dc.getWidth() : dc.getHeight()) / 2.0;
            var k = r / 130.0;
            var num = Graphics.getVectorFont({
                :face => TYPO == 2 ? ["BionicSemiBold", "RobotoCondensedRegular"] : ["RobotoCondensedRegular"],
                :size => (24 * k).toNumber() });
            var txt = Graphics.getVectorFont({ :face => ["RobotoCondensedRegular"], :size => (17 * k).toNumber() });
            var sm = Graphics.getVectorFont({ :face => ["RobotoCondensedRegular"], :size => (15 * k).toNumber() });
            if (num != null) { _numerals = num; }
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

        drawTicks(dc, cx, cy, r);
        drawNumerals(dc, cx, cy, r);

        // Two data fields hugging the 9 and the 3: icon, value and a short
        // hairline arc where the value has a natural range.
        if (_editingSlot != SLOT_LEFT) {
            drawField(dc, SLOT_LEFT, _left);
        }
        if (_editingSlot != SLOT_RIGHT) {
            drawField(dc, SLOT_RIGHT, _right);
        }

        // Battery under the 12; with battery days the stack battery / days /
        // wordmark spreads out a little so everything stays on the centre line.
        var by = cy - (r * 0.40).toNumber();
        var days = batteryDaysText();
        if (days != null) {
            drawBattery(dc, cx, by - px(7));
            drawSpaced(dc, cx, by + px(5), _time != null ? _time : _data, days, px(1));
        } else {
            drawBattery(dc, cx, by);
        }
        if (SHOW_BRAND) {
            drawBrand(dc, cx, by + px(days != null ? 24 : 21));
        }
        drawDate(dc, cx, cy + (r * 0.33).toNumber());
        drawHands(dc, cx, cy, r);
    }

    // Low power: the face only gets a full redraw once a minute, but the
    // system allows a tiny clipped redraw every second. Use it to keep the
    // seconds of the digital time ticking (handy as a shot timer). Hands that
    // pass through the box are redrawn inside the clip so they stay intact.
    function onPartialUpdate(dc as Dc) as Void {
        if (_clockMode != CLOCK_SECONDS || _burnIn) {
            return;
        }
        var font = _time != null ? _time : _data;
        var bw = dc.getTextWidthInPixels("00:00:00", font) + px(14);
        var bh = dc.getFontHeight(font) + px(2);
        dc.setClip(_timeX - bw / 2, _timeY - bh / 2, bw, bh);
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        dc.setColor(BG, BG);
        dc.clear();
        drawClock(dc, _timeX, _timeY);
        var w = dc.getWidth();
        var h = dc.getHeight();
        drawHands(dc, w / 2, h / 2, (w < h ? w : h) / 2);
        dc.clearClip();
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
        if (_clockMode != CLOCK_OFF) {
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

    private function drawTicks(dc as Dc, cx as Number, cy as Number, r as Number) as Void {
        for (var i = 0; i < 60; i++) {
            var a = i * Math.PI / 30.0;
            var major = (i % 5 == 0);
            var quarter = (i % 15 == 0);
            var len = quarter ? r * 0.09 : (major ? r * 0.07 : r * 0.035);
            dc.setPenWidth(px(quarter ? 3 : 2));
            dc.setColor(quarter ? _accent : (major ? FG : TRACK), Graphics.COLOR_TRANSPARENT);
            var s = Math.sin(a);
            var c = Math.cos(a);
            var outer = r - px(2);
            var inner = outer - len;
            dc.drawLine(cx + s * inner, cy - c * inner, cx + s * outer, cy - c * outer);
        }
    }

    private function drawNumerals(dc as Dc, cx as Number, cy as Number, r as Number) as Void {
        dc.setColor(FG, Graphics.COLOR_TRANSPARENT);
        var d = r * 0.73;
        for (var n = 1; n <= 12; n++) {
            var a = n * Math.PI / 6.0;
            dc.drawText(cx + Math.sin(a) * d, cy - Math.cos(a) * d, _numerals,
                n.toString(), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    // Hairline light-grey track with a white progress stroke and round ends.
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

        if (frac <= 0.0) {
            return;
        }
        var endClock = startClock + span * frac;
        dc.setColor(FG, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(px(3));
        if (frac > 0.02) {
            dc.drawArc(cx, cy, ri, Graphics.ARC_CLOCKWISE, startG, norm(90 - endClock.toNumber()));
        }
        dot(dc, cx, cy, startClock, rad, 1.5 * _k);
        dot(dc, cx, cy, endClock, rad, 1.5 * _k);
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

    private function dot(dc as Dc, cx as Number, cy as Number, clockDeg as Numeric, rad as Float, size as Float) as Void {
        var a = Math.toRadians(clockDeg);
        dc.fillCircle(cx + Math.sin(a) * rad, cy - Math.cos(a) * rad, size);
    }

    // ---- data -------------------------------------------------------------

    // ---- configurable fields ---------------------------------------------

    // Centre of a field and the clock angle where its arc starts.
    function fieldCenter(slot as Number) as [Number, Number] {
        var s = System.getDeviceSettings();
        var r = (s.screenWidth < s.screenHeight ? s.screenWidth : s.screenHeight) / 2;
        var off = (r * 0.40).toNumber();
        return [s.screenWidth / 2 + (slot == SLOT_LEFT ? -off : off), s.screenHeight / 2];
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

    // "12d" when the style asks for battery days and the device knows them.
    private function batteryDaysText() as String? {
        if (!_batteryDays) {
            return null;
        }
        var stats = System.getSystemStats();
        if (!(stats has :batteryInDays) || stats.batteryInDays == null) {
            return null;
        }
        return stats.batteryInDays.toNumber().toString() + "d";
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

        _timeX = x;
        _timeY = y + px(23);
        if (_clockMode != CLOCK_OFF) {
            drawClock(dc, _timeX, _timeY);
        }
    }

    // HH:MM:SS (kept alive in low power by onPartialUpdate) or just HH:MM.
    private function drawClock(dc as Dc, x as Number, y as Number) as Void {
        var t = System.getClockTime();
        var time = hhmm(t.hour, t.min);
        if (_clockMode == CLOCK_SECONDS) {
            time += ":" + t.sec.format("%02d");
        }
        drawSpaced(dc, x, y, _time != null ? _time : _data, time, px(1));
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
        // In low power the minute hand steps once a minute, so the partial
        // redraw inside the time box lines up with the rest of the hand.
        var sec = _sleeping ? 0 : t.sec;
        var minA = (t.min + sec / 60.0) / 60.0 * 2 * Math.PI;
        var hourA = ((t.hour % 12) + t.min / 60.0) / 12.0 * 2 * Math.PI;

        stick(dc, cx, cy, hourA, r * 0.50, 0.0, px(6), FG);
        stick(dc, cx, cy, minA, r * 0.80, 0.0, px(4), FG);

        if (!_sleeping) {
            var secA = t.sec / 60.0 * 2 * Math.PI;
            stick(dc, cx, cy, secA, r * 0.86, r * 0.16, px(2), _accent);
        }

        dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, px(5));
        dc.setColor(BG, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, px(2));
    }

    // A straight hand with round caps and a thin black halo, so it stays
    // clean over text and avoids the jagged corners of polygon hands.
    private function stick(dc as Dc, cx as Number, cy as Number, a as Float,
                           len as Float, tail as Float, width as Number, color as Number) as Void {
        var s = Math.sin(a);
        var c = Math.cos(a);
        var x1 = cx - s * tail;
        var y1 = cy + c * tail;
        var x2 = cx + s * len;
        var y2 = cy - c * len;

        capsule(dc, x1, y1, x2, y2, width + px(3), BG);
        capsule(dc, x1, y1, x2, y2, width, color);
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

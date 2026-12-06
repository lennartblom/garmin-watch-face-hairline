import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// Minimal dark analog face for 260x260 MIP screens (fenix 7 / fenix 8 Solar 47mm).
// Colours stay inside the MIP 64-colour palette so nothing gets dithered.
class FaceView extends WatchUi.WatchFace {

    const BG = 0x000000;
    const FG = 0xFFFFFF;
    const DIM = 0xAAAAAA;
    const TRACK = 0x555555;
    const ACCENT = 0xFF5500;

    // Wordmark under the battery. "fenix" is a Garmin trademark: fine on your
    // own watch, but switch it off before publishing to the Connect IQ Store.
    const SHOW_BRAND = true;

    // Typography: 0 = bundled bitmap fonts (Barlow / Jost),
    // 1 = Garmin system font Roboto Condensed, 2 = Bionic numerals + Roboto Condensed.
    const TYPO = 2;

    // Stat numbers: 0 = Rajdhani (technical), 1 = Jost (like the wordmark).
    const STAT_FONT = 1;
    // Extra pixels between characters of the stat numbers.
    const STAT_TRACK = 2;

    // 0 = fine block ring, 1 = hairline arc mirroring the steps
    const RECOVERY_STYLE = 1;

    private var _sleeping as Boolean = false;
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

    function onLayout(dc as Dc) as Void {
        _numerals = WatchUi.loadResource(Rez.Fonts.Numerals) as FontResource;
        _data = WatchUi.loadResource(Rez.Fonts.Data) as FontResource;
        _date = WatchUi.loadResource(Rez.Fonts.Date) as FontResource;
        _stat = WatchUi.loadResource(Rez.Fonts.Stat) as FontResource;

        // Garmin's own scalable system fonts, rasterised by the watch itself,
        // like its built-in faces. Falls back to the bitmap fonts above.
        if (TYPO > 0 && (Graphics has :getVectorFont)) {
            var num = Graphics.getVectorFont({
                :face => TYPO == 2 ? ["BionicSemiBold", "RobotoCondensedRegular"] : ["RobotoCondensedRegular"],
                :size => 24 });
            var txt = Graphics.getVectorFont({ :face => ["RobotoCondensedRegular"], :size => 17 });
            var sm = Graphics.getVectorFont({ :face => ["RobotoCondensedRegular"], :size => 15 });
            if (num != null) { _numerals = num; }
            if (txt != null) { _date = txt; }
            if (sm != null) { _data = sm; }
            _time = Graphics.getVectorFont({ :face => ["RobotoCondensedRegular"], :size => 12 });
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

        var info = ActivityMonitor.getInfo();

        drawTicks(dc, cx, cy, r);
        drawNumerals(dc, cx, cy, r);

        // Step goal: short hairline arc hugging the 3 (70 -> 110 degrees),
        // footprints icon and count tucked inside it.
        var steps = info.steps;
        drawGauge(dc, cx, cy, r * 0.61, 70, 40, ratio(steps, info.stepGoal));
        var sx = cx + (r * 0.40).toNumber();
        var sy = cy;
        drawFootprints(dc, sx, sy - 10);
        dc.setColor(FG, Graphics.COLOR_TRANSPARENT);
        drawStat(dc, sx, sy + 7, formatSteps(steps));

        // Recovery time, counting down from Garmin's 96 h maximum.
        var rec = info.timeToRecovery;
        var rx = cx - (r * 0.40).toNumber();
        if (RECOVERY_STYLE == 0) {
            drawRecovery(dc, rx, cy, 24, rec);
        } else {
            // mirror of the step arc: short hairline hugging the 9
            drawGauge(dc, cx, cy, r * 0.61, 250, 40, rec == null ? 0.0 : (rec > 96 ? 1.0 : rec / 96.0));
            drawRecoveryIcon(dc, rx, cy - 9);
            dc.setColor(FG, Graphics.COLOR_TRANSPARENT);
            drawStat(dc, rx, cy + 7, rec == null ? "--h" : rec.toString() + "h");
        }

        drawBattery(dc, cx - 13, cy - (r * 0.40).toNumber());
        if (SHOW_BRAND) {
            drawBrand(dc, cx, cy - (r * 0.40).toNumber() + 21);
        }
        drawDate(dc, cx, cy + (r * 0.33).toNumber());
        drawHands(dc, cx, cy, r);
    }

    // Low power: the face only gets a full redraw once a minute, but the
    // system allows a tiny clipped redraw every second. Use it to keep the
    // seconds of the digital time ticking (handy as a shot timer). Hands that
    // pass through the box are redrawn inside the clip so they stay intact.
    function onPartialUpdate(dc as Dc) as Void {
        var font = _time != null ? _time : _data;
        var bw = dc.getTextWidthInPixels("00:00:00", font) + 14;
        var bh = dc.getFontHeight(font) + 2;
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

    // ---- dial -------------------------------------------------------------

    private function drawTicks(dc as Dc, cx as Number, cy as Number, r as Number) as Void {
        for (var i = 0; i < 60; i++) {
            var a = i * Math.PI / 30.0;
            var major = (i % 5 == 0);
            var quarter = (i % 15 == 0);
            var len = quarter ? r * 0.09 : (major ? r * 0.07 : r * 0.035);
            dc.setPenWidth(quarter ? 3 : 2);
            dc.setColor(quarter ? ACCENT : (major ? FG : TRACK), Graphics.COLOR_TRANSPARENT);
            var s = Math.sin(a);
            var c = Math.cos(a);
            var outer = r - 2;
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
        dc.setPenWidth(1);
        dc.drawArc(cx, cy, ri, Graphics.ARC_CLOCKWISE, startG, norm(90 - startClock - span));

        // Fine limit marks across both ends; the goal end turns orange once reached.
        limitTick(dc, cx, cy, startClock, rad - 3, rad + 3, DIM);
        limitTick(dc, cx, cy, startClock + span, rad - 3, rad + 3, frac >= 1.0 ? ACCENT : DIM);

        if (frac <= 0.0) {
            return;
        }
        var endClock = startClock + span * frac;
        dc.setColor(FG, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        if (frac > 0.02) {
            dc.drawArc(cx, cy, ri, Graphics.ARC_CLOCKWISE, startG, norm(90 - endClock.toNumber()));
        }
        dot(dc, cx, cy, startClock, rad, 1.5);
        dot(dc, cx, cy, endClock, rad, 1.5);
    }

    private function limitTick(dc as Dc, cx as Number, cy as Number, clockDeg as Numeric,
                               r0 as Float, r1 as Float, color as Number) as Void {
        var a = Math.toRadians(clockDeg);
        var s = Math.sin(a);
        var c = Math.cos(a);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawLine(cx + s * r0, cy - c * r0, cx + s * r1, cy - c * r1);
    }

    private function dot(dc as Dc, cx as Number, cy as Number, clockDeg as Numeric, rad as Float, size as Float) as Void {
        var a = Math.toRadians(clockDeg);
        dc.fillCircle(cx + Math.sin(a) * rad, cy - Math.cos(a) * rad, size);
    }

    // ---- data -------------------------------------------------------------

    // Small radial subdial: 270 degrees of short segments (open at the
    // bottom), lit orange up to the goal, with a bolt icon and the value.
    // 10 slim rounded blocks along a 270 degree ring (7:30 -> 4:30), open at
    // the bottom. Lit blocks show how much of the 96 h maximum is left.
    private function drawRecovery(dc as Dc, x as Number, y as Number, rad as Number,
                                  hours as Number?) as Void {
        var segs = 10;
        var gap = 14.0;
        var seg = (270.0 - gap * (segs - 1)) / segs;
        var rr = rad.toFloat();
        var h = hours == null ? 0 : hours;
        var lit = Math.ceil(h * segs / 96.0).toNumber();
        if (lit > segs) {
            lit = segs;
        }
        dc.setPenWidth(2);
        for (var i = 0; i < segs; i++) {
            var s0 = 225.0 + i * (seg + gap);
            var s1 = s0 + seg;
            dc.setColor(i < lit ? DIM : TRACK, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(x, y, rad, Graphics.ARC_CLOCKWISE,
                norm((90 - s0).toNumber()), norm((90 - s1).toNumber()));
            dot(dc, x, y, s0, rr, 1.0);
            dot(dc, x, y, s1, rr, 1.0);
        }

        drawRecoveryIcon(dc, x, y - 7);
        dc.setColor(FG, Graphics.COLOR_TRANSPARENT);
        drawStat(dc, x, y + 8, hours == null ? "--h" : h.toString() + "h");
    }

    // ---- icons ------------------------------------------------------------

    // Circular arrow around a small plus, like Garmin's recovery symbol.
    private function drawRecoveryIcon(dc as Dc, x as Number, y as Number) as Void {
        var rad = 6;
        dc.setColor(FG, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        // open circle from 1 o'clock round to 11 o'clock (clockwise)
        dc.drawArc(x, y, rad, Graphics.ARC_CLOCKWISE, 60, 120);
        // arrowhead at the 11 o'clock end, pointing clockwise
        var a = Math.toRadians(-30);
        var ax = x + Math.sin(a) * rad;
        var ay = y - Math.cos(a) * rad;
        dc.fillPolygon([[ax + 3, ay], [ax - 1, ay - 3], [ax - 1, ay + 3]]);
        // plus
        dc.drawLine(x - 2, y, x + 3, y);
        dc.drawLine(x, y - 2, x, y + 3);
    }

    private function drawFootprints(dc as Dc, x as Number, y as Number) as Void {
        dc.setColor(FG, Graphics.COLOR_TRANSPARENT);
        // two soles with separate heels, the right one a step ahead
        dc.fillEllipse(x - 4, y + 1, 3, 4);
        dc.fillEllipse(x - 4, y + 8, 2, 2);
        dc.fillEllipse(x + 4, y - 3, 3, 4);
        dc.fillEllipse(x + 4, y + 4, 2, 2);
    }

    // Letter-spaced "FĒNIX" in the small Jost, Seiko style. The macron over
    // the E is drawn by hand because the font only covers Latin-1.
    private function drawBrand(dc as Dc, x as Number, y as Number) as Void {
        var letters = ["F", "E", "N", "I", "X"];
        var track = 3;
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
                dc.setPenWidth(1);
                dc.drawLine(left, capTop - 3, left + widths[i], capTop - 3);
            }
            left += widths[i] + track;
        }
    }

    // Slim horizontal pill with a small nub and four cells inside;
    // the cells turn orange when the battery runs low. No numbers.
    private function drawBattery(dc as Dc, left as Number, y as Number) as Void {
        var pct = System.getSystemStats().battery;
        var bw = 23;
        var bh = 9;
        var top = y - bh / 2;

        dc.setColor(TRACK, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawRoundedRectangle(left, top, bw, bh, 3);
        dc.fillRoundedRectangle(left + bw + 1, y - 2, 2, 4, 1);

        // four 4 px cells with 1 px gaps: roughly 25 / 50 / 75 / 100 %
        var cells = Math.ceil(pct / 25.0).toNumber();
        if (cells > 4) {
            cells = 4;
        }
        dc.setColor(pct <= 20 ? ACCENT : DIM, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < cells; i++) {
            dc.fillRectangle(left + 2 + i * 5, top + 2, 4, bh - 4);
        }
    }

    // Weekday written out, then "2026 Dec 6", then a small digital time.
    // Seconds only while awake: in low power the face redraws once a minute.
    private function drawDate(dc as Dc, x as Number, y as Number) as Void {
        var now = Time.now();
        var info = Gregorian.info(now, Time.FORMAT_MEDIUM);
        var day = weekdayName(Gregorian.info(now, Time.FORMAT_SHORT).day_of_week as Number);
        dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y - 9, _date, day,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(x, y + 8, _date,
            info.year.format("%d") + " " + info.month.toString() + " " + info.day.format("%d"),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        _timeX = x;
        _timeY = y + 23;
        drawClock(dc, _timeX, _timeY);
    }

    // HH:MM:SS, always with seconds (kept alive in low power by onPartialUpdate).
    private function drawClock(dc as Dc, x as Number, y as Number) as Void {
        var t = System.getClockTime();
        var hour = t.hour;
        if (!System.getDeviceSettings().is24Hour) {
            hour = hour % 12;
            if (hour == 0) {
                hour = 12;
            }
        }
        var time = hour.format("%02d") + ":" + t.min.format("%02d") + ":" + t.sec.format("%02d");
        drawSpaced(dc, x, y, _time != null ? _time : _data, time, 1);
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

        stick(dc, cx, cy, hourA, r * 0.50, 0.0, 6, FG);
        stick(dc, cx, cy, minA, r * 0.80, 0.0, 4, FG);

        if (!_sleeping) {
            var secA = t.sec / 60.0 * 2 * Math.PI;
            stick(dc, cx, cy, secA, r * 0.86, r * 0.16, 2, ACCENT);
        }

        dc.setColor(ACCENT, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, 5);
        dc.setColor(BG, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, 2);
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

        capsule(dc, x1, y1, x2, y2, width + 3, BG);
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
        drawSpaced(dc, x, y, STAT_FONT == 0 ? _stat : _data, text, STAT_TRACK);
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

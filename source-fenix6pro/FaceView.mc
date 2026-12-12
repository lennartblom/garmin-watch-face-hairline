import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// Hairline analog face adapted for the 260 px fēnix 6 Sapphire.
class FaceView extends WatchUi.WatchFace {

    const BG = 0x000000;
    const FG = 0xFFFFFF;
    const DIM = 0xAAAAAA;
    const TRACK = 0x555555;
    const DEFAULT_ACCENT = 0xFF5500;

    const SLOT_LEFT = 1;
    const SLOT_RIGHT = 2;
    const FIELD_RECOVERY = 1;
    const FIELD_STEPS = 2;

    const STAT_FONT = 1;
    // Extra pixels between characters of the stat numbers.
    const STAT_TRACK = 2;

    private var _sleeping as Boolean = false;
    private var _k as Float = 1.0;
    private var _accent as Number = DEFAULT_ACCENT;
    private var _numerals as FontType?;
    private var _data as FontType?;
    private var _date as FontType?;
    private var _stat as FontType?;

    function initialize() {
        WatchFace.initialize();
    }

    // Design pixels (tuned on 260 px MIP) to screen pixels.
    function px(n as Numeric) as Number {
        return Math.round(n * _k).toNumber();
    }

    function onLayout(dc as Dc) as Void {
        _numerals = WatchUi.loadResource(Rez.Fonts.Numerals) as FontResource;
        _data = WatchUi.loadResource(Rez.Fonts.Data) as FontResource;
        _date = WatchUi.loadResource(Rez.Fonts.Date) as FontResource;
        _stat = WatchUi.loadResource(Rez.Fonts.Stat) as FontResource;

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

        drawTicks(dc, cx, cy, r);
        drawNumerals(dc, cx, cy, r);
        drawField(dc, SLOT_LEFT, FIELD_RECOVERY);
        drawField(dc, SLOT_RIGHT, FIELD_STEPS);

        var by = cy - (r * 0.40).toNumber();
        drawBattery(dc, cx, by);
        drawBrand(dc, cx, by + px(21));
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
        if (type == FIELD_STEPS) {
            return [formatSteps(info.steps), ratio(info.steps, info.stepGoal)];
        }
        var rec = (info has :timeToRecovery) ? info.timeToRecovery : null;
        if (rec == null || rec < 0) {
            return ["--h", null];
        }
        return [rec.toString() + "h", ratio(rec, 96)];
    }

    private function drawIcon(dc as Dc, type as Number, x as Number, y as Number) as Void {
        dc.setColor(FG, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(px(1));
        if (type == FIELD_STEPS) {
            drawFootprints(dc, x, y);
        } else {
            drawRecoveryIcon(dc, x, y);
        }
    }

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

        drawClock(dc, x, y + px(25));
    }

    // Digital time updates once a minute in low power.
    private function drawClock(dc as Dc, x as Number, y as Number) as Void {
        var t = System.getClockTime();
        drawSpaced(dc, x, y, _data, hhmm(t.hour, t.min), px(1));
    }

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
        // In low power, advance the minute hand once a minute.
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

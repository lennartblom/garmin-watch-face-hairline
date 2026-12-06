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

    private var _sleeping as Boolean = false;
    private var _numerals as FontResource?;
    private var _data as FontResource?;
    private var _small as FontResource?;

    function initialize() {
        WatchFace.initialize();
    }

    function onLayout(dc as Dc) as Void {
        _numerals = WatchUi.loadResource(Rez.Fonts.Numerals) as FontResource;
        _data = WatchUi.loadResource(Rez.Fonts.Data) as FontResource;
        _small = WatchUi.loadResource(Rez.Fonts.Small) as FontResource;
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
        drawFootprints(dc, sx, sy - 11);
        dc.setColor(FG, Graphics.COLOR_TRANSPARENT);
        dc.drawText(sx, sy + 8, _small, steps == null ? "--" : steps.toString(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Recovery time: ring of 10 blocks counting down from Garmin's
        // 96 h maximum, with a recovery icon and the hours in the middle.
        drawRecovery(dc, cx - (r * 0.40).toNumber(), cy, 26, info.timeToRecovery);

        drawBattery(dc, cx - 10, cy - (r * 0.40).toNumber());
        drawDate(dc, cx, cy + (r * 0.37).toNumber());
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

    // Hairline dark-grey track with a light-grey progress stroke and round ends.
    // startClock/span are clock degrees (0 = 12 o'clock, clockwise).
    private function drawGauge(dc as Dc, cx as Number, cy as Number, rad as Float,
                               startClock as Number, span as Number, frac as Float) as Void {
        var ri = rad.toNumber();
        var startG = norm(90 - startClock);

        dc.setColor(TRACK, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawArc(cx, cy, ri, Graphics.ARC_CLOCKWISE, startG, norm(90 - startClock - span));

        // Fine limit marks across both ends; the goal end turns orange once reached.
        limitTick(dc, cx, cy, startClock, rad - 3, rad + 3, TRACK);
        limitTick(dc, cx, cy, startClock + span, rad - 3, rad + 3, frac >= 1.0 ? ACCENT : TRACK);

        if (frac <= 0.0) {
            return;
        }
        var endClock = startClock + span * frac;
        dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        if (frac > 0.02) {
            dc.drawArc(cx, cy, ri, Graphics.ARC_CLOCKWISE, startG, norm(90 - endClock.toNumber()));
        }
        dot(dc, cx, cy, startClock, rad, 1.0);
        dot(dc, cx, cy, endClock, rad, 1.0);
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
        var gap = 16.0;
        var seg = (270.0 - gap * (segs - 1)) / segs;
        var rr = rad.toFloat();
        var h = hours == null ? 0 : hours;
        var lit = Math.ceil(h * segs / 96.0).toNumber();
        if (lit > segs) {
            lit = segs;
        }
        dc.setPenWidth(3);
        for (var i = 0; i < segs; i++) {
            var s0 = 225.0 + i * (seg + gap);
            var s1 = s0 + seg;
            dc.setColor(i < lit ? DIM : TRACK, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(x, y, rad, Graphics.ARC_CLOCKWISE,
                norm((90 - s0).toNumber()), norm((90 - s1).toNumber()));
            dot(dc, x, y, s0, rr, 1.5);
            dot(dc, x, y, s1, rr, 1.5);
        }
        limitTick(dc, x, y, 225, rr + 3, rr + 7, TRACK);
        limitTick(dc, x, y, 135, rr + 3, rr + 7, TRACK);

        drawRecoveryIcon(dc, x, y - 7);
        dc.setColor(FG, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y + 9, _small, hours == null ? "-- hr" : h.toString() + " hr",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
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

    // Slim horizontal pill: thin outline, a small nub, and a fill bar
    // that turns orange when the battery runs low. No numbers.
    private function drawBattery(dc as Dc, left as Number, y as Number) as Void {
        var pct = System.getSystemStats().battery;
        var bw = 18;
        var bh = 9;
        var top = y - bh / 2;

        dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawRoundedRectangle(left, top, bw, bh, 3);
        dc.fillRoundedRectangle(left + bw + 1, y - 2, 2, 4, 1);

        var inner = bw - 4;
        var fill = (inner * pct / 100.0 + 0.5).toNumber();
        if (fill < 1 && pct > 0) {
            fill = 1;
        }
        if (fill > 0) {
            dc.setColor(pct <= 20 ? ACCENT : FG, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(left + 2, top + 2, fill, bh - 4, 1);
        }
    }

    // Two quiet lines: weekday, then "2026 Nov 19".
    private function drawDate(dc as Dc, x as Number, y as Number) as Void {
        var info = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        dc.setColor(FG, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y - 7, _data, info.day_of_week.toString(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(x, y + 7, _data,
            info.year.format("%d") + " " + info.month.toString() + " " + info.day.format("%d"),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // ---- hands --------------------------------------------------------------

    private function drawHands(dc as Dc, cx as Number, cy as Number, r as Number) as Void {
        var t = System.getClockTime();
        var minA = (t.min + t.sec / 60.0) / 60.0 * 2 * Math.PI;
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

    private function norm(deg as Number) as Number {
        var d = deg % 360;
        return d < 0 ? d + 360 : d;
    }
}

import Toybox.Complications;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Touch on the face opens the matching native view, like Garmin's own faces:
// steps, recovery, battery, date -> calendar, small digital time -> sunrise.
// The tap areas sit over the elements FaceView draws; nothing is visible.
class FaceDelegate extends WatchUi.WatchFaceDelegate {

    function initialize() {
        WatchFaceDelegate.initialize();
    }

    function onPress(clickEvent as WatchUi.ClickEvent) as Boolean {
        var xy = clickEvent.getCoordinates();
        var type = targetAt(xy[0], xy[1]);
        if (type == null) {
            return false;
        }
        try {
            Complications.exitTo(new Complications.Id(type));
            return true;
        } catch (e) {
            // this firmware has no native view for that complication
            return false;
        }
    }

    // Positions mirror the layout in FaceView.onUpdate (relative to r).
    private function targetAt(x as Number, y as Number) as Complications.Type? {
        var s = System.getDeviceSettings();
        var w = s.screenWidth;
        var h = s.screenHeight;
        var cx = w / 2;
        var cy = h / 2;
        var r = (w < h ? w : h) / 2;
        var off = (r * 0.40).toNumber();
        var dateY = cy + (r * 0.33).toNumber();

        // [x, y, half width, half height, complication]
        var areas = [
            [cx + off, cy, 26, 24, Complications.COMPLICATION_TYPE_STEPS],
            [cx - off, cy, 26, 24, Complications.COMPLICATION_TYPE_RECOVERY_TIME],
            [cx, cy - off + 10, 30, 20, Complications.COMPLICATION_TYPE_BATTERY],
            [cx, dateY, 45, 17, Complications.COMPLICATION_TYPE_CALENDAR_EVENTS],
            [cx, dateY + 25, 35, 9, Complications.COMPLICATION_TYPE_SUNRISE]
        ];
        for (var i = 0; i < areas.size(); i++) {
            var a = areas[i];
            if ((x - a[0]).abs() <= a[2] && (y - a[1]).abs() <= a[3]) {
                return a[4] as Complications.Type;
            }
        }
        return null;
    }
}

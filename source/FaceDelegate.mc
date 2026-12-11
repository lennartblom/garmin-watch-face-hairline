import Toybox.Application;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Touch handling for the face:
// - normal use: a press opens the matching native view, like Garmin's own
//   faces (the data fields, battery, date -> calendar, time -> sunrise)
// - inside the native watch face editor: tapping a data field selects it,
//   and the editor gets a drawable of that field to animate.
class FaceDelegate extends WatchUi.WatchFaceDelegate {

    private var _view as FaceView;

    function initialize(view as FaceView) {
        WatchFaceDelegate.initialize();
        _view = view;
    }

    function onPress(clickEvent as WatchUi.ClickEvent) as Boolean {
        var xy = clickEvent.getCoordinates();
        var type = targetAt(xy[0], xy[1]);
        if (type == null) {
            return false;
        }
        try {
            Complications.exitTo(new Complications.Id(type as Complications.Type));
            return true;
        } catch (e) {
            // this firmware has no native view for that complication
            return false;
        }
    }

    // ---- native watch face editor (API 5.1+) ------------------------------

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        var xy = clickEvent.getCoordinates();
        var slot = slotAt(xy[0], xy[1]);
        if (slot == null) {
            return false;
        }
        setSelectedComplication(slot);
        return true;
    }

    function getComplicationDrawable(complication as Application.WatchFaceConfig.ComplicationRef)
            as WatchUi.Drawable or WatchUi.ComplicationDrawableRef or Null {
        var slot = complication.uniqueIdentifier as Number?;
        if (slot == null) {
            return null;
        }
        _view.setEditingSlot(slot);
        var drawable = new FieldDrawable(_view, slot);
        return new WatchUi.ComplicationDrawableRef({
            :drawable => drawable,
            :boundingBox => drawable.getBoundingBox()
        });
    }

    function onWatchFaceConfigEdited(options as {
            :configId as Application.WatchFaceConfig.Id,
            :type as WatchUi.WatchFaceConfigType or Null,
            :committed as Lang.Boolean}) as Void {
        var id = options[:configId] as Application.WatchFaceConfig.Id?;
        if (id != null) {
            _view.applyConfig(Application.WatchFaceConfig.getSettings(id));
        }
        if (options[:type] != WatchUi.WATCH_FACE_CONFIG_TYPE_COMPLICATION) {
            _view.setEditingSlot(null);
        }
    }

    // ---- hit testing ------------------------------------------------------

    private function slotAt(x as Number, y as Number) as Number? {
        for (var slot = 1; slot <= 3; slot++) {
            var c = _view.fieldCenter(slot);
            var half = _view.slotHalf(slot);
            if ((x - c[0]).abs() <= half[0] && (y - c[1]).abs() <= half[1]) {
                return slot;
            }
        }
        return null;
    }

    // Complication to open for a press at x/y, or null.
    private function targetAt(x as Number, y as Number) as Number? {
        var slot = slotAt(x, y);
        if (slot != null && _view.slotType(slot) != null) {
            return _view.slotType(slot);
        }
        var s = System.getDeviceSettings();
        var cx = s.screenWidth / 2;
        var cy = s.screenHeight / 2;
        var r = (s.screenWidth < s.screenHeight ? s.screenWidth : s.screenHeight) / 2;
        var dateY = cy + (r * 0.33).toNumber();

        // [x, y, half width, half height, complication] in design pixels
        var v = _view;
        var areas = [
            [cx, cy - (r * 0.40).toNumber() + v.px(10), v.px(30), v.px(20), Complications.COMPLICATION_TYPE_BATTERY],
            [cx, dateY, v.px(45), v.px(17), Complications.COMPLICATION_TYPE_CALENDAR_EVENTS],
            [cx, dateY + v.px(25), v.px(35), v.px(9), Complications.COMPLICATION_TYPE_SUNRISE]
        ];
        for (var i = 0; i < areas.size(); i++) {
            var a = areas[i];
            if ((x - a[0]).abs() <= a[2] && (y - a[1]).abs() <= a[3]) {
                return a[4] as Number;
            }
        }
        return null;
    }
}

// One data field as a standalone drawable, for the editor's animation.
class FieldDrawable extends WatchUi.Drawable {

    private var _view as FaceView;
    private var _slot as Number;

    function initialize(view as FaceView, slot as Number) {
        var c = view.fieldCenter(slot);
        var half = view.slotHalf(slot);
        Drawable.initialize({ :locX => c[0] - half[0], :locY => c[1] - half[1],
                              :width => half[0] * 2, :height => half[1] * 2 });
        _view = view;
        _slot = slot;
    }

    function getBoundingBox() as Graphics.BoundingBox {
        var box = new Graphics.BoundingBox();
        box.addRectangle(locX.toNumber(), locY.toNumber(), width.toNumber(), height.toNumber());
        return box;
    }

    function draw(dc as Graphics.Dc) as Void {
        _view.drawSlot(dc, _slot);
    }
}

import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class FaceApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        if (WatchUi has :WatchFaceDelegate) {
            return [new FaceView(), new FaceDelegate()];
        }
        return [new FaceView()];
    }
}

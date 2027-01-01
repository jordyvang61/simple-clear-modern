import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class FaceApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        return [new FaceView()];
    }

    // The watch's own Customize entry for this face.
    function getSettingsView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] or Null {
        var menu = slotMenu();
        return [menu, new SlotMenuDelegate(menu)];
    }
}

import Toybox.Application;
import Toybox.Lang;
import Toybox.System;

// Choices about the time, the date and the dimmed view. 0 is always the original look.
module Options {
    enum Kind {
        TIME = 0,
        DATE = 1,
        DIMMED = 2,
        LAYOUT = 3
    }

    enum TimeFormat {
        TWELVE = 0,
        TWELVE_BARE = 1,
        TWENTY_FOUR = 2,
        WATCH = 3
    }

    enum DateFormat {
        DAY_FIRST = 0,
        MONTH_FIRST = 1,
        YEAR_FIRST = 2
    }

    // These numbers are saved on the watch, so new choices go at the end. ORDER sets how the menu lists them.
    enum DimmedView {
        WITH_BOTH = 0,
        TIME_ONLY = 1,
        WITH_DATE = 2,
        WITH_DAY = 3
    }

    // Where the dimmed date and day sit.
    enum DimmedLayout {
        SAME_PLACE = 0,
        CENTERED = 1
    }

    const KEYS as Array<String> = ["time", "date", "dimmed", "layout"] as Array<String>;
    // The choices of each kind, in the order the menu lists them.
    const ORDER as Array<Array<Number>> = [
        [TWELVE, TWELVE_BARE, TWENTY_FOUR, WATCH],
        [DAY_FIRST, MONTH_FIRST, YEAR_FIRST],
        [WITH_BOTH, WITH_DATE, WITH_DAY, TIME_ONLY],
        [SAME_PLACE, CENTERED]
    ] as Array<Array<Number>>;

    var _chosen as Array<Number>?;

    function get(kind as Number) as Number {
        if (TEST_OPTIONS != null) {
            return (TEST_OPTIONS as Array<Number>)[kind];
        }
        var held = _chosen;
        if (held == null) {
            held = [] as Array<Number>;
            for (var i = 0; i < KEYS.size(); i++) {
                var saved = Application.Storage.getValue(KEYS[i]);
                held.add(saved instanceof Number && saved >= 0 && saved < ORDER[i].size() ? saved : 0);
            }
            _chosen = held;
        }
        return held[kind];
    }

    function set(kind as Number, choice as Number) as Void {
        get(kind);
        var held = _chosen;
        if (held != null) {
            held[kind] = choice;
            Application.Storage.setValue(KEYS[kind], choice);
        }
    }

    function reset() as Void {
        for (var i = 0; i < KEYS.size(); i++) {
            Application.Storage.deleteValue(KEYS[i]);
        }
        _chosen = null;
    }

    function is24Hour() as Boolean {
        var choice = get(TIME);
        return choice == TWENTY_FOUR || (choice == WATCH && System.getDeviceSettings().is24Hour);
    }

    function timeText(hour as Number, minute as Number) as String {
        if (!is24Hour()) {
            hour = hour % 12;
            hour = hour == 0 ? 12 : hour;
        }
        return hour.format("%02d") + ":" + minute.format("%02d");
    }

    // Empty when the format has no AM or PM.
    function halfText(hour as Number) as String {
        return is24Hour() || get(TIME) == TWELVE_BARE ? "" : hour < 12 ? "AM" : "PM";
    }

    // Sunrise or sunset from seconds after midnight. No AM or PM: the arrow on the icon says which it is.
    function sunText(seconds as Number) as String {
        var hour = seconds / 3600 % 24;
        var minute = (seconds / 60 % 60).format("%02d");
        if (is24Hour()) {
            return hour.format("%02d") + ":" + minute;
        }
        return (hour % 12 == 0 ? 12 : hour % 12).toString() + ":" + minute;
    }

    // A four-figure year does not fit the date row, so the year is always two figures.
    function dateText(day as Number, month as Number, year as Number) as String {
        var d = day.format("%02d");
        var m = month.format("%02d");
        var y = (year % 100).format("%02d");
        var choice = get(DATE);
        return choice == MONTH_FIRST ? m + "/" + d + "/" + y : choice == YEAR_FIRST ? y + "-" + m + "-" + d : d + "/" + m + "/" + y;
    }
}

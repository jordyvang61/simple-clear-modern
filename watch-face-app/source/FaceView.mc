import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

typedef Font as WatchUi.FontResource;
typedef Picture as WatchUi.BitmapResource;

class FaceView extends WatchUi.WatchFace {
    private const DIM = 0x969696;
    // Tops of the four rows on the 454 grid. The time sits between the second and third.
    private const TOP_Y = 57.4;
    private const DAY_Y = 113.4;
    private const HEART_Y = 301.6;
    private const BODY_Y = 358.4;

    private const DAYS = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];

    private var _stats as Stats = new Stats();
    private var _asleep as Boolean = false;
    private var _sleptAt as Number = 0;
    private var _minute as Number = -1;
    private var _scale as Float = 1.0;
    // Grey for a bell with nothing waiting. Solar screens have only 64 colours, so theirs is a lighter one.
    private var _grey as Number = 0x858585;
    // AMOLED screens dim when asleep. Solar ones are always visible and keep the full face.
    private var _dims as Boolean = true;
    // Extra height on rectangular screens, in design units: how far the date and lower rows move from the time.
    private var _near as Float = 0.0;
    private var _far as Float = 0.0;
    // Where the top of the 454 unit design sits, in pixels.
    private var _top0 as Float = 0.0;

    private var _time as Font?;
    private var _ampm as Font?;
    private var _day as Font?;
    private var _large as Font?;
    private var _top as Font?;
    private var _small as Font?;
    private var _pictures as Dictionary<Symbol, Picture> = {} as Dictionary<Symbol, Picture>;
    private var _sky as Symbol?;
    private var _skyPicture as Picture?;

    function initialize() {
        WatchFace.initialize();
    }

    function onLayout(dc as Dc) as Void {
        // The design is drawn for the 454 pixel Venu 3. Other round watches use the same layout, scaled.
        var width = dc.getWidth();
        var height = dc.getHeight();
        _scale = width / 454.0;
        if (height != width) {
            // Rectangles: the Venu X1, then the Venu Sq 2. The time stays in the true centre and the rows spread out.
            _scale = width > 400 ? 1.04 : 0.74;
            _near = 11.5;
            _far = 21.2;
        }
        _top0 = (height - 454 * _scale) / 2;
        _dims = System.getDeviceSettings().requiresBurnInProtection;
        _grey = _dims ? 0x858585 : 0xAAAAAA;
        _time = WatchUi.loadResource(Rez.Fonts.time) as Font;
        _ampm = WatchUi.loadResource(Rez.Fonts.ampm) as Font;
        _day = WatchUi.loadResource(Rez.Fonts.day) as Font;
        _large = WatchUi.loadResource(Rez.Fonts.large) as Font;
        _top = WatchUi.loadResource(Rez.Fonts.top) as Font;
        _small = WatchUi.loadResource(Rez.Fonts.small) as Font;
    }

    function onShow() as Void {
        _minute = -1;
    }

    function onEnterSleep() as Void {
        _asleep = true;
        _sleptAt = System.getTimer();
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _asleep = false;
        _minute = -1;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        dc.clearClip();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setAntiAlias(true);

        var clock = System.getClockTime();
        if (_asleep && _dims) {
            // Always-on: only the time, date and day, dimmed. They start where the bright ones were, so nothing jumps
            // unless the person chose the centered layout, then drift a few pixels a minute to spread wear on the display.
            // Any further and the widest date touches the edge.
            var k = (System.getTimer() - _sleptAt) / 60000;
            var dx = 9 * Math.sin(k * Math.PI / 10);
            var dy = 12 * Math.sin(k * Math.PI / 14);
            if (_minute < 0) {
                // Dimmed before ever being awake: the date's place depends on the temperature beside it.
                _stats.readMinute();
                _minute = clock.min;
            }
            drawTime(dc, clock, DIM, dx, dy);
            if (Options.get(Options.DIMMED) != Options.TIME_ONLY) {
                drawDay(dc, true, dx, dy);
            }
            return;
        }

        _stats.readNow();
        if (clock.min != _minute) {
            _minute = clock.min;
            _stats.readMinute();
        }
        drawTime(dc, clock, Graphics.COLOR_WHITE, 0.0, 0.0);
        drawTop(dc);
        drawDay(dc, false, 0.0, 0.0);
        drawFields(dc);
    }

    // The time in the centre of the screen, with a leading zero and, in the 12-hour format, AM or PM beside it.
    private function drawTime(dc as Dc, clock as System.ClockTime, colour as Number, dx as Decimal, dy as Decimal) as Void {
        var big = _time as Font;
        var small = _ampm as Font;
        var hour = SCENE != 0 ? TEST_CLOCK[0] : clock.hour;
        var text = Options.timeText(hour, SCENE != 0 ? TEST_CLOCK[1] : clock.min);
        var half = Options.halfText(hour);
        var gap = half.length() == 0 ? 0 : px(8.5);
        var wide = dc.getTextWidthInPixels(text, big);
        var x = dc.getWidth() / 2.0 + dx * _scale - (wide + gap + dc.getTextWidthInPixels(half, small)) / 2.0;
        var base = dc.getHeight() / 2.0 + dy * _scale + Graphics.getFontAscent(big) / 2.0;
        dc.setColor(colour, Graphics.COLOR_TRANSPARENT);
        dc.drawText(round(x), round(base) - Graphics.getFontAscent(big), big, text, Graphics.TEXT_JUSTIFY_LEFT);
        dc.drawText(round(x + wide + gap), round(base) - Graphics.getFontAscent(small), small, half, Graphics.TEXT_JUSTIFY_LEFT);
    }

    // Notifications and the watch's own battery.
    private function drawTop(dc as Dc) as Void {
        var font = _top as Font;
        var s = _stats;
        var count = s.phone ? s.notifications.toString() : "--";
        var charge = Math.round(s.battery).toNumber();
        var chargeText = charge.toString() + "%";
        var icon = px(38);
        var lead = px(36 * 1.33);
        var gap = px(36 * 0.8);
        var x = (dc.getWidth() - (lead * 2 + gap + dc.getTextWidthInPixels(count, font) + dc.getTextWidthInPixels(chargeText, font))) / 2;
        var y = line(TOP_Y - _far);

        var waiting = s.phone && s.notifications > 0;
        dc.drawBitmap(x, y, picture(!s.phone ? :bell_off : waiting ? :bell : :bell_none));
        x = label(dc, x + lead, y, icon, font, count, waiting ? Graphics.COLOR_WHITE : _grey) + gap;

        if (s.charging) {
            gauge(dc, x, y, :chg_empty, :chg_full, true, 1 + 19 * share(charge, 18));
        } else if (charge <= 20) {
            gauge(dc, x, y, :low_empty, :low_full, true, 1 + 19 * share(charge, 18));
        } else if (charge >= 98) {
            dc.drawBitmap(x, y, picture(:bat_top));
        } else {
            gauge(dc, x, y, :bat_empty, :bat_full, true, 1 + 19 * share(charge, 18));
        }
        label(dc, x + lead, y, icon, font, chargeText, Graphics.COLOR_WHITE);
    }

    // Date on the left, day in the middle, weather on the right.
    // When dimmed, only the date, the day or both are drawn, in the same places or centered as a group.
    private function drawDay(dc as Dc, dimmed as Boolean, dx as Decimal, dy as Decimal) as Void {
        var font = _day as Font;
        var today = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var weekday = DAYS[(SCENE != 0 ? TEST_CLOCK[5] : today.day_of_week as Number) - 1];
        var date = SCENE != 0 ? Options.dateText(TEST_CLOCK[2], TEST_CLOCK[3], TEST_CLOCK[4])
            : Options.dateText(today.day as Number, today.month as Number, today.year as Number);
        var degrees = _stats.temperature;
        var warmth = degrees == null ? "--" : degrees.toString() + "\u00B0";
        var icon = px(39);
        var lead = px(33 * 1.33);
        var gap = px(33 * 0.6);
        var x = (dc.getWidth() - (dc.getTextWidthInPixels(date, font) + gap + dc.getTextWidthInPixels(weekday, font) + gap + lead + dc.getTextWidthInPixels(warmth, font))) / 2;
        var y = line(DAY_Y - _near);
        if (dimmed) {
            y += round(dy * _scale);
            var shown = Options.get(Options.DIMMED);
            var dateWide = dc.getTextWidthInPixels(date, font);
            if (Options.get(Options.LAYOUT) == Options.CENTERED) {
                var dayWide = dc.getTextWidthInPixels(weekday, font);
                x = (dc.getWidth() - (shown == Options.WITH_DATE ? dateWide : shown == Options.WITH_DAY ? dayWide : dateWide + gap + dayWide)) / 2;
            } else if (shown == Options.WITH_DAY) {
                x += dateWide + gap;
            }
            x += round(dx * _scale);
            if (shown != Options.WITH_DAY) {
                x = label(dc, x, y, icon, font, date, DIM) + gap;
            }
            if (shown != Options.WITH_DATE) {
                label(dc, x, y, icon, font, weekday, DIM);
            }
            return;
        }
        x = label(dc, x, y, icon, font, date, Graphics.COLOR_WHITE) + gap;
        x = label(dc, x, y, icon, font, weekday, Graphics.COLOR_WHITE) + gap;
        dc.drawBitmap(x, y, skyPicture(_stats.sky));
        label(dc, x + lead, y, icon, font, warmth, Graphics.COLOR_WHITE);
    }

    // The two rows below the time, filled from the chosen slots. Empty slots close up.
    private function drawFields(dc as Dc) as Void {
        var slots = Slots.current();
        drawRow(dc, slots.slice(0, 3), HEART_Y + _near, false);
        drawRow(dc, slots.slice(3, 5), BODY_Y + _far, true);
    }

    // A row is full size, as in the original, unless it has three fields or is the outer row with a long one.
    // Then it takes the date row's size, with long numbers shortened.
    private function drawRow(dc as Dc, slots as Array<Number>, top as Float, outer as Boolean) as Void {
        var fields = [] as Array<Number>;
        var long = false;
        for (var i = 0; i < slots.size(); i++) {
            if (slots[i] != Slots.EMPTY) {
                fields.add(slots[i]);
                long = long || Slots.isLong(slots[i]);
            }
        }
        if (fields.size() == 0) {
            return;
        }
        var small = fields.size() == 3 || (outer && long);
        var font = (small ? _small : _large) as Font;
        var icon = px(small ? 33 * 39 / 37.0 : 39);
        var lead = px(small ? 33 * 1.22 : 37 * 1.33);
        var gap = px(small ? 33 * 0.55 : 37 * 0.8);

        var texts = [] as Array<String>;
        var wide = lead * fields.size() + gap * (fields.size() - 1);
        for (var i = 0; i < fields.size(); i++) {
            var text = fieldText(fields[i], small);
            texts.add(text);
            wide += dc.getTextWidthInPixels(text, font);
        }
        var x = (dc.getWidth() - wide) / 2;
        var y = line(top);
        for (var i = 0; i < fields.size(); i++) {
            drawIcon(dc, x, y, fields[i], small);
            x = label(dc, x + lead, y, icon, font, texts[i], Graphics.COLOR_WHITE) + gap;
        }
    }

    private function fieldText(field as Number, small as Boolean) as String {
        var n = _stats.get(field);
        if (n == null) {
            return "--";
        }
        if (field == Slots.DISTANCE) {
            return n < 1000 ? (n / 10).toString() + "." + (n % 10).toString() : (n / 10).toString();
        }
        if (field == Slots.SUN) {
            return Options.sunText(n);
        }
        return small ? brief(n) : commas(n);
    }

    private function drawIcon(dc as Dc, x as Number, y as Number, field as Number, small as Boolean) as Void {
        var n = _stats.get(field);
        if (field == Slots.BODY && n != null) {
            gauge(dc, x, y, small ? :s_body_empty : :body_empty, small ? :s_body_full : :body_full, false, 22.6 - 21.6 * share(n, 8));
            return;
        }
        var name = Slots.icons(field)[(small ? 2 : 0) + (n == null ? 1 : 0)];
        if (field == Slots.STRESS) {
            name = small ? smallStressFace(n) : stressFace(n);
        } else if (field == Slots.RECOVERY && n != null && n == 0) {
            name = small ? :s_recovery_done : :recovery_done;
        } else if (field == Slots.SUN && n != null && _stats.setting) {
            name = small ? :s_sunset : :sunset;
        }
        dc.drawBitmap(x, y, picture(name));
    }

    private function smallStressFace(score as Number?) as Symbol {
        if (score == null) {
            return :s_stress_none;
        }
        return score <= 25 ? :s_stress_rest : score <= 50 ? :s_stress_low : score <= 75 ? :s_stress_med : :s_stress_high;
    }

    // Shortened from 10,000. Cut, never rounded up: 12,399 is 12.3k, so a goal never shows early.
    private function brief(n as Number) as String {
        return n < 10000 ? commas(n) : n < 100000 ? (n / 1000).toString() + "." + (n / 100 % 10).toString() + "k" : (n / 1000).toString() + "k";
    }

    // Garmin's own bands: resting to 25, low to 50, medium to 75, then high.
    private function stressFace(score as Number?) as Symbol {
        if (score == null) {
            return :stress_none;
        }
        return score <= 25 ? :stress_rest : score <= 50 ? :stress_low : score <= 75 ? :stress_med : :stress_high;
    }

    // An icon that fills up. edge is where the fill stops, on the 24 unit icon grid:
    // from the left when across is true, otherwise from the bottom up.
    private function gauge(dc as Dc, x as Number, y as Number, empty as Symbol, full as Symbol, across as Boolean, edge as Decimal) as Void {
        var lit = picture(full);
        var size = lit.getWidth();
        var cut = round(edge * size / 24.0);
        dc.drawBitmap(x, y, picture(empty));
        if (across) {
            dc.setClip(x, y, cut, size);
        } else {
            dc.setClip(x, y + cut, size, size - cut);
        }
        dc.drawBitmap(x, y, lit);
        dc.clearClip();
    }

    // Text centred on an icon of the given height. Returns where the text ends.
    private function label(dc as Dc, x as Number, y as Number, icon as Number, font as Font, text as String, colour as Number) as Number {
        dc.setColor(colour, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y + (icon - Graphics.getFontAscent(font)) / 2, font, text, Graphics.TEXT_JUSTIFY_LEFT);
        return x + dc.getTextWidthInPixels(text, font);
    }

    private function share(value as Number, least as Number) as Float {
        return (value < least ? least : value > 100 ? 100 : value) / 100.0;
    }

    private function commas(n as Number) as String {
        return n < 1000 ? n.toString() : (n / 1000).toString() + "," + (n % 1000).format("%03d");
    }

    // The pixel a height in the design falls on.
    private function line(units as Float) as Number {
        return round(_top0 + units * _scale);
    }

    private function px(units as Numeric) as Number {
        return round(units * _scale);
    }

    private function round(n as Decimal) as Number {
        return Math.round(n).toNumber();
    }

    private function skyPicture(name as Symbol) as Picture {
        var held = _skyPicture;
        if (held == null || name != _sky) {
            held = WatchUi.loadResource(Rez.Drawables[name] as ResourceId) as Picture;
            _skyPicture = held;
            _sky = name;
        }
        return held;
    }

    private function picture(name as Symbol) as Picture {
        var held = _pictures[name];
        if (held == null) {
            held = WatchUi.loadResource(Rez.Drawables[name] as ResourceId) as Picture;
            _pictures[name] = held;
        }
        return held;
    }
}

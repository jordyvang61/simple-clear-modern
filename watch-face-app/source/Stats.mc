import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Weather;

// Everything the face shows, read from the watch. null means "no reading right now".
class Stats {
    var heart as Number?;
    var steps as Number?;
    var body as Number?;
    var stress as Number?;
    var battery as Float = 0.0;
    var charging as Boolean = false;
    var notifications as Number = 0;
    var phone as Boolean = false;
    var temperature as Number?;
    var sky as Symbol = :wx_none;
    var calories as Number?;
    var minutes as Number?;
    var floors as Number?;
    // Tenths of a kilometre or mile, whichever the watch uses.
    var distance as Number?;
    var breathing as Number?;
    var oxygen as Number?;
    var recovery as Number?;
    var sleep as Number?;
    var rain as Number?;
    // The next sunrise or sunset, in seconds after midnight, and which of the two it is.
    var sun as Number?;
    var setting as Boolean = false;
    private var _rise as Number?;
    private var _set as Number?;

    function get(field as Number) as Number? {
        switch (field) {
            case Slots.HEART: return heart;
            case Slots.STEPS: return steps;
            case Slots.BODY: return body;
            case Slots.STRESS: return stress;
            case Slots.CALORIES: return calories;
            case Slots.MINUTES: return minutes;
            case Slots.FLOORS: return floors;
            case Slots.DISTANCE: return distance;
            case Slots.BREATHING: return breathing;
            case Slots.OXYGEN: return oxygen;
            case Slots.RECOVERY: return recovery;
            case Slots.SLEEP: return sleep;
            case Slots.RAIN: return rain;
            case Slots.SUN: return sun;
        }
        return null;
    }

    // Only the fields on the face are read, which saves battery and keeps an odd reading on one watch away from the rest.
    private function shown(field as Number) as Boolean {
        return Slots.current().indexOf(field) >= 0;
    }

    // Cheap readings, taken every time the screen is drawn.
    function readNow() as Void {
        if (SCENE != 0) {
            pretend();
            return;
        }
        var device = System.getDeviceSettings();
        notifications = device.notificationCount;
        phone = device.phoneConnected;

        var power = System.getSystemStats();
        battery = power.battery;
        charging = power.charging;

        var monitor = ActivityMonitor.getInfo();
        steps = monitor.steps;
        calories = monitor.calories;
        var week = monitor.activeMinutesWeek;
        minutes = week == null ? null : week.total;
        floors = shown(Slots.FLOORS) && (monitor has :floorsClimbed) ? monitor.floorsClimbed : null;
        breathing = shown(Slots.BREATHING) && (monitor has :respirationRate) ? monitor.respirationRate : null;
        recovery = shown(Slots.RECOVERY) && Slots.available(Slots.RECOVERY) ? monitor.timeToRecovery : null;
        var far = monitor.distance;
        // Cut, not rounded, like every shortened number. The watch gives centimetres.
        distance = far == null ? null : (far / (device.distanceUnits == System.UNIT_STATUTE ? 16093.44 : 10000.0)).toNumber();
        stress = shown(Slots.STRESS) ? percent(readStress(monitor)) : null;
        heart = shown(Slots.HEART) ? readHeart() : null;
    }

    // Readings that change slowly, taken once a minute.
    function readMinute() as Void {
        if (SCENE != 0) {
            pretend();
            return;
        }
        body = shown(Slots.BODY) ? percent(readBody()) : null;
        oxygen = shown(Slots.OXYGEN) ? percent(readOxygen()) : null;
        // No blood has 0% oxygen: that is a failed reading.
        if (oxygen != null && oxygen == 0) {
            oxygen = null;
        }
        sleep = shown(Slots.SLEEP) && Slots.available(Slots.SLEEP) ? published(Complications.COMPLICATION_TYPE_SLEEP_SCORE) : null;
        // The watch gives 0 when it has no score for last night.
        if (sleep != null && sleep == 0) {
            sleep = null;
        }
        readSun();
        readWeather();
    }

    // Fixed values for the layout tests, the same ones the mock-up uses.
    private function pretend() as Void {
        var wide = SCENE == 2;
        var none = SCENE == 3;
        heart = none ? null : wide ? 200 : 68;
        steps = none ? null : wide ? 90000 : 8432;
        body = none ? null : wide ? 100 : 82;
        stress = none ? null : wide ? 100 : 22;
        calories = none ? null : wide ? 90000 : 2140;
        minutes = none ? null : wide ? 9000 : 150;
        floors = none ? null : wide ? 900 : 12;
        distance = none ? null : wide ? 900 : 64;
        breathing = none ? null : wide ? 40 : 14;
        oxygen = none ? null : wide ? 100 : 98;
        recovery = none ? null : wide ? 40 : 0;
        sleep = none ? null : wide ? 100 : 81;
        rain = none ? null : wide ? 100 : 20;
        sun = none ? null : wide ? (Options.is24Hour() ? 0 : 36000) : 68160;
        setting = SCENE == 1;
        battery = none ? 9.0 : wide ? 100.0 : 82.0;
        notifications = none ? 0 : wide ? 200 : 3;
        phone = !none;
        temperature = none ? null : wide ? -20 : 24;
        sky = none ? :wx_none : wide ? :wx_storm : :wx_part;
    }

    private function readHeart() as Number? {
        var info = Activity.getActivityInfo();
        if (info != null) {
            var live = info.currentHeartRate;
            if (live != null && live > 0) {
                return live;
            }
        }
        // Straight after waking there may be no live value yet, so use one from the last few minutes.
        var sample = ActivityMonitor.getHeartRateHistory(1, true).next();
        if (sample != null && sample.heartRate != null && sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE
            && sample.when != null && Time.now().value() - (sample.when as Time.Moment).value() < 300) {
            return sample.heartRate;
        }
        return null;
    }

    // Some watches give a live score. Garmin does not list the Forerunner 265 as one of them, but it keeps a
    // history, so when there is no live score use the newest entry from the last five minutes.
    private function readStress(monitor as ActivityMonitor.Info) as Number? {
        if (monitor has :stressScore) {
            var live = monitor.stressScore;
            if (live != null) {
                return live;
            }
        }
        var sample = SensorHistory.getStressHistory({:period => 1, :order => SensorHistory.ORDER_NEWEST_FIRST}).next();
        if (sample != null && sample.data != null && age(sample.when) < 300) {
            return (sample.data as Numeric).toNumber();
        }
        return null;
    }

    private function readBody() as Number? {
        var sample = SensorHistory.getBodyBatteryHistory({:period => 1, :order => SensorHistory.ORDER_NEWEST_FIRST}).next();
        if (sample != null && sample.data != null && age(sample.when) < 1800) {
            return (sample.data as Numeric).toNumber();
        }
        return null;
    }

    // Some watches have put values outside 0 to 100 in their history. Those are no reading at all.
    private function percent(n as Number?) as Number? {
        return n == null || n < 0 || n > 100 ? null : n;
    }

    // Seconds since a history entry. Some watches have stamped entries about 20 years early,
    // counting from 1989 instead of 1970, so undo that first.
    private function age(when as Time.Moment) as Number {
        var gone = Time.now().value() - when.value();
        return gone > 600000000 ? gone - 631065600 : gone;
    }

    private function readOxygen() as Number? {
        if (!(SensorHistory has :getOxygenSaturationHistory)) {
            return null;
        }
        var sample = SensorHistory.getOxygenSaturationHistory({:period => 1, :order => SensorHistory.ORDER_NEWEST_FIRST}).next();
        if (sample != null && sample.data != null && age(sample.when) < 3600) {
            return (sample.data as Numeric).toNumber();
        }
        return null;
    }

    // A whole number the watch publishes for watch faces, or null when it has none.
    private function published(type as Complications.Type) as Number? {
        try {
            var value = Complications.getComplication(new Complications.Id(type)).value;
            return value instanceof Number ? value : null;
        } catch (e) {
            return null;
        }
    }

    private function readSun() as Void {
        _rise = published(Complications.COMPLICATION_TYPE_SUNRISE);
        _set = published(Complications.COMPLICATION_TYPE_SUNSET);
        sun = null;
        var rise = _rise;
        var set = _set;
        if (rise != null && set != null) {
            setting = isDay(rise, set);
            sun = setting ? set : rise;
        }
    }

    // Day when the sunset comes before the next sunrise. Counting forward from now also works
    // where the sun sets after midnight, as in a northern summer.
    private function isDay(rise as Number, set as Number) as Boolean {
        var clock = System.getClockTime();
        var now = clock.hour * 3600 + clock.min * 60;
        return (set - now + 86399) % 86400 < (rise - now + 86399) % 86400;
    }

    private function readWeather() as Void {
        temperature = null;
        sky = :wx_none;
        rain = null;
        var now = Weather.getCurrentConditions();
        if (now == null) {
            return;
        }
        // Weather more than three hours old is not worth showing. With no time given, trust it only while the phone is there.
        var seen = now.observationTime;
        if (seen == null ? !System.getDeviceSettings().phoneConnected : Time.now().value() - seen.value() > 10800) {
            return;
        }
        rain = now.precipitationChance;
        var celsius = now.temperature;
        if (celsius != null) {
            var degrees = celsius.toFloat();
            if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) {
                degrees = degrees * 1.8 + 32;
            }
            temperature = Math.round(degrees).toNumber();
        }
        var condition = now.condition;
        if (condition != null && condition >= 0 && condition < SKY.size()) {
            sky = SKY[condition];
            if (isNight(now)) {
                if (sky == :wx_sun) {
                    sky = :wx_moon;
                } else if (sky == :wx_part) {
                    sky = :wx_night;
                } else if (sky == :wx_shower) {
                    sky = :wx_rain;
                }
            }
        }
    }

    private function isNight(now as Weather.CurrentConditions) as Boolean {
        var place = now.observationLocationPosition;
        var moment = Time.now();
        if (place != null) {
            var rise = Weather.getSunrise(place, moment);
            var set = Weather.getSunset(place, moment);
            if (rise != null && set != null) {
                return moment.lessThan(rise) || moment.greaterThan(set);
            }
        }
        // The location above needs a permission this face does not ask for, so the watch's own sun times come next.
        var up = _rise;
        var down = _set;
        if (up != null && down != null) {
            return !isDay(up, down);
        }
        var hour = System.getClockTime().hour;
        return hour < 6 || hour >= 19;
    }
}

// Garmin's weather conditions 0 to 53, in order, and the icon each one uses.
const SKY as Array<Symbol> = [
    :wx_sun, :wx_part, :wx_cloud, :wx_rain, :wx_snow, :wx_wind,
    :wx_storm, :wx_sleet, :wx_fog, :wx_haze, :wx_hail, :wx_shower,
    :wx_storm, :wx_rain, :wx_drizzle, :wx_heavy, :wx_snow, :wx_snow,
    :wx_sleet, :wx_sleet, :wx_cloud, :wx_sleet, :wx_part, :wx_sun,
    :wx_shower, :wx_rain, :wx_heavy, :wx_shower, :wx_storm, :wx_fog,
    :wx_dust, :wx_drizzle, :wx_tornado, :wx_dust, :wx_ice, :wx_dust,
    :wx_wind, :wx_dust, :wx_dust, :wx_haze, :wx_sun, :wx_cyclone,
    :wx_cyclone, :wx_snow, :wx_sleet, :wx_drizzle, :wx_snow, :wx_sleet,
    :wx_snow, :wx_sleet, :wx_sleet, :wx_snow, :wx_part, :wx_none
] as Array<Symbol>;

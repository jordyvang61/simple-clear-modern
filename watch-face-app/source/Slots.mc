import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.SensorHistory;

// What each of the five lower slots shows. Slots 0 to 2 are the row nearest the time, 3 and 4 the outer row.
module Slots {
    enum Field {
        EMPTY = 0,
        HEART = 1,
        STEPS = 2,
        BODY = 3,
        STRESS = 4,
        CALORIES = 5,
        MINUTES = 6,
        FLOORS = 7,
        DISTANCE = 8,
        BREATHING = 9,
        OXYGEN = 10,
        RECOVERY = 11,
        SLEEP = 12,
        RAIN = 13,
        SUN = 14
    }

    // To add a field: give it a number above, a name and icons here, and a reading in Stats.get.
    // The order is the order in the menu. Saved choices use the numbers, so never renumber.
    const MENU as Array<Number> = [EMPTY, HEART, STEPS, BODY, STRESS, CALORIES, MINUTES, FLOORS, DISTANCE,
        SLEEP, RECOVERY, BREATHING, OXYGEN, RAIN, SUN] as Array<Number>;

    function label(field as Number) as ResourceId {
        switch (field) {
            case HEART: return Rez.Strings.Heart;
            case STEPS: return Rez.Strings.Steps;
            case BODY: return Rez.Strings.Body;
            case STRESS: return Rez.Strings.Stress;
            case CALORIES: return Rez.Strings.Calories;
            case MINUTES: return Rez.Strings.Minutes;
            case FLOORS: return Rez.Strings.Floors;
            case DISTANCE: return Rez.Strings.Distance;
            case BREATHING: return Rez.Strings.Breathing;
            case OXYGEN: return Rez.Strings.Oxygen;
            case RECOVERY: return Rez.Strings.Recovery;
            case SLEEP: return Rez.Strings.Sleep;
            case RAIN: return Rez.Strings.Rain;
            case SUN: return Rez.Strings.Sun;
        }
        return Rez.Strings.Empty;
    }

    // Full size, full size with no reading, small, small with no reading.
    // Body Battery, stress, recovery and sun have more states, which drawIcon adds.
    function icons(field as Number) as Array<Symbol> {
        switch (field) {
            case STEPS: return [:steps, :steps_none, :s_steps, :s_steps_none] as Array<Symbol>;
            case BODY: return [:body_none, :body_none, :s_body_none, :s_body_none] as Array<Symbol>;
            case STRESS: return [:stress_none, :stress_none, :s_stress_none, :s_stress_none] as Array<Symbol>;
            case CALORIES: return [:calories, :calories_none, :s_calories, :s_calories_none] as Array<Symbol>;
            case MINUTES: return [:minutes, :minutes_none, :s_minutes, :s_minutes_none] as Array<Symbol>;
            case FLOORS: return [:floors, :floors_none, :s_floors, :s_floors_none] as Array<Symbol>;
            case DISTANCE: return [:distance, :distance_none, :s_distance, :s_distance_none] as Array<Symbol>;
            case BREATHING: return [:breathing, :breathing_none, :s_breathing, :s_breathing_none] as Array<Symbol>;
            case OXYGEN: return [:oxygen, :oxygen_none, :s_oxygen, :s_oxygen_none] as Array<Symbol>;
            case RECOVERY: return [:recovery, :recovery_none, :s_recovery, :s_recovery_none] as Array<Symbol>;
            case SLEEP: return [:sleep, :sleep_none, :s_sleep, :s_sleep_none] as Array<Symbol>;
            case RAIN: return [:rainchance, :rainchance_none, :s_rainchance, :s_rainchance_none] as Array<Symbol>;
            case SUN: return [:sunrise, :sun_none, :s_sunrise, :s_sun_none] as Array<Symbol>;
        }
        return [:heart, :heart_none, :s_heart, :s_heart_none] as Array<Symbol>;
    }

    const COUNT = 5;
    // The original face: heart rate and steps, then Body Battery and stress. Every watch has these.
    // The third place under the time starts empty, so three across is something people choose.
    const DEFAULTS as Array<Number> = [HEART, STEPS, EMPTY, BODY, STRESS] as Array<Number>;
    const KEY = "slots";

    var _chosen as Array<Number>?;

    // Fields whose numbers can be long.
    function isLong(field as Number) as Boolean {
        return field == STEPS || field == CALORIES || field == MINUTES || field == DISTANCE || field == SUN;
    }

    // A row holds one long field at most, in any place, so it always fits inside the round edge.
    // Moving the long field within its own row is fine too: the two places trade.
    function allows(slots as Array<Number>, slot as Number, field as Number) as Boolean {
        if (isLong(field)) {
            var first = slot < 3 ? 0 : 3;
            var end = slot < 3 ? 3 : COUNT;
            for (var i = first; i < end && i < slots.size(); i++) {
                if (i != slot && slots[i] != field && isLong(slots[i])) {
                    return false;
                }
            }
        }
        return true;
    }

    // Leaves out what this watch cannot read.
    function available(field as Number) as Boolean {
        var monitor = ActivityMonitor.getInfo();
        switch (field) {
            case FLOORS: return monitor has :floorsClimbed;
            case BREATHING: return monitor has :respirationRate;
            case OXYGEN: return SensorHistory has :getOxygenSaturationHistory;
            case RECOVERY: return listsRecovery() && (monitor has :timeToRecovery);
            case SLEEP: return Complications has :COMPLICATION_TYPE_SLEEP_SCORE;
        }
        return true;
    }

    // Garmin does not list recovery time for every watch, and asking an unlisted one has crashed a watch before.
    // The .jungle files pick which of these two each watch gets.
    (:recovery)
    function listsRecovery() as Boolean {
        return true;
    }

    (:noRecovery)
    function listsRecovery() as Boolean {
        return false;
    }

    function current() as Array<Number> {
        if (PRESET != null) {
            return PRESET as Array<Number>;
        }
        var held = _chosen;
        if (held == null) {
            held = [] as Array<Number>;
            var saved = Application.Storage.getValue(KEY);
            for (var i = 0; i < COUNT; i++) {
                var field = DEFAULTS[i];
                if (saved instanceof Array && saved.size() == COUNT && saved[i] instanceof Number) {
                    field = saved[i] as Number;
                }
                held.add(field >= EMPTY && field <= SUN && allows(held, i, field) && available(field) ? field : EMPTY);
            }
            _chosen = held;
        }
        return held;
    }

    // Forgets every choice, so the starting ones come back.
    function reset() as Void {
        Application.Storage.deleteValue(KEY);
        _chosen = null;
    }

    // Puts a field in a slot. If it was already in another slot, the two trade places,
    // or the other slot empties when its row already has another long field.
    function choose(slot as Number, field as Number) as Void {
        var now = current();
        var before = now[slot];
        now[slot] = field;
        if (field != EMPTY) {
            for (var i = 0; i < COUNT; i++) {
                if (i != slot && now[i] == field) {
                    now[i] = allows(now, i, before) ? before : EMPTY;
                }
            }
        }
        Application.Storage.setValue(KEY, now as Array<Application.Storage.ValueType>);
    }
}

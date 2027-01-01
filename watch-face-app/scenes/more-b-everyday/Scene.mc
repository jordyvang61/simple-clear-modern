import Toybox.Lang;

// Which readings to show: 0 live, 1 everyday, 2 widest, 3 none.
const SCENE as Number = 1;
// Fixed slots for a test, or null to use the person's own choice.
const PRESET as Array<Number>? = [12, 5, 13, 10, 14] as Array<Number>;
// Hour, minute, day, month, year and weekday (Sunday is 1) shown in a test.
const TEST_CLOCK as Array<Number> = [21, 34, 1, 1, 2027, 6] as Array<Number>;
// Fixed time format, date format, dimmed view and dimmed layout for a test, or null to use the person's own choice.
const TEST_OPTIONS as Array<Number>? = [0, 0, 0, 0] as Array<Number>;

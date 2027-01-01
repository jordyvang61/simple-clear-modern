import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// The Customize menu: pick a slot or an option, then pick what it shows. Slots have ids 0 to 4, options 10 and up, reset 20.
const RESET_ID = 20;

function optionName(kind as Number) as ResourceId {
    var names = [Rez.Strings.TimeFormat, Rez.Strings.DateFormat, Rez.Strings.DimmedView] as Array<ResourceId>;
    return names[kind];
}

function choiceName(kind as Number, choice as Number) as ResourceId {
    var names = [Rez.Strings.DimmedWithDate, Rez.Strings.DimmedTimeOnly] as Array<ResourceId>;
    if (kind == Options.TIME) {
        names = [Rez.Strings.TimeTwelve, Rez.Strings.TimeTwelveBare, Rez.Strings.TimeTwentyFour, Rez.Strings.TimeWatch] as Array<ResourceId>;
    } else if (kind == Options.DATE) {
        names = [Rez.Strings.DateDayFirst, Rez.Strings.DateMonthFirst, Rez.Strings.DateYearFirst] as Array<ResourceId>;
    }
    return names[choice];
}

// Slots are counted from the left, because empty ones close up: with two fields in a row, the second sits on the right.
function slotMenu() as WatchUi.Menu2 {
    var names = [Rez.Strings.UnderFirst, Rez.Strings.UnderSecond, Rez.Strings.UnderThird,
        Rez.Strings.BottomFirst, Rez.Strings.BottomSecond] as Array<ResourceId>;
    var menu = new WatchUi.Menu2({:title => Rez.Strings.Customize});
    var now = Slots.current();
    for (var i = 0; i < Slots.COUNT; i++) {
        menu.addItem(new WatchUi.MenuItem(names[i], Slots.label(now[i]), i, null));
    }
    for (var kind = 0; kind < Options.KEYS.size(); kind++) {
        if (kind == Options.DIMMED && !System.getDeviceSettings().requiresBurnInProtection) {
            // Solar screens never dim, so this choice would do nothing there.
            continue;
        }
        menu.addItem(new WatchUi.MenuItem(optionName(kind), choiceName(kind, Options.get(kind)), 10 + kind, null));
    }
    menu.addItem(new WatchUi.MenuItem(Rez.Strings.Reset, Rez.Strings.ResetNote, RESET_ID, null));
    return menu;
}

// Shows the current choices beside every slot and option.
function refresh(menu as WatchUi.Menu2) as Void {
    var now = Slots.current();
    for (var i = 0; i < Slots.COUNT; i++) {
        var line = menu.getItem(i);
        if (line != null) {
            line.setSubLabel(Slots.label(now[i]));
        }
    }
    for (var kind = 0; kind < Options.KEYS.size(); kind++) {
        var place = menu.findItemById(10 + kind);
        var line = place < 0 ? null : menu.getItem(place);
        if (line != null) {
            line.setSubLabel(choiceName(kind, Options.get(kind)));
        }
    }
}

class SlotMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _menu as WatchUi.Menu2;

    function initialize(menu as WatchUi.Menu2) {
        Menu2InputDelegate.initialize();
        _menu = menu;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var slot = item.getId() as Number;
        var menu = new WatchUi.Menu2({:title => item.getLabel()});
        if (slot == RESET_ID) {
            // Ask first. The safe answer is on top, so a stray tap changes nothing.
            var ask = new WatchUi.Menu2({:title => Rez.Strings.ResetAsk});
            ask.addItem(new WatchUi.MenuItem(Rez.Strings.ResetNo, null, 0, null));
            ask.addItem(new WatchUi.MenuItem(Rez.Strings.ResetYes, null, 1, null));
            WatchUi.pushView(ask, new ResetMenuDelegate(_menu), WatchUi.SLIDE_LEFT);
            return;
        }
        if (slot >= 10) {
            var kind = slot - 10;
            for (var choice = 0; choice < Options.SIZES[kind]; choice++) {
                menu.addItem(new WatchUi.MenuItem(choiceName(kind, choice), null, choice, null));
            }
            menu.setFocus(Options.get(kind));
            WatchUi.pushView(menu, new OptionMenuDelegate(item, kind), WatchUi.SLIDE_LEFT);
            return;
        }
        var slots = Slots.current();
        var now = slots[slot];
        for (var i = 0; i < Slots.MENU.size(); i++) {
            var field = Slots.MENU[i];
            if (Slots.allows(slots, slot, field) && Slots.available(field)) {
                menu.addItem(new WatchUi.MenuItem(Slots.label(field), null, field, null));
                if (field == now) {
                    menu.setFocus(menu.findItemById(field));
                }
            }
        }
        WatchUi.pushView(menu, new FieldMenuDelegate(_menu, slot), WatchUi.SLIDE_LEFT);
    }
}

class FieldMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _slots as WatchUi.Menu2;
    private var _slot as Number;

    function initialize(slots as WatchUi.Menu2, slot as Number) {
        Menu2InputDelegate.initialize();
        _slots = slots;
        _slot = slot;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        Slots.choose(_slot, item.getId() as Number);
        // A trade can change a second slot, so refresh every line.
        refresh(_slots);
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

class ResetMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _menu as WatchUi.Menu2;

    function initialize(menu as WatchUi.Menu2) {
        Menu2InputDelegate.initialize();
        _menu = menu;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        if (item.getId() == 1) {
            Slots.reset();
            Options.reset();
            refresh(_menu);
        }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

class OptionMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _line as WatchUi.MenuItem;
    private var _kind as Number;

    function initialize(line as WatchUi.MenuItem, kind as Number) {
        Menu2InputDelegate.initialize();
        _line = line;
        _kind = kind;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var choice = item.getId() as Number;
        Options.set(_kind, choice);
        _line.setSubLabel(choiceName(_kind, choice));
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

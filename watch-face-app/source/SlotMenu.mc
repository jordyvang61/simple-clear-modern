import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// The Customize menu: pick a slot or an option, then pick what it shows. Slots have ids 0 to 4, options 10 and up, reset 20.
const RESET_ID = 20;

function optionName(kind as Number) as ResourceId {
    var names = [Rez.Strings.TimeFormat, Rez.Strings.DateFormat, Rez.Strings.DimmedView, Rez.Strings.DimmedLayout] as Array<ResourceId>;
    return names[kind];
}

function choiceName(kind as Number, choice as Number) as ResourceId {
    var names = [Rez.Strings.DimmedBoth, Rez.Strings.DimmedTimeOnly, Rez.Strings.DimmedDate, Rez.Strings.DimmedDay] as Array<ResourceId>;
    if (kind == Options.TIME) {
        names = [Rez.Strings.TimeTwelve, Rez.Strings.TimeTwelveBare, Rez.Strings.TimeTwentyFour, Rez.Strings.TimeWatch] as Array<ResourceId>;
    } else if (kind == Options.DATE) {
        names = [Rez.Strings.DateDayFirst, Rez.Strings.DateMonthFirst, Rez.Strings.DateYearFirst] as Array<ResourceId>;
    } else if (kind == Options.LAYOUT) {
        names = [Rez.Strings.LayoutSame, Rez.Strings.LayoutCentered] as Array<ResourceId>;
    }
    return names[choice];
}

// The line under an option's name: its current choice. The layout has nothing to place when only the time shows.
function optionNote(kind as Number) as ResourceId {
    if (kind == Options.LAYOUT && Options.get(Options.DIMMED) == Options.TIME_ONLY) {
        return Rez.Strings.LayoutUnused;
    }
    return choiceName(kind, Options.get(kind));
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
        if (kind >= Options.DIMMED && !System.getDeviceSettings().requiresBurnInProtection) {
            // Solar screens never dim, so these choices would do nothing there.
            continue;
        }
        menu.addItem(new WatchUi.MenuItem(optionName(kind), optionNote(kind), 10 + kind, null));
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
            line.setSubLabel(optionNote(kind));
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
            var choices = Options.ORDER[kind];
            for (var i = 0; i < choices.size(); i++) {
                menu.addItem(new WatchUi.MenuItem(choiceName(kind, choices[i]), null, choices[i], null));
            }
            menu.setFocus(menu.findItemById(Options.get(kind)));
            WatchUi.pushView(menu, new OptionMenuDelegate(_menu, kind), WatchUi.SLIDE_LEFT);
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
    private var _options as WatchUi.Menu2;
    private var _kind as Number;

    function initialize(options as WatchUi.Menu2, kind as Number) {
        Menu2InputDelegate.initialize();
        _options = options;
        _kind = kind;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        Options.set(_kind, item.getId() as Number);
        // The dimmed view also changes the layout's line.
        refresh(_options);
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

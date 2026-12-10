import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.services

// Display Settings: turn screens on and off, set their resolution, refresh
// rate, scale and orientation, and arrange them. As in Plasma, new
// settings go back to the old ones after 15 seconds unless you keep them,
// in case a screen ends up showing nothing.
FloatingWindow {
    id: win

    title: "Display Settings"
    color: Theme.window
    implicitWidth: 760
    implicitHeight: 680
    minimumSize: Qt.size(600, 600)

    // The settings being edited, by screen:
    // { name, enabled, w, h, r, scale, transform, mirror, x, y }
    property var draft: ({})
    // As they were when last read: for Reset, and to go back after Apply
    property var before: ({})
    // Connected screens, in order, and what Hyprland says about them
    property var keys: []
    property var monitorsByKey: ({})
    property string selected: ""
    // Bumped whenever the draft changes, to update what shows it
    property int rev: 0

    // After Apply: asking whether to keep the new settings
    property bool confirming: false
    property int countdown: 15
    property var revertData: null
    property string message: ""

    readonly property bool lidClosed: Displays.lid === "closed"
    readonly property bool dirty: {
        rev;
        return JSON.stringify(draft) !== JSON.stringify(before);
    }
    readonly property var sel: {
        rev;
        return draft[selected] || null;
    }
    readonly property var selMonitor: monitorsByKey[selected] || null

    function clone(o) {
        return JSON.parse(JSON.stringify(o));
    }

    // ------------------------------------------------------------ reading

    function load() {
        const mons = Displays.monitors;
        const names = Displays.screenKeys(mons);
        const byId = {};
        const byKey = {};
        const list = [];
        const d = {};
        for (const m of mons) byId[String(m.id)] = m;
        for (const m of mons) {
            const key = names[m.name];
            byKey[key] = m;
            list.push(key);
            const sv = Displays.saved.outputs[key];
            const has = sv && typeof sv === "object";
            const lidOff = Displays.isInternal(m.name) && lidClosed && m.disabled;
            const on = has ? sv.enabled !== false : (!m.disabled || lidOff);

            let mode = null;
            if (!m.disabled && m.width > 0)
                mode = { w: m.width, h: m.height, r: Math.round(m.refreshRate * 100) / 100 };
            else if (has && Displays.parseMode(sv.mode))
                mode = Displays.parseMode(sv.mode);
            else if (m.modes.length > 0)
                mode = m.modes[0];
            else
                mode = { w: m.width || 1920, h: m.height || 1080, r: 60 };
            if (!mode.r) {
                const same = m.modes.filter(x => x.w === mode.w && x.h === mode.h);
                mode.r = same.length > 0 ? same[0].r : 60;
            }

            let scale = !m.disabled ? m.scale : (has && typeof sv.scale === "number" ? sv.scale : 1);
            scale = Math.round(scale * 120) / 120 || 1;
            const transform = !m.disabled ? m.transform : (has && typeof sv.transform === "number" ? sv.transform : 0);
            let mirror = "";
            if (m.mirrorOf !== "none" && byId[m.mirrorOf]) mirror = names[byId[m.mirrorOf].name];
            else if (m.disabled && has && typeof sv.mirror === "string") mirror = sv.mirror;

            d[key] = {
                name: m.name,
                enabled: on,
                w: mode.w,
                h: mode.h,
                r: mode.r,
                scale: scale,
                transform: transform,
                mirror: mirror,
                x: m.x,
                y: m.y
            };
        }
        // the laptop's own screen first, then from left to right
        list.sort((a, b) => {
            const ia = Displays.isInternal(d[a].name) ? 0 : 1;
            const ib = Displays.isInternal(d[b].name) ? 0 : 1;
            if (ia !== ib) return ia - ib;
            return (d[a].x - d[b].x) || (d[a].y - d[b].y);
        });
        draft = d;
        before = clone(d);
        monitorsByKey = byKey;
        keys = list;
        if (!d[selected]) selected = list.length > 0 ? list[0] : "";
        rev++;
    }

    // Read again when the screens change, unless you are in the middle of
    // changing something (then only when a screen was plugged in or out).
    Connections {
        target: Displays
        function onMonitorsChanged() {
            const names = Displays.screenKeys(Displays.monitors);
            const now = Displays.monitors.map(m => names[m.name]).sort().join("\n");
            if (!win.dirty || now !== win.keys.slice().sort().join("\n")) win.load();
        }
        function onSavedChanged() {
            if (!win.dirty) win.load();
        }
        function onLidChanged() {
            if (!win.dirty) win.load();
        }
        function onFailed(message) {
            win.message = message;
        }
    }

    Component.onCompleted: {
        Displays.refresh();
        if (Displays.ready) load();
    }

    // ------------------------------------------------------------ helpers

    function labelFor(key) {
        const m = monitorsByKey[key];
        if (!m) return key;
        if (Displays.isInternal(m.name)) return "Built-in Screen";
        return m.model !== "" ? m.model : m.name;
    }

    function isInternal(key) {
        return !!draft[key] && Displays.isInternal(draft[key].name);
    }

    // Size on the desktop: pixels divided by the scale, turned with the screen
    function logical(s) {
        let w = Math.round(s.w / s.scale), h = Math.round(s.h / s.scale);
        if (s.transform % 2 === 1) [w, h] = [h, w];
        return { w: w, h: h };
    }

    // Screens that will be on: the same rules as Kirkshell's Hyprland config
    // (the lid closed with another screen on turns the laptop's screen off,
    // and at least one screen stays on)
    function onKeys(d) {
        const ks = keys.filter(k => !!d[k]);
        const want = {};
        let others = 0;
        for (const k of ks) {
            want[k] = d[k].enabled;
            if (want[k] && !Displays.isInternal(d[k].name)) others++;
        }
        if (lidClosed && others > 0)
            for (const k of ks)
                if (Displays.isInternal(d[k].name)) want[k] = false;
        if (!ks.some(k => want[k]))
            for (const k of ks) want[k] = true;
        return ks.filter(k => want[k]);
    }

    function mirroring(d, k, on) {
        const m = d[k].mirror;
        return m !== "" && m !== k && on.indexOf(m) >= 0 && d[m] && d[m].mirror === "";
    }

    // Screens that are on and show their own desktop: the ones arranged
    function placedKeys(d) {
        const on = onKeys(d);
        return on.filter(k => !mirroring(d, k, on));
    }

    function rect(d, k) {
        const l = logical(d[k]);
        return { x: d[k].x, y: d[k].y, w: l.w, h: l.h };
    }

    function overlaps(a, b) {
        return a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;
    }

    // Line up with the other screen's edges (or its middle, when very near)
    function magnet(v, start, end, size, other) {
        const targets = [[start, size * 0.12], [end - size, size * 0.12], [start + (other - size) / 2, size * 0.04]];
        let best = v, bestD = Infinity;
        for (const [t, reach] of targets) {
            const dist = Math.abs(v - t);
            if (dist <= reach && dist < bestD) {
                bestD = dist;
                best = t;
            }
        }
        return best;
    }

    // Where a screen goes: next to one of the others, overlapping none, as
    // close as can be to where it was put, lined up with an edge when near.
    function snap(s, others) {
        if (others.length === 0) return { x: 0, y: 0 };
        let best = null, bestD = Infinity;
        const tryAt = (x, y) => {
            const r = { x: Math.round(x), y: Math.round(y), w: s.w, h: s.h };
            for (const o of others)
                if (overlaps(r, o)) return;
            const dist = Math.hypot(r.x - s.x, r.y - s.y);
            if (dist < bestD) {
                bestD = dist;
                best = r;
            }
        };
        for (const o of others) {
            for (const x of [o.x - s.w, o.x + o.w]) {
                const y = Math.max(o.y - s.h + 1, Math.min(o.y + o.h - 1, s.y));
                tryAt(x, magnet(y, o.y, o.y + o.h, s.h, o.h));
            }
            for (const y of [o.y - s.h, o.y + o.h]) {
                const x = Math.max(o.x - s.w + 1, Math.min(o.x + o.w - 1, s.x));
                tryAt(magnet(x, o.x, o.x + o.w, s.w, o.w), y);
            }
        }
        if (!best) best = { x: Math.max(...others.map(o => o.x + o.w)), y: Math.min(...others.map(o => o.y)) };
        return { x: best.x, y: best.y };
    }

    // Make the screens that are on touch without overlapping: `first` (the
    // one just moved) stays where it is, the others follow from left to right.
    function relayout(d, first) {
        const ks = placedKeys(d);
        if (ks.length === 0) return;
        const rects = {};
        for (const k of ks) rects[k] = rect(d, k);
        const order = ks.slice().sort((a, b) => (rects[a].x - rects[b].x) || (rects[a].y - rects[b].y));
        if (first && rects[first]) {
            order.splice(order.indexOf(first), 1);
            order.unshift(first);
        }
        const placed = [];
        for (const k of order) {
            const r = rects[k];
            if (placed.length > 0) {
                const p = snap(r, placed);
                r.x = p.x;
                r.y = p.y;
            }
            placed.push(r);
        }
        const minX = Math.min(...placed.map(r => r.x));
        const minY = Math.min(...placed.map(r => r.y));
        for (const k of ks) {
            d[k].x = rects[k].x - minX;
            d[k].y = rects[k].y - minY;
        }
    }

    // ------------------------------------------------------------ changes

    function update(key, fields) {
        const d = clone(draft);
        const s = d[key];
        if (!s) return;
        const setBefore = Displays.layoutKey(onKeys(d));
        const wasPlaced = placedKeys(d).indexOf(key) >= 0;
        for (const f in fields) s[f] = fields[f];
        // a scale that fits the new resolution
        if (fields.w !== undefined || fields.h !== undefined) s.scale = Displays.fitScale(s.w, s.h, s.scale) || 1;
        // nothing may show the same as a screen that is off or itself a copy
        for (const k of keys)
            if (d[k] && d[k].mirror !== "" && (!d[d[k].mirror] || !d[d[k].mirror].enabled || d[d[k].mirror].mirror !== "")) d[k].mirror = "";
        // Other screens on now: arranged as they were the last time these
        // screens were on together, or with a screen that comes on to the
        // right of the others.
        const on = onKeys(d);
        const setKey = Displays.layoutKey(on);
        const layout = setKey !== setBefore ? Displays.saved.layouts[setKey] : null;
        if (layout && typeof layout === "object") {
            for (const k of on) {
                const p = layout[k];
                if (p && typeof p.x === "number" && typeof p.y === "number") {
                    d[k].x = p.x;
                    d[k].y = p.y;
                }
            }
        } else if (!wasPlaced && placedKeys(d).indexOf(key) >= 0) {
            const others = placedKeys(d).filter(k => k !== key).map(k => rect(d, k));
            if (others.length > 0) {
                s.x = Math.max(...others.map(o => o.x + o.w));
                s.y = Math.min(...others.map(o => o.y));
            }
        }
        relayout(d, null);
        draft = d;
        rev++;
    }

    function dropped(key, x, y) {
        const d = clone(draft);
        if (!d[key]) return;
        const r = rect(d, key);
        const others = placedKeys(d).filter(k => k !== key).map(k => rect(d, k));
        const p = snap({ x: Math.round(x), y: Math.round(y), w: r.w, h: r.h }, others);
        d[key].x = p.x;
        d[key].y = p.y;
        relayout(d, key);
        draft = d;
        rev++;
    }

    function reset() {
        draft = clone(before);
        rev++;
    }

    // ------------------------------------------------------------ saving

    function settingsFrom(state) {
        const data = clone(Displays.saved);
        if (!data.outputs || typeof data.outputs !== "object") data.outputs = {};
        if (!data.layouts || typeof data.layouts !== "object") data.layouts = {};
        for (const k of keys) {
            const s = state[k];
            const m = monitorsByKey[k];
            if (!s) continue;
            data.outputs[k] = {
                name: s.name,
                description: m ? m.description : "",
                enabled: s.enabled,
                mode: `${s.w}x${s.h}@${s.r.toFixed(2)}`,
                scale: s.scale,
                transform: s.transform,
                mirror: s.mirror
            };
        }
        const on = onKeys(state);
        const layout = {};
        for (const k of on)
            if (!mirroring(state, k, on)) layout[k] = { x: state[k].x, y: state[k].y };
        data.layouts[Displays.layoutKey(on)] = layout;
        return data;
    }

    function apply() {
        if (!dirty || confirming) return;
        message = "";
        revertData = settingsFrom(before);
        const data = settingsFrom(draft);
        before = clone(draft);
        rev++;
        Displays.save(data);
        countdown = 15;
        confirming = true;
        tick.restart();
    }

    function keep() {
        confirming = false;
        tick.stop();
        revertData = null;
    }

    function revert() {
        tick.stop();
        confirming = false;
        if (revertData) Displays.save(revertData);
        revertData = null;
        message = "The previous display settings are back.";
    }

    Timer {
        id: tick
        interval: 1000
        repeat: true
        onTriggered: {
            win.countdown--;
            if (win.countdown <= 0) win.revert();
        }
    }

    // Closed while asking: go back, as when the time runs out
    onClosed: {
        if (confirming) revert();
        Ui.displaysOpen = false;
    }
    Component.onDestruction: if (confirming) revert()

    // ------------------------------------------------------------ choices

    function aspect(w, h) {
        const known = [[16, 9], [16, 10], [4, 3], [5, 4], [3, 2], [21, 9], [32, 9]];
        for (const a of known)
            if (Math.abs(w / h - a[0] / a[1]) < 0.025) return ` (${a[0]}:${a[1]})`;
        return "";
    }

    readonly property var resolutionOptions: {
        const m = selMonitor, s = sel;
        if (!m || !s) return [];
        const seen = {}, out = [];
        const add = (w, h) => {
            if (seen[w + "x" + h]) return;
            seen[w + "x" + h] = true;
            out.push({ text: `${w} × ${h}` + aspect(w, h), value: { w: w, h: h } });
        };
        for (const x of m.modes) add(x.w, x.h);
        add(s.w, s.h);
        out.sort((a, b) => (b.value.w * b.value.h - a.value.w * a.value.h) || (b.value.w - a.value.w));
        return out;
    }

    function hz(r) {
        return `${Number(r.toFixed(2))} Hz`;
    }

    readonly property var refreshOptions: {
        const m = selMonitor, s = sel;
        if (!m || !s) return [];
        const rates = m.modes.filter(x => x.w === s.w && x.h === s.h).map(x => x.r);
        if (rates.indexOf(s.r) < 0) rates.push(s.r);
        return Array.from(new Set(rates)).sort((a, b) => b - a).map(r => ({ text: hz(r), value: r }));
    }

    readonly property var scaleOptions: {
        const s = sel;
        if (!s) return [];
        const seen = {}, out = [];
        const add = v => {
            if (v === null || v === undefined) return;
            const k = Math.round(v * 120);
            if (seen[k]) return;
            seen[k] = true;
            out.push({ text: Math.round(k / 1.2) + "%", value: k / 120 });
        };
        for (const v of [1, 1.25, 1.5, 1.75, 2, 2.25, 2.5, 2.75, 3]) add(Displays.fitScale(s.w, s.h, v));
        add(s.scale);
        out.sort((a, b) => a.value - b.value);
        return out;
    }

    readonly property var orientationOptions: {
        const out = [
            { text: "Landscape", value: 0 },
            { text: "Portrait", value: 1 },
            { text: "Landscape, upside down", value: 2 },
            { text: "Portrait, upside down", value: 3 }
        ];
        if (sel && sel.transform >= 4) out.push({ text: "Flipped (from your own settings)", value: sel.transform });
        return out;
    }

    readonly property var mirrorOptions: {
        rev;
        const out = [{ text: "Its own desktop", value: "" }];
        for (const k of keys)
            if (k !== selected && draft[k] && draft[k].enabled && draft[k].mirror === "")
                out.push({ text: "The same as " + labelFor(k), value: k });
        return out;
    }

    readonly property int screensOn: {
        rev;
        return keys.filter(k => draft[k] && draft[k].enabled).length;
    }

    readonly property var arrangement: {
        rev;
        if (keys.length === 0) return [];
        const out = [];
        for (const k of placedKeys(draft)) {
            const r = rect(draft, k);
            out.push({ key: k, label: labelFor(k), detail: `${draft[k].name} · ${r.w} × ${r.h}`, x: r.x, y: r.y, w: r.w, h: r.h });
        }
        return out;
    }

    readonly property bool selOffByLid: {
        rev;
        return !!sel && sel.enabled && isInternal(selected) && onKeys(draft).indexOf(selected) < 0;
    }

    readonly property bool hasLaptopScreen: {
        rev;
        return keys.some(k => isInternal(k));
    }

    // ------------------------------------------------------------ the window

    Item {
        anchors.fill: parent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 14

            // The screens, arranged
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 240
                radius: Theme.bigRadius
                color: Theme.viewAlt
                border.width: 1
                border.color: Theme.line

                Arrangement {
                    anchors.fill: parent
                    screens: win.arrangement
                    selected: win.selected
                    onPicked: key => win.selected = key
                    onDropped: (key, x, y) => win.dropped(key, x, y)
                }

                KText {
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    anchors.margins: 10
                    visible: win.arrangement.length > 1
                    text: "Drag the screens to arrange them"
                    color: Theme.textMuted
                    font.pointSize: Theme.smallFontSize
                }

                KText {
                    anchors.centerIn: parent
                    visible: win.keys.length === 0
                    text: Displays.ready ? "No screens found" : "Looking for screens…"
                    color: Theme.textMuted
                }
            }

            // All connected screens, on or off: pick one to change it
            Flow {
                Layout.fillWidth: true
                spacing: 6
                visible: win.keys.length > 1

                Repeater {
                    model: win.keys

                    IconButton {
                        required property string modelData
                        readonly property var s: { win.rev; return win.draft[modelData]; }

                        flat: false
                        checked: win.selected === modelData
                        icon: win.isInternal(modelData) ? "computer-laptop" : "video-display"
                        iconSize: 18
                        text: win.labelFor(modelData) + (s && !s.enabled ? " (off)" : "")
                        onClicked: win.selected = modelData
                    }
                }
            }

            // The chosen screen's settings
            GridLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 8
                columns: 2
                columnSpacing: 12
                rowSpacing: 10
                visible: win.sel !== null

                Column {
                    Layout.columnSpan: 2
                    Layout.fillWidth: true
                    Layout.bottomMargin: 2
                    spacing: 2

                    KText {
                        width: parent.width
                        text: win.selected === "" ? "" : win.labelFor(win.selected)
                        font.pointSize: Theme.fontSize + 2
                        font.weight: Font.DemiBold
                    }
                    KText {
                        width: parent.width
                        text: {
                            const m = win.selMonitor;
                            if (!m) return "";
                            const what = [m.make, m.model].filter(x => x !== "").join(" ");
                            return (what !== "" ? what + "  ·  " : "") + m.name;
                        }
                        color: Theme.textMuted
                        font.pointSize: Theme.smallFontSize
                    }
                }

                KText {
                    Layout.alignment: Qt.AlignRight
                    text: "Screen:"
                }
                RowLayout {
                    spacing: 10

                    KSwitch {
                        checked: !!win.sel && win.sel.enabled
                        // one screen always stays on
                        enabled: !(win.sel && win.sel.enabled && win.screensOn <= 1)
                        opacity: enabled ? 1 : 0.5
                        onToggled: on => win.update(win.selected, { enabled: on })
                    }
                    KText {
                        text: !win.sel ? "" : !win.sel.enabled ? "Off"
                              : win.selOffByLid ? "On (off while the lid is closed)"
                              : win.screensOn <= 1 ? "On (the only screen on)" : "On"
                        color: win.sel && win.sel.enabled && !win.selOffByLid ? Theme.text : Theme.textMuted
                    }
                }

                KText {
                    Layout.alignment: Qt.AlignRight
                    text: "Show:"
                    visible: win.keys.length > 1
                }
                KComboBox {
                    visible: win.keys.length > 1
                    enabled: !!win.sel && win.sel.enabled
                    Layout.preferredWidth: 300
                    popupLayer: dropLayer
                    options: win.mirrorOptions
                    value: win.sel ? win.sel.mirror : ""
                    onActivated: v => win.update(win.selected, { mirror: v })
                }

                KText {
                    Layout.alignment: Qt.AlignRight
                    text: "Resolution:"
                }
                KComboBox {
                    enabled: !!win.sel && win.sel.enabled
                    Layout.preferredWidth: 300
                    popupLayer: dropLayer
                    options: win.resolutionOptions
                    value: win.sel ? { w: win.sel.w, h: win.sel.h } : null
                    onActivated: v => {
                        const rates = win.selMonitor ? win.selMonitor.modes.filter(x => x.w === v.w && x.h === v.h).map(x => x.r) : [];
                        const r = rates.indexOf(win.sel.r) >= 0 ? win.sel.r : (rates.length > 0 ? Math.max(...rates) : win.sel.r);
                        win.update(win.selected, { w: v.w, h: v.h, r: r });
                    }
                }

                KText {
                    Layout.alignment: Qt.AlignRight
                    text: "Refresh rate:"
                }
                KComboBox {
                    enabled: !!win.sel && win.sel.enabled
                    Layout.preferredWidth: 300
                    popupLayer: dropLayer
                    options: win.refreshOptions
                    value: win.sel ? win.sel.r : 0
                    onActivated: v => win.update(win.selected, { r: v })
                }

                KText {
                    Layout.alignment: Qt.AlignRight
                    text: "Scale:"
                }
                RowLayout {
                    spacing: 10

                    KComboBox {
                        enabled: !!win.sel && win.sel.enabled
                        Layout.preferredWidth: 300
                        popupLayer: dropLayer
                        options: win.scaleOptions
                        value: win.sel ? win.sel.scale : 1
                        onActivated: v => win.update(win.selected, { scale: v })
                    }
                    KText {
                        visible: !!win.sel && win.sel.enabled
                        text: {
                            if (!win.sel) return "";
                            const l = win.logical(win.sel);
                            return `Looks like ${l.w} × ${l.h}`;
                        }
                        color: Theme.textMuted
                        font.pointSize: Theme.smallFontSize
                    }
                }

                KText {
                    Layout.alignment: Qt.AlignRight
                    text: "Orientation:"
                }
                KComboBox {
                    enabled: !!win.sel && win.sel.enabled
                    Layout.preferredWidth: 300
                    popupLayer: dropLayer
                    options: win.orientationOptions
                    value: win.sel ? win.sel.transform : 0
                    onActivated: v => win.update(win.selected, { transform: v })
                }
            }

            KText {
                Layout.fillWidth: true
                Layout.leftMargin: 8
                visible: win.hasLaptopScreen && Displays.lid !== ""
                wrapMode: Text.WordWrap
                elide: Text.ElideNone
                text: "Closing the lid while another screen is on turns the built-in screen off and keeps the others on. Opening it turns the built-in screen back on."
                color: Theme.textMuted
                font.pointSize: Theme.smallFontSize
            }

            Item { Layout.fillHeight: true }

            // Reset and Apply
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                KButton {
                    text: "Reset"
                    icon: "edit-undo"
                    enabled: win.dirty && !win.confirming
                    onClicked: win.reset()
                }

                KText {
                    Layout.fillWidth: true
                    text: win.message
                    color: Theme.textMuted
                    horizontalAlignment: Text.AlignHCenter
                }

                KButton {
                    text: "Apply"
                    icon: "dialog-ok-apply"
                    primary: true
                    enabled: win.dirty && !win.confirming
                    onClicked: win.apply()
                }
            }
        }

        // Keep the new settings?
        Rectangle {
            anchors.fill: parent
            visible: win.confirming
            color: Theme.alpha(Theme.window, 0.6)

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onWheel: w => w.accepted = true
            }

            Frame {
                anchors.centerIn: parent
                width: 420
                height: confirmCol.implicitHeight + 40

                ColumnLayout {
                    id: confirmCol
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 12

                    KText {
                        Layout.fillWidth: true
                        text: "Keep these display settings?"
                        font.pointSize: Theme.fontSize + 2
                        font.weight: Font.DemiBold
                    }

                    KText {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        elide: Text.ElideNone
                        text: `The previous settings come back in ${win.countdown} second${win.countdown === 1 ? "" : "s"}.`
                        color: Theme.textMuted
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        spacing: 8

                        Item { Layout.fillWidth: true }

                        KButton {
                            text: "Revert"
                            onClicked: win.revert()
                        }

                        KButton {
                            text: "Keep"
                            primary: true
                            onClicked: win.keep()
                        }
                    }
                }
            }
        }

        DropDownLayer {
            id: dropLayer
        }
    }
}

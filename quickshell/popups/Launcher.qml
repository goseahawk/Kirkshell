import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.common
import qs.services

// The application launcher, laid out like Plasma's Kickoff: search at the
// top, categories on the left, apps on the right, places and power
// buttons at the bottom.
PanelPopup {
    id: root

    popupName: "launcher"
    wantsKeyboard: true
    popupWidth: 680
    popupHeight: 580

    property string query: ""
    property string tab: "apps"          // "apps" or "places"
    property string section: "favorites" // "favorites", "all" or a category
    property var fileResults: []

    readonly property var favorites: {
        Apps.revision;
        return Settings.favorites.map(id => Apps.resolve(id)).filter(e => e);
    }

    readonly property var sections: {
        const list = [
            { key: "favorites", name: "Favorites", icon: "favorite" },
            { key: "all", name: "All Applications", icon: "applications-all" }
        ];
        for (const c of Apps.categories)
            if (Apps.inCategory(c.name).length > 0) list.push({ key: c.name, name: c.name, icon: c.icon });
        if (Apps.inCategory("Lost & Found").length > 0)
            list.push({ key: "Lost & Found", name: "Lost & Found", icon: "applications-other" });
        return list;
    }

    readonly property var sectionApps: {
        if (section === "all") return Apps.all;
        if (section === "favorites") return [];
        return Apps.inCategory(section);
    }

    // Search results: apps, then a calculation, files and places, and
    // finally running the text as a command (like KRunner)
    readonly property var results: {
        const q = query.trim();
        if (q === "") return [];
        const list = Apps.search(q).map(e => ({
            kind: "Application", entry: e, name: e.name,
            sub: e.genericName || e.comment || "", icon: e.icon,
            run: () => Apps.launch(e)
        }));

        const calc = calculate(q);
        if (calc !== null) {
            list.unshift({
                kind: "Calculator", name: calc, sub: "Press Enter to copy " + calc, icon: "accessories-calculator",
                run: () => Quickshell.execDetached(["wl-copy", "--", calc])
            });
        }

        const path = q.startsWith("~") ? User.home + q.slice(1) : q;
        if (path.startsWith("/")) {
            list.push({ kind: "Location", name: "Open " + path, sub: "", icon: "document-open-folder",
                        run: () => Quickshell.execDetached(["xdg-open", path]) });
        } else if (/^(https?:\/\/)\S+$/.test(q) || /^[\w-]+(\.[\w-]+)+(\/\S*)?$/.test(q) && !/\s/.test(q) && !/^\d+(\.\d+)*$/.test(q)) {
            const url = q.startsWith("http") ? q : "https://" + q;
            list.push({ kind: "Location", name: "Open " + url, sub: "In your web browser", icon: "internet-web-browser",
                        run: () => Quickshell.execDetached(["xdg-open", url]) });
        }

        for (const f of fileResults) {
            list.push({ kind: "File", name: f.split("/").pop(), sub: f.replace(User.home, "~"), icon: fileIcon(f),
                        run: () => Quickshell.execDetached(["xdg-open", f]) });
        }

        list.push({ kind: "Command", name: "Run “" + q + "”", sub: "Runs the command", icon: "system-run",
                    run: () => Quickshell.execDetached(["sh", "-c", q]) });
        return list;
    }

    function calculate(q) {
        let expr = q.replace(/^=\s*/, "").replace(/,/g, ".").replace(/×/g, "*").replace(/÷/g, "/");
        if (!/^[\d\s+\-*/%^().]+$/.test(expr) || !/\d/.test(expr) || !/[+\-*/%^]/.test(expr)) return null;
        expr = expr.replace(/\^/g, "**");
        try {
            const v = Function('"use strict"; return (' + expr + ");")();
            if (typeof v !== "number" || !isFinite(v)) return null;
            return String(Math.round(v * 1e10) / 1e10);
        } catch (e) {
            return null;
        }
    }

    function fileIcon(path) {
        const ext = (path.split(".").pop() || "").toLowerCase();
        const map = {
            pdf: "application-pdf", png: "image-x-generic", jpg: "image-x-generic", jpeg: "image-x-generic",
            gif: "image-x-generic", webp: "image-x-generic", svg: "image-svg+xml", mp3: "audio-x-generic",
            flac: "audio-x-generic", ogg: "audio-x-generic", wav: "audio-x-generic", mp4: "video-x-generic",
            mkv: "video-x-generic", webm: "video-x-generic", odt: "x-office-document", doc: "x-office-document",
            docx: "x-office-document", ods: "x-office-spreadsheet", xlsx: "x-office-spreadsheet",
            odp: "x-office-presentation", pptx: "x-office-presentation", zip: "application-zip",
            tar: "application-x-tar", gz: "application-x-compressed-tar", txt: "text-plain", md: "text-markdown"
        };
        return map[ext] || "text-x-generic";
    }

    // The list that keyboard selection moves in
    readonly property var currentView: query !== "" ? resultsView
                                     : tab === "places" ? placesView
                                     : section === "favorites" ? favoritesView : appsView

    function launchCurrent() {
        const v = currentView;
        if (v === resultsView) {
            const r = results[Math.max(0, resultsView.currentIndex)];
            if (r) { Ui.close(); r.run(); }
        } else if (v === placesView) {
            const p = User.places[placesView.currentIndex];
            if (p) { Ui.close(); User.openPlace(p.url); }
        } else if (v === favoritesView) {
            const e = favorites[favoritesView.currentIndex];
            if (e) { Ui.close(); Apps.launch(e); }
        } else {
            const e = sectionApps[appsView.currentIndex];
            if (e) { Ui.close(); Apps.launch(e); }
        }
    }

    function handleKey(event) {
        const v = currentView;
        const count = v.count;
        const grid = v === favoritesView;
        let i = v.currentIndex;
        switch (event.key) {
        case Qt.Key_Down:
            i = i < 0 ? 0 : Math.min(count - 1, i + (grid ? 4 : 1));
            break;
        case Qt.Key_Up:
            i = Math.max(0, i - (grid ? 4 : 1));
            break;
        case Qt.Key_Right:
            if (!grid || query !== "") return;
            i = Math.min(count - 1, i + 1);
            break;
        case Qt.Key_Left:
            if (!grid || query !== "") return;
            i = Math.max(0, i - 1);
            break;
        case Qt.Key_PageDown:
            i = Math.min(count - 1, i + 8);
            break;
        case Qt.Key_PageUp:
            i = Math.max(0, i - 8);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            launchCurrent();
            event.accepted = true;
            return;
        case Qt.Key_Tab:
            tab = tab === "apps" ? "places" : "apps";
            event.accepted = true;
            return;
        default:
            return;
        }
        v.currentIndex = i;
        event.accepted = true;
    }

    function appMenu(entry) {
        const list = [];
        for (const a of entry.actions) {
            const action = a;
            list.push({ text: action.name, icon: action.icon, run: () => { Ui.close(); action.execute(); } });
        }
        if (list.length > 0) list.push({ separator: true });
        const fav = Apps.isFavorite(entry);
        list.push({ text: fav ? "Remove from Favorites" : "Add to Favorites", icon: fav ? "bookmark-remove" : "bookmark-new",
                    run: () => Apps.toggleFavorite(entry) });
        const pinned = Apps.isPinned(entry);
        list.push({ text: pinned ? "Unpin from Panel" : "Pin to Panel", icon: pinned ? "window-unpin" : "window-pin",
                    run: () => Apps.togglePinned(entry) });
        return list;
    }

    function showAppMenu(entry, item, x, y) {
        const p = item.mapToItem(menu, x, y);
        menu.open(appMenu(entry), p.x, p.y);
    }

    onOpened: {
        search.text = "";
        tab = "apps";
        section = "favorites";
        favoritesView.currentIndex = -1;
        appsView.currentIndex = -1;
        menu.close();
        search.forceFocus();
    }

    onQueryChanged: {
        fileResults = [];
        resultsView.currentIndex = 0;
        if (query.trim().length >= 3) fileSearchTimer.restart();
        else fileSearchTimer.stop();
    }

    // Files, from Baloo (the KDE file index), when it is running
    Timer {
        id: fileSearchTimer
        interval: 300
        onTriggered: {
            fileSearch.running = false;
            fileSearch.command = ["baloosearch6", "-l", "6", root.query.trim()];
            fileSearch.running = true;
        }
    }

    Process {
        id: fileSearch
        stdout: StdioCollector {
            onStreamFinished: {
                const files = text.split("\n").map(s => s.trim()).filter(s => s.startsWith("/"));
                root.fileResults = files.slice(0, 6);
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header: who you are, and the search box
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 60
            Layout.leftMargin: 14
            Layout.rightMargin: 14
            spacing: 10

            // Your picture, or the first letter of your name
            Item {
                implicitWidth: 36
                implicitHeight: 36

                Rectangle {
                    anchors.fill: parent
                    radius: 18
                    color: Theme.accent

                    KText {
                        anchors.centerIn: parent
                        text: User.name.charAt(0).toUpperCase()
                        color: Theme.accentText
                        font.pointSize: Theme.fontSize + 4
                        font.weight: Font.Bold
                    }
                }

                ClippingRectangle {
                    anchors.fill: parent
                    radius: 18
                    color: "transparent"
                    visible: avatar.status === Image.Ready

                    Image {
                        id: avatar
                        anchors.fill: parent
                        source: User.avatar !== "" ? "file://" + User.avatar : ""
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(72, 72)
                        asynchronous: true
                    }
                }
            }

            KText {
                text: User.name
                font.weight: Font.DemiBold
                font.pointSize: Theme.fontSize + 1
                Layout.maximumWidth: 200
            }

            Item { Layout.fillWidth: true }

            KTextField {
                id: search
                Layout.preferredWidth: 380
                icon: "search"
                placeholder: "Search…"
                onTextChanged: root.query = text
                onKeyPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        if (search.text !== "") search.text = "";
                        else Ui.close();
                        event.accepted = true;
                    } else {
                        root.handleKey(event);
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.line
        }

        // Body
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            // Categories, or places
            ListView {
                id: sidebar
                visible: root.query === ""
                x: 8
                y: 8
                width: 210
                height: parent.height - 16
                clip: true
                spacing: 2
                model: root.tab === "apps" ? root.sections : [{ key: "computer", name: "Computer", icon: "computer" }]
                boundsBehavior: Flickable.StopAtBounds

                delegate: Item {
                    id: side
                    required property var modelData
                    readonly property bool selected: root.tab === "places" || root.section === modelData.key
                    width: sidebar.width
                    height: 36

                    HoverRect {
                        anchors.fill: parent
                        hovered: sideMouse.containsMouse
                        checked: side.selected
                    }

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 10
                        spacing: 10

                        KIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: side.modelData.icon
                            fallback: "applications-other"
                            implicitSize: 22
                        }
                        KText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: side.modelData.name
                            width: side.width - 52
                        }
                    }

                    // Kickoff switches categories when you hover them
                    Timer {
                        id: hoverSwitch
                        interval: 150
                        onTriggered: if (root.tab === "apps") root.section = side.modelData.key
                    }

                    MouseArea {
                        id: sideMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onContainsMouseChanged: {
                            if (containsMouse) hoverSwitch.restart();
                            else hoverSwitch.stop();
                        }
                        onClicked: if (root.tab === "apps") root.section = side.modelData.key
                    }
                }
            }

            Rectangle {
                visible: root.query === ""
                x: sidebar.x + sidebar.width + 8
                y: 8
                width: 1
                height: parent.height - 16
                color: Theme.line
            }

            Item {
                id: content
                visible: root.query === ""
                x: sidebar.x + sidebar.width + 17
                y: 8
                width: parent.width - x - 8
                height: parent.height - 16

                // Favourites as a grid of icons
                GridView {
                    id: favoritesView
                    anchors.fill: parent
                    visible: root.tab === "apps" && root.section === "favorites"
                    clip: true
                    cellWidth: Math.floor(width / 4)
                    cellHeight: 104
                    model: root.favorites
                    currentIndex: -1
                    boundsBehavior: Flickable.StopAtBounds
                    // (the mouse drags apps out instead of scrolling)
                    acceptedButtons: Qt.NoButton
                    keyNavigationEnabled: false

                    delegate: Item {
                        id: fav
                        required property var modelData
                        required property int index
                        width: favoritesView.cellWidth
                        height: favoritesView.cellHeight

                        HoverRect {
                            anchors.fill: parent
                            anchors.margins: 3
                            hovered: favoritesView.currentIndex === fav.index
                            pressed: favMouse.pressed
                        }

                        Column {
                            anchors.centerIn: parent
                            spacing: 6

                            KIcon {
                                anchors.horizontalCenter: parent.horizontalCenter
                                name: fav.modelData.icon
                                fallback: "application-x-executable"
                                implicitSize: 48
                            }
                            KText {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: fav.width - 12
                                horizontalAlignment: Text.AlignHCenter
                                text: fav.modelData.name
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                height: implicitHeight
                            }
                        }

                        MouseArea {
                            id: favMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            drag.target: favDrag
                            onContainsMouseChanged: if (containsMouse) favoritesView.currentIndex = fav.index
                            onClicked: m => {
                                if (m.button === Qt.RightButton) {
                                    root.showAppMenu(fav.modelData, fav, m.x, m.y);
                                } else {
                                    Ui.close();
                                    Apps.launch(fav.modelData);
                                }
                            }
                        }

                        AppDrag {
                            id: favDrag
                            entry: fav.modelData
                            dragging: favMouse.drag.active
                        }
                    }

                    KText {
                        anchors.centerIn: parent
                        visible: favoritesView.count === 0
                        text: "Right-click an app to add it to your favorites"
                        color: Theme.textMuted
                    }
                }

                // All apps, or one category
                ListView {
                    id: appsView
                    anchors.fill: parent
                    visible: root.tab === "apps" && root.section !== "favorites"
                    clip: true
                    model: root.sectionApps
                    currentIndex: -1
                    boundsBehavior: Flickable.StopAtBounds
                    acceptedButtons: Qt.NoButton
                    keyNavigationEnabled: false
                    highlightMoveDuration: 0

                    delegate: AppRow {
                        required property var modelData
                        required property int index
                        width: appsView.width
                        entry: modelData
                        name: modelData.name
                        icon: modelData.icon
                        selected: appsView.currentIndex === index
                        onHoveredChanged: if (hovered) appsView.currentIndex = index
                        onActivated: { Ui.close(); Apps.launch(modelData); }
                        onMenuRequested: (item, x, y) => root.showAppMenu(modelData, item, x, y)
                    }
                }

                // Places
                ListView {
                    id: placesView
                    anchors.fill: parent
                    visible: root.tab === "places"
                    clip: true
                    model: User.places
                    currentIndex: -1
                    boundsBehavior: Flickable.StopAtBounds
                    acceptedButtons: Qt.NoButton
                    keyNavigationEnabled: false

                    delegate: AppRow {
                        required property var modelData
                        required property int index
                        width: placesView.width
                        big: true
                        name: modelData.name
                        sub: modelData.url.startsWith("/") ? modelData.url.replace(User.home, "~") : ""
                        icon: modelData.icon
                        selected: placesView.currentIndex === index
                        onHoveredChanged: if (hovered) placesView.currentIndex = index
                        onActivated: { Ui.close(); User.openPlace(modelData.url); }
                    }
                }
            }

            // Search results
            ListView {
                id: resultsView
                visible: root.query !== ""
                anchors.fill: parent
                anchors.margins: 8
                clip: true
                model: root.results
                currentIndex: 0
                boundsBehavior: Flickable.StopAtBounds
                acceptedButtons: Qt.NoButton
                keyNavigationEnabled: false

                delegate: AppRow {
                    required property var modelData
                    required property int index
                    width: resultsView.width
                    entry: modelData.entry || null
                    big: true
                    name: modelData.name
                    sub: modelData.sub
                    kind: modelData.kind
                    icon: modelData.icon
                    selected: resultsView.currentIndex === index
                    onHoveredChanged: if (hovered) resultsView.currentIndex = index
                    onActivated: { Ui.close(); modelData.run(); }
                    onMenuRequested: (item, x, y) => { if (modelData.entry) root.showAppMenu(modelData.entry, item, x, y); }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.line
        }

        // Footer: tabs on the left, power buttons on the right
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 50
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            spacing: 4

            IconButton {
                icon: "applications-all"
                text: "Applications"
                iconSize: 16
                checked: root.tab === "apps"
                onClicked: { root.tab = "apps"; search.forceFocus(); }
            }
            IconButton {
                icon: "compass"
                fallbackIcon: "folder-open"
                text: "Places"
                iconSize: 16
                checked: root.tab === "places"
                onClicked: { root.tab = "places"; search.forceFocus(); }
            }

            Item { Layout.fillWidth: true }

            IconButton {
                icon: "system-suspend"
                text: "Sleep"
                iconSize: 16
                onClicked: { Ui.close(); Session.suspend(); }
            }
            IconButton {
                icon: "system-reboot"
                text: "Restart"
                iconSize: 16
                onClicked: Session.showLogout("reboot")
            }
            IconButton {
                icon: "system-shutdown"
                text: "Shut Down"
                iconSize: 16
                onClicked: Session.showLogout("shutdown")
            }
            IconButton {
                id: more
                icon: "overflow-menu"
                fallbackIcon: "application-menu"
                iconSize: 16
                tooltip: "Leave"
                onClicked: {
                    const p = more.mapToItem(menu, 0, 0);
                    menu.open([
                        { text: "Lock", icon: "system-lock-screen", run: () => { Ui.close(); Session.lock(); } },
                        { text: "Log Out", icon: "system-log-out", run: () => Session.showLogout("logout") }
                    ], p.x - 160, p.y - 80);
                }
            }
        }
    }

    ContextMenu {
        id: menu
        onShownChanged: if (!shown) search.forceFocus()
    }

    // One row in the lists
    component AppRow: Item {
        id: row

        // The app (rows for apps can be dragged out, to the panel)
        property var entry: null
        property string name: ""
        property string sub: ""
        property string kind: ""
        property string icon: ""
        property bool big: false
        property bool selected: false
        readonly property bool hovered: rowMouse.containsMouse

        signal activated
        signal menuRequested(var item, real x, real y)

        height: big ? 50 : 38

        HoverRect {
            anchors.fill: parent
            hovered: row.selected
            pressed: rowMouse.pressed
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 10

            KIcon {
                name: row.icon
                fallback: "application-x-executable"
                implicitSize: row.big ? 32 : 22
                Layout.preferredWidth: row.big ? 32 : 22
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                KText {
                    text: row.name
                    Layout.fillWidth: true
                }
                KText {
                    visible: row.sub !== ""
                    text: row.sub
                    color: Theme.textMuted
                    font.pointSize: Theme.smallFontSize
                    Layout.fillWidth: true
                }
            }

            KText {
                visible: row.kind !== "" && row.selected
                text: row.kind
                color: Theme.textMuted
                font.pointSize: Theme.smallFontSize
            }
        }

        MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            drag.target: row.entry ? rowDrag : null
            onClicked: m => {
                if (m.button === Qt.RightButton) row.menuRequested(row, m.x, m.y);
                else row.activated();
            }
        }

        AppDrag {
            id: rowDrag
            entry: row.entry
            dragging: rowMouse.drag.active
        }
    }

    // Dragging an app out of the launcher: drop it on the panel to pin it
    // there (or its desktop file into a file manager). The launcher closes
    // once it has been dropped.
    component AppDrag: Item {
        id: dragItem

        property var entry: null
        property bool dragging: false

        width: 1
        height: 1
        Drag.active: dragging && entry !== null
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.CopyAction | Qt.LinkAction
        Drag.proposedAction: Qt.CopyAction
        Drag.imageSource: entry ? Quickshell.iconPath(entry.icon, "application-x-executable") : ""
        Drag.imageSourceSize: Qt.size(48, 48)
        Drag.hotSpot: Qt.point(24, 24)
        Drag.mimeData: {
            if (!entry) return {};
            const data = { "text/plain": entry.name };
            const file = Apps.fileOf(entry);
            if (file !== "") data["text/uri-list"] = "file://" + encodeURI(file) + "\r\n";
            return data;
        }
        Drag.onActiveChanged: Ui.draggedApp = Drag.active ? entry : null
        Drag.onDragFinished: action => {
            x = 0;
            y = 0;
            if (action !== Qt.IgnoreAction) Ui.close();
        }
    }
}

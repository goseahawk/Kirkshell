import QtQuick
import QtQuick.Layouts
import qs.common
import qs.services

// Light or dark mode, the accent color, fonts, icons and the
// mouse pointer. Saved where KDE keeps them, so apps use them too
// (services/Appearance.qml).
SettingsPage {
    id: page

    title: "Appearance"
    description: "Colors, fonts, icons and the mouse pointer, for Kirkshell and your apps."

    onShown: Appearance.load()

    // Accent colors to pick from: Kirkus marigold first
    readonly property var accents: ["#f2a93b", "#e9643a", "#e5484d", "#e93a9a", "#9b6ef3",
                                    "#3d8fe9", "#12a594", "#46a758", "#8b8d98"]
    readonly property string accentHex: {
        const c = Appearance.accent.split(",").map(Number);
        if (c.length < 3 || c.some(isNaN)) return "";
        const h = v => ("0" + Math.max(0, Math.min(255, v)).toString(16)).slice(-2);
        return "#" + h(c[0]) + h(c[1]) + h(c[2]);
    }

    function withCurrent(list, current) {
        const l = list.slice();
        if (current !== "" && !l.includes(current)) l.push(current);
        return l;
    }

    function sizes(list, current) {
        const l = list.slice();
        if (!l.includes(current)) l.push(current);
        return l.sort((a, b) => a - b).map(s => ({ value: s, text: String(s) }));
    }

    readonly property var fontFamilies: withCurrent(Qt.fontFamilies(), Appearance.fontFamily(Appearance.font))
                                        .sort((a, b) => a.localeCompare(b)).map(f => ({ value: f, text: f }))
    readonly property var monoFamilies: withCurrent(Appearance.monoFonts.length > 0 ? Appearance.monoFonts : Qt.fontFamilies(),
                                                    Appearance.fontFamily(Appearance.fixedFont))
                                        .sort((a, b) => a.localeCompare(b)).map(f => ({ value: f, text: f }))
    readonly property var fontSizes: [8, 9, 10, 11, 12, 13, 14, 16, 18, 20]

    // ---- Light or dark (Kirkus Light or Kirkus Dark)
    readonly property var modes: [
        { dark: false, name: "Light", scheme: Appearance.lightScheme },
        { dark: true, name: "Dark", scheme: Appearance.darkScheme }
    ].filter(m => m.scheme)

    Card {
        SettingRow {
            title: "Light or dark"
            note: Appearance.loaded && page.modes.length === 0 ? "No light or dark colors were found. Run the install line again to put them back."
                : AppLook.qt6ct ? "KDE apps that are open take new colors once they're opened again." : ""
            below: true

            Flow {
                Layout.fillWidth: true
                spacing: 14

                Repeater {
                    model: page.modes

                    Item {
                        id: card

                        required property var modelData
                        readonly property var p: modelData.scheme.preview
                        readonly property bool current: modelData.dark === Appearance.dark

                        width: 146
                        height: 112

                        Rectangle {
                            id: frame
                            width: parent.width
                            height: 86
                            radius: Theme.cardRadius
                            color: card.p.window
                            border.width: card.current ? 2 : 1
                            border.color: card.current ? Theme.accent
                                          : cardMouse.containsMouse ? Theme.alpha(Theme.accent, 0.6) : Theme.line
                            clip: true

                            // a little window: its title bar, a list with a selected row
                            Rectangle {
                                x: 1
                                y: 1
                                width: parent.width - 2
                                height: 16
                                radius: Theme.cardRadius - 1
                                color: card.p.header

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 40
                                    height: 3
                                    radius: 1.5
                                    color: card.p.text
                                    opacity: 0.7
                                }
                            }

                            Rectangle {
                                x: 10
                                y: 26
                                width: parent.width - 20
                                height: 50
                                radius: 6
                                color: card.p.view

                                Column {
                                    x: 6
                                    y: 6
                                    spacing: 5
                                    Repeater {
                                        model: 3
                                        Rectangle {
                                            required property int index
                                            width: card.width - 32
                                            height: 9
                                            radius: 4
                                            color: index !== 1 ? "transparent" : Appearance.accent !== "" ? Theme.accent : card.p.selection

                                            Rectangle {
                                                x: 4
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: [56, 70, 44][parent.index]
                                                height: 3
                                                radius: 1.5
                                                color: card.p.text
                                                opacity: 0.75
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        KText {
                            anchors.top: frame.bottom
                            anchors.topMargin: 6
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: card.modelData.name
                            font.weight: card.current ? Font.DemiBold : Font.Normal
                        }

                        MouseArea {
                            id: cardMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (!card.current) Appearance.setMode(card.modelData.dark)
                        }
                    }
                }
            }
        }

        SettingRow {
            title: "Accent color"
            note: "For selected items, focus, switches and the lock screen."
            below: true

            Flow {
                Layout.fillWidth: true
                spacing: 8

                // the color scheme's own
                Swatch {
                    swatch: Appearance.schemeAccent || Theme.accent
                    selected: Appearance.accent === ""
                    tooltip: "The default"
                    own: true
                    onPicked: Appearance.setAccent("")
                }

                Repeater {
                    model: page.accents

                    Swatch {
                        required property string modelData
                        swatch: modelData
                        selected: page.accentHex.toLowerCase() === modelData.toLowerCase()
                        onPicked: Appearance.setAccent(modelData)
                    }
                }

                // one of your own: #rrggbb
                KTextField {
                    id: customAccent
                    width: 110
                    height: 32
                    placeholder: "#rrggbb"
                    text: page.accentHex !== "" && !page.accents.includes(page.accentHex.toLowerCase()) ? page.accentHex : ""
                    onKeyPressed: invalid = false
                    onAccepted: {
                        // #rrggbb or #rgb, with or without the #
                        let t = text.trim().replace(/^#/, "");
                        if (/^[0-9a-fA-F]{3}$/.test(t)) t = t.split("").map(ch => ch + ch).join("");
                        invalid = !/^[0-9a-fA-F]{6}$/.test(t);
                        if (!invalid) Appearance.setAccent("#" + t);
                    }
                }
            }
        }
    }

    Section {
        title: "Effects"

        Card {
            SwitchRow {
                title: "Reduce transparency"
                note: "The panel and pop-ups turn solid, with no blur behind them. Worth a try if they open slowly."
                checked: Settings.reduceTransparency
                onToggled: c => {
                    Settings.reduceTransparency = c;
                    Session.reloadHyprland();
                }
            }
        }
    }

    // ---- Fonts
    Section {
        title: "Fonts"
        note: "Menus, toolbars and window titles use the text font too. Some apps change only when they open again."

        Card {
            SettingRow {
                title: "Text"

                KComboBox {
                    popupLayer: page.popupLayer
                    value: Appearance.fontFamily(Appearance.font)
                    options: page.fontFamilies
                    onActivated: v => Appearance.setFont(v, Appearance.fontSize(Appearance.font))
                }
                KComboBox {
                    Layout.preferredWidth: 72
                    popupLayer: page.popupLayer
                    value: Appearance.fontSize(Appearance.font)
                    options: page.sizes(page.fontSizes, Appearance.fontSize(Appearance.font))
                    onActivated: v => Appearance.setFont(Appearance.fontFamily(Appearance.font), v)
                }
            }

            SettingRow {
                title: "Fixed width"
                note: "For the terminal and code."

                KComboBox {
                    popupLayer: page.popupLayer
                    value: Appearance.fontFamily(Appearance.fixedFont)
                    options: page.monoFamilies
                    onActivated: v => Appearance.setFixedFont(v, Appearance.fontSize(Appearance.fixedFont))
                }
                KComboBox {
                    Layout.preferredWidth: 72
                    popupLayer: page.popupLayer
                    value: Appearance.fontSize(Appearance.fixedFont)
                    options: page.sizes(page.fontSizes, Appearance.fontSize(Appearance.fixedFont))
                    onActivated: v => Appearance.setFixedFont(Appearance.fontFamily(Appearance.fixedFont), v)
                }
            }
        }
    }

    // ---- Icons and pointer
    Section {
        title: "Icons and pointer"

        Card {
            ChoiceRow {
                title: "Icons"
                popupLayer: page.popupLayer
                value: Appearance.iconTheme
                options: {
                    const list = Appearance.iconThemes.map(t => ({ value: t.id, text: t.name }));
                    if (!list.some(o => o.value === Appearance.iconTheme))
                        list.push({ value: Appearance.iconTheme, text: Appearance.iconTheme });
                    return list;
                }
                onActivated: v => Appearance.setIconTheme(v)
            }

            SettingRow {
                title: "Mouse pointer"

                KComboBox {
                    popupLayer: page.popupLayer
                    value: Appearance.cursorTheme
                    options: {
                        const list = Appearance.cursorThemes.map(t => ({ value: t.id, text: t.name }));
                        if (!list.some(o => o.value === Appearance.cursorTheme))
                            list.push({ value: Appearance.cursorTheme, text: Appearance.cursorTheme });
                        return list;
                    }
                    onActivated: v => Appearance.setCursor(v, Appearance.cursorSize)
                }
                KComboBox {
                    Layout.preferredWidth: 72
                    popupLayer: page.popupLayer
                    value: Appearance.cursorSize
                    options: page.sizes([24, 30, 36, 48, 60, 72], Appearance.cursorSize)
                    onActivated: v => Appearance.setCursor(Appearance.cursorTheme, v)
                }
            }
        }
    }

    Note {
        id: failure
        Layout.leftMargin: 4
        visible: text !== ""
        color: Theme.negative
        font.pointSize: Theme.fontSize
    }

    Connections {
        target: Appearance
        function onFailed(message) {
            failure.text = message;
        }
    }

    // A round color to pick
    component Swatch: Item {
        id: sw

        property string swatch: ""
        property bool selected: false
        property bool own: false
        property string tooltip: ""
        signal picked()

        width: 32
        height: 32

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "transparent"
            border.width: 2
            border.color: sw.selected ? Theme.text : swMouse.containsMouse ? Theme.alpha(Theme.text, 0.4) : "transparent"
        }

        Rectangle {
            anchors.centerIn: parent
            width: 24
            height: 24
            radius: 12
            color: sw.swatch

            // the color scheme's own: a ring of it
            Rectangle {
                visible: sw.own
                anchors.centerIn: parent
                width: 12
                height: 12
                radius: 6
                color: Theme.card
            }
        }

        MouseArea {
            id: swMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: sw.picked()
        }

        Tooltip {
            target: sw
            show: swMouse.containsMouse && sw.tooltip !== ""
            text: sw.tooltip
        }
    }
}

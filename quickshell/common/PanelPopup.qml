import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// A pop-up that opens above the panel, next to the button that opened it,
// like the pop-ups of Plasma's panel widgets. Closes when you click
// elsewhere or press Escape.
PanelWindow {
    id: root

    required property string popupName
    // The screen of the panel this pop-up belongs to
    property var targetScreen: null
    // The panel this pop-up belongs to (clicks on it do not close the pop-up)
    property var panelWindow: null
    // Ask for the keyboard (for pop-ups with text boxes)
    property bool wantsKeyboard: false
    // Stick to the left or right end of the screen instead of the button
    property string side: ""
    property int popupWidth: 360
    property int popupHeight: 400

    default property alias content: body.data
    readonly property bool shown: Ui.popup === popupName && Ui.popupScreen === targetScreen
    readonly property int pad: 14

    signal opened

    screen: targetScreen
    visible: shown
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "kirkshell-popup"
    WlrLayershell.keyboardFocus: wantsKeyboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand

    anchors {
        bottom: true
        left: true
    }

    implicitWidth: popupWidth + pad * 2
    implicitHeight: popupHeight + pad + 6

    margins {
        bottom: 0
        left: {
            const w = targetScreen ? targetScreen.width : 1920;
            let x;
            if (side === "left") x = 8;
            else if (side === "right") x = w - popupWidth - 8;
            else x = Ui.popupX - popupWidth / 2;
            x = Math.max(8, Math.min(w - popupWidth - 8, x));
            return Math.round(x - pad);
        }
    }

    mask: Region { item: frame }

    onShownChanged: if (shown) {
        body.forceActiveFocus();
        opened();
    }

    HyprlandFocusGrab {
        active: root.shown && Ui.inHyprland
        windows: root.panelWindow ? [root, root.panelWindow] : [root]
        onCleared: if (root.shown) Ui.close()
    }

    Frame {
        id: frame
        x: root.pad
        y: root.pad
        width: root.popupWidth
        height: root.popupHeight
        color: Theme.alpha(Theme.window, 0.97)
    }

    FocusScope {
        id: body
        x: root.pad
        y: root.pad
        width: root.popupWidth
        height: root.popupHeight
        focus: true
        Keys.onEscapePressed: Ui.close()
    }
}

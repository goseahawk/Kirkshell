import QtQuick
import Quickshell
import qs.common
import qs.services

// Icons-only task manager: pinned apps and open windows grouped by app
Item {
    id: root

    required property var panel

    // The task button whose previews are showing (or about to)
    property var previewButton: null
    property var hoveredButton: null
    property bool previewHovered: false

    implicitHeight: panel.thickness

    function showMenu(button, group) {
        hidePreview();
        Ui.toggle("task-menu", panel.screen, panel.centerOf(button), group);
    }

    // Window previews open after hovering a moment, and stay open while
    // the pointer moves between tasks or into the previews
    function hoverStart(button) {
        hoveredButton = button;
        closeTimer.stop();
        if (Ui.popup === "task-menu") return;
        if (previewButton !== null) previewButton = button;
        else openTimer.restart();
    }

    function hoverEnd(button) {
        if (hoveredButton === button) hoveredButton = null;
        openTimer.stop();
        closeTimer.restart();
    }

    function hidePreview() {
        openTimer.stop();
        closeTimer.stop();
        previewButton = null;
    }

    onPreviewHoveredChanged: {
        if (previewHovered) closeTimer.stop();
        else closeTimer.restart();
    }

    Timer {
        id: openTimer
        interval: 500
        onTriggered: if (root.hoveredButton) root.previewButton = root.hoveredButton
    }

    Timer {
        id: closeTimer
        interval: 350
        onTriggered: if (!root.hoveredButton && !root.previewHovered) root.previewButton = null
    }

    Row {
        id: row
        height: parent.height
        spacing: 2

        Repeater {
            // Keyed by app, so buttons stay put while windows come and go
            model: ScriptModel {
                values: Tasks.groups
                objectProp: "key"
            }

            TaskButton {
                required property var modelData
                required property int index
                group: modelData
                position: index
                panel: root.panel
                manager: root
                height: row.height
            }
        }
    }

    TaskPreview {
        manager: root
        button: root.previewButton
    }
}

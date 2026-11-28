import Quickshell
import Quickshell.Wayland
import QtQuick
import ".."

// Transient, click-through text in the middle of the screen (MPD volume).
PanelWindow {
    id: osd

    required property var targetScreen

    screen: targetScreen

    WlrLayershell.namespace: "quickshell-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    exclusiveZone: 0
    color: "transparent"
    focusable: false

    // Empty input region: the overlay never steals clicks.
    mask: Region {
        width: 0
        height: 0
    }

    property string text: ""
    property bool shown: false

    function show(message) {
        text = message
        shown = true
        hideTimer.restart()
    }

    Timer {
        id: hideTimer

        interval: 900

        onTriggered: osd.shown = false
    }

    Rectangle {
        id: box

        anchors.centerIn: parent

        width: label.implicitWidth + 56
        height: label.implicitHeight + 28

        radius: 18
        color: Theme.bgs
        border.width: 1
        border.color: Theme.surface

        opacity: osd.shown ? 1 : 0
        scale: osd.shown ? 1 : 0.96

        Behavior on opacity {
            NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
        }

        Behavior on scale {
            NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
        }

        Text {
            id: label

            anchors.centerIn: parent

            text: osd.text
            color: Theme.fg

            font {
                family: Theme.fontFamily
                pixelSize: 38
                weight: Theme.fontWeight
            }
        }
    }
}

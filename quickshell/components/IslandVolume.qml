import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import ".."

Item {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink && sink.ready
    readonly property bool muted: ready && sink.audio.muted
    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property int percent: Math.round(volume * 100)

    readonly property string icon: {
        if (!ready)
            return String.fromCodePoint(0xF0581)

        if (muted)
            return String.fromCodePoint(0xF0E08)

        if (percent === 0)
            return String.fromCodePoint(0xF0581)

        if (percent < 34)
            return String.fromCodePoint(0xF057F)

        if (percent < 67)
            return String.fromCodePoint(0xF0580)

        return String.fromCodePoint(0xF057E)
    }

    implicitWidth: 280
    implicitHeight: 36

    function setVolume(value) {
        if (!ready)
            return

        sink.audio.volume = Math.max(0, Math.min(1, value))
    }

    function step(delta) {
        setVolume(volume + delta)
    }

    Item {
        id: muteButton

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter

        width: 18
        height: parent.height

        Text {
            // Left-aligned so the icon's edge lines up with the workspace dots
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter

            text: root.icon
            color: root.muted ? Theme.dim : Theme.fg

            font {
                family: Theme.fontFamily
                pixelSize: 17
                weight: Theme.fontWeight
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor

            onClicked: {
                if (root.ready)
                    root.sink.audio.muted = !root.sink.audio.muted
            }
        }
    }

    Text {
        id: percentText

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        width: 44
        text: {
            if (!root.ready)
                return "-"

            if (root.muted)
                return "muted"

            return root.percent + "%"
        }
        color: root.muted ? Theme.dim : Theme.fg

        horizontalAlignment: Text.AlignRight
        verticalAlignment: Text.AlignVCenter

        font {
            family: Theme.fontFamily
            pixelSize: 14
            weight: Theme.fontWeight
        }
    }

    Rectangle {
        id: track

        anchors.left: muteButton.right
        anchors.leftMargin: 8
        anchors.right: percentText.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter

        height: 6
        radius: 3
        color: Theme.surface
        opacity: root.muted ? 0.6 : 1

        Rectangle {
            width: track.width * (root.muted ? 0 : root.volume)
            height: parent.height
            radius: parent.radius
            color: Theme.accent
        }

        Rectangle {
            visible: root.ready

            x: Math.max(0, Math.min(
                track.width - width,
                track.width * (root.muted ? 0 : root.volume) - width / 2
            ))
            anchors.verticalCenter: parent.verticalCenter

            width: 12
            height: 12
            radius: 6
            color: root.muted ? Theme.dim : Theme.fg
        }

        MouseArea {
            anchors.fill: parent
            anchors.topMargin: -10
            anchors.bottomMargin: -10
            cursorShape: Qt.PointingHandCursor

            onPressed: mouse => root.setVolume(mouse.x / track.width)
            onPositionChanged: mouse => {
                if (pressed)
                    root.setVolume(mouse.x / track.width)
            }
            onWheel: wheel => {
                root.step(wheel.angleDelta.y > 0 ? 0.05 : -0.05)
                wheel.accepted = true
            }
        }
    }

    PwObjectTracker {
        objects: [root.sink]
    }
}

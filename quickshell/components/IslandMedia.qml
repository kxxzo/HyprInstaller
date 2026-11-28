import QtQuick
import ".."

// The island's "media" state: big artwork, title / artist, a seek slider and transport buttons.
Item {
    id: root

    required property var mediaSource

    readonly property int artSize: 197
    readonly property int contentTop: 6
    property int sideMargin: 15

    implicitHeight: contentTop + content.implicitHeight + 14

    // While dragging the slider we show the drag position instead of the player's.
    property bool dragging: false
    property real dragValue: 0

    // After releasing the slider, keep showing the target until the player reports it,
    // otherwise the thumb briefly jumps back to the old position.
    property bool seeking: false
    property real seekValue: 0

    readonly property real progress: dragging
        ? dragValue
        : (seeking
            ? seekValue
            : (mediaSource.length > 0
                ? Math.max(0, Math.min(1, mediaSource.position / mediaSource.length))
                : 0))

    Timer {
        id: seekTimer
        interval: 1200
        onTriggered: root.seeking = false
    }

    // Both time labels get the width of the widest possible value ("0:00:00" vs "00:00")
    TextMetrics {
        id: timeMetrics

        text: root.mediaSource.length >= 3600 ? "0:00:00" : "00:00"

        font {
            family: Theme.fontFamily
            pixelSize: 12
            weight: Theme.fontWeight
        }
    }

    function formatTime(seconds) {
        const total = Math.max(0, Math.floor(seconds || 0))
        const h = Math.floor(total / 3600)
        const m = Math.floor((total % 3600) / 60)
        const s = total % 60
        const ss = (s < 10 ? "0" : "") + s

        if (h > 0)
            return h + ":" + (m < 10 ? "0" : "") + m + ":" + ss

        return m + ":" + ss
    }

    component ControlButton: Item {
        id: button

        property string glyph: ""
        property int glyphSize: 16
        property bool available: true

        signal activated()

        width: 44
        height: 36
        opacity: available ? 1 : 0.35

        Rectangle {
            anchors.centerIn: parent

            width: 36
            height: 36
            radius: 18
            color: Theme.surface
            opacity: buttonMouse.containsMouse && button.available ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
            }
        }

        Text {
            anchors.centerIn: parent

            text: button.glyph
            color: Theme.fg
            scale: buttonMouse.pressed ? 0.88 : (buttonMouse.containsMouse ? 1.08 : 1)

            Behavior on scale {
                NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
            }

            font {
                family: Theme.fontFamily
                pixelSize: button.glyphSize
                weight: Theme.fontWeight
            }
        }

        MouseArea {
            id: buttonMouse

            anchors.fill: parent
            enabled: button.available
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            onClicked: button.activated()
        }
    }

    Column {
        id: content

        anchors.top: parent.top
        anchors.topMargin: root.contentTop
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - 2 * root.sideMargin

        // Tight between the art and the title; the zero-height spacers below keep
        // the original 12px before the slider and the buttons.
        spacing: 6

        Item {
            width: parent.width
            height: root.artSize

            // The artwork itself is drawn by Island.qml (it animates from the top-bar
            // thumbnail to this slot), so this only reserves the space.
        }

        Column {
            width: parent.width
            spacing: 2

            Text {
                width: parent.width

                text: root.mediaSource.title
                color: Theme.fg
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter

                font {
                    family: Theme.fontFamily
                    pixelSize: 16
                    weight: Theme.fontWeight
                }
            }

            Text {
                width: parent.width

                // Fixed height so the island doesn't resize for tracks without an artist
                height: 18
                text: root.mediaSource.artist
                color: Theme.dim
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter

                font {
                    family: Theme.fontFamily
                    pixelSize: 13
                    weight: Theme.fontWeight
                }
            }
        }

        Item { width: 1; height: 0 }

        Item {
            id: sliderRow

            width: parent.width
            height: 18

            Text {
                id: elapsedText

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter

                width: Math.ceil(timeMetrics.advanceWidth)
                text: root.formatTime(root.progress * root.mediaSource.length)
                color: Theme.dim

                font {
                    family: Theme.fontFamily
                    pixelSize: 12
                    weight: Theme.fontWeight
                }
            }

            Text {
                id: totalText

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter

                width: Math.ceil(timeMetrics.advanceWidth)
                horizontalAlignment: Text.AlignRight
                text: root.mediaSource.length > 0 ? root.formatTime(root.mediaSource.length) : "--:--"
                color: Theme.dim

                font {
                    family: Theme.fontFamily
                    pixelSize: 12
                    weight: Theme.fontWeight
                }
            }

            Rectangle {
                id: track

                anchors.left: elapsedText.right
                anchors.leftMargin: 10
                anchors.right: totalText.left
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter

                height: 6
                radius: 3
                color: Theme.surface
                opacity: root.mediaSource.canSeek ? 1 : 0.6

                Rectangle {
                    id: fill

                    width: track.width * root.progress
                    height: parent.height
                    radius: parent.radius
                    color: Theme.accent

                    // The player only reports its position twice a second; glide between updates.
                    Behavior on width {
                        enabled: !root.dragging
                        NumberAnimation { duration: 500; easing.type: Easing.Linear }
                    }
                }

                Rectangle {
                    visible: root.mediaSource.canSeek

                    x: Math.max(0, Math.min(track.width - width, fill.width - width / 2))
                    anchors.verticalCenter: parent.verticalCenter

                    width: sliderMouse.pressed || sliderMouse.containsMouse ? 14 : 12
                    height: width
                    radius: width / 2
                    color: Theme.fg

                    Behavior on width {
                        NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
                    }
                }

                MouseArea {
                    id: sliderMouse

                    anchors.fill: parent
                    anchors.topMargin: -10
                    anchors.bottomMargin: -10

                    enabled: root.mediaSource.canSeek
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor

                    onPressed: mouse => {
                        root.dragging = true
                        root.dragValue = Math.max(0, Math.min(1, mouse.x / track.width))
                    }

                    onPositionChanged: mouse => {
                        if (pressed)
                            root.dragValue = Math.max(0, Math.min(1, mouse.x / track.width))
                    }

                    onReleased: {
                        root.seekValue = root.dragValue
                        root.seeking = true
                        seekTimer.restart()

                        root.mediaSource.seek(root.dragValue)
                        root.dragging = false
                    }

                    onCanceled: root.dragging = false
                }
            }
        }

        Item { width: 1; height: 0 }

        Item {
            width: parent.width
            height: 36

            Row {
                anchors.centerIn: parent
                spacing: 20

                ControlButton {
                    glyph: "\uf048"
                    available: root.mediaSource.canPrevious

                    onActivated: root.mediaSource.previous()
                }

                ControlButton {
                    glyph: root.mediaSource.playing ? "\uf04c" : "\uf04b"
                    glyphSize: 22
                    available: root.mediaSource.canToggle

                    onActivated: root.mediaSource.togglePlaying()
                }

                ControlButton {
                    glyph: "\uf051"
                    available: root.mediaSource.canNext

                    onActivated: root.mediaSource.next()
                }
            }
        }
    }
}

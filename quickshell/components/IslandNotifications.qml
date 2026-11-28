import QtQuick
import ".."

Item {
    id: root

    signal closeRequested()

    property var notifications: []
    property bool compact: false
    property real reveal: 1
    property real availableHeight: 200

    readonly property var latest: notifications.length > 0 ? notifications[0] : null
    readonly property color cardColor: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.45)
    readonly property color selectionColor: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.35)
    readonly property int padding: 10
    readonly property int cardRadius: 10
    readonly property int cardSpacing: 6
    readonly property int closeSize: 16
    readonly property int closeGap: 6
    readonly property int compactHeight: 46

    readonly property real fullHeight: Math.max(compactHeight, availableHeight)
    property real expansion: compact ? 0 : 1

    implicitWidth: 280
    height: compactHeight + (fullHeight - compactHeight) * expansion

    opacity: reveal
    scale: 0.88 + 0.12 * reveal
    transformOrigin: Item.Top
    transform: Translate { y: (1 - reveal) * -14 }
    visible: opacity > 0.001
    clip: true

    Behavior on expansion {
        NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
    }

    Behavior on reveal {
        NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
    }

    Rectangle {
        id: compactCard

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top

        height: root.compactHeight
        radius: root.cardRadius
        color: root.cardColor
        clip: true

        opacity: 1 - root.expansion
        visible: opacity > 0.001
        enabled: root.expansion < 0.5
        transform: Translate { y: -root.compactHeight * root.expansion }

        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: root.padding
            anchors.rightMargin: root.padding
            spacing: 1

            Row {
                width: parent.width
                spacing: root.closeGap

                TextEdit {
                    id: compactApp

                    width: Math.min(implicitWidth, parent.width * 0.45)
                    height: contentHeight

                    text: root.latest ? (root.latest.appName || "Notification") : ""
                    color: Theme.dim
                    clip: true

                    readOnly: true
                    selectByMouse: true
                    persistentSelection: true
                    cursorVisible: false
                    textFormat: TextEdit.PlainText
                    wrapMode: TextEdit.NoWrap
                    selectionColor: root.selectionColor
                    selectedTextColor: Theme.fg

                    font {
                        family: Theme.fontFamily
                        pixelSize: 10
                        weight: Font.Medium
                    }

                    Keys.onEscapePressed: root.closeRequested()
                }

                TextEdit {
                    width: parent.width - compactApp.width - parent.spacing
                    height: contentHeight

                    text: root.latest ? root.latest.summary : ""
                    color: Theme.fg
                    clip: true

                    readOnly: true
                    selectByMouse: true
                    persistentSelection: true
                    cursorVisible: false
                    textFormat: TextEdit.PlainText
                    wrapMode: TextEdit.NoWrap
                    selectionColor: root.selectionColor
                    selectedTextColor: Theme.fg

                    font {
                        family: Theme.fontFamily
                        pixelSize: 12
                        weight: Font.DemiBold
                    }

                    Keys.onEscapePressed: root.closeRequested()
                }
            }

            TextEdit {
                width: parent.width
                height: contentHeight

                text: root.latest ? root.latest.body : ""
                color: Theme.dim
                visible: text.length > 0
                clip: true

                readOnly: true
                selectByMouse: true
                persistentSelection: true
                cursorVisible: false
                textFormat: TextEdit.PlainText
                wrapMode: TextEdit.NoWrap
                selectionColor: root.selectionColor
                selectedTextColor: Theme.fg

                font {
                    family: Theme.fontFamily
                    pixelSize: 10
                    weight: Font.Normal
                }

                Keys.onEscapePressed: root.closeRequested()
            }
        }
    }

    Item {
        id: fullView

        anchors.fill: parent

        opacity: root.expansion
        visible: opacity > 0.001
        enabled: root.expansion > 0.5
        transform: Translate { y: root.compactHeight * (1 - root.expansion) }

        ListView {
            id: list

            anchors.fill: parent
            clip: true
            spacing: root.cardSpacing
            model: root.notifications
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
                id: card

                required property var modelData

                width: list.width
                height: content.implicitHeight + 2 * root.padding
                radius: root.cardRadius
                color: root.cardColor
                clip: true

                Column {
                    id: content

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.leftMargin: root.padding
                    anchors.rightMargin: root.padding
                    anchors.topMargin: root.padding
                    spacing: 2

                    TextEdit {
                        width: parent.width - closeButton.width - root.closeGap
                        height: contentHeight

                        text: card.modelData.appName || "Notification"
                        color: Theme.dim
                        clip: true

                        readOnly: true
                        selectByMouse: true
                        persistentSelection: true
                        cursorVisible: false
                        textFormat: TextEdit.PlainText
                        wrapMode: TextEdit.NoWrap
                        selectionColor: root.selectionColor
                        selectedTextColor: Theme.fg

                        font {
                            family: Theme.fontFamily
                            pixelSize: 10
                            weight: Font.Medium
                        }

                        Keys.onEscapePressed: root.closeRequested()
                    }

                    TextEdit {
                        width: parent.width
                        height: contentHeight

                        text: card.modelData.summary
                        color: Theme.fg
                        clip: true

                        readOnly: true
                        selectByMouse: true
                        persistentSelection: true
                        cursorVisible: false
                        textFormat: TextEdit.PlainText
                        wrapMode: TextEdit.NoWrap
                        selectionColor: root.selectionColor
                        selectedTextColor: Theme.fg

                        font {
                            family: Theme.fontFamily
                            pixelSize: 13
                            weight: Font.DemiBold
                        }

                        Keys.onEscapePressed: root.closeRequested()
                    }

                    TextEdit {
                        width: parent.width
                        height: Math.min(contentHeight, 2 * font.pixelSize * 1.5)

                        text: card.modelData.body
                        color: Theme.dim
                        visible: text.length > 0
                        clip: true

                        readOnly: true
                        selectByMouse: true
                        persistentSelection: true
                        cursorVisible: false
                        textFormat: TextEdit.PlainText
                        wrapMode: TextEdit.Wrap
                        selectionColor: root.selectionColor
                        selectedTextColor: Theme.fg

                        font {
                            family: Theme.fontFamily
                            pixelSize: 11
                            weight: Font.Normal
                        }

                        Keys.onEscapePressed: root.closeRequested()
                    }
                }

                Text {
                    id: closeButton

                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: root.padding
                    anchors.rightMargin: root.padding

                    width: root.closeSize
                    height: root.closeSize

                    text: "\u00d7"
                    color: closeMouse.containsMouse ? Theme.fg : Theme.dim
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter

                    font {
                        family: Theme.fontFamily
                        pixelSize: 14
                        weight: Theme.fontWeight
                    }

                    MouseArea {
                        id: closeMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor

                        onClicked: card.modelData.dismiss()
                    }
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: root.notifications.length === 0

            text: "No notifications"
            color: Theme.dim

            font {
                family: Theme.fontFamily
                pixelSize: 12
                weight: Theme.fontWeight
            }
        }
    }
}

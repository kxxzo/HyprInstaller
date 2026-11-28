import QtQuick
import Quickshell
import ".."

// Drop-down menu for a system tray item.
Item {
    id: root

    property var activeItem: null
    property bool opened: false
    property bool hovered: false
    property int radius: 20
    property int itemRadius: 10
    property int padding: 10

    signal itemTriggered()

    height: menuColumn.implicitHeight + 2 * padding

    opacity: opened ? 1 : 0

    Behavior on opacity {
        NumberAnimation { duration: 130; easing.type: Easing.OutCubic }
    }

    HoverHandler {
        onHoveredChanged: root.hovered = hovered
    }

    QsMenuOpener {
        id: menuOpener
        menu: root.activeItem ? root.activeItem.menu : null
    }

    Rectangle {
        anchors.fill: parent

        radius: root.radius
        color: Theme.bgs
        border.width: 1
        border.color: Theme.surface
        clip: true
    }

    Column {
        id: menuColumn

        anchors.fill: parent
        anchors.margins: root.padding
        spacing: 2

        Repeater {
            model: menuOpener.children

            delegate: Item {
                id: menuEntry

                required property var modelData

                readonly property bool checked: modelData.checkState !== Qt.Unchecked

                width: menuColumn.width
                height: modelData.isSeparator ? 9 : 32

                Rectangle {
                    anchors.fill: parent
                    radius: root.itemRadius
                    color: entryMouse.containsMouse ? Theme.surface : "transparent"

                    Behavior on color {
                        ColorAnimation { duration: 120; easing.type: Easing.OutCubic }
                    }
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8

                    height: 1
                    color: Theme.surface
                    visible: modelData.isSeparator
                }

                Item {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8

                    visible: !modelData.isSeparator

                    Item {
                        id: entryLead

                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter

                        width: 16
                        height: 16

                        Image {
                            anchors.centerIn: parent

                            width: 16
                            height: 16

                            source: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""
                            sourceSize: Qt.size(16, 16)
                            fillMode: Image.PreserveAspectFit
                            visible: source !== "" && !menuEntry.checked
                        }

                        Text {
                            anchors.centerIn: parent

                            text: modelData.checkState === Qt.PartiallyChecked ? "–" : "✓"
                            color: Theme.accent
                            visible: menuEntry.checked

                            font {
                                family: Theme.fontFamily
                                pixelSize: 13
                                weight: Theme.fontWeight
                            }
                        }
                    }

                    Text {
                        anchors.left: entryLead.right
                        anchors.leftMargin: 8
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter

                        text: modelData.text
                        color: modelData.enabled ? Theme.fg : Theme.dim
                        elide: Text.ElideRight

                        font {
                            family: Theme.fontFamily
                            pixelSize: 15
                            weight: Theme.fontWeight
                        }
                    }
                }

                MouseArea {
                    id: entryMouse

                    anchors.fill: parent

                    enabled: !modelData.isSeparator && modelData.enabled
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor

                    onClicked: {
                        modelData.triggered()
                        root.itemTriggered()
                    }
                }
            }
        }
    }
}

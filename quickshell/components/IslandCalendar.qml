import QtQuick
import Quickshell
import ".."

Item {
    id: root

    property int monthOffset: 0

    readonly property date shownDate: new Date(clock.date.getFullYear(), clock.date.getMonth() + monthOffset, 1)
    readonly property int firstWeekday: (shownDate.getDay() + 6) % 7
    readonly property int daysInMonth: new Date(shownDate.getFullYear(), shownDate.getMonth() + 1, 0).getDate()
    readonly property int cell: 31
    readonly property int gridWidth: cell * 7

    implicitWidth: gridWidth + 16
    implicitHeight: header.height + weekdayRow.height + cell * 6 + 10

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Row {
        id: header

        x: 8
        width: root.gridWidth
        height: 30

        Text {
            width: 24
            height: parent.height

            text: "\u2039"
            color: root.monthOffset === 0 ? Theme.dim : Theme.fg

            font {
                family: Theme.fontFamily
                pixelSize: 18
                weight: Theme.fontWeight
            }

            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.monthOffset--
            }
        }

        Text {
            width: header.width - 48
            height: parent.height

            text: Qt.formatDate(root.shownDate, "MMMM yyyy")
            color: Theme.fg

            font {
                family: Theme.fontFamily
                pixelSize: 13
                weight: Theme.fontWeight
            }

            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }

        Text {
            width: 24
            height: parent.height

            text: "\u203A"
            color: Theme.fg

            font {
                family: Theme.fontFamily
                pixelSize: 18
                weight: Theme.fontWeight
            }

            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.monthOffset++
            }
        }
    }

    Row {
        id: weekdayRow

        x: 8
        y: header.height
        width: root.gridWidth
        height: 22

        Repeater {
            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

            delegate: Text {
                required property string modelData

                width: root.cell
                height: parent.height

                text: modelData
                color: Theme.dim

                font {
                    family: Theme.fontFamily
                    pixelSize: 10
                    weight: Font.Medium
                }

                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }
    }

    Grid {
        x: 8
        y: header.height + weekdayRow.height

        columns: 7

        Repeater {
            model: 42

            delegate: Item {
                required property int index

                width: root.cell
                height: root.cell

                readonly property date cellDate: new Date(
                    root.shownDate.getFullYear(),
                    root.shownDate.getMonth(),
                    index - root.firstWeekday + 1
                )
                readonly property bool inMonth: cellDate.getMonth() === root.shownDate.getMonth()
                    && cellDate.getFullYear() === root.shownDate.getFullYear()
                readonly property bool isToday: cellDate.getFullYear() === clock.date.getFullYear()
                    && cellDate.getMonth() === clock.date.getMonth()
                    && cellDate.getDate() === clock.date.getDate()

                Rectangle {
                    anchors.centerIn: parent

                    width: isToday ? root.cell - 5 : root.cell - 8
                    height: width
                    radius: width / 2

                    color: isToday
                        ? Theme.accent
                        : (dayMouse.containsMouse
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                            : "transparent")

                    Behavior on color {
                        ColorAnimation { duration: 120; easing.type: Easing.OutCubic }
                    }
                }

                MouseArea {
                    id: dayMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                }

                Text {
                    anchors.centerIn: parent

                    text: cellDate.getDate()
                    color: isToday ? Theme.bg : (inMonth ? Theme.fg : Theme.dim)
                    opacity: inMonth ? 1 : 0.30

                    font {
                        family: Theme.fontFamily
                        pixelSize: 11
                        weight: Font.DemiBold
                    }
                }
            }
        }
    }
}

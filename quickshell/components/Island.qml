import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import QtQuick
import ".."
import "../lib"
import "."

PanelWindow {
    id: island

    required property var targetScreen

    property var notifications: []

    signal volumeOsd(int volume)

    screen: targetScreen

    WlrLayershell.namespace: "quickshell-ui"
    // OnDemand (not Exclusive) while a click-opened state is showing: the island gets keys
    // after you click it (so Esc works) without permanently stealing the keyboard.
    WlrLayershell.keyboardFocus: island.launcherMode
        ? WlrKeyboardFocus.Exclusive
        : (island.pinned || island.mediaMode || island.trayMenuShown
            ? WlrKeyboardFocus.OnDemand
            : WlrKeyboardFocus.None)

    anchors.top: true
    margins.top: 0

    exclusiveZone: 60
    color: "transparent"
    focusable: true

    property bool launcherMode: false
    property bool mediaMode: false
    property bool mediaFromLauncher: false
    property bool hovered: false
    property bool pinned: false
    property var activeTrayItem: null
    property bool trayMenuShown: false
    property bool trayMenuOpened: false
    property real trayMenuX: 0
    property real trayMenuY: 0

    readonly property int trayMenuWidth: 300
    readonly property int windowWidth: 1400

    readonly property bool expanded: hovered || pinned || launcherMode || mediaMode
    readonly property bool idle: !expanded

    function openTrayMenu(item, icon) {
        activeTrayItem = item

        const point = icon.mapToItem(island.contentItem, 0, icon.height + 4)
        trayMenuX = Math.max(8, Math.min(
            Math.round(point.x),
            implicitWidth - trayMenuWidth - 8
        ))
        trayMenuY = Math.round(point.y)

        hideTimer.stop()
        trayMenuShown = true
        showTimer.restart()
    }

    function hideTrayMenu() {
        showTimer.stop()
        trayMenuOpened = false
        hideTimer.restart()
    }

    function toggleTrayMenu(item, icon) {
        if (trayMenuShown && activeTrayItem === item)
            hideTrayMenu()
        else
            openTrayMenu(item, icon)
    }

    readonly property int topBarHeight: 40
    readonly property int idleHeight: topBarHeight
    readonly property bool trayHasItems: tray.width > 0
    readonly property int idlePadding: trayInset
    readonly property int idleRightContentWidth: mediaState.active
        ? thumbSize + tray.width - (trayHasItems ? trayOverlap : 0)
        : tray.width
    readonly property int idleRightSpace: idlePadding + (idleRightContentWidth > 0 ? trayGap + idleRightContentWidth : 0)
    readonly property int idleWidth: Math.max(100, clockText.implicitWidth + 2 * idleRightSpace)
    readonly property int hoverHeight: notifications.length > 0 ? 140 : 96
    readonly property int hoverWidth: Math.max(320, idleWidth)
    readonly property int expandedHeight: 340
    readonly property int expandedWidth: 424
    readonly property int launcherWidth: 620
    readonly property int launcherMargin: 10
    readonly property int launcherItemHeight: 50
    readonly property int launcherItemSpacing: 2
    readonly property int launcherMaxItems: 6
    readonly property int launcherRows: Math.min(Math.max(launcherView.resultCount, 1), launcherMaxItems)
    readonly property int launcherContentHeight: launcherRows * launcherItemHeight
        + Math.max(0, launcherRows - 1) * launcherItemSpacing
    readonly property int launcherBaseHeight: idleHeight + 60 + 2 * launcherMargin
    readonly property int launcherMaxHeight: launcherBaseHeight + launcherMaxItems * launcherItemHeight
        + (launcherMaxItems - 1) * launcherItemSpacing
    readonly property int launcherHeight: launcherView.showList
        ? launcherBaseHeight + launcherContentHeight
        : idleHeight + 60
    readonly property int mediaWidth: 380
    readonly property int mediaHeight: topBarHeight + mediaView.implicitHeight
    readonly property int thumbSize: trayCardSize
    readonly property int clockFontSize: Theme.fontSize
    // Small round thumbnail next to the tray icons: present in every state while media is loaded,
    // until it grows into the big artwork of the media state.
    // (If the launcher is opened over the media state, the art shrinks back next to the tray.)
    readonly property bool mediaShown: mediaMode && !launcherMode
    readonly property bool showThumb: mediaState.active && !mediaShown
    // The same element is also the big artwork in the media state.
    readonly property bool heroShown: mediaState.active
    readonly property bool wide: !idle && pill.width >= mediaWidth && !mediaMode

    readonly property int cornerRadius: 20
    readonly property int topInset: 20
    readonly property int notificationInset: cornerRadius - 4
    readonly property int notificationGap: 8
    readonly property int shadowRange: 1
    readonly property int workspaceRadius: 5
    readonly property int trayRadius: 10
    readonly property int workspaceDotHeight: workspaceRadius * 2
    readonly property int trayIconSize: trayRadius * 2
    readonly property int trayCardSize: trayIconSize + 4
    readonly property int trayCardRadius: trayCardSize / 2
    readonly property int trayOverlap: 8
    readonly property int trayGap: 8
    readonly property int workspaceInset: cornerRadius - workspaceRadius
    readonly property int trayInset: cornerRadius - trayRadius
    readonly property int launcherItemRadius: cornerRadius - launcherMargin
    readonly property int trayMenuPadding: 10
    readonly property int trayMenuRadius: cornerRadius
    readonly property int trayMenuItemRadius: trayMenuRadius - trayMenuPadding

    readonly property int targetWidth: launcherMode
        ? launcherWidth
        : (mediaMode ? mediaWidth : (pinned ? expandedWidth : (hovered ? hoverWidth : idleWidth)))

    readonly property int targetHeight: launcherMode
        ? launcherHeight
        : (mediaMode ? mediaHeight : (pinned ? expandedHeight : (hovered ? hoverHeight : idleHeight)))

    implicitWidth: windowWidth
    implicitHeight: topInset + launcherMaxHeight + 2 * shadowRange

    function openLauncher() {
        if (launcherMode)
            return

        launcherMode = true
        Qt.callLater(function() {
            launcherView.focusInput()
        })
    }

    function closeLauncher() {
        if (!launcherMode)
            return

        launcherMode = false
        launcherView.reset()
        keyCatcher.forceActiveFocus()
    }

    function toggleLauncher() {
        if (launcherMode)
            closeLauncher()
        else
            openLauncher()
    }

    function toggleNotifications() {
        if (pinned) {
            pinned = false
            return
        }

        if (mediaMode)
            closeMedia()

        if (launcherMode)
            closeLauncher()

        if (trayMenuShown)
            hideTrayMenu()

        pinned = true
    }

    function toggleMedia() {
        if (mediaMode) {
            closeMedia()
            return
        }

        if (pinned)
            pinned = false

        if (trayMenuShown)
            hideTrayMenu()

        openMedia()
    }

    function openMedia() {
        if (!mediaState.active)
            return

        mediaFromLauncher = launcherMode

        if (launcherMode)
            closeLauncher()

        mediaMode = true
    }

    function closeMedia() {
        if (!mediaMode)
            return

        mediaMode = false

        if (mediaFromLauncher) {
            mediaFromLauncher = false
            openLauncher()
        }
    }

    // Esc: closes the top-most click-opened state, one per press.
    function closeTransient() {
        if (trayMenuShown)
            hideTrayMenu()
        else if (mediaMode)
            closeMedia()
        else if (pinned)
            pinned = false
    }

    onPinnedChanged: if (pinned) keyCatcher.forceActiveFocus()
    onMediaModeChanged: if (mediaMode) keyCatcher.forceActiveFocus()
    onTrayMenuShownChanged: if (trayMenuShown) keyCatcher.forceActiveFocus()

    Item {
        id: keyCatcher

        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: island.closeTransient()
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    MediaSource {
        id: mediaState
        watchPosition: island.mediaMode
    }

    Connections {
        target: mediaState

        function onActiveChanged() {
            if (!mediaState.active && island.mediaMode)
                island.closeMedia()
        }
    }

    mask: Region {
        x: pill.x
        y: pill.y
        width: pill.width
        height: pill.height
        radius: Math.round(pill.radius)

        Region {
            x: island.trayMenuShown ? island.trayMenuX : 0
            y: island.trayMenuShown ? island.trayMenuY : 0
            width: island.trayMenuShown ? island.trayMenuWidth : 0
            height: island.trayMenuShown ? trayMenu.height : 0
            radius: island.trayMenuRadius
        }
    }

    Rectangle {
        id: shadow

        x: pill.x - island.shadowRange
        y: pill.y - island.shadowRange
        width: pill.width + 2 * island.shadowRange
        height: pill.height + 2 * island.shadowRange
        radius: pill.radius + island.shadowRange

        color: "transparent"
        border.width: island.shadowRange
        border.color: Theme.bg
    }

    Rectangle {
        id: pill

        anchors.top: parent.top
        anchors.topMargin: island.topInset
        anchors.horizontalCenter: parent.horizontalCenter

        width: island.targetWidth
        height: island.targetHeight

        radius: island.cornerRadius
        color: Theme.bgs
        border.width: 1
        border.color: Theme.surface
        clip: true

        Behavior on width {
            NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
        }

        Behavior on height {
            NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
        }

        Behavior on radius {
            NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
        }

        HoverHandler {
            onHoveredChanged: {
                island.hovered = hovered

                if (hovered) {
                    menuCloseTimer.stop()
                } else if (island.trayMenuShown && !trayMenu.hovered) {
                    menuCloseTimer.restart()
                }
            }
        }

        MediaArt {
            id: hero

            // 0 = round thumbnail in the top bar, 1 = big artwork in the media state.
            // One progress value drives position, size and corner radius together.
            property real t: island.mediaShown ? 1 : 0

            Behavior on t {
                NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
            }

            // Smooths the change of aspect ratio when the track (and its art) changes.
            property real smoothRatio: ratio

            Behavior on smoothRatio {
                NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
            }

            readonly property real availWidth: island.mediaWidth - 2 * island.workspaceInset
            readonly property bool wideEnough: smoothRatio >= availWidth / mediaView.artSize
            readonly property real bigWidth: wideEnough ? availWidth : mediaView.artSize * smoothRatio
            readonly property real bigHeight: wideEnough ? availWidth / smoothRatio : mediaView.artSize
            readonly property real bigX: (pill.width - bigWidth) / 2
            readonly property real bigY: topBar.height + mediaView.contentTop + (mediaView.artSize - bigHeight) / 2

            // Same size as the tray icons and laid out like the first tray item: one tray gap
            // left of the icons, or flush with the tray inset when there are no icons, so it
            // moves with the tray while the pill widens and never detaches.
            readonly property real smallSize: island.thumbSize
            readonly property real smallX: island.trayHasItems
                ? tray.x + tray.width - island.trayOverlap
                : tray.x - smallSize
            readonly property real smallY: (topBar.height - smallSize) / 2


            x: smallX + (bigX - smallX) * t
            y: smallY + (bigY - smallY) * t
            width: smallSize + (bigWidth - smallSize) * t
            height: smallSize + (bigHeight - smallSize) * t
            radius: island.trayCardRadius + (island.workspaceRadius * 2 - island.trayCardRadius) * t

            z: 10
            fit: true
            hiRes: island.mediaShown
            source: mediaState.artUrl

            // Hovering the thumbnail itself pops it slightly. Paused media is shown dimmed until hovered.
            scale: island.showThumb && thumbMouse.containsMouse ? 1.1 : 1

            Behavior on scale {
                NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
            }

            opacity: island.heroShown
                ? ((mediaState.playing || island.mediaMode || thumbMouse.containsMouse) ? 1 : 0.55)
                : 0
            visible: opacity > 0

            Behavior on opacity {
                NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
            }

            MouseArea {
                id: thumbMouse

                anchors.fill: parent
                enabled: island.showThumb
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                onClicked: island.openMedia()
            }

            WheelHandler {
                enabled: island.heroShown && mediaState.canChangeVolume

                onWheel: event => {
                    const delta = event.angleDelta.y
                    if (delta === 0)
                        return

                    mediaState.changeVolume(delta > 0 ? 5 : -5)
                    island.volumeOsd(mediaState.volume)
                    event.accepted = true
                }
            }
        }

        Column {
            anchors.fill: parent

            Item {
                id: topBar

                width: parent.width
                height: island.topBarHeight

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton
                    cursorShape: Qt.PointingHandCursor

                    onClicked: {
                        if (island.mediaMode)
                            island.closeMedia()
                        else
                            island.pinned = !island.pinned
                    }
                }

                Row {
                    id: workspaces

                    anchors.left: parent.left
                    anchors.leftMargin: island.workspaceInset
                    anchors.verticalCenter: parent.verticalCenter

                    spacing: 6
                    enabled: island.expanded

                    property real reveal: 0

                    states: State {
                        name: "shown"
                        when: island.expanded

                        PropertyChanges {
                            target: workspaces
                            reveal: 1
                        }
                    }

                    transitions: [
                        Transition {
                            from: ""
                            to: "shown"

                            NumberAnimation {
                                target: workspaces
                                property: "reveal"
                                duration: 450
                                easing.type: Easing.Linear
                            }
                        },
                        Transition {
                            from: "shown"
                            to: ""

                            NumberAnimation {
                                target: workspaces
                                property: "reveal"
                                duration: 220
                                easing.type: Easing.Linear
                            }
                        }
                    ]

                    Repeater {
                        model: 5

                        delegate: Rectangle {
                            required property int index

                            readonly property int workspaceId: index + 1
                            readonly property bool focused: (Hyprland.focusedWorkspace?.id ?? 1) === workspaceId
                            readonly property var workspace: Hyprland.workspaces.values.find(item => item.id === workspaceId)
                            readonly property real revealStart: [0, 0.08, 0.19, 0.36, 0.60][index]
                            readonly property real revealLinear: Math.max(0, Math.min(1, (workspaces.reveal - revealStart) / 0.40))
                            readonly property real revealProgress: 1 - Math.pow(1 - revealLinear, 3)

                            anchors.verticalCenter: parent.verticalCenter

                            width: focused ? 22 : island.workspaceDotHeight
                            height: island.workspaceDotHeight
                            radius: island.workspaceRadius

                            opacity: revealProgress
                            transform: Translate {
                                x: (1 - revealProgress) * 6
                            }

                            color: focused
                                ? Theme.accent
                                : (workspace?.urgent ? Theme.fg : Theme.surface)

                            Behavior on width {
                                NumberAnimation { duration: 200; easing.type: Easing.OutBack }
                            }

                            Behavior on color {
                                ColorAnimation { duration: 180; easing.type: Easing.OutCubic }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (workspace)
                                        workspace.activate()
                                    else
                                        Hyprland.dispatch("workspace " + workspaceId)
                                }
                            }
                        }
                    }
                }

                Row {
                    id: clockRow

                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: 1
                    spacing: island.wide ? 6 : 0

                    Behavior on spacing {
                        NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
                    }

                    Text {
                        id: dateText

                        text: Qt.formatDateTime(clock.date, "ddd dd MMM")
                        color: Theme.fg

                        opacity: island.wide ? 1 : 0
                        width: island.wide ? implicitWidth : 0
                        height: clockText.implicitHeight
                        verticalAlignment: Text.AlignVCenter
                        clip: true

                        font {
                            family: Theme.fontFamily
                            pixelSize: Theme.fontSize
                            weight: Theme.fontWeight
                        }

                        Behavior on width {
                            NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
                        }

                        Behavior on opacity {
                            NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                        }
                    }

                    Text {
                        id: clockText

                        text: Qt.formatDateTime(clock.date, "HH:mm")
                        color: Theme.fg

                        font {
                            family: Theme.fontFamily
                            pixelSize: island.clockFontSize
                            weight: Theme.fontWeight
                        }
                    }
                }

                Row {
                    id: tray

                    anchors.right: parent.right
                    anchors.rightMargin: island.trayInset
                        + (island.showThumb && island.trayHasItems ? island.thumbSize - island.trayOverlap : 0)
                    anchors.verticalCenter: parent.verticalCenter

                    spacing: -island.trayOverlap

                    Repeater {
                        model: SystemTray.items

                        delegate: Item {
                            id: trayIcon

                            required property var modelData
                            required property int index

                            width: island.trayCardSize
                            height: island.trayCardSize

                            z: trayMouse.containsMouse ? 100 : index
                            scale: trayMouse.containsMouse ? 1.08 : 1

                            Behavior on scale {
                                NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                            }

                            Rectangle {
                                anchors.fill: parent

                                radius: island.trayCardRadius
                                color: Theme.surface
                                border.width: 1
                                border.color: Theme.bg
                            }

                            Image {
                                anchors.centerIn: parent

                                width: island.trayIconSize
                                height: island.trayIconSize

                                source: modelData.icon
                                fillMode: Image.PreserveAspectFit
                            }

                            MouseArea {
                                id: trayMouse

                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor

                                onClicked: mouse => {
                                    if (mouse.button === Qt.LeftButton)
                                        modelData.activate()
                                    else
                                        island.toggleTrayMenu(modelData, trayIcon)
                                }
                            }
                        }
                    }
                }
            }

            Item {
                id: body

                width: parent.width
                height: parent.height - topBar.height
                clip: true

                IslandNotifications {
                    id: notificationView

                    x: (body.width - width) / 2
                    y: island.notificationGap

                    width: Math.min(body.width - 2 * island.notificationInset, island.mediaWidth)
                    availableHeight: body.height - volumeControl.height - 2
                        - 2 * island.notificationGap

                    notifications: island.notifications
                    compact: !island.pinned
                    reveal: island.notifications.length > 0
                        && !island.launcherMode && !island.mediaMode
                        && (island.hovered || island.pinned) ? 1 : 0

                    onCloseRequested: island.closeTransient()
                }

                IslandVolume {
                    id: volumeControl

                    // Mirrors the top bar: equal side insets, and the row is centred in
                    // a 40px strip at the bottom, like the dots and tray are at the top.
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: island.cornerRadius - 4
                    anchors.rightMargin: island.cornerRadius - 4
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 2

                    visible: !island.launcherMode && !island.mediaMode && body.height > 44
                    opacity: island.launcherMode ? 0 : 1
                }

                IslandMedia {
                    id: mediaView

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top

                    mediaSource: mediaState
                    sideMargin: island.workspaceInset

                    opacity: island.mediaShown ? 1 : 0
                    visible: opacity > 0

                    Behavior on opacity {
                        NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
                    }
                }

                IslandLauncher {
                    id: launcherView

                    anchors.fill: parent

                    visible: island.launcherMode

                    itemRadius: island.launcherItemRadius
                    contentMargin: island.launcherMargin

                    onCloseRequested: island.closeLauncher()
                    onLaunched: island.closeLauncher()
                }
            }
        }
    }

    Timer {
        id: showTimer
        interval: 0
        onTriggered: island.trayMenuOpened = true
    }

    Timer {
        id: menuCloseTimer
        interval: 120
        onTriggered: {
            if (island.trayMenuShown && !island.hovered && !trayMenu.hovered)
                island.hideTrayMenu()
        }
    }

    Timer {
        id: hideTimer
        interval: 180
        onTriggered: {
            if (!island.trayMenuOpened)
                island.trayMenuShown = false
        }
    }

    TrayMenu {
        id: trayMenu

        x: island.trayMenuX
        y: island.trayMenuY

        width: island.trayMenuWidth
        visible: island.trayMenuShown
        z: 100

        activeItem: island.activeTrayItem
        opened: island.trayMenuOpened
        radius: island.trayMenuRadius
        itemRadius: island.trayMenuItemRadius
        padding: island.trayMenuPadding

        onItemTriggered: island.hideTrayMenu()
    }

    Connections {
        target: trayMenu

        function onHoveredChanged() {
            if (trayMenu.hovered) {
                menuCloseTimer.stop()
            } else if (island.trayMenuShown && !island.hovered) {
                menuCloseTimer.restart()
            }
        }
    }
}

//@ pragma UseQApplication

import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Notifications
import QtQuick
import "components"

Scope {
    id: shell

    property var islands: []
    property var recentNotifications: []

    function recordNotification(notification) {
        if (!notification)
            return

        notification.tracked = true

        notification.closed.connect(function() {
            shell.recentNotifications = shell.recentNotifications.filter(item => item !== notification)
        })

        const next = shell.recentNotifications.filter(item => item !== notification)
        next.unshift(notification)
        shell.recentNotifications = next.slice(0, 20)
    }

    NotificationServer {
        id: notificationServer

        keepOnReload: true
        bodySupported: true
        imageSupported: true
        actionsSupported: true

        onNotification: notification => shell.recordNotification(notification)
    }

    function registerIsland(island) {
        islands = [...islands, island]
    }

    function unregisterIsland(island) {
        islands = islands.filter(item => item !== island)
    }

    function focusedIsland() {
        const monitorName = Hyprland.focusedMonitor?.name

        for (const island of islands) {
            if (island.targetScreen?.name === monitorName)
                return island
        }

        return islands.length > 0 ? islands[0] : null
    }

    function toggleLauncher() {
        const island = focusedIsland()
        if (island)
            island.toggleLauncher()
    }

    function toggleNotifications() {
        const island = focusedIsland()
        if (island)
            island.toggleNotifications()
    }

    function toggleMedia() {
        const island = focusedIsland()
        if (island)
            island.toggleMedia()
    }

    Variants {
        model: Quickshell.screens

        delegate: Scope {
            required property var modelData

            Island {
                id: islandWindow

                targetScreen: modelData
                notifications: shell.recentNotifications

                onVolumeOsd: volume => osdWindow.show("MPD " + volume + "%")

                Component.onCompleted: shell.registerIsland(islandWindow)
                Component.onDestruction: shell.unregisterIsland(islandWindow)
            }

            Osd {
                id: osdWindow

                targetScreen: modelData
            }
        }
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            shell.toggleLauncher()
        }
    }

    IpcHandler {
        target: "calendar"

        function toggle(): void {
            shell.toggleNotifications()
        }
    }

    IpcHandler {
        target: "media"

        function toggle(): void {
            shell.toggleMedia()
        }
    }

    GlobalShortcut {
        name: "launcher"
        description: "Toggle application launcher"
        onPressed: shell.toggleLauncher()
    }
}

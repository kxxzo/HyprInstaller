import QtQuick
import Quickshell
import Quickshell.Io

// Minimal MPD client for rmpc / MPD, used as a local media source alongside MPRIS.
QtObject {
    id: root

    property bool watchPosition: false

    readonly property string socketPath: (Quickshell.env("XDG_RUNTIME_DIR") || "/run/user/1000") + "/mpd/socket"

    property bool connected: control.connected
    property bool active: false
    property bool playing: false
    property string title: ""
    property string artist: ""
    property string album: ""
    property string artUrl: ""
    property string songId: ""
    property real length: 0
    property real position: 0
    property int volume: 0
    property int playlistLength: 0
    property int songIndex: -1
    property string state: "stop"
    property string currentFile: ""

    readonly property bool canSeek: length > 0
    readonly property bool canNext: active && playlistLength > 1
        && (status.repeat === "1" || songIndex < playlistLength - 1)
    readonly property bool canPrevious: active && playlistLength > 1
        && (status.repeat === "1" || songIndex > 0)
    readonly property bool canToggle: active

    property var status: ({})
    property var current: ({})

    property int _volumeTarget: 0
    property bool _busy: false
    property bool _refreshing: false
    property int _refreshRemaining: 0
    property bool _refreshPending: false
    property var _queue: []
    property var _response: []
    property var _currentItem: null

    property string _artSongId: ""
    property string _artTargetId: ""
    property string _artPath: ""
    property bool _artQueued: false

    function refresh() {
        if (root._refreshing) {
            root._refreshPending = true
            return
        }

        root._refreshing = true
        root._refreshRemaining = 2
        root._enqueue("status", "status", true)
        root._enqueue("currentsong", "currentsong", true)
    }

    function pollPosition() {
        if (!control.connected || root._busy || root._queue.length > 0)
            return

        root._enqueue("status", "status", false)
    }

    function togglePlaying() {
        if (!root.canToggle)
            return

        root._command(root.playing ? "pause 1" : (root.state === "stop" ? "play" : "pause 0"))
    }

    function next() {
        if (root.canNext)
            root._command("next")
    }

    function previous() {
        if (root.canPrevious)
            root._command("previous")
    }

    function seek(fraction) {
        if (!root.canSeek)
            return

        const seconds = Math.max(0, Math.min(1, fraction)) * root.length
        root._command("seekcur " + Math.floor(seconds))
    }

    function setVolume(value) {
        if (!root.connected)
            return

        const next = Math.max(0, Math.min(100, Math.round(value)))

        if (next === root.volume && next === root._volumeTarget)
            return

        root._volumeTarget = next
        root.volume = next
        volumeTimer.restart()
    }

    function changeVolume(delta) {
        setVolume(root.volume + delta)
    }

    function _command(command) {
        root._enqueue(command, "", false, true)
    }

    function _enqueue(command, kind, part, refreshAfter) {
        root._queue.push({
            command: command,
            kind: kind || "",
            part: part === true,
            refresh: refreshAfter === true
        })
        root._pump()
    }

    function _pump() {
        if (!control.connected || root._busy || root._queue.length === 0)
            return

        const item = root._queue.shift()
        root._busy = true
        root._response = []
        root._currentItem = item
        control.write(item.command + "\n")
        control.flush()
    }

    function _handleLine(line) {
        if (line === "OK") {
            const item = root._currentItem

            if (item) {
                if (item.kind === "status")
                    root._applyStatus(root._parse(root._response))
                else if (item.kind === "currentsong")
                    root._applyCurrent(root._parse(root._response))

                if (item.part) {
                    root._refreshRemaining--

                    if (root._refreshRemaining <= 0) {
                        root._refreshing = false
                        root._refreshRemaining = 0

                        if (root._refreshPending) {
                            root._refreshPending = false
                            root.refresh()
                        }
                    }
                }

                if (item.refresh)
                    root.refresh()
            }

            root._busy = false
            root._currentItem = null
            root._response = []
            root._pump()
            return
        }

        if (line.startsWith("ACK")) {
            root._busy = false
            root._currentItem = null
            root._response = []
            root._refreshing = false
            root._refreshRemaining = 0

            if (root._refreshPending) {
                root._refreshPending = false
                root.refresh()
            }

            root._pump()
            return
        }

        if (root._busy)
            root._response.push(line)
    }

    function _parse(lines) {
        const result = {}

        for (let i = 0; i < lines.length; i++) {
            const line = lines[i]
            const split = line.indexOf(": ")

            if (split < 0)
                continue

            const key = line.substring(0, split)
            const value = line.substring(split + 2)

            if (key === "Artist" && result[key] !== undefined)
                result[key] += ", " + value
            else if (result[key] === undefined)
                result[key] = value
        }

        return result
    }

    function _applyStatus(next) {
        root.status = next
        root.state = next.state || "stop"
        root.playing = root.state === "play"
        root.position = parseFloat(next.elapsed || "0") || 0
        root.length = parseFloat(next.duration || root.current.duration || "0") || 0

        const volume = parseInt(next.volume, 10)
        if (Number.isFinite(volume))
            root.volume = Math.max(0, Math.min(100, volume))

        root.playlistLength = parseInt(next.playlistlength || "0", 10) || 0
        root.songIndex = next.song !== undefined ? parseInt(next.song, 10) : -1
        root._sync()
    }

    function _applyCurrent(next) {
        root.current = next
        root.currentFile = next.file || ""
        root.length = parseFloat(root.status.duration || next.duration || "0") || 0
        root._sync()
    }

    function _sync() {
        const next = root.current || {}

        root.songId = next.Id || root.status.songid || ""
        root.title = next.Title || (root.currentFile ? root.currentFile.split("/").pop() : "")
        root.artist = next.Artist || next.AlbumArtist || ""
        root.album = next.Album || ""
        root.active = root.title !== "" || root.currentFile !== ""
        root._syncArt()
    }

    function _syncArt() {
        if (root.songId === root._artSongId)
            return

        root._artSongId = root.songId
        root.artUrl = ""

        if (root.songId !== "")
            root._fetchArt()
    }

    function _fetchArt() {
        if (root.songId === "" || root._artSongId !== root.songId)
            return

        if (artProcess.running) {
            root._artQueued = true
            return
        }

        root._artTargetId = root.songId
        root._artPath = "/tmp/quickshell-rmpc-art-" + root.songId + "-" + Date.now()
        artProcess.command = ["rmpc", "albumart", "--output", root._artPath]
        artProcess.running = true
    }

    function _resetConnection() {
        root._busy = false
        root._refreshing = false
        root._refreshRemaining = 0
        root._refreshPending = false
        root._currentItem = null
        root._queue = []
        root._response = []
    }

    function _sendIdle() {
        if (!idle.connected)
            return

        // Watch the mixer too so volume changes made elsewhere show up here.
        idle.write("idle player mixer\n")
        idle.flush()
    }

    property Socket _controlSocket: Socket {
        id: control

        path: root.socketPath
        connected: true

        parser: SplitParser {
            onRead: line => root._handleLine(line)
        }

        onConnectionStateChanged: {
            if (control.connected) {
                root._resetConnection()
                root.refresh()
            } else {
                root._resetConnection()
            }
        }
    }

    property Socket _idleSocket: Socket {
        id: idle

        path: root.socketPath
        connected: true

        parser: SplitParser {
            onRead: line => {
                if (line === "OK")
                    root._sendIdle()
                else if (line.startsWith("changed:"))
                    root.refresh()
            }
        }

        onConnectionStateChanged: {
            if (idle.connected)
                root._sendIdle()
        }
    }

    property Process _artProcess: Process {
        id: artProcess

        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0 && root.songId === root._artTargetId)
                root.artUrl = "file://" + root._artPath

            if (root._artQueued) {
                root._artQueued = false
                root._fetchArt()
            }
        }
    }

    property Timer _positionTimer: Timer {
        interval: 500
        repeat: true
        running: root.watchPosition && root.playing

        onTriggered: root.pollPosition()
    }

    property Timer _volumeTimer: Timer {
        id: volumeTimer

        interval: 40
        repeat: false

        onTriggered: root._command("setvol " + root._volumeTarget)
    }

    property Timer _reconnectTimer: Timer {
        interval: 2000
        repeat: true
        running: !control.connected || !idle.connected

        onTriggered: {
            if (!control.connected)
                control.connected = true
            if (!idle.connected)
                idle.connected = true
        }
    }

    property Timer _keepAliveTimer: Timer {
        interval: 30000
        repeat: true
        running: control.connected

        onTriggered: {
            if (!root._busy && root._queue.length === 0)
                root._enqueue("ping", "", false)
        }
    }
}

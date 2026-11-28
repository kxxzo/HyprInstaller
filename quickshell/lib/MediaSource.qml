import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// State of the current media player. Prefers MPD (rmpc) while it is playing,
// and falls back to MPRIS for browser and other desktop players.
QtObject {
    id: root

    // Set to true while something displays the playback position, so it gets polled.
    property bool watchPosition: false

    readonly property var player: {
        const list = Mpris.players.values

        return list.find(p => p.playbackState === MprisPlaybackState.Playing)
            ?? list.find(p => (p.trackTitle || "") !== "")
            ?? null
    }

    readonly property bool mprisActive: player !== null && mprisTitle !== ""
    readonly property bool mprisPlaying: player !== null
        && player.playbackState === MprisPlaybackState.Playing

    readonly property string mprisTitle: player ? (player.trackTitle || "") : ""
    readonly property string mprisArtist: player ? (player.trackArtist || "") : ""
    readonly property string mprisArtUrl: player ? (player.trackArtUrl || "") : ""
    readonly property real mprisLength: player && player.lengthSupported ? player.length : 0
    readonly property real mprisPosition: player && player.positionSupported ? player.position : 0

    readonly property bool mprisCanSeek: player !== null && player.canSeek && mprisLength > 0
    readonly property bool mprisCanNext: player !== null && player.canGoNext
    readonly property bool mprisCanPrevious: player !== null && player.canGoPrevious
    readonly property bool mprisCanToggle: player !== null && player.canTogglePlaying

    // Prefer MPD while it is playing, or when nothing else is playing.
    readonly property bool useMpd: mpd.active && (mpd.playing || !mprisPlaying)
    readonly property bool useMpris: mprisActive && !useMpd

    readonly property bool active: useMpd ? mpd.active : mprisActive
    readonly property bool playing: useMpd ? mpd.playing : mprisPlaying
    readonly property string title: useMpd ? mpd.title : mprisTitle
    readonly property string artist: useMpd ? mpd.artist : mprisArtist
    readonly property string artUrl: useMpd ? mpd.artUrl : mprisArtUrl

    readonly property real length: useMpd ? mpd.length : mprisLength
    readonly property real position: useMpd ? mpd.position : mprisPosition

    readonly property bool canSeek: useMpd ? mpd.canSeek : mprisCanSeek
    readonly property bool canNext: useMpd ? mpd.canNext : mprisCanNext
    readonly property bool canPrevious: useMpd ? mpd.canPrevious : mprisCanPrevious
    readonly property bool canToggle: useMpd ? mpd.canToggle : mprisCanToggle

    readonly property bool canChangeVolume: useMpd
    readonly property int volume: useMpd ? mpd.volume : 0

    function changeVolume(delta) {
        if (useMpd)
            mpd.changeVolume(delta)
    }

    function togglePlaying() {
        if (useMpd) {
            mpd.togglePlaying()
            return
        }

        if (mprisCanToggle)
            player.togglePlaying()
    }

    function next() {
        if (useMpd) {
            mpd.next()
            return
        }

        if (mprisCanNext)
            player.next()
    }

    function previous() {
        if (useMpd) {
            mpd.previous()
            return
        }

        if (mprisCanPrevious)
            player.previous()
    }

    // fraction: 0..1
    function seek(fraction) {
        if (useMpd) {
            mpd.seek(fraction)
            return
        }

        if (!mprisCanSeek)
            return

        player.position = Math.max(0, Math.min(1, fraction)) * mprisLength
        player.positionChanged()
    }

    property MpdSource _mpd: MpdSource {
        id: mpd

        watchPosition: root.watchPosition && root.useMpd
    }

    // MPRIS doesn't push position updates, so poll while it's being shown.
    property Timer positionPoller: Timer {
        interval: 500
        repeat: true
        running: root.watchPosition && root.useMpris && root.playing

        onTriggered: {
            if (root.player)
                root.player.positionChanged()
        }
    }
}

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris

// Playing or paused media, with the same icons as the system tray's Media Player entry
Kirigami.Icon {
    readonly property var player: mpris.currentPlayer
    readonly property int playbackStatus: player?.playbackStatus ?? Mpris.PlaybackStatus.Stopped
    readonly property bool playing: playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property bool available: player !== null
        && (playing || playbackStatus === Mpris.PlaybackStatus.Paused)

    source: playing ? "media-playback-playing" : "media-playback-paused"

    Mpris.Mpris2Model {
        id: mpris
    }
}

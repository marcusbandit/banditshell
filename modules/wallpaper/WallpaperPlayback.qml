import QtQuick
import QtMultimedia
import "../../components/cover.js" as Cover

Item {
    id: root

    property string path: ""

    property point focusPoint: Qt.point(0.5, 0.5)

    property bool playing: false

    property bool audible: false

    property bool blank: false

    readonly property bool ready: player.mediaStatus === MediaPlayer.LoadedMedia || player.mediaStatus === MediaPlayer.BufferedMedia || player.mediaStatus === MediaPlayer.BufferingMedia || player.mediaStatus === MediaPlayer.EndOfMedia

    function apply(): void {
        if (root.playing)
            player.play();
        else
            player.pause();
    }

    onPlayingChanged: root.apply()
    Component.onCompleted: root.apply()

    MediaPlayer {
        id: player

        source: root.path
        videoOutput: root.blank ? null : output
        audioOutput: AudioOutput {
            muted: !root.audible
        }

        loops: MediaPlayer.Infinite

        onMediaStatusChanged: root.apply()
    }

    VideoOutput {
        id: output

        readonly property var place: Cover.placed(output.sourceRect.width, output.sourceRect.height, root.width, root.height, root.focusPoint, Screen.devicePixelRatio)

        x: output.place.x
        y: output.place.y
        width: output.place.width
        height: output.place.height
        visible: !root.blank
        fillMode: VideoOutput.PreserveAspectCrop
    }
}

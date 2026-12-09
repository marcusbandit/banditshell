import QtQuick

Item {
    function play(name: string): void {
        ArcSoundPlayer.play(name);
    }

    Component.onCompleted: ArcSoundPlayer.users += 1
    Component.onDestruction: ArcSoundPlayer.users -= 1
}

import QtQuick
import QtQuick.Layouts

// Cover, title, artist and transport buttons for the current MPRIS player.
Rectangle {
    id: card
    readonly property var player: Sys.player
    implicitHeight: 76
    radius: 16
    color: Theme.tile

    component Btn: Glyph {
        id: b
        signal clicked()
        font.pixelSize: 22
        scale: bm.pressed ? 0.85 : 1
        Behavior on scale { SpringAnimation { spring: 6; damping: 0.35 } }
        MouseArea { id: bm; anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() }
    }

    RowLayout {
        anchors { fill: parent; margins: 10 }
        spacing: 10
        Rectangle {
            implicitWidth: 56; implicitHeight: 56; radius: 12
            color: Theme.off
            clip: true
            Image { anchors.fill: parent; source: card.player?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
            Glyph { anchors.centerIn: parent; icon: "󰝚"; visible: !(card.player?.trackArtUrl); font.pixelSize: 22 }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Label { Layout.fillWidth: true; text: card.player?.trackTitle || "Nothing playing"; font.weight: Font.DemiBold }
            Label { Layout.fillWidth: true; text: card.player?.trackArtist || card.player?.identity || ""; color: Theme.muted; font.pixelSize: 12; font.weight: Font.Normal }
        }
        Btn { icon: "󰒮"; opacity: card.player?.canGoPrevious ? 1 : 0.35; onClicked: card.player?.previous() }
        Btn { icon: card.player?.isPlaying ? "󰏤" : "󰐊"; font.pixelSize: 26; onClicked: card.player?.togglePlaying() }
        Btn { icon: "󰒭"; opacity: card.player?.canGoNext ? 1 : 0.35; onClicked: card.player?.next() }
    }
}

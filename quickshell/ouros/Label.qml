import QtQuick

Text {
    font.family: Theme.font
    font.pixelSize: 13
    font.weight: Font.Medium
    color: Theme.text
    verticalAlignment: Text.AlignVCenter
    elide: Text.ElideRight
    // media titles, window titles, Wi-Fi/Bluetooth names and clipboard text come from outside: never render them as HTML
    // (an <img src="http://…"> in a song title made the bar fetch that address)
    textFormat: Text.PlainText
}

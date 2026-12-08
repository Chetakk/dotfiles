import QtQuick

// A Nerd Font icon that follows the theme colour.
Text {
    id: g
    property alias icon: g.text
    font.family: Theme.icons
    font.pixelSize: 16
    color: Theme.text
    verticalAlignment: Text.AlignVCenter
}

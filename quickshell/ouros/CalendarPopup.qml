import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

// Month calendar that springs from the clock pill.
SpringPopup {
    id: cal
    align: 1
    panelWidth: 300
    property int month: Theme.now.getMonth()
    property int year: Theme.now.getFullYear()
    onShownChanged: if (shown) { month = Theme.now.getMonth(); year = Theme.now.getFullYear(); }

    function step(d) {
        let m = month + d, y = year;
        if (m < 0) { m = 11; y--; } else if (m > 11) { m = 0; y++; }
        month = m; year = y;
    }

    RowLayout {
        Layout.fillWidth: true
        Label { text: Qt.formatDate(new Date(cal.year, cal.month, 1), "MMMM yyyy"); font.pixelSize: 15; font.weight: Font.DemiBold; Layout.fillWidth: true }
        Glyph { icon: "󰅁"; MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: cal.step(-1) } }
        Glyph { icon: "󰅂"; MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: cal.step(1) } }
    }
    DayOfWeekRow {
        Layout.fillWidth: true
        locale: Qt.locale()
        delegate: Label { text: shortName; color: Theme.muted; font.pixelSize: 11; horizontalAlignment: Text.AlignHCenter; required property string shortName }
    }
    MonthGrid {
        Layout.fillWidth: true
        month: cal.month
        year: cal.year
        locale: Qt.locale()
        delegate: Rectangle {
            required property var model
            readonly property bool today: model.today
            implicitHeight: 32
            radius: 16
            color: today ? Theme.accent : "transparent"
            Label {
                anchors.centerIn: parent
                text: model.day
                color: parent.today ? "white" : Theme.text
                opacity: model.month === cal.month ? 1 : 0.35
                font.weight: parent.today ? Font.Bold : Font.Normal
            }
        }
    }
}

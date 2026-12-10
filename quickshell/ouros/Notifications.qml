import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Notifications

// Our notification service: glass pop-ups under the bar and a history panel (Super+N).
// Focus mode hides pop-ups (critical ones still show); everything stays in the history until dismissed.
Scope {
    id: root
    property bool historyOpen: false
    property var popups: []
    readonly property var all: server.trackedNotifications.values
    readonly property int count: all.length

    function toggleHistory() { historyOpen = !historyOpen; if (historyOpen) popups = []; }
    function dropPopup(n) { popups = popups.filter(x => x !== n); }
    function clearAll() { for (const n of all.slice()) n.dismiss(); }

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true;
            n.closed.connect(() => root.dropPopup(n));
            if (root.historyOpen || (Sys.dndOn && n.urgency !== NotificationUrgency.Critical)) {
                if (n.transient) n.expire();
                return;
            }
            root.popups = [n].concat(root.popups).slice(0, 4);
        }
    }

    component Card: Rectangle {
        id: c
        required property var n
        property bool popup: false
        readonly property var defaultAction: n.actions.find(a => a.identifier === "default") ?? null
        implicitHeight: row.implicitHeight + 24
        radius: 16
        color: Theme.panel
        border.color: n.urgency === NotificationUrgency.Critical ? "#e5484d" : Theme.line
        border.width: 1

        // pop-ups leave after their timeout (default 6 s, never for critical); hovering holds them
        Timer {
            running: c.popup && !hover.hovered && c.n.urgency !== NotificationUrgency.Critical && c.n.expireTimeout !== 0
            interval: c.n.expireTimeout > 0 ? c.n.expireTimeout : 6000
            onTriggered: { if (c.n.transient) c.n.expire(); else root.dropPopup(c.n); }
        }
        HoverHandler { id: hover }
        MouseArea {
            anchors.fill: parent
            cursorShape: c.defaultAction ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: { if (c.defaultAction) c.defaultAction.invoke(); else if (c.popup) root.dropPopup(c.n); }
        }

        RowLayout {
            id: row
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            spacing: 10
            IconImage {
                Layout.alignment: Qt.AlignTop
                implicitSize: 36
                source: c.n.image || (c.n.appIcon ? Quickshell.iconPath(c.n.appIcon, true) : "")
                visible: source != ""
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                RowLayout {
                    Layout.fillWidth: true
                    Label { text: c.n.appName || "Notification"; color: Theme.muted; font.pixelSize: 11; Layout.fillWidth: true }
                    Glyph {
                        icon: "󰅖"; font.pixelSize: 14; color: Theme.muted
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: c.n.dismiss() }
                        Accessible.name: "Dismiss"
                        Accessible.role: Accessible.Button
                    }
                }
                Label { text: c.n.summary; font.weight: Font.DemiBold; Layout.fillWidth: true; wrapMode: Text.Wrap; maximumLineCount: 2 }
                Label {
                    text: c.n.body.replace(/<img\b[^>]*>/gi, "")   // bold/italic/links stay; images would be fetched (the icon shows the app's picture)
                    visible: text !== ""
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    maximumLineCount: c.popup ? 4 : 8
                    textFormat: Text.StyledText
                    font.weight: Font.Normal
                    color: Theme.muted
                }
                Flow {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    spacing: 6
                    visible: c.n.actions.some(a => a.identifier !== "default")
                    Repeater {
                        model: c.n.actions.filter(a => a.identifier !== "default")
                        Rectangle {
                            required property var modelData
                            implicitWidth: al.implicitWidth + 20; implicitHeight: 28; radius: 14
                            color: am.containsMouse ? Theme.off : Theme.tile
                            Label { id: al; anchors.centerIn: parent; text: parent.modelData.text; font.pixelSize: 12 }
                            MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.modelData.invoke() }
                            Accessible.name: modelData.text
                            Accessible.role: Accessible.Button
                        }
                    }
                }
            }
        }
    }

    // pop-ups: top right, under the bar, on the main screen
    PanelWindow {
        screen: Quickshell.screens[0]
        visible: root.popups.length > 0 && !root.historyOpen
        anchors { top: true; right: true }
        margins { top: Theme.pillH + 14; right: 10 }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "ouros-notifications"
        color: "transparent"
        implicitWidth: 360
        implicitHeight: Math.max(1, popCol.implicitHeight)
        Column {
            id: popCol
            width: parent.width
            spacing: 8
            Repeater {
                model: root.popups
                Card {
                    required property var modelData
                    n: modelData
                    popup: true
                    width: popCol.width
                }
            }
        }
    }

    // history: Super+N or the Control Center's bell
    PanelWindow {
        id: hist
        screen: Quickshell.screens[0]
        visible: root.historyOpen
        anchors { top: true; right: true; bottom: true }
        margins { top: Theme.pillH + 14; right: 10; bottom: 80 }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "ouros-notifications"
        WlrLayershell.keyboardFocus: root.historyOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        color: "transparent"
        implicitWidth: 380

        Rectangle {
            anchors.fill: parent
            radius: 20
            color: Theme.sheet
            border.color: Theme.line
            border.width: 1
            focus: true
            Keys.onEscapePressed: root.historyOpen = false

            ColumnLayout {
                anchors { fill: parent; margins: 14 }
                spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    Label { text: "Notifications"; font.pixelSize: 16; font.weight: Font.DemiBold; Layout.fillWidth: true }
                    Label {
                        visible: root.count > 0
                        text: "Clear all"; color: Theme.accent
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: root.clearAll() }
                        Accessible.role: Accessible.Button
                        Accessible.name: "Clear all notifications"
                    }
                    Glyph {
                        icon: "󰅖"; font.pixelSize: 16; color: Theme.muted
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: root.historyOpen = false }
                        Accessible.role: Accessible.Button
                        Accessible.name: "Close"
                    }
                }
                Label { visible: root.count === 0; text: Sys.dndOn ? "No notifications · Focus is on" : "No notifications"; color: Theme.muted; Layout.topMargin: 20; Layout.alignment: Qt.AlignHCenter }
                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 8
                    model: root.all.slice().reverse()   // newest first
                    delegate: Card {
                        required property var modelData
                        n: modelData
                        width: ListView.view.width
                    }
                }
            }
        }
    }
}

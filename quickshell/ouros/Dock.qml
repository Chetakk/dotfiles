import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

// Glass dock in the same language as the bar pills. Pinned apps + any other running app,
// a dot per running app (wide = focused), springy hover. Hides while a window overlaps it;
// push the pointer to the bottom edge to bring it back.
Scope {
    id: root
    required property var screen
    property var pinned: ["org.kde.dolphin", "google-chrome", "firefox_firefox", "code_code", (DesktopEntries.byId("com.mitchellh.ghostty") ? "com.mitchellh.ghostty" : "org.kde.konsole"), "org.kde.kalk", "systemsettings"]

    readonly property var mine: Win.wins.filter(x => !x.out || x.out === screen.name)
    function key(x) { return x.app || x.cls; }
    readonly property var items: {
        DesktopEntries.applications.values;  // re-check pins when apps get installed
        const list = pinned.filter(id => DesktopEntries.byId(id) || DesktopEntries.heuristicLookup(id) || mine.some(x => key(x) === id))
                           .map(id => ({ id: id, wins: mine.filter(x => key(x) === id) }));
        for (const x of mine) {
            const k = key(x);
            if (k && !list.some(i => i.id === k)) list.push({ id: k, wins: mine.filter(y => key(y) === k) });
        }
        return list;
    }

    // does any visible window on this desktop cover the dock's area?
    readonly property bool covered: {
        const dw = dockWin.implicitWidth, dh = dockWin.implicitHeight;
        const dx = screen.x + (screen.width - dw) / 2, dy = screen.y + screen.height - 8 - dh;
        return mine.some(x => !x.min && (x.all || x.desk.indexOf(Win.cur) >= 0) &&
            (x.full || (x.g[0] < dx + dw && x.g[0] + x.g[2] > dx && x.g[1] < dy + dh && x.g[1] + x.g[3] > dy)));
    }
    property bool pointerNear: trigger.hovered || dockHover.hovered
    readonly property bool wanted: pointerNear || Settings.dock === "always" || (Settings.dock === "dodge" && !covered)

    Timer { id: hideLater; interval: 230; onTriggered: if (!root.wanted) dockWin.visible = false }
    onWantedChanged: if (wanted) dockWin.visible = true; else hideLater.restart()

    // 2 px strip on the bottom edge that wakes the dock (kept up so the dock doesn't flicker while the pointer moves onto it)
    PanelWindow {
        id: trigger
        screen: root.screen
        property alias hovered: th.hovered
        anchors { bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        implicitHeight: 2
        color: "transparent"
        WlrLayershell.namespace: "ouros-dock-trigger"
        HoverHandler { id: th }
    }

    PanelWindow {
        id: dockWin
        screen: root.screen
        anchors.bottom: true
        margins.bottom: 8
        // always visible: windows tile above it; otherwise it floats over them
        exclusionMode: Settings.dock === "always" ? ExclusionMode.Auto : ExclusionMode.Ignore
        implicitWidth: row.implicitWidth + 24
        implicitHeight: 64
        color: "transparent"
        WlrLayershell.namespace: "dock"      // dock type: glass with the dock corner radius
        WlrLayershell.layer: WlrLayer.Top

        Rectangle {
            id: plate
            width: parent.width
            height: parent.height
            radius: 20
            color: Theme.glass
            border.color: Theme.line
            border.width: 1
            y: root.wanted ? 0 : height + 12
            opacity: root.wanted ? 1 : 0
            Behavior on y { SpringAnimation { spring: 4; damping: 0.32; epsilon: 0.3 } }
            Behavior on opacity { NumberAnimation { duration: 180 } }
            HoverHandler { id: dockHover }

            Row {
                id: row
                anchors.centerIn: parent
                spacing: 6
                Repeater {
                    model: root.items
                    Item {
                        id: cell
                        required property var modelData
                        readonly property var entry: DesktopEntries.byId(modelData.id) ?? DesktopEntries.heuristicLookup(modelData.id)
                        readonly property var wins: modelData.wins
                        readonly property bool active: wins.some(x => x.active)
                        property real lift: 0
                        width: 52
                        height: 64

                        IconImage {
                            id: icon
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 9 - cell.lift
                            implicitSize: 42
                            source: Quickshell.iconPath(cell.entry?.icon ?? cell.modelData.id, "application-x-executable")
                            scale: ma.pressed ? 0.9 : ma.containsMouse ? 1.14 : 1
                            Behavior on scale { SpringAnimation { spring: 5; damping: 0.3; epsilon: 0.005 } }
                        }
                        Rectangle {                  // running dot; stretches for the focused app
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: parent.height - 8
                            visible: cell.wins.length > 0
                            width: cell.active ? 16 : 5
                            height: 5
                            radius: 2.5
                            color: cell.active ? Theme.accent : Theme.muted
                            Behavior on width { SpringAnimation { spring: 4.5; damping: 0.3; epsilon: 0.25 } }
                        }
                        SequentialAnimation {        // little hop when an app is launched
                            id: hop
                            NumberAnimation { target: cell; property: "lift"; to: 12; duration: 160; easing.type: Easing.OutQuad }
                            SpringAnimation { target: cell; property: "lift"; to: 0; spring: 4; damping: 0.25 }
                        }
                        MouseArea {
                            id: ma
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: m => {
                                if (cell.wins.length === 0 || m.button === Qt.MiddleButton) {
                                    cell.entry?.execute();
                                    hop.restart();
                                } else {      // focus it; clicking again cycles through its windows
                                    const i = cell.wins.findIndex(x => x.active);
                                    Win.activate(cell.wins[(i + 1) % cell.wins.length].id);
                                }
                            }
                        }
                        Accessible.role: Accessible.Button
                        Accessible.name: entry?.name ?? modelData.id

                        // name tag above the hovered icon
                        PopupWindow {
                            anchor.window: dockWin
                            anchor.rect.x: cell.x + row.x + cell.width / 2
                            anchor.rect.y: -8
                            anchor.gravity: Edges.Top
                            visible: ma.containsMouse && dockWin.visible
                            implicitWidth: tag.implicitWidth + 20
                            implicitHeight: 28
                            color: "transparent"
                            Rectangle {
                                anchors.fill: parent
                                radius: 12
                                color: Theme.panel
                                border.color: Theme.line
                                Label { id: tag; anchors.centerIn: parent; text: cell.entry?.name ?? cell.modelData.id; font.pixelSize: 12 }
                            }
                        }
                    }
                }
            }
        }
    }
}

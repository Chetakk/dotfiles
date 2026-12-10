//@ pragma UseQApplication
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.SystemTray

// Our OS top bar: separate floating glass capsules.
//   left: workspaces · centre: activity (media, or Search) · right: tray, status, clock
ShellRoot {
    Variants {
        model: Quickshell.screens

        Scope {
            id: scr
            required property var modelData
            readonly property bool primary: modelData === Quickshell.screens[0]

            Dock { screen: scr.modelData }
            FocusRing { shownOn: scr.modelData }

            // ── left: workspaces ──
            Pill {
                id: wsPill
                screen: scr.modelData
                side: -1
                spacing: 2
                onWheel: d => Sys.setWs(Sys.wsCur + (d < 0 ? 1 : -1))
                Repeater {
                    model: Sys.wsCount
                    Item {
                        required property int index
                        readonly property bool cur: index + 1 === Sys.wsCur
                        implicitWidth: dot.width + 10
                        implicitHeight: Theme.pillH
                        Rectangle {
                            id: dot
                            anchors.centerIn: parent
                            width: parent.cur ? 26 : 9
                            height: 9
                            radius: 4.5
                            color: parent.cur ? Theme.accent : Theme.muted
                            opacity: parent.cur ? 1 : 0.5
                            Behavior on width { SpringAnimation { spring: 4.5; damping: 0.3; epsilon: 0.25 } }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Sys.setWs(parent.index + 1) }
                    }
                }
            }

            // ── centre: activity capsule; reserves the bar's space ──
            Pill {
                id: actPill
                screen: scr.modelData
                side: 0
                reserve: true
                // what it shows, in order: playing media, the focused window, paused media, search
                readonly property var win: Win.wins.find(x => x.active && !x.min &&
                    (x.all || x.desk.indexOf(Win.cur) >= 0) && (!x.out || x.out === scr.modelData.name)) ?? null
                readonly property string mode: Sys.player?.isPlaying ? "media" : win ? "window" : Sys.player ? "media" : "search"
                onClicked: m => {
                    if (mode !== "media") Sys.act(["search"]);
                    else if (m.button === Qt.MiddleButton) Sys.player.togglePlaying();
                    else mediaPop.toggle();
                }
                IconImage {
                    visible: actPill.mode === "window"
                    implicitSize: 18
                    anchors.verticalCenter: parent.verticalCenter
                    source: actPill.win ? Quickshell.iconPath((DesktopEntries.byId(actPill.win.app) ?? DesktopEntries.heuristicLookup(actPill.win.cls))?.icon ?? actPill.win.cls, "application-x-executable") : ""
                }
                Glyph {
                    visible: actPill.mode !== "window"
                    icon: actPill.mode === "search" ? "󰍉" : Sys.player?.isPlaying ? "󰏤" : "󰐊"
                    anchors.verticalCenter: parent.verticalCenter
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 300)
                    elide: Text.ElideRight
                    text: actPill.mode === "media" ? [Sys.player.trackTitle, Sys.player.trackArtist].filter(x => x).join(" · ") || Sys.player.identity
                        : actPill.mode === "window" ? actPill.win.title
                        : "Search"
                }
                Label { visible: actPill.mode === "search"; text: "Super"; color: Theme.muted; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter }
                Row {
                    visible: Sys.player?.isPlaying ?? false
                    spacing: 2
                    anchors.verticalCenter: parent.verticalCenter
                    Repeater {
                        model: 3
                        Rectangle {
                            required property int index
                            width: 3; radius: 1.5; color: Theme.accent
                            anchors.bottom: parent.bottom
                            height: 6
                            SequentialAnimation on height {
                                running: Sys.player?.isPlaying ?? false
                                loops: Animation.Infinite
                                NumberAnimation { to: 14 - index * 3; duration: 260 + index * 90; easing.type: Easing.InOutSine }
                                NumberAnimation { to: 5; duration: 260 + index * 90; easing.type: Easing.InOutSine }
                            }
                        }
                    }
                }
            }
            SpringPopup {
                id: mediaPop
                pill: actPill
                align: 0
                panelWidth: 360
                MediaCard { Layout.fillWidth: true }
            }

            // ── right: clock ──
            Pill {
                id: clockPill
                screen: scr.modelData
                side: 1
                onClicked: calPop.toggle()
                Label { text: Qt.formatDateTime(Theme.now, "ddd d  ·  HH:mm"); anchors.verticalCenter: parent.verticalCenter }
            }
            CalendarPopup { id: calPop; pill: clockPill }

            // ── right: status (opens the Control Center) ──
            Pill {
                id: statusPill
                screen: scr.modelData
                side: 1
                offset: clockPill.implicitWidth + Theme.gap
                onClicked: ccPop.toggle()
                onWheel: d => Sys.setVolume(Sys.volume + (d > 0 ? 0.05 : -0.05))
                Glyph { anchors.verticalCenter: parent.verticalCenter; icon: Sys.st.wired === "yes" && !Sys.st.ssid ? "󰈀" : Sys.wifiOn ? "󰖩" : "󰖪" }
                Glyph { anchors.verticalCenter: parent.verticalCenter; icon: "󰂯"; visible: Sys.btOn }
                Glyph { anchors.verticalCenter: parent.verticalCenter; icon: "󰂛"; visible: Sys.dndOn }
                Glyph { anchors.verticalCenter: parent.verticalCenter; icon: Sys.muted ? "󰝟" : "󰕾" }
                Label { anchors.verticalCenter: parent.verticalCenter; text: Math.round(Sys.volume * 100) + "%"; visible: !Sys.muted }
                Glyph { anchors.verticalCenter: parent.verticalCenter; icon: "󰁹"; visible: Sys.hasBattery }
                Label { anchors.verticalCenter: parent.verticalCenter; text: Sys.batPct + "%"; visible: Sys.hasBattery }
            }
            ControlCenter { id: ccPop; pill: statusPill }
            Connections {
                target: Sys
                function onCcToggleRequested() { if (scr.primary) ccPop.toggle(true); }
            }

            // ── right: tray (only when an app has an icon there) ──
            Pill {
                id: trayPill
                screen: scr.modelData
                side: 1
                offset: clockPill.implicitWidth + statusPill.implicitWidth + 2 * Theme.gap
                shown: SystemTray.items.values.length > 0
                spacing: 8
                Repeater {
                    model: SystemTray.items
                    IconImage {
                        id: ti
                        required property var modelData
                        anchors.verticalCenter: parent.verticalCenter
                        implicitSize: 18
                        source: modelData.icon
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: m => {
                                const it = ti.modelData;
                                if (m.button === Qt.MiddleButton) it.secondaryActivate();
                                else if (m.button === Qt.RightButton || it.onlyMenu) {
                                    if (it.hasMenu) { const p = ti.mapToItem(null, 0, ti.height + 10); it.display(trayPill, p.x, p.y); }
                                } else it.activate();
                            }
                        }
                    }
                }
            }
        }
    }

    Extras {}
    SettingsWindow { id: settingsWin }
    Connections {
        target: Sys
        function onSettingsRequested() { settingsWin.visible = true; }
    }
    IpcHandler {
        target: "settings"
        function open(): void { settingsWin.visible = true; }
    }

    // Super+A (and anything else) can open the Control Center: qs -c ouros ipc call cc toggle
    IpcHandler {
        target: "cc"
        function toggle(): void { Sys.ccToggleRequested(); }
    }
}

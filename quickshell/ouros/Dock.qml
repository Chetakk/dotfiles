import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris

// Glass dock in the same language as the bar pills, with what Plasma's task manager does: favourites + running
// apps, a dot per window, hover list of windows (with close and media controls), right-click jump list and window
// actions, badges and progress, audio indicator with mute, attention bounce, drop files to open them with an app.
// Hides while a window overlaps it; push the pointer to the bottom edge to bring it back.
Scope {
    id: root
    required property var screen
    readonly property var pinned: Settings.pinned ?? defaultPins
    readonly property var defaultPins: ["org.kde.dolphin", "google-chrome", "firefox_firefox", "code_code", (DesktopEntries.byId("com.mitchellh.ghostty") ? "com.mitchellh.ghostty" : "org.kde.konsole"), "org.kde.kalk", "systemsettings"]

    property string dragId: ""
    property real dragDx: 0
    // drop the dragged favourite at slot under x (row coordinates); slots past the favourites clamp to their end
    function drop(x, slot) {
        const shown = items.filter(id => pinned.includes(id));
        const order = shown.filter(id => id !== dragId);
        order.splice(Math.max(0, Math.min(order.length, Math.floor(x / slot))), 0, dragId);
        Settings.pinned = order.concat(pinned.filter(id => !shown.includes(id)));   // keep pins that aren't installed now
        dragId = "";
    }

    readonly property var mine: Win.wins.filter(x => !x.out || x.out === screen.name)
    function key(x) { return x.app || x.cls; }
    // app ids in dock order: favourites (installed or running), then other running apps
    readonly property var items: {
        DesktopEntries.applications.values;  // re-check pins when apps get installed
        const list = pinned.filter(id => DesktopEntries.byId(id) || DesktopEntries.heuristicLookup(id) || mine.some(x => key(x) === id));
        for (const x of mine) {
            const k = key(x);
            if (k && !list.includes(k)) list.push(k);
        }
        return list;
    }

    // app audio: playback streams (a "sink" stream in PipeWire terms), matched to an app by process id,
    // name or binary (Chrome plays from a helper process, so the id alone misses it)
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream && n.isSink && n.audio)
    PwObjectTracker { objects: root.streams }
    function streamsOf(id, wins, entry) {
        const pids = wins.map(x => x.pid), name = (entry?.name ?? "").toLowerCase(), parts = id.toLowerCase().split(/[._-]/);
        return streams.filter(n => {
            const p = n.properties ?? {};
            return pids.includes(+p["application.process.id"]) || (name && String(p["application.name"] ?? "").toLowerCase() === name)
                || (p["application.process.binary"] && parts.includes(String(p["application.process.binary"]).toLowerCase()));
        });
    }
    function playerOf(id, entry) {
        const name = (entry?.name ?? "").toLowerCase();
        return Mpris.players.values.find(p => p.desktopEntry === id || (entry && p.desktopEntry === entry.id) || (name && p.identity.toLowerCase() === name)) ?? null;
    }

    // hover list: stays while the pointer is on the icon or the list, closes shortly after it leaves both
    property string hoverId: ""
    function hover(id, on) {
        if (on) { hoverId = id; hoverOff.stop(); }
        else if (hoverId === id) hoverOff.restart();
    }
    Timer { id: hoverOff; interval: 300; onTriggered: root.hoverId = "" }

    // does any visible window on this desktop cover the dock's area?
    readonly property bool covered: {
        const dw = dockWin.implicitWidth, dh = dockWin.implicitHeight;
        const dx = screen.x + (screen.width - dw) / 2, dy = screen.y + screen.height - 8 - dh;
        return mine.some(x => !x.min && (x.all || x.desk.indexOf(Win.cur) >= 0) &&
            (x.full || (x.g[0] < dx + dw && x.g[0] + x.g[2] > dx && x.g[1] < dy + dh && x.g[1] + x.g[3] > dy)));
    }
    property bool pointerNear: trigger.hovered || dockHover.hovered || menu.visible || hoverId !== "" || dropHover
    // a file is being dragged over the dock (cells report by id: enter/leave events between them come in any order)
    property string dropCell: ""
    readonly property bool dropHover: trigDrop.containsDrag || plateDrop.containsDrag || dropCell !== ""
    // fullscreen hides it; the bottom-edge strip still brings it up
    readonly property bool wanted: pointerNear || (!Win.fullOn(screen.name) && (Settings.dock === "always" || (Settings.dock === "dodge" && !covered)))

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
        DropArea { id: trigDrop; anchors.fill: parent }   // dragging a file to the edge wakes it too
    }

    component Chip: Rectangle {      // small round button used in the hover list and menu
        id: chip
        property string icon
        property bool on: false
        signal clicked()
        implicitWidth: 26; implicitHeight: 26; radius: 13
        color: on ? Theme.accent : cm.containsMouse ? Theme.off : "transparent"
        Glyph { anchors.centerIn: parent; icon: chip.icon; font.pixelSize: 14; color: chip.on ? "white" : Theme.text }
        MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: chip.clicked() }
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
            DropArea { id: plateDrop; anchors.fill: parent }

            Row {
                id: row
                anchors.centerIn: parent
                spacing: 6
                Repeater {
                    model: ScriptModel { values: root.items }   // keeps cells (hover, clicks, drags) across window updates
                    Item {
                        id: cell
                        required property string modelData      // app id; the model only changes when apps come or go
                        readonly property var entry: { DesktopEntries.applications.values; return DesktopEntries.byId(modelData) ?? DesktopEntries.heuristicLookup(modelData); }   // re-look up once the app list loads, or apps open at startup keep no icon
                        readonly property string name: entry?.name ?? modelData
                        readonly property var wins: root.mine.filter(x => root.key(x) === modelData)
                        readonly property bool active: wins.some(x => x.active)
                        readonly property var badge: Win.badges[modelData] ?? (entry ? Win.badges[entry.id] : null) ?? null
                        readonly property bool urgent: !active && (wins.some(x => x.urgent) || (badge?.urgent ?? false))
                        readonly property var sounds: root.streamsOf(modelData, wins, entry)
                        readonly property bool silenced: sounds.length > 0 && sounds.every(n => n.audio.muted)
                        readonly property var player: root.playerOf(modelData, entry)
                        property real lift: 0
                        width: 52
                        height: 64

                        IconImage {
                            id: icon
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 9 - cell.lift
                            implicitSize: 42
                            source: Quickshell.iconPath(cell.entry?.icon ?? cell.modelData, "application-x-executable")
                            scale: ma.pressed ? 0.9 : ma.containsMouse ? 1.14 : 1
                            Behavior on scale { SpringAnimation { spring: 5; damping: 0.3; epsilon: 0.005 } }

                            Rectangle {              // unread count from the app
                                visible: (cell.badge?.count ?? 0) > 0
                                anchors { right: parent.right; top: parent.top; rightMargin: -5; topMargin: -3 }
                                height: 17; radius: 8.5
                                width: Math.max(height, bc.implicitWidth + 9)
                                color: "#e5484d"
                                Label { id: bc; anchors.centerIn: parent; text: (cell.badge?.count ?? 0) > 99 ? "99+" : String(cell.badge?.count ?? 0); color: "white"; font.pixelSize: 10; font.weight: Font.Bold }
                            }
                            Rectangle {              // progress from the app (downloads, copies)
                                visible: (cell.badge?.progress ?? -1) >= 0
                                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: -2 }
                                width: 34; height: 4; radius: 2
                                color: Theme.off
                                Rectangle { width: parent.width * Math.min(1, cell.badge?.progress ?? 0); height: parent.height; radius: 2; color: Theme.accent }
                            }
                            Rectangle {              // playing audio; click to mute that app
                                visible: cell.sounds.length > 0
                                anchors { left: parent.left; top: parent.top; leftMargin: -5; topMargin: -3 }
                                width: 19; height: 19; radius: 9.5
                                color: Theme.panel
                                border.color: Theme.line
                                z: 2
                                Glyph { anchors.centerIn: parent; icon: cell.silenced ? "󰝟" : "󰕾"; font.pixelSize: 11 }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: { const m = !cell.silenced; for (const n of cell.sounds) n.audio.muted = m; }
                                }
                                Accessible.role: Accessible.Button
                                Accessible.name: (cell.silenced ? "Unmute " : "Mute ") + cell.name
                            }
                        }
                        Row {                        // a dot per window (up to 3): accent = focused, orange = wants attention, faint = all minimized
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: parent.height - 8
                            spacing: 3
                            opacity: cell.wins.length && cell.wins.every(x => x.min) ? 0.45 : 1
                            Repeater {
                                model: Math.min(cell.wins.length, 3)
                                Rectangle {
                                    required property int index
                                    width: cell.active && index === 0 ? 14 : 5
                                    height: 5
                                    radius: 2.5
                                    color: cell.urgent ? "#e8a25a" : cell.active ? Theme.accent : Theme.muted
                                    Behavior on width { SpringAnimation { spring: 4.5; damping: 0.3; epsilon: 0.25 } }
                                }
                            }
                        }
                        SequentialAnimation {        // little hop when an app is launched
                            id: hop
                            NumberAnimation { target: cell; property: "lift"; to: 12; duration: 160; easing.type: Easing.OutQuad }
                            SpringAnimation { target: cell; property: "lift"; to: 0; spring: 4; damping: 0.25 }
                        }
                        SequentialAnimation {        // keeps bouncing while the app wants attention
                            running: cell.urgent
                            loops: Animation.Infinite
                            NumberAnimation { target: cell; property: "lift"; to: 10; duration: 220; easing.type: Easing.OutQuad }
                            NumberAnimation { target: cell; property: "lift"; to: 0; duration: 380; easing.type: Easing.OutBounce }
                            PauseAnimation { duration: 900 }
                            onStopped: cell.lift = 0
                        }
                        MouseArea {
                            id: ma
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                            cursorShape: root.dragId ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                            preventStealing: true
                            property real pressX: 0
                            property bool dragged: false
                            onContainsMouseChanged: root.hover(cell.modelData, containsMouse)
                            onPressed: m => { pressX = m.x; dragged = false; }
                            // drag a favourite sideways to move it; saved on release
                            onPositionChanged: m => {
                                if (!(pressedButtons & Qt.LeftButton) || !root.pinned.includes(cell.modelData)) return;
                                if (!dragged && Math.abs(m.x - pressX) < 8) return;
                                dragged = true;
                                menu.visible = false;
                                root.dragId = cell.modelData;
                                root.dragDx = m.x - pressX;
                            }
                            onReleased: if (dragged) root.drop(cell.x + cell.width / 2 + root.dragDx, cell.width + row.spacing)
                            onCanceled: root.dragId = ""
                            onWheel: w => { if (cell.wins.length) cycle(w.angleDelta.y < 0 ? 1 : -1); }
                            function cycle(step) {
                                const n = cell.wins.length, i = cell.wins.findIndex(x => x.active);
                                Win.activate(cell.wins[((i < 0 ? (step > 0 ? -1 : 0) : i) + step + n) % n].id);
                            }
                            onClicked: m => {
                                if (dragged) return;
                                root.hoverId = "";
                                if (m.button === Qt.RightButton) {
                                    menu.openFor(cell, false);
                                    return;
                                }
                                menu.visible = false;
                                if (cell.wins.length === 0 || m.button === Qt.MiddleButton) {
                                    cell.entry?.execute();
                                    hop.restart();
                                } else if (cell.wins.length === 1 && cell.active) {
                                    Win.minimize(cell.wins[0].id);     // click the focused app again to tuck it away
                                } else {      // focus it; clicking again cycles through its windows
                                    cycle(1);
                                }
                            }
                        }
                        // files: hovering a drag over a running app raises it (drop onto the window); dropping on the icon opens them with the app
                        DropArea {
                            anchors.fill: parent
                            onEntered: { root.dropCell = cell.modelData; if (cell.wins.length) raiseSoon.restart(); }
                            onExited: { raiseSoon.stop(); if (root.dropCell === cell.modelData) root.dropCell = ""; }
                            onDropped: d => {
                                raiseSoon.stop();
                                root.dropCell = "";
                                if (!d.hasUrls || !cell.entry) return;
                                Quickshell.execDetached(["gtk-launch", cell.entry.id].concat(Array.from(d.urls, u => String(u))));
                                d.accept(Qt.CopyAction);
                                hop.restart();
                            }
                            Timer {
                                id: raiseSoon
                                interval: 600
                                onTriggered: Win.activate((cell.wins.find(x => x.active) ?? cell.wins[0]).id)
                            }
                        }
                        z: root.dragId === modelData ? 1 : 0
                        Component.onDestruction: if (ma.dragged) root.dragId = ""   // removed mid-drag: drop the drag, not the icon
                        transform: Translate { x: root.dragId === cell.modelData ? root.dragDx : 0 }
                        Accessible.role: Accessible.Button
                        Accessible.name: name

                        // hover list: the app's name, its windows (click to raise, × to close) and its media controls
                        PopupWindow {
                            anchor.window: dockWin
                            anchor.rect.x: cell.x + row.x + cell.width / 2
                            anchor.rect.y: -8
                            anchor.gravity: Edges.Top
                            visible: root.hoverId === cell.modelData && dockWin.visible && !menu.visible && !root.dragId
                            implicitWidth: cell.wins.length || cell.player ? 280 : tipName.implicitWidth + 28
                            implicitHeight: tipCol.implicitHeight + 16
                            color: "transparent"
                            Rectangle {
                                anchors.fill: parent
                                radius: 12
                                color: Theme.panel
                                border.color: Theme.line
                                HoverHandler { onHoveredChanged: root.hover(cell.modelData, hovered) }
                                Column {
                                    id: tipCol
                                    x: 8; y: 8
                                    width: parent.width - 16
                                    spacing: 2
                                    Label {
                                        id: tipName
                                        x: 6
                                        height: 22
                                        text: cell.name
                                        font.pixelSize: 12
                                        font.weight: cell.wins.length ? Font.DemiBold : Font.Medium
                                        color: cell.wins.length ? Theme.muted : Theme.text
                                    }
                                    Repeater {
                                        model: ScriptModel { values: cell.wins.map(x => x.id) }
                                        Rectangle {
                                            id: wrow
                                            required property string modelData
                                            readonly property var w: cell.wins.find(x => x.id === modelData) ?? null
                                            width: tipCol.width
                                            height: 32
                                            radius: 8
                                            color: rowHover.hovered ? Theme.tile : "transparent"
                                            HoverHandler { id: rowHover }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: { root.hoverId = ""; Win.activate(wrow.modelData); }
                                            }
                                            Label {
                                                x: 8
                                                width: parent.width - 44
                                                height: parent.height
                                                text: (wrow.w?.title || cell.name) + (wrow.w?.min ? "  (minimized)" : "")
                                                font.weight: wrow.w?.active ? Font.DemiBold : Font.Normal
                                                color: wrow.w?.min ? Theme.muted : Theme.text
                                            }
                                            Chip {
                                                anchors { right: parent.right; rightMargin: 3; verticalCenter: parent.verticalCenter }
                                                icon: "󰅖"
                                                onClicked: Win.close(wrow.modelData)
                                                Accessible.role: Accessible.Button
                                                Accessible.name: "Close " + (wrow.w?.title ?? "")
                                            }
                                        }
                                    }
                                    Rectangle {      // the app's player
                                        visible: cell.player !== null
                                        width: tipCol.width
                                        height: 40
                                        radius: 8
                                        color: Theme.tile
                                        Label {
                                            x: 10
                                            width: parent.width - 104
                                            height: parent.height
                                            text: cell.player ? ([cell.player.trackTitle, cell.player.trackArtist].filter(x => x).join(" · ") || cell.player.identity) : ""
                                            font.pixelSize: 12
                                        }
                                        Row {
                                            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                                            Chip { icon: "󰒮"; opacity: cell.player?.canGoPrevious ? 1 : 0.35; onClicked: cell.player?.previous() }
                                            Chip { icon: cell.player?.isPlaying ? "󰏤" : "󰐊"; onClicked: cell.player?.togglePlaying() }
                                            Chip { icon: "󰒭"; opacity: cell.player?.canGoNext ? 1 : 0.35; onClicked: cell.player?.next() }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // right-click menu, like Plasma's: window list, the app's own actions (jump list), new window, favourite,
        // move to desktop, more window actions, close. Built from the clicked cell when it opens.
        PopupWindow {
            id: menu
            property var items: []
            property real at: 0
            property var cell: null
            property bool more: false
            function openFor(c, keepMore) {
                const e = c.entry, w = c.wins, id = c.modelData, ids = w.map(x => x.id), list = [];
                const all = f => w.length > 0 && w.every(f);
                if (w.length > 1) for (const x of w) list.push({ text: (x.active ? "● " : "") + (x.title || id), run: () => Win.activate(x.id), sep: x === w[w.length - 1] });
                if (e) {
                    for (const a of e.actions) list.push({ text: a.name, run: () => a.execute(), sep: a === e.actions[e.actions.length - 1] });
                    list.push({ text: w.length ? "New Window" : "Open", run: () => e.execute() });
                }
                list.push(root.pinned.includes(id)
                    ? { text: "Remove from Favourites", run: () => Settings.pinned = root.pinned.filter(p => p !== id) }
                    : { text: "Add to Favourites", run: () => Settings.pinned = root.pinned.concat([id]) });
                if (w.length) {
                    list.push({ desks: ids, on: n => all(x => x.all || x.desk.indexOf(n) >= 0) });
                    list.push({ text: (keepMore && more ? "▾ " : "▸ ") + "More Actions", toggle: true });
                    // KWin's actions toggle, so act on every window only when they all agree (else bring the odd ones in line)
                    const act = (n, f) => () => { const on = all(f); for (const x of w) if (f(x) === on) Win.run(n, x.id); };
                    list.push({ extra: true, text: all(x => x.min) ? "Restore" : "Minimize", run: act(2, x => x.min) });
                    list.push({ extra: true, text: "Maximize", check: all(x => x.max), run: act(3, x => x.max) });
                    list.push({ extra: true, text: "Fullscreen", check: all(x => x.full), run: act(4, x => x.full) });
                    list.push({ extra: true, text: "Keep Above Others", check: all(x => x.above), run: act(6, x => x.above) });
                    list.push({ extra: true, text: "Keep Below Others", check: all(x => x.below), run: act(7, x => x.below) });
                    list.push({ extra: true, text: "Shade", check: all(x => x.shade), run: act(5, x => x.shade), sep: true });
                    list.push({ text: w.length > 1 ? `Close ${w.length} Windows` : "Close", run: () => w.forEach(x => Win.close(x.id)) });
                }
                more = keepMore && more;
                cell = c;
                // an open popup doesn't follow a new anchor or size, so close it and reopen
                visible = false;
                at = c.x + row.x + c.width / 2;
                items = list;
                Qt.callLater(() => visible = true);
            }
            anchor.window: dockWin
            anchor.rect.x: at
            anchor.rect.y: -8
            anchor.gravity: Edges.Top
            grabFocus: true          // a click elsewhere closes it
            visible: false
            implicitWidth: 250
            implicitHeight: col.implicitHeight + 12
            color: "transparent"
            Rectangle {
                anchors.fill: parent
                radius: 12
                color: Theme.panel
                border.color: Theme.line
                focus: true
                Keys.onEscapePressed: menu.visible = false
                Column {
                    id: col
                    x: 6; y: 6
                    width: parent.width - 12
                    Repeater {
                        model: menu.items
                        Rectangle {
                            id: mi
                            required property var modelData
                            visible: !modelData.extra || menu.more
                            width: col.width
                            height: modelData.desks ? 36 : 30
                            radius: 8
                            color: ia.containsMouse && !modelData.desks ? Theme.tile : "transparent"
                            Rectangle { visible: !!mi.modelData.sep; anchors.bottom: parent.bottom; x: 8; width: parent.width - 16; height: 1; color: Theme.line }
                            Label {
                                x: mi.modelData.extra ? 22 : 10
                                width: parent.width - x - 30
                                height: parent.height
                                text: mi.modelData.desks ? "Move to Desktop" : mi.modelData.text
                            }
                            Glyph { visible: !!mi.modelData.check; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } icon: "󰄬"; color: Theme.accent }
                            MouseArea {
                                id: ia
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: !mi.modelData.desks
                                onClicked: {
                                    if (mi.modelData.toggle) { menu.more = !menu.more; menu.openFor(menu.cell, true); return; }
                                    menu.visible = false;
                                    mi.modelData.run();
                                }
                            }
                            Row {            // desktop chips: filled = the app's windows are already there
                                visible: !!mi.modelData.desks
                                anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                                spacing: 2
                                Repeater {
                                    model: mi.modelData.desks ? Sys.wsCount : 0
                                    Rectangle {
                                        required property int index
                                        readonly property bool here: mi.modelData.on(index + 1)
                                        width: 24; height: 24; radius: 12
                                        color: here ? Theme.accent : dm.containsMouse ? Theme.off : Theme.tile
                                        Label { anchors.centerIn: parent; text: String(parent.index + 1); font.pixelSize: 11; color: parent.here ? "white" : Theme.text }
                                        MouseArea {
                                            id: dm
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: { menu.visible = false; Win.toDesktop(mi.modelData.desks, parent.index + 1); }
                                        }
                                        Accessible.role: Accessible.Button
                                        Accessible.name: "Move to desktop " + (index + 1)
                                    }
                                }
                            }
                            Accessible.role: Accessible.MenuItem
                            Accessible.name: mi.modelData.desks ? "Move to Desktop" : mi.modelData.text
                        }
                    }
                }
            }
        }
    }
}

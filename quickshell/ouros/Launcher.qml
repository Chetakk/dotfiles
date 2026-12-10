import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

// Command Bar (Super+Space or the centre pill): find and open apps; type a sum to calculate (Enter copies it).
// Enter with no match hands the text to KRunner for files, settings and web search.
Scope {
    id: root
    property bool open: false
    property string query: ""
    property int sel: 0

    property var target: Quickshell.screens[0]
    function toggle() { if (!open) target = Win.activeScreen(); open = !open; }   // open where you're working
    onOpenChanged: { query = ""; sel = 0; if (open) { win.visible = true; input.text = ""; input.forceActiveFocus(); } else closer.restart(); }
    Timer { id: closer; interval: 160; onTriggered: if (!root.open) win.visible = false }

    readonly property string calc: {
        const q = query.replace(/\s/g, "").replace(/x/g, "*").replace(/\^/g, "**");
        if (!/^[0-9+\-*/().%]+$/.test(q) || !/[+\-*/%]/.test(q)) return "";   // digits and operators only: safe to evaluate
        try { const v = Function('"use strict"; return (' + q + ")")(); return isFinite(v) ? String(+v.toFixed(10)) : ""; }
        catch (e) { return ""; }
    }

    function score(e, q) {
        const n = e.name.toLowerCase();
        if (n.startsWith(q)) return 0;
        if (n.split(/[\s\-]/).some(w => w.startsWith(q))) return 1;
        if (n.indexOf(q) >= 0) return 2;
        if ((e.genericName || "").toLowerCase().indexOf(q) >= 0) return 3;
        if (e.keywords.some(k => k.toLowerCase().startsWith(q))) return 4;
        if ((e.comment || "").toLowerCase().indexOf(q) >= 0) return 5;
        return -1;
    }
    readonly property var results: {
        const q = query.trim().toLowerCase();
        const apps = DesktopEntries.applications.values.filter(e => !e.noDisplay);
        if (!q) return apps.slice().sort((a, b) => a.name.localeCompare(b.name));
        return apps.map(e => ({ e: e, s: score(e, q) })).filter(x => x.s >= 0)
                   .sort((a, b) => a.s - b.s || a.e.name.localeCompare(b.e.name)).map(x => x.e).slice(0, 40);
    }

    function activate(i) {
        if (calc !== "" && i === -1) { Quickshell.clipboardText = calc; open = false; return; }
        const e = results[i];
        if (e) Sys.run(e);
        else if (query.trim()) Quickshell.execDetached(["qdbus6", "org.kde.krunner", "/App", "org.kde.krunner.App.query", query.trim()]);
        open = false;
    }

    PanelWindow {
        id: win
        screen: root.target
        visible: false
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "ouros-launcher"
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        color: "transparent"

        MouseArea { anchors.fill: parent; onClicked: root.open = false }   // click outside closes

        Rectangle {
            id: box
            width: 620
            height: Math.min(520, Math.max(150, head.height + list.contentHeight + calcRow.height + 36))
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.18
            radius: 22
            color: Theme.sheet
            border.color: Theme.line
            border.width: 1
            scale: root.open ? 1 : 0.92
            opacity: root.open ? 1 : 0
            Behavior on scale { SpringAnimation { spring: 4.5; damping: 0.32; epsilon: 0.002 } }
            Behavior on opacity { NumberAnimation { duration: 130 } }
            MouseArea { anchors.fill: parent }   // swallow clicks inside

            ColumnLayout {
                anchors { fill: parent; margins: 14 }
                spacing: 8
                RowLayout {
                    id: head
                    Layout.fillWidth: true
                    spacing: 10
                    Glyph { icon: "󰍉"; font.pixelSize: 20; color: Theme.accent }
                    TextInput {
                        id: input
                        Layout.fillWidth: true
                        font.family: Theme.font
                        font.pixelSize: 20
                        color: Theme.text
                        selectionColor: Theme.accent
                        clip: true
                        onTextChanged: { root.query = text; root.sel = 0; }
                        Keys.onEscapePressed: root.open = false
                        Keys.onDownPressed: root.sel = Math.min(root.sel + 1, root.results.length - 1)
                        Keys.onUpPressed: root.sel = Math.max(root.sel - 1, root.calc !== "" ? -1 : 0)
                        Keys.onTabPressed: root.sel = Math.min(root.sel + 1, root.results.length - 1)
                        Keys.onReturnPressed: root.activate(root.calc !== "" && root.sel === 0 && root.results.length === 0 ? -1 : root.sel)
                        Keys.onEnterPressed: root.activate(root.calc !== "" && root.sel === 0 && root.results.length === 0 ? -1 : root.sel)
                        Text {
                            visible: !input.text
                            text: "Search apps, or type a sum"
                            color: Theme.muted
                            font: input.font
                        }
                        Accessible.role: Accessible.EditableText
                        Accessible.name: "Command Bar search"
                    }
                }

                Rectangle {   // calculator answer
                    id: calcRow
                    visible: root.calc !== ""
                    Layout.fillWidth: true
                    implicitHeight: visible ? 48 : 0
                    radius: 12
                    color: root.sel === -1 || root.results.length === 0 ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.22) : Theme.tile
                    RowLayout {
                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                        Glyph { icon: "󰃬"; font.pixelSize: 20 }
                        Label { text: "= " + root.calc; font.pixelSize: 18; font.weight: Font.DemiBold; Layout.fillWidth: true }
                        Label { text: "Enter copies"; color: Theme.muted; font.pixelSize: 11 }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.activate(-1) }
                }

                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: root.results
                    currentIndex: root.sel
                    highlightMoveDuration: 120
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Rectangle {
                        id: d
                        required property var modelData
                        required property int index
                        width: ListView.view.width
                        height: 48
                        radius: 12
                        color: index === root.sel ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.22) : dm.containsMouse ? Theme.tile : "transparent"
                        RowLayout {
                            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                            spacing: 12
                            IconImage { implicitSize: 30; source: Quickshell.iconPath(d.modelData.icon, "application-x-executable") }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Label { text: d.modelData.name; Layout.fillWidth: true }
                                Label {
                                    text: d.modelData.genericName || d.modelData.comment
                                    visible: text !== ""
                                    color: Theme.muted; font.pixelSize: 11; font.weight: Font.Normal; Layout.fillWidth: true
                                }
                            }
                        }
                        MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.activate(d.index) }
                    }
                    Label {
                        anchors.centerIn: parent
                        visible: root.results.length === 0 && root.calc === "" && root.query.trim() !== ""
                        text: "No apps found · Enter searches files and the web"
                        color: Theme.muted
                    }
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import org.kde.plasma.private.clipboard 0.1 as Klipper

// Clipboard history (Super+V), kept by Plasma's Klipper engine running inside the bar: it speaks KWin's
// clipboard protocol, saves history across restarts and skips secrets that password managers mark.
Scope {
    id: root
    property bool open: false
    property string query: ""
    property int sel: 0
    property var items: []            // {uuid, display, type}, newest first

    property var target: Quickshell.screens[0]
    function toggle() { if (!open) target = Win.activeScreen(); open = !open; }   // open where you're working
    onOpenChanged: {
        query = ""; sel = 0;
        if (open) { refresh(); win.visible = true; input.text = ""; input.forceActiveFocus(); }
        else closer.restart();
    }
    Timer { id: closer; interval: 160; onTriggered: if (!root.open) win.visible = false }

    readonly property var shown: {
        const q = query.toLowerCase();
        return q ? items.filter(x => x.display.toLowerCase().indexOf(q) >= 0) : items;
    }
    function preview(x) { return x.display; }
    function pick(i) { const x = shown[i]; if (x) history.moveToTop(x.uuid); open = false; }   // top entry = the clipboard
    function remove(i) { const x = shown[i]; if (x) { history.remove(x.uuid); refresh(); } }
    function wipe() { history.clearHistory(); items = []; }
    function refresh() {
        const out = [];
        for (let i = 0; i < mirror.count; i++) { const o = mirror.objectAt(i); if (o) out.push({ uuid: o.uuid, display: String(o.display), type: o.type }); }
        items = out;
    }

    Klipper.HistoryModel { id: history }
    Instantiator {               // mirrors the model's rows so they can be filtered in JS
        id: mirror
        model: history
        delegate: QtObject {
            required property string uuid
            required property var display
            required property int type
        }
        onObjectAdded: if (root.open) root.refresh()
        onObjectRemoved: if (root.open) root.refresh()
    }

    PanelWindow {
        id: win
        screen: root.target
        visible: false
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "ouros-clipboard"
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        color: "transparent"

        MouseArea { anchors.fill: parent; onClicked: root.open = false }

        Rectangle {
            width: 560
            height: Math.min(520, Math.max(150, head.height + list.contentHeight + 36))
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
            MouseArea { anchors.fill: parent }

            ColumnLayout {
                anchors { fill: parent; margins: 14 }
                spacing: 8
                RowLayout {
                    id: head
                    Layout.fillWidth: true
                    spacing: 10
                    Glyph { icon: "󰅌"; font.pixelSize: 20; color: Theme.accent }
                    TextInput {
                        id: input
                        Layout.fillWidth: true
                        font.family: Theme.font
                        font.pixelSize: 18
                        color: Theme.text
                        selectionColor: Theme.accent
                        clip: true
                        onTextChanged: { root.query = text; root.sel = 0; }
                        Keys.onEscapePressed: root.open = false
                        Keys.onDownPressed: root.sel = Math.min(root.sel + 1, root.shown.length - 1)
                        Keys.onUpPressed: root.sel = Math.max(root.sel - 1, 0)
                        Keys.onReturnPressed: root.pick(root.sel)
                        Keys.onEnterPressed: root.pick(root.sel)
                        Keys.onDeletePressed: e => { if (e.modifiers & Qt.ShiftModifier) root.remove(root.sel); else e.accepted = false; }
                        Text { visible: !input.text; text: "Clipboard history"; color: Theme.muted; font: input.font }
                        Accessible.role: Accessible.EditableText
                        Accessible.name: "Search clipboard history"
                    }
                    Label {
                        visible: root.items.length > 0
                        text: "Clear all"; color: Theme.accent
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: root.wipe() }
                        Accessible.role: Accessible.Button
                        Accessible.name: "Clear clipboard history"
                    }
                }
                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: root.shown
                    currentIndex: root.sel
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Rectangle {
                        id: d
                        required property var modelData
                        required property int index
                        width: ListView.view.width
                        height: 40
                        radius: 10
                        color: index === root.sel ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.22) : dm.containsMouse ? Theme.tile : "transparent"
                        MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.pick(d.index) }
                        RowLayout {
                            anchors { fill: parent; leftMargin: 12; rightMargin: 10 }
                            spacing: 8
                            Glyph { icon: d.modelData.type === 4 ? "󰋩" : d.modelData.type === 8 ? "󰌷" : "󰦨"; color: Theme.muted }   // 4 image, 8 url
                            Label { text: root.preview(d.modelData).replace(/\s+/g, " "); Layout.fillWidth: true; font.weight: Font.Normal }
                            Glyph {
                                visible: dm.containsMouse || d.index === root.sel
                                icon: "󰅖"; color: Theme.muted; font.pixelSize: 14
                                MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: root.remove(d.index) }
                                Accessible.role: Accessible.Button
                                Accessible.name: "Remove from history"
                            }
                        }
                    }
                    Label {
                        anchors.centerIn: parent
                        visible: root.shown.length === 0
                        text: root.items.length ? "Nothing matches" : "Nothing copied yet"
                        color: Theme.muted
                    }
                }
            }
        }
    }
}

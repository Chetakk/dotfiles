pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// User choices, saved to settings.json next to this file and read live by the bar, dock and theme.
// Changes that live outside Quickshell (KDE accent, window frost, window buttons, tiling) go through scripts/settings.sh.
Singleton {
    id: root
    property alias accent: a.accent
    property alias glass: a.glass          // 0 = clear, 100 = frosted
    property alias theme: a.theme          // auto | light | dark
    property alias dock: a.dock            // always | dodge | hidden
    property alias buttons: a.buttons      // right | left | hidden
    property alias tiling: a.tiling
    property alias focusRing: a.focusRing
    property alias starfield: a.starfield  // Ghostty stars behind the text
    property alias iconTheme: a.iconTheme
    property alias wallpaper: a.wallpaper  // a day/night pair name ("nava") or an image file in ~/Pictures/Wallpapers
    property alias pinned: a.pinned        // dock favourites (desktop ids); null = the dock's default set
    property bool loaded: false

    FileView {
        path: Quickshell.shellDir + "/settings.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoaded: root.loaded = true
        onLoadFailed: e => { if (e === FileViewError.FileNotFound) writeAdapter(); root.loaded = true; }
        JsonAdapter {
            id: a
            property string accent: "#4fb3a9"
            property int glass: 20
            property string theme: "auto"
            property string dock: "always"
            property string buttons: "hidden"
            property bool tiling: true
            property bool focusRing: true
            property bool starfield: true
            property string iconTheme: ""
            property string wallpaper: "nava"
            property var pinned: null
        }
    }

    function apply(what, value) { Quickshell.execDetached([Quickshell.shellDir + "/scripts/settings.sh", what, String(value)]); }
    onAccentChanged: if (loaded) apply("accent", accent)
    onGlassChanged: if (loaded) apply("glass", glass)
    onButtonsChanged: if (loaded) apply("buttons", buttons)
    onTilingChanged: if (loaded) apply("tiling", tiling)
    onStarfieldChanged: if (loaded) apply("starfield", starfield)
    onIconThemeChanged: if (loaded && iconTheme) apply("icons", iconTheme)
    onLoadedChanged: if (loaded) { apply("accent", accent); apply("glass", glass); apply("buttons", buttons); apply("tiling", tiling); apply("starfield", starfield); }
}

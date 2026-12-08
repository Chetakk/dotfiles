// plasmashell maps a fresh OSD window each time it shows one: make it fully transparent.
function hide(w) {
    if (w.onScreenDisplay && w.resourceName == "plasmashell") w.opacity = 0;   // class is org.kde.plasmashell
}
workspace.windowAdded.connect(hide);
workspace.windowList().forEach(hide);

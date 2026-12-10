// KWin script: sends the window list to org.ouros.Windows (scripts/windows.py) on every change.
function info(w) {
    const g = w.frameGeometry;
    return {
        id: w.internalId.toString(),
        app: w.desktopFileName || "",
        cls: w.resourceClass || "",
        title: w.caption,
        min: w.minimized,
        urgent: w.demandsAttention,
        pid: w.pid,
        full: w.fullScreen,
        max: w.maximizeMode === 3,
        above: w.keepAbove,
        below: w.keepBelow,
        shade: w.shade,
        active: workspace.activeWindow === w,
        all: w.onAllDesktops,
        desk: w.desktops.map(d => d.x11DesktopNumber),
        g: [g.x, g.y, g.width, g.height],
        out: w.output ? w.output.name : ""
    };
}
function send() {
    const wins = workspace.windowList().filter(w => w.normalWindow && !w.skipTaskbar).map(info);
    callDBus("org.ouros.Windows", "/", "org.ouros.Windows", "Update",
             JSON.stringify({ cur: workspace.currentDesktop.x11DesktopNumber, wins: wins }));
}
function watch(w) {
    ["captionChanged", "minimizedChanged", "frameGeometryChanged", "desktopsChanged",
     "outputChanged", "fullScreenChanged", "demandsAttentionChanged",
     "maximizedChanged", "keepAboveChanged", "keepBelowChanged", "shadeChanged"].forEach(s => { if (w[s]) w[s].connect(send); });
}
workspace.windowList().forEach(watch);
workspace.windowAdded.connect(w => { watch(w); send(); });
workspace.windowRemoved.connect(send);
workspace.windowActivated.connect(send);
workspace.currentDesktopChanged.connect(send);
send();

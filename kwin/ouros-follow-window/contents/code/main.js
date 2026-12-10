// KWin's own "Window to Desktop N" leaves you behind; these move the window and switch with it.
// Keys are set by quickshell/ouros/scripts/shortcuts.py.
for (var n = 1; n <= 5; n++) (function (n) {
    registerShortcut("Ouros Window to Desktop " + n, "Our OS: Window to Desktop " + n + " and Follow", "", function () {
        var w = workspace.activeWindow, d = workspace.desktops[n - 1];
        if (!w || !d) return;
        w.desktops = [d];
        workspace.currentDesktop = d;
    });
})(n);

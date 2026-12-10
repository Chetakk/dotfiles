#!/usr/bin/env python3
"""Make maximize keep the tiling look: a tiled window that is maximized (Super+Up, double-click the
title bar) fills the tiling area with the normal gaps instead of the whole screen, and stays in the
layout; maximizing it again puts it back in its tile. Fullscreen is left alone.
Patches the installed Krohnkite script in place. Safe to run repeatedly: it prints "patched",
"already patched", or "original text not found" (Krohnkite changed; re-derive the edits) and exits 1."""
import pathlib, sys

JS = pathlib.Path.home() / ".local/share/kwin/scripts/krohnkite/contents/code/script.js"
MARK = "/*ouros-max*/"

EDITS = [
    # 1. a maximize request on a tiled window toggles our flag and is undone natively
    ("""            window.window.maximized =
                mode > 0 ? true : false;
            this.control.onWindowMaximizeChanged(this, window);""",
     """            """ + MARK + """if (mode > 0 && !client.fullScreen && (window.tiled || window.ourosMax)) {
                window.ourosMax = !window.ourosMax;
                window.ourosUndo = true;  // undone in maximizedChanged: Krohnkite's timers fail here
                return;
            }
            window.window.maximized =
                mode > 0 ? true : false;
            this.control.onWindowMaximizeChanged(this, window);"""),
    # 1b. once KWin has maximized it natively, undo that and re-tile with our flag
    ("""        this.connect(client.minimizedChanged, () => {""",
     """        """ + MARK + """this.connect(client.maximizedChanged, () => {
            if (!window.ourosUndo || client.maximizeMode === 0)
                return;
            window.ourosUndo = false;
            client.setMaximize(false, false);
            if (window.ourosMax) this.workspace.activeWindow = client;
            this.control.onWindowMaximizeChanged(this, window);
        });
        this.connect(client.minimizedChanged, () => {"""),
    # 2. flagged windows get the whole gapped tiling area; the others keep their tiles behind it
    ("""        if (tileables.length > 0)
            layout.apply(new EngineContext(ctx, this), tileables, tilingArea, gaps.between);""",
     """        if (tileables.length > 0)
            layout.apply(new EngineContext(ctx, this), tileables, tilingArea, gaps.between);
        """ + MARK + """tileables.forEach((t) => {
            if (t.ourosMax && t.tiled) t.geometry = workingArea.gap(gaps.left, gaps.right, gaps.top, gaps.bottom);
            else t.ourosMax = false;
        });"""),
]


def patch(src):
    if MARK in src:
        return src, "already patched"
    for old, new in EDITS:
        if src.count(old) != 1:
            return None, "original text not found"
        src = src.replace(old, new)
    return src, "patched"


if __name__ == "__main__":
    src, status = patch(JS.read_text())
    print(status)
    if src is None:
        sys.exit(1)
    if status == "patched":
        assert patch(src)[1] == "already patched"  # self-check: second run is a no-op
        JS.write_text(src)
        # no live reload: KWin caches script code by path, so toggling the plugin reruns the OLD copy
        # with a dead parent (timers fail). The patch takes effect at the next login.
        print("log out and back in to apply")

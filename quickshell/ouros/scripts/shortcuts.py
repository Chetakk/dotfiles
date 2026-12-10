#!/usr/bin/env python3
"""Set the ouros shortcuts live in KWin's shortcut service (kglobalaccel), which also saves them.
Editing kglobalshortcutsrc directly doesn't stick on Wayland: KWin hosts kglobalaccel and overwrites
the file from memory. Safe to run repeatedly."""
import warnings
warnings.simplefilter("ignore")
import os, subprocess
from gi.repository import Gio, GLib

META, SHIFT, CTRL = 0x10000000, 0x02000000, 0x04000000
KEY_META, SPACE, COMMA = 0x01000022, 0x20, 0x2C
SHIFTED = "!@#$%"   # what Shift+1..5 produce on a US layout; KWin may see either form

bus = Gio.bus_get_sync(Gio.BusType.SESSION)


def call(method, args, rtype=None):
    return bus.call_sync("org.kde.kglobalaccel", "/kglobalaccel", "org.kde.KGlobalAccel", method,
                         args, rtype, Gio.DBusCallFlags.NONE, 3000)


def current(comp, action):
    return call("shortcut", GLib.Variant("(as)", ([comp, action, "", ""],)), GLib.VariantType("(ai)")).unpack()[0]


def bind(comp, action, keys, friendly="", comp_friendly=""):
    aid = [comp, action, comp_friendly or comp, friendly or action]
    call("doRegister", GLib.Variant("(as)", (aid,)))
    call("setForeignShortcutKeys", GLib.Variant("(asa(ai))", (aid, [([k, 0, 0, 0],) for k in keys])))
    if comp.endswith(".desktop") and keys:
        # app launchers added after login stay inactive (keys ignored) until marked present:
        # SetPresent (2) | NoAutoloading (4)
        call("setShortcutKeys", GLib.Variant("(asa(ai)u)", (aid, [([k, 0, 0, 0],) for k in keys], 6)),
             GLib.VariantType("(a(ai))"))
    got = current(comp, action)
    ok = all(k in got for k in keys)
    print(f"{'ok ' if ok else 'BAD'} {comp} / {action}: {[hex(k) for k in got]}")
    return ok


results = [
    # free keys we want: Super+A (Plasma "next activity", unused) and Super+, (Krohnkite "focus previous")
    bind("plasmashell", "next activity", [], "Walk through activities"),
    bind("kwin", "KrohnkiteFocusPrev", [], "Krohnkite: Focus Previous", "KWin"),
    # Super pressed alone opens the Command Bar (KWin 6.6 sends it as Key_Meta); Overview keeps Super+W
    bind("plasmashell", "activate application launcher", [0x09000030], "Activate Application Launcher"),  # Alt+F1 only
    bind("kwin", "Overview", [META | ord("W")], "Toggle Overview", "KWin"),
    # Command Bar and Control Center
    # Super+Space: the glass Command Bar; Alt+Space keeps KRunner for files, settings and web search
    bind("org.kde.krunner.desktop", "_launch", [0x08000000 | SPACE], "Launch", "KRunner"),
    bind("ouros-launcher.desktop", "_launch", [META | SPACE, KEY_META], "Launch", "Command Bar"),
    bind("ouros-cc.desktop", "_launch", [META | ord("A")], "Launch", "Control Center"),
    bind("ouros-notifications.desktop", "_launch", [META | ord("N")], "Launch", "Notifications"),
    # Super+V: our clipboard history (Plasma's Klipper isn't running in this look)
    bind("plasmashell", "show-on-mouse-pos", [], "Show Clipboard Items at Mouse Position"),
    bind("ouros-clipboard.desktop", "_launch", [META | ord("V")], "Launch", "Clipboard"),
    # SSH desktop: Super+, minimize, Super+Shift+1..5 move window (both the digit and shifted-symbol forms)
    bind("kwin", "Window Minimize", [META | COMMA], "Minimize Window", "KWin"),
]
for n in range(1, 6):
    # KWin's own action leaves you behind; the ouros-follow-window script's action switches with the window
    results.append(bind("kwin", f"Window to Desktop {n}", [], f"Window to Desktop {n}", "KWin"))
    results.append(bind("kwin", f"Ouros Window to Desktop {n}",
                        # Wayland strips the Shift that made the symbol, so the press arrives as Meta+!
                        [META | SHIFT | ord(str(n)), META | SHIFT | ord(SHIFTED[n - 1]), META | ord(SHIFTED[n - 1])],
                        f"Our OS: Window to Desktop {n} and Follow", "KWin"))
# Super+T and the default terminal go to Ghostty once it is installed (Konsole until then)
if os.path.exists("/usr/share/applications/com.mitchellh.ghostty.desktop"):
    results.append(bind("org.kde.konsole.desktop", "_launch", [], "Launch", "Konsole"))
    results.append(bind("com.mitchellh.ghostty.desktop", "_launch", [META | ord("T")], "Launch", "Ghostty"))
    for k, v in (("TerminalApplication", "ghostty"), ("TerminalService", "com.mitchellh.ghostty.desktop")):
        subprocess.run(["kwriteconfig6", "--file", "kdeglobals", "--group", "General", "--key", k, v])
raise SystemExit(0 if all(results) else 1)

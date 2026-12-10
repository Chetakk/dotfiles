#!/usr/bin/env python3
"""Window list bridge for the dock: loads scripts/windows.js into KWin, receives its updates on
org.ouros.Windows and prints each one as a JSON line (at most every 120 ms) for Quickshell to read.
Unloads the KWin script again on exit."""
import os
import signal
import sys

import warnings
warnings.simplefilter("ignore", DeprecationWarning)
from gi.repository import Gio, GLib

NAME = "org.ouros.Windows"
SCRIPT = "ouros-windows"
JS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "windows.js")
XML = """<node><interface name="org.ouros.Windows">
<method name="Update"><arg type="s" direction="in"/></method></interface></node>"""

bus = Gio.bus_get_sync(Gio.BusType.SESSION)
loop = GLib.MainLoop()
latest = None
pending = False


def kwin(path, iface, method, args=None, rtype=None):
    return bus.call_sync("org.kde.KWin", path, iface, method, args, rtype, Gio.DBusCallFlags.NONE, 5000)


def move(n, ids):
    """windows.py move N ID...: put exactly these windows on desktop N (a one-off KWin script; ids that
    no longer exist are skipped, so nothing else can be moved by mistake)."""
    import json, tempfile
    js = (f"const ids = {json.dumps(ids)}; const d = workspace.desktops.find(d => d.x11DesktopNumber === {int(n)});\n"
          "if (d) workspace.windowList().forEach(w => { if (ids.indexOf(w.internalId.toString()) >= 0) w.desktops = [d]; });\n")
    with tempfile.NamedTemporaryFile("w", suffix=".js", delete=False) as f:
        f.write(js)
    name = "ouros-move-" + str(os.getpid())
    try:
        kwin("/Scripting", "org.kde.kwin.Scripting", "loadScript",
             GLib.Variant("(ss)", (f.name, name)), GLib.VariantType("(i)"))
        kwin("/Scripting", "org.kde.kwin.Scripting", "start")
    finally:
        kwin("/Scripting", "org.kde.kwin.Scripting", "unloadScript", GLib.Variant("(s)", (name,)))
        os.unlink(f.name)


if sys.argv[1:2] == ["move"]:
    move(sys.argv[2], sys.argv[3:])
    sys.exit(0)


def flush():
    global pending
    pending = False
    if latest is not None:
        sys.stdout.write(latest + "\n")
        sys.stdout.flush()
    return False


def on_call(conn, sender, path, iface, method, params, invocation):
    global latest, pending
    latest = params.unpack()[0]
    invocation.return_value(None)
    if not pending:
        pending = True
        GLib.timeout_add(120, flush)


def unload():
    try:
        kwin("/Scripting", "org.kde.kwin.Scripting", "unloadScript", GLib.Variant("(s)", (SCRIPT,)))
    except GLib.Error:
        pass


def on_name(conn, name):
    unload()
    kwin("/Scripting", "org.kde.kwin.Scripting", "loadScript",
         GLib.Variant("(ss)", (JS, SCRIPT)), GLib.VariantType("(i)"))
    # start(), not /Scripting/Script<id>.run: KWin reuses an unloaded script's id while its old D-Bus path
    # lingers, so run() would hit the dead script and the new one would never send anything
    kwin("/Scripting", "org.kde.kwin.Scripting", "start")


def stop(*_):
    unload()
    loop.quit()
    return False


node = Gio.DBusNodeInfo.new_for_xml(XML)
bus.register_object("/", node.interfaces[0], on_call, None, None)
Gio.bus_own_name_on_connection(bus, NAME, Gio.BusNameOwnerFlags.REPLACE | Gio.BusNameOwnerFlags.ALLOW_REPLACEMENT,
                               on_name, lambda *_: stop())
GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGTERM, stop)
GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGINT, stop)
loop.run()

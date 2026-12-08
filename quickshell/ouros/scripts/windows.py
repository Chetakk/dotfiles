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
    sid = kwin("/Scripting", "org.kde.kwin.Scripting", "loadScript",
               GLib.Variant("(ss)", (JS, SCRIPT)), GLib.VariantType("(i)")).unpack()[0]
    kwin(f"/Scripting/Script{sid}", "org.kde.kwin.Script", "run")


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

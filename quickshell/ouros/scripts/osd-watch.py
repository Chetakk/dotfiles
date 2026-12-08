#!/usr/bin/env python3
"""Print "member|arg1|arg2..." for every call Plasma services make to its on-screen display
(volume/brightness/mic keys, power mode, keyboard layout...). The bar shows them; plasmashell's own
OSD window is hidden by the ouros-hide-plasma-osd KWin script."""
import warnings
warnings.simplefilter("ignore")
from gi.repository import Gio, GLib

MATCH = "type='method_call',interface='org.kde.osdService'"
addr = Gio.dbus_address_get_for_bus_sync(Gio.BusType.SESSION)
conn = Gio.DBusConnection.new_for_address_sync(   # a monitor needs a connection of its own
    addr, Gio.DBusConnectionFlags.AUTHENTICATION_CLIENT | Gio.DBusConnectionFlags.MESSAGE_BUS_CONNECTION)


def line(msg):
    body = msg.get_body()
    args = [a for a in (body.unpack() if body else ()) if not isinstance(a, tuple)]   # drop geometry structs
    return "|".join([msg.get_member()] + [str(a).replace("|", "/") for a in args])


def on_msg(_conn, msg, incoming):
    if incoming and msg.get_message_type() == Gio.DBusMessageType.METHOD_CALL and msg.get_interface() == "org.kde.osdService":
        print(line(msg), flush=True)
        return None   # consumed: else GDBus answers the call, and a monitor that sends anything is disconnected
    return msg        # let the BecomeMonitor reply through


conn.add_filter(on_msg)
conn.call_sync("org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus.Monitoring", "BecomeMonitor",
               GLib.Variant("(asu)", ([MATCH], 0)), None, Gio.DBusCallFlags.NONE, -1)
GLib.MainLoop().run()

#!/usr/bin/env python3
"""Dock badges: listens for the LauncherEntry signal apps send (unread counts, download progress,
attention) and prints the state of every app as one JSON line per change:
{"<desktop id>": {"count": 3, "progress": 0.4, "urgent": false}}  (count/progress only while visible)."""
import json
import sys

import warnings
warnings.simplefilter("ignore", DeprecationWarning)
from gi.repository import Gio, GLib

state = {}


def apply(app, props):
    """Merge one Update into state; returns False when the app id is unusable."""
    if not app.startswith("application://"):
        return False
    app = app[len("application://"):].removesuffix(".desktop")
    s = state.setdefault(app, {"count": 0, "count-visible": False, "progress": 0.0, "progress-visible": False, "urgent": False})
    for k in s:
        if k in props:
            try:   # any app can send anything: one {"count": "lots"} used to break view() for good
                s[k] = type(s[k])(props[k])
            except (TypeError, ValueError):
                pass
    return True


def view():
    out = {}
    for app, s in state.items():
        v = {"count": int(s["count"]) if s["count-visible"] else 0,
             "progress": float(s["progress"]) if s["progress-visible"] else -1,
             "urgent": bool(s["urgent"])}
        if v["count"] or v["progress"] >= 0 or v["urgent"]:
            out[app] = v
    return out


def on_update(conn, sender, path, iface, signal, params):
    app, props = params.unpack()
    if apply(app, props):
        sys.stdout.write(json.dumps(view()) + "\n")
        sys.stdout.flush()


if __name__ == "__main__" and sys.argv[1:] == ["--test"]:
    assert apply("application://org.telegram.desktop.desktop", {"count": 3, "count-visible": True})
    assert view() == {"org.telegram.desktop": {"count": 3, "progress": -1, "urgent": False}}
    apply("application://org.telegram.desktop.desktop", {"count-visible": False})   # hidden count drops the badge
    assert view() == {}
    assert not apply("bogus", {"count": 1})
    apply("application://evil.desktop", {"count": "lots", "count-visible": True, "progress": [1]})
    apply("application://org.telegram.desktop.desktop", {"count": 2, "count-visible": True})
    assert view() == {"org.telegram.desktop": {"count": 2, "progress": -1, "urgent": False}}   # bad values dropped, later updates still show
    print("ok")
    sys.exit(0)

bus = Gio.bus_get_sync(Gio.BusType.SESSION)
bus.signal_subscribe(None, "com.canonical.Unity.LauncherEntry", "Update", None, None, Gio.DBusSignalFlags.NONE, on_update)
sys.stdout.write("{}\n")
sys.stdout.flush()
GLib.MainLoop().run()

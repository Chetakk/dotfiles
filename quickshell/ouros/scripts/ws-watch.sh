#!/bin/sh
# Prints "<count> <current>" for KWin virtual desktops now and on every change.
VD="org.kde.KWin /VirtualDesktopManager org.freedesktop.DBus.Properties.Get org.kde.KWin.VirtualDesktopManager"
show() { echo "$(qdbus6 $VD count) $(qdbus6 org.kde.KWin /KWin org.kde.KWin.currentDesktop)"; }
show
dbus-monitor --session "type='signal',path='/VirtualDesktopManager'" 2>/dev/null |
  while read -r l; do case $l in *member=currentChanged*|*member=countChanged*) show ;; esac; done

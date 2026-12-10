#!/bin/sh
# Prints the bar state that has no Quickshell service (Wi-Fi, brightness, Focus, Night light) as key=value lines. Every probe tolerates a missing device.
B=/org/kde/ScreenBrightness/display0
echo "wifi=$(nmcli radio wifi 2>/dev/null)"
echo "ssid=$(nmcli -e no -t -f active,ssid dev wifi list --rescan no 2>/dev/null | sed -n 's/^yes://p' | head -1)"   # --rescan no: else every poll scans (7 s)
echo "wired=$(nmcli -t -f type,state device 2>/dev/null | grep -q '^ethernet:connected' && echo yes || echo no)"
echo "br=$(qdbus6 org.kde.ScreenBrightness $B org.kde.ScreenBrightness.Display.Brightness 2>/dev/null)"
echo "brmax=$(qdbus6 org.kde.ScreenBrightness $B org.kde.ScreenBrightness.Display.MaxBrightness 2>/dev/null)"
echo "dnd=$(kreadconfig6 --file plasmanotifyrc --group DoNotDisturb --key Until)"
echo "night=$(kreadconfig6 --file kwinrc --group NightColor --key Active)"

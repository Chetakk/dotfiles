#!/bin/sh
# Prints the Capsules widget state as key=value lines. Every probe tolerates a missing device.
B=/org/kde/ScreenBrightness/display0
v=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)
echo "vol=$(echo "$v" | awk '{print $2}')"
echo "muted=$(echo "$v" | grep -q MUTED && echo yes || echo no)"
echo "wifi=$(nmcli radio wifi 2>/dev/null)"
echo "ssid=$(nmcli -t -f active,ssid dev wifi 2>/dev/null | sed -n 's/^yes://p' | head -1)"
echo "wired=$(nmcli -t -f type,state device 2>/dev/null | grep -q '^ethernet:connected' && echo yes || echo no)"
echo "bt=$(bluetoothctl show 2>/dev/null | sed -n 's/.*Powered: //p' | head -1)"
echo "bat=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -1)"
echo "batstate=$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -1)"
echo "br=$(qdbus6 org.kde.ScreenBrightness $B org.kde.ScreenBrightness.Display.Brightness 2>/dev/null)"
echo "brmax=$(qdbus6 org.kde.ScreenBrightness $B org.kde.ScreenBrightness.Display.MaxBrightness 2>/dev/null)"
echo "dnd=$(kreadconfig6 --file plasmanotifyrc --group DoNotDisturb --key Until)"
echo "night=$(kreadconfig6 --file kwinrc --group NightColor --key Active)"

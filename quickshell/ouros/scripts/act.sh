#!/bin/sh
# Ouros bar actions (from the Capsules widget): act.sh <action> [value]
B=/org/kde/ScreenBrightness/display0
case "$1" in
  vol)      wpctl set-volume @DEFAULT_AUDIO_SINK@ "$2" ;;          # 0.0-1.0
  mute)     wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle ;;
  wifi)     nmcli radio wifi "$2" ;;                               # on|off
  bt)       bluetoothctl power "$2" >/dev/null ;;                  # on|off
  br)       qdbus6 org.kde.ScreenBrightness $B org.kde.ScreenBrightness.Display.SetBrightness "$2" 0 ;;
  shot)     systemd-run --user --scope --slice=app.slice --collect --quiet -- spectacle -r -b -c >/dev/null 2>&1 & ;;   # own scope: survives a bar restart
  settings) systemd-run --user --scope --slice=app.slice --collect --quiet -- systemsettings >/dev/null 2>&1 & ;;
  lock)     loginctl lock-session ;;
  power)    qdbus6 org.kde.LogoutPrompt /LogoutPrompt promptAll ;;
  dnd)      if [ "$2" = on ]; then kwriteconfig6 --notify --file plasmanotifyrc --group DoNotDisturb --key Until "2100,1,1,0,0,0"
            else kwriteconfig6 --notify --file plasmanotifyrc --group DoNotDisturb --key Until --delete; fi ;;
  night)    # on: force Constant, remembering the schedule mode it replaced; off: put that mode back
            N="--file kwinrc --group NightColor --key Mode"; M=$HOME/.cache/ouros-night-mode
            if [ "$2" = true ]; then
              m=$(kreadconfig6 $N); [ "$m" = Constant ] || printf '%s' "$m" > "$M"   # empty = KDE default
              kwriteconfig6 $N Constant
            elif [ -f "$M" ]; then
              m=$(cat "$M"); if [ -n "$m" ]; then kwriteconfig6 $N "$m"; else kwriteconfig6 $N --delete; fi
              rm -f "$M"
            fi
            kwriteconfig6 --file kwinrc --group NightColor --key Active "$2"          # true|false
            qdbus6 org.kde.KWin /KWin reconfigure ;;
  search)   "$HOME/.local/bin/qs" -c ouros ipc call launcher toggle ;;   # the glass Command Bar
  *)        echo "unknown action: $1" >&2; exit 1 ;;
esac

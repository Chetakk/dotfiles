#!/bin/sh
# bt.sh list               -> lines: connected|paired|icon|mac|name
# bt.sh scan               -> looks for new devices for 8 s
# bt.sh connect|disconnect MAC ; bt.sh pair MAC (pair, trust, connect)
case $1 in
  list)
    bluetoothctl devices 2>/dev/null | while read -r _ mac name; do
      info=$(bluetoothctl info "$mac" 2>/dev/null)
      c=$(echo "$info" | grep -q 'Connected: yes' && echo 1 || echo 0)
      p=$(echo "$info" | grep -q 'Paired: yes' && echo 1 || echo 0)
      icon=$(echo "$info" | sed -n 's/.*Icon: //p' | head -1)
      echo "$c|$p|$icon|$mac|$name"
    done | sort -t'|' -k1,1nr -k2,2nr ;;
  scan)       bluetoothctl --timeout 8 scan on >/dev/null 2>&1 ;;
  connect)    bluetoothctl connect "$2" 2>&1 | tail -1 ;;
  disconnect) bluetoothctl disconnect "$2" 2>&1 | tail -1 ;;
  pair)       { bluetoothctl pair "$2" && bluetoothctl trust "$2" && bluetoothctl connect "$2"; } 2>&1 | tail -1 ;;
  *) echo "usage: bt.sh list|scan|connect|disconnect|pair MAC" >&2; exit 1 ;;
esac

#!/bin/sh
# wifi.sh list               -> lines: inuse|signal|secured|known|ssid   (strongest entry per SSID)
# wifi.sh connect SSID       -> joins; a password, if needed, is read from stdin (never on the command line)
# wifi.sh disconnect | forget SSID
case $1 in
  list)
    known=$(nmcli -e no -g NAME,TYPE con show | sed -n 's/:802-11-wireless$//p')
    nmcli -e no -g IN-USE,SIGNAL,SECURITY,SSID dev wifi list --rescan auto 2>/dev/null |
    awk -F: -v known="$known" 'BEGIN { n = split(known, k, "\n"); for (i = 1; i <= n; i++) K[k[i]] = 1 }
      { ssid = $0; sub(/^[^:]*:[^:]*:[^:]*:/, "", ssid); if (ssid == "") next
        if (!(ssid in best) || $2 > sig[ssid] || $1 == "*") { best[ssid] = 1; sig[ssid] = $2; use[ssid] = ($1 == "*") || use[ssid]; sec[ssid] = ($3 != "" && $3 != "--") } }
      END { for (s in best) printf "%s|%s|%s|%s|%s\n", use[s] ? 1 : 0, sig[s], sec[s] ? 1 : 0, (s in K) ? 1 : 0, s }' |
    sort -t'|' -k1,1nr -k2,2nr ;;
  connect)
    if nmcli -e no -g NAME con show | grep -qxF -- "$2"; then nmcli con up id "$2" 2>&1
    else read -r pw; if [ -n "$pw" ]; then printf '%s\n' "$pw" | nmcli --ask dev wifi connect "$2" 2>&1; else nmcli dev wifi connect "$2" 2>&1; fi; fi ;;
  disconnect)
    dev=$(nmcli -e no -g DEVICE,TYPE dev | sed -n 's/:wifi$//p' | head -1); nmcli dev disconnect "$dev" 2>&1 ;;
  forget)
    nmcli con delete id "$2" 2>&1 ;;
  *) echo "usage: wifi.sh list|connect SSID|disconnect|forget SSID" >&2; exit 1 ;;
esac

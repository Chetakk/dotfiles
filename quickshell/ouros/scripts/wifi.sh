#!/bin/sh
# wifi.sh list               -> lines: inuse|signal|secured|known|ssid   (strongest entry per SSID)
# wifi.sh connect SSID       -> joins; a password, if needed, is read from stdin (never on the command line)
# wifi.sh disconnect | forget SSID
# saved Wi-Fi connections as "uuid:ssid" lines; a connection's name need not be its SSID ("oneplus 1")
saved() { nmcli -e no -g UUID,TYPE con show | sed -n 's/:802-11-wireless$//p' |
          while read -r u; do printf '%s:%s\n' "$u" "$(nmcli -e no -g 802-11-wireless.ssid con show uuid "$u")"; done; }
uuids() { saved | awk -v s="$1" '{ i = index($0, ":"); if (substr($0, i + 1) == s) print substr($0, 1, i - 1) }'; }
case $1 in
  list)
    known=$(saved | cut -d: -f2-)
    nmcli -e no -g IN-USE,SIGNAL,SECURITY,SSID dev wifi list --rescan auto 2>/dev/null |
    awk -F: -v known="$known" 'BEGIN { n = split(known, k, "\n"); for (i = 1; i <= n; i++) K[k[i]] = 1 }
      { ssid = $0; sub(/^[^:]*:[^:]*:[^:]*:/, "", ssid); if (ssid == "") next
        if (!(ssid in best) || $2 > sig[ssid] || $1 == "*") { best[ssid] = 1; sig[ssid] = $2; use[ssid] = ($1 == "*") || use[ssid]; sec[ssid] = ($3 != "" && $3 != "--") } }
      END { for (s in best) printf "%s|%s|%s|%s|%s\n", use[s] ? 1 : 0, sig[s], sec[s] ? 1 : 0, (s in K) ? 1 : 0, s }' |
    sort -t'|' -k1,1nr -k2,2nr ;;
  connect)
    u=$(uuids "$2" | head -1)
    if [ -n "$u" ]; then nmcli con up uuid "$u" 2>&1
    else read -r pw; if [ -n "$pw" ]; then printf '%s\n' "$pw" | nmcli --ask dev wifi connect "$2" 2>&1; else nmcli dev wifi connect "$2" 2>&1; fi; fi ;;
  disconnect)
    dev=$(nmcli -e no -g DEVICE,TYPE dev | sed -n 's/:wifi$//p' | head -1); nmcli dev disconnect "$dev" 2>&1 ;;
  forget)
    for u in $(uuids "$2"); do nmcli con delete uuid "$u" 2>&1; done ;;
  *) echo "usage: wifi.sh list|connect SSID|disconnect|forget SSID" >&2; exit 1 ;;
esac

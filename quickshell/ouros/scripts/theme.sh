#!/bin/sh
# theme.sh dark|light [#accent]: Plasma colours, Plasma style, wallpaper and the system light/dark hint (Chrome, GTK) follow the bar.
W=$HOME/Pictures/Wallpapers
if [ "$1" = dark ]; then cs=GlassDark; pt=breeze-dark; wp=nava-dark.png; gs=prefer-dark
else                     cs=GlassLight; pt=breeze-light; wp=nava-light.png; gs=prefer-light; fi
[ "$(kreadconfig6 --group General --key ColorScheme)" = "$cs" ] || plasma-apply-colorscheme "$cs" ${2:+--accent-color "$2"} >/dev/null 2>&1
[ "$(kreadconfig6 --file plasmarc --group Theme --key name)" = "$pt" ] || plasma-apply-desktoptheme "$pt" >/dev/null 2>&1
state=$HOME/.cache/ouros-wallpaper
[ "$(cat "$state" 2>/dev/null)" = "$wp" ] || { plasma-apply-wallpaperimage "$W/$wp" >/dev/null 2>&1 && echo "$wp" > "$state"; }
gsettings set org.gnome.desktop.interface color-scheme "$gs"

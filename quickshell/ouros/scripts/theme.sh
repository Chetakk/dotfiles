#!/bin/sh
# theme.sh dark|light [#accent] [wallpaper]: Plasma colours, Plasma style, wallpaper and the system light/dark hint (Chrome, GTK) follow the bar.
W=$HOME/Pictures/Wallpapers
if [ "$1" = dark ]; then cs=GlassDark; pt=breeze-dark; gs=prefer-dark
else                     cs=GlassLight; pt=breeze-light; gs=prefer-light; fi
# wallpaper: a day/night pair (<name>-dark.* / <name>-light.*) follows the theme; any other file is used as is
choice=${3:-nava}; wp=nava-$1.png
for f in "$W/$choice-$1".*; do [ -e "$f" ] && wp=${f##*/}; done
[ -f "$W/$choice" ] && wp=$choice
[ "$(kreadconfig6 --group General --key ColorScheme)" = "$cs" ] || plasma-apply-colorscheme "$cs" ${2:+--accent-color "$2"} >/dev/null 2>&1
[ "$(kreadconfig6 --file plasmarc --group Theme --key name)" = "$pt" ] || plasma-apply-desktoptheme "$pt" >/dev/null 2>&1
state=$HOME/.cache/ouros-wallpaper
[ "$(cat "$state" 2>/dev/null)" = "$wp" ] || { plasma-apply-wallpaperimage "$W/$wp" >/dev/null 2>&1 && echo "$wp" > "$state"
  # KDE's lock screen (the only locker KWin allows) shows the same picture, with the clock and media controls
  kwriteconfig6 --file kscreenlockerrc --group Greeter --key WallpaperPlugin org.kde.image
  kwriteconfig6 --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key Image "file://$W/$wp"
  kwriteconfig6 --file kscreenlockerrc --group Greeter --group LnF --group General --key alwaysShowClock true
  kwriteconfig6 --file kscreenlockerrc --group Greeter --group LnF --group General --key showMediaControls true; }
gsettings set org.gnome.desktop.interface color-scheme "$gs"

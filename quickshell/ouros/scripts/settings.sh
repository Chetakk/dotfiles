#!/bin/sh
# settings.sh <what> <value>: apply an Our OS setting to KDE (called by Settings.qml on change).
w=$1; v=$2
reconf() { qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1; }
case $w in
  accent)   # KDE accent for apps: store it first (plasma-apply-colorscheme alone keeps the old one), then re-tint
            rgb=$(printf '%d,%d,%d' 0x$(echo $v | cut -c2-3) 0x$(echo $v | cut -c4-5) 0x$(echo $v | cut -c6-7))
            [ "$(kreadconfig6 --group General --key AccentColor)" = "$rgb" ] || {
              kwriteconfig6 --file kdeglobals --group General --key AccentColor "$rgb"
              plasma-apply-colorscheme --accent-color "$v" >/dev/null 2>&1; } ;;
  glass)    # window frost: glass effect blur strength 2 (clear) .. 14 (frosted)
            s=$(( 2 + v * 12 / 100 ))
            [ "$(kreadconfig6 --file kwinrc --group Effect-blurplus --key BlurStrength)" = "$s" ] || {
              kwriteconfig6 --file kwinrc --group Effect-blurplus --key BlurStrength "$s"
              qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.reconfigureEffect glass >/dev/null 2>&1; } ;;
  buttons)  case $v in left) l=XAI; r= ;; hidden) l=; r= ;; *) l=; r=IAX ;; esac
            if [ "$(kreadconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft)" != "$l" ] ||
               [ "$(kreadconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnRight)" != "$r" ]; then
              kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft "$l"
              kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnRight "$r"
              reconf
            fi ;;
  tiling)   [ "$(kreadconfig6 --file kwinrc --group Plugins --key krohnkiteEnabled)" = "$v" ] || {
              kwriteconfig6 --file kwinrc --group Plugins --key krohnkiteEnabled "$v"; reconf; } ;;
  icons)    [ "$(kreadconfig6 --group Icons --key Theme)" = "$v" ] || {
              /usr/lib/x86_64-linux-gnu/libexec/plasma-changeicons "$v" >/dev/null 2>&1
              gsettings set org.gnome.desktop.interface icon-theme "$v"; } ;;
  starfield) # Ghostty's config includes this file if present; new terminal windows pick it up
            f=$HOME/.local/state/ouros/ghostty-shader
            if [ "$v" = true ]; then mkdir -p "${f%/*}"; echo "custom-shader = $HOME/.config/ghostty/shaders/starfield.glsl" > "$f"
            else rm -f "$f"; fi ;;
  *)        echo "unknown setting: $w" >&2; exit 1 ;;
esac

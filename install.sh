#!/usr/bin/env bash
# Link this repo into $HOME. Safe to re-run; an existing real file is kept as <name>.bak.<date-time>.
set -euo pipefail
D=$(cd "$(dirname "$0")" && pwd)

link() {  # link <repo path> <home path>
  local src=$D/$1 dst=$2
  mkdir -p "$(dirname "$dst")"
  # a dated name: a second run must not overwrite (or, for a folder, nest into) the first backup
  if [ -e "$dst" ] && [ ! -L "$dst" ]; then local bak; bak=$dst.bak.$(date +%Y%m%d-%H%M%S); mv "$dst" "$bak"; echo "backed up $dst -> $bak"; fi
  ln -sfn "$src" "$dst"
}

link quickshell/ouros                ~/.config/quickshell/ouros
link plasma/looks                    ~/.local/share/plasma-looks
link config/systemd/ouros-bar.service  ~/.config/systemd/user/ouros-bar.service
link config/starship.toml            ~/.config/starship.toml
link config/Code/User/keybindings.json ~/.config/Code/User/keybindings.json
link bashrc                          ~/.bashrc
link zshrc                           ~/.zshrc
link config/ghostty                  ~/.config/ghostty
link config/tmux                     ~/.config/tmux
link config/atuin                    ~/.config/atuin
for f in "$D"/applications/*.desktop; do link "applications/$(basename "$f")" ~/.local/share/applications/"$(basename "$f")"; done
link kwin/ouros-hide-plasma-osd       ~/.local/share/kwin/scripts/ouros-hide-plasma-osd
link kwin/ouros-follow-window         ~/.local/share/kwin/scripts/ouros-follow-window
for f in "$D"/bin/*; do link "bin/$(basename "$f")" ~/.local/bin/"$(basename "$f")"; done
# the bar used to start from an autostart entry; it is a systemd user service now (restart: systemctl --user restart ouros-bar)
rm -f ~/.config/autostart/ouros-bar.desktop ~/.local/bin/ouros-bar-autostart
systemctl --user daemon-reload && systemctl --user enable ouros-bar.service 2>/dev/null || echo "enable the bar later: systemctl --user enable ouros-bar.service"

echo "linked. Not in this repo (install separately): quickshell + starship binaries in ~/.local/bin, the KDE Glass effect (setup/kde-glass-setup.sh)."

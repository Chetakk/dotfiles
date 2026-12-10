#!/usr/bin/env bash
# Link this repo into $HOME. Safe to re-run; an existing real file is kept as <name>.bak.
set -euo pipefail
D=$(cd "$(dirname "$0")" && pwd)

link() {  # link <repo path> <home path>
  local src=$D/$1 dst=$2
  mkdir -p "$(dirname "$dst")"
  if [ -e "$dst" ] && [ ! -L "$dst" ]; then mv "$dst" "$dst.bak"; echo "backed up $dst -> $dst.bak"; fi
  ln -sfn "$src" "$dst"
}

link quickshell/ouros                ~/.config/quickshell/ouros
link plasma/looks                    ~/.local/share/plasma-looks
link config/autostart/ouros-bar.desktop ~/.config/autostart/ouros-bar.desktop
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

echo "linked. Not in this repo (install separately): quickshell + starship binaries in ~/.local/bin, the KDE Glass effect (setup/kde-glass-setup.sh)."

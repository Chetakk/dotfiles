#!/usr/bin/env bash
# New machine (Ubuntu + KDE Plasma 6) -> Our OS, in one go. Run as your normal user: bash ~/dotfiles/setup/bootstrap.sh
# Asks for your sudo password for the apt steps. Safe to re-run: finished steps are skipped.
set -euo pipefail
D=$(cd "$(dirname "$0")/.." && pwd)
[ "$(id -u)" -eq 0 ] && { echo "Run as your normal user, not with sudo."; exit 1; }
mkdir -p ~/.local/bin ~/src

echo "==> 1/6 Apps and build tools"
sudo apt-get update
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y git cmake ninja-build g++ pkgconf \
  qt6-declarative-private-dev qt6-wayland-private-dev qt6-shadertools-dev spirv-tools libcli11-dev \
  wayland-protocols libwayland-dev libpipewire-0.3-dev libgbm-dev libpam0g-dev libjemalloc-dev libpolkit-agent-1-dev \
  power-profiles-daemon python3-gi fonts-inter ghostty zsh tmux \
  zsh-autosuggestions zsh-syntax-highlighting fzf zoxide eza bat atuin wl-clipboard

echo "==> 2/6 KDE Plasma, the Glass effect and icon packs"
compgen -G '/usr/lib/*/qt6/plugins/kwin/effects/plugins/glass.so' >/dev/null || bash "$D/setup/kde-glass-setup.sh"   # done = the effect is installed

echo "==> 3/6 Quickshell 0.3.2 (the bar), pinned to the revision this setup was built on"
if ! ~/.local/bin/qs --version 2>/dev/null | grep -q 4f508be; then
  [ -d ~/src/quickshell ] || git clone https://github.com/quickshell-mirror/quickshell.git ~/src/quickshell
  git -C ~/src/quickshell fetch --tags && git -C ~/src/quickshell checkout 4f508be500dea6e5732cc3d50382a0048b17e7b1
  (cd ~/src/quickshell && cmake -GNinja -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$HOME/.local" \
     -DCRASH_HANDLER=OFF -DSCREENCOPY=OFF -DHYPRLAND=OFF -DI3=OFF -DDISTRIBUTOR="local build" && cmake --build build && cmake --install build)
  ln -sfn ~/.local/bin/quickshell ~/.local/bin/qs
fi

echo "==> 4/6 starship prompt and JetBrainsMono Nerd Font"
[ -x ~/.local/bin/starship ] || curl -fsSL https://github.com/starship/starship/releases/latest/download/starship-x86_64-unknown-linux-musl.tar.gz | tar xz -C ~/.local/bin starship
if ! fc-list | grep -qi 'JetBrainsMono Nerd'; then
  mkdir -p ~/.local/share/fonts/JetBrainsMono
  curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz | tar xJ -C ~/.local/share/fonts/JetBrainsMono
  fc-cache -f >/dev/null
fi

echo "==> 5/6 Link the dotfiles, television (tv) and the tmux plugins"
bash "$D/install.sh"
if ! command -v tv >/dev/null; then
  curl -fsSL https://github.com/alexpasmantier/television/releases/download/0.15.9/tv-0.15.9-x86_64-unknown-linux-musl.tar.gz \
    | tar xz -C ~/.local/bin --strip-components=1 tv-0.15.9-x86_64-unknown-linux-musl/tv
  ~/.local/bin/tv update-channels || true
fi
P=~/.local/share/tmux/plugins
[ -d $P/tpm ] || git clone -q --depth 1 https://github.com/tmux-plugins/tpm $P/tpm
$P/tpm/bin/install_plugins

echo "==> 6/6 Switch to the ouros look (bar, dock, shortcuts, KWin scripts)"
"$HOME/.local/bin/plasma-look" load ouros || echo "Log in to a Plasma (Wayland) session first, then run: plasma-look load ouros"

echo
echo "DONE. Log out, pick 'Plasma (Wayland)' on the login screen, and log in."

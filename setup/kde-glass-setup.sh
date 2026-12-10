#!/usr/bin/env bash
# Installs KDE Plasma 6 next to GNOME (gdm3 stays the login screen), then builds
# the kwin-effects-glass effect and the Glass app style/decoration.
# Run as your normal user:  bash ~/dotfiles/setup/kde-glass-setup.sh   (setup/bootstrap.sh runs it for you)
# It asks for your sudo password once. Log: ~/kde-glass-setup.log
set -euo pipefail
exec > >(tee -a ~/kde-glass-setup.log) 2>&1
[ "$(id -u)" -eq 0 ] && { echo "Run as your normal user, not with sudo."; exit 1; }

SRC=~/src/kde-glass
mkdir -p "$SRC"
sudo -v
( while true; do sudo -n true; sleep 50; done ) 2>/dev/null & KEEP=$!
trap 'kill $KEEP 2>/dev/null || true' EXIT

echo "==> 1/4 Keep gdm3 as the login screen"
echo "gdm3 shared/default-x-display-manager select gdm3" | sudo debconf-set-selections

echo "==> 2/4 Install Plasma 6 + apps + build dependencies"
sudo apt-get update
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  kde-plasma-desktop plasma-session-wayland kwin-wayland kwin-addons \
  konsole dolphin systemsettings kscreen plasma-nm plasma-pa powerdevil bluedevil \
  kde-config-gtk-style xdg-desktop-portal-kde plasma-widgets-addons kdeplasma-addons-data \
  ark kde-spectacle qt6-style-kvantum fonts-inter appmenu-gtk3-module
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
  git cmake g++ build-essential extra-cmake-modules gettext sassc \
  qt6-tools-dev qt6-base-dev qt6-declarative-dev qt6-svg-dev kwin-dev libvulkan-dev \
  libkf6configwidgets-dev libkf6crash-dev libkf6globalaccel-dev libkf6kio-dev libkf6service-dev \
  libkf6notifications-dev libkf6kcmutils-dev libkdecorations3-dev \
  libxcb-composite0-dev libxcb-randr0-dev libxcb-shm0-dev libdrm-dev libplasma-dev \
  libkf6coreaddons-dev libkf6colorscheme-dev libkf6config-dev libkf6guiaddons-dev \
  libkf6i18n-dev libkf6iconthemes-dev libkf6windowsystem-dev libkirigami-dev libkf6style-dev

echo "==> 3/4 Build kwin-effects-glass (blur + refraction + rounded corners)"
cd "$SRC"
if [ -d kwin-effects-glass ]; then git -C kwin-effects-glass pull --ff-only; else git clone https://github.com/4v3ngR/kwin-effects-glass; fi
rm -rf kwin-effects-glass/build && mkdir kwin-effects-glass/build && cd kwin-effects-glass/build
cmake .. -DCMAKE_INSTALL_PREFIX=/usr
make -j"$(nproc)"
sudo make install

echo "==> 4/4 Build Glass application style + window decoration (Qt6)"
cd "$SRC"
if [ -d Glass ]; then git -C Glass pull --ff-only; else git clone --single-branch --depth=1 https://github.com/4v3ngR/Glass.git; fi
cd Glass && JOBS="$(nproc)" ./install.sh QT6

echo
echo "DONE. Glass is installed. If you ran this on its own, continue with: bash ~/dotfiles/setup/bootstrap.sh"
echo "Then log out, click the gear on the gdm login screen and pick 'Plasma (Wayland)'."

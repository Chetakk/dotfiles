# dotfiles: Our OS

A glass desktop on KDE Plasma 6 (Wayland). A Quickshell bar and dock (`quickshell/ouros`) sit on Plasma and KWin,
together with the Glass blur/refraction effect, the Krohnkite tiler and the shortcuts from the biztelai desktop.

## Set up a new machine

```sh
git clone <this repo> ~/dotfiles
bash ~/dotfiles/setup/bootstrap.sh     # apps, Glass effect, Quickshell, fonts, links, then the ouros look
```

On a machine that already has the apps, `~/dotfiles/install.sh` only creates the links. It is safe to re-run, and any real file it would replace is kept as `<name>.bak.<date-time>`. It also enables the bar's service (`ouros-bar`).

## Shortcuts

| Keys | Does |
|---|---|
| Super | Command Bar: apps; type a sum to calculate |
| Super+Space | Command Bar |
| Alt+Space | KRunner: files, settings, web |
| Super+W | Overview |
| Super+A | Control Center |
| Super+N | Notification history |
| Super+V | Clipboard history |
| Super+T / B / E / C | Terminal / browser / files / VS Code |
| Super+Q | Close window |
| Super+F, Super+M | Maximize |
| Super+, | Minimize |
| Super+1…5 | Go to workspace |
| Super+Shift+1…5 | Move window to workspace |
| Ctrl+Super+↑/↓ (K/J) | Previous / next workspace |
| Super+Shift+S | Screenshot an area |
| Super+L, Super+Esc | Lock |

The shortcuts are set live through KWin by `quickshell/ouros/scripts/shortcuts.py`. Editing `kglobalshortcutsrc` doesn't stick on Wayland.

## What's where

| Path | What |
|---|---|
| `quickshell/ouros/` | Bar, dock, Control Center, Command Bar, notifications, clipboard, OSD and settings window (`qs -c ouros`) |
| `quickshell/ouros/settings.json` | Choices made in Our OS Settings (accent, glass, wallpaper, dock…) |
| `quickshell/ouros/scripts/` | Small helpers the bar calls (status, Wi-Fi, Bluetooth, theme, shortcuts) |
| `plasma/looks/` | Saved whole-desktop looks: `plasma-look list / load NAME / save NAME` |
| `kwin/` | KWin scripts. `ouros-hide-plasma-osd` hides Plasma's volume pop-up so only ours shows; `ouros-follow-window` makes Super+Shift+1..5 move the window and switch to that desktop |
| `applications/` | Hidden launchers that shortcuts call (`qs -c ouros ipc call …`) |
| `bin/` | `plasma-look`, `ouros-term` (Ghostty's tmux) and the wallpaper generators |
| `config/systemd/ouros-bar.service` | Starts the bar at login while the ouros look is active; restarts it after a crash; apps opened from it get their own scope, so a restart never closes them |
| `config/`, `bashrc`, `zshrc` | starship, ghostty, tmux, VS Code keys, shells |
| `setup/` | `bootstrap.sh` (new machine) and `kde-glass-setup.sh` (Plasma + Glass effect) |

Wallpapers live in `~/Pictures/Wallpapers` and aren't in this repo. A `<name>-dark` / `<name>-light` pair follows light/dark mode.

## Notes

- **Lock screen:** KWin only allows KDE's own locker, because it doesn't support `ext-session-lock`. `theme.sh` gives that locker the chosen wallpaper, clock and media controls.
- **Clipboard:** KWin only supports `ext-data-control`, which Ubuntu's `wl-clipboard` can't use. The bar runs Plasma's Klipper engine instead, so the history persists and secrets marked by password managers are skipped.
- **Glass cost** (Intel HD 620): almost nothing at rest. During animations the GPU averages about 10% higher (peaks 950 vs 667 MHz), with no extra CPU.
- If the bar misbehaves, read its log with `qs log -c ouros` and restart it with `systemctl --user restart ouros-bar`. Don't start `qs` by hand from a terminal: from VS Code's (a snap) the bar inherits its sandbox, and other snaps' notifications get blocked.

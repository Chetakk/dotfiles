#!/usr/bin/env bash
# One-time Plasma layout: floating icon-only dock at the bottom, translucent top bar
# with Global Menu. Runs once at first Plasma login, then removes its autostart entry.
LOG=~/.cache/plasma-glass-firstrun.log
exec >>"$LOG" 2>&1
[ "${XDG_CURRENT_DESKTOP:-}" = "KDE" ] || exit 0
for _ in $(seq 60); do qdbus6 org.kde.plasmashell /PlasmaShell >/dev/null 2>&1 && break; sleep 1; done
sleep 3

read -r -d '' JS <<'EOF'
panels().forEach(function (p) { p.remove(); });

var top = new Panel;
top.location = "top";
top.height = 30;
top.floating = false;
top.addWidget("org.kde.plasma.kickoff");
top.addWidget("org.kde.plasma.appmenu");
top.addWidget("org.kde.plasma.panelspacer");
top.addWidget("org.kde.plasma.systemtray");
var clock = top.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("showDate", true);
clock.writeConfig("dateFormat", "custom");
clock.writeConfig("customDateFormat", "ddd d MMM");

var dock = new Panel;
dock.location = "bottom";
dock.height = 58;
dock.floating = true;
dock.alignment = "center";
dock.lengthMode = "fit";
var tasks = dock.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", [
  "applications:org.kde.dolphin.desktop",
  "applications:firefox_firefox.desktop",
  "applications:code_code.desktop",
  "applications:org.kde.konsole.desktop",
  "applications:systemsettings.desktop"
].join(","));
tasks.writeConfig("iconSpacing", 2);
tasks.writeConfig("maxStripes", 1);

desktops().forEach(function (d) {
  d.wallpaperPlugin = "org.kde.image";
  d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
  d.writeConfig("Image", "file:///usr/share/wallpapers/Next/");
});

print(top.id + " " + dock.id);
EOF

IDS=$(qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$JS")
echo "panels created: $IDS"
# 2 = translucent
for id in $IDS; do
  kwriteconfig6 --file plasmashellrc --group PlasmaViews --group "Panel $id" --key panelOpacity 2
done
kquitapp6 plasmashell; sleep 2; (setsid kstart plasmashell >/dev/null 2>&1 &)

rm -f ~/.config/autostart/plasma-glass-firstrun.desktop
echo "done $(date)"

pragma Singleton
import QtQuick
import Quickshell

// One place for the look: accent and glass from Settings, light by day / dark at night (or forced).
Singleton {
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property date now: clock.date
    readonly property bool dark: Settings.theme === "dark" || (Settings.theme !== "light" && (now.getHours() < 7 || now.getHours() >= 19))

    readonly property color accent: Settings.accent
    readonly property real g: Settings.glass / 100     // 0 clear .. 1 frosted
    readonly property color text: dark ? "#f2f3f8" : "#1b1d2a"
    readonly property color muted: dark ? "#b9bdcf" : "#4a4f63"
    readonly property color glass: dark ? Qt.rgba(0.10, 0.11, 0.17, 0.22 + g * 0.45) : Qt.rgba(1, 1, 1, 0.20 + g * 0.45)
    // popups stay readable even with clear glass
    readonly property color panel: dark ? Qt.rgba(0.10, 0.11, 0.17, 0.80 + g * 0.15) : Qt.rgba(0.97, 0.97, 0.99, 0.82 + g * 0.15)
    // large panels (Command Bar, notification history, clipboard): near-solid so text behind never shows through
    readonly property color sheet: dark ? Qt.rgba(0.09, 0.10, 0.15, 0.95) : Qt.rgba(0.97, 0.97, 0.99, 0.96)
    readonly property color line: dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.70)
    readonly property color tile: dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0.08, 0.10, 0.20, 0.06)
    readonly property color off: dark ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(0.08, 0.10, 0.20, 0.18)

    readonly property int pillH: 40
    readonly property int gap: 8
    readonly property string font: "Inter"
    readonly property string icons: "JetBrainsMono Nerd Font"
}

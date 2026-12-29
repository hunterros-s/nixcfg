pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property string font: "JetBrainsMono Nerd Font"
    readonly property int fontSize: 13
    // The notch is about 37 px tall at the panel's default 1.75 scale.
    readonly property int barHeight: 36
    readonly property int notchWidth: 220
    readonly property color bg: "#1a1a1a"
    // bg, slightly see-through where niri blurs behind it.
    readonly property color glass: "#e61a1a1a"
    readonly property color surface: "#2e2e2e"
    readonly property color text: "#e6e6e6"
    readonly property color dim: "#808080"
    readonly property color accent: "#33ccff"
    readonly property color good: "#00ff99"
    readonly property color bad: "#ff5c57"
}
